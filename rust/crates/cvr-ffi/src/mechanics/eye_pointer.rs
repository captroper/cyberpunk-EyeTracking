//! Opt-in interaction gaze: no foveation changes, no simulated mouse or dwell click.
use super::lobby_spawn::{self as sp, add, cross, dot, mul, norm, sub, V3};
use core::ffi::c_void;
use core::sync::atomic::{AtomicBool, AtomicU32, Ordering::Relaxed};
use red4ext_abi::stack::StackFrame;
use std::time::Instant;

static MENUS: AtomicBool = AtomicBool::new(false);
static SMOOTH_MS: AtomicU32 = AtomicU32::new(75);
pub(super) fn enabled() -> bool { MENUS.load(Relaxed) }

pub(crate) unsafe extern "C" fn gaze(_ctx: *mut c_void, frame: *mut StackFrame, out: *mut c_void, _: i64) {
    // SAFETY: VM frame and Vector4 result slot.
    unsafe {
        if let Some(f) = frame.as_mut() { f.finish_params(); }
        if let Some(o) = out.cast::<[f32; 4]>().as_mut() {
            *o = cvr_xr::eye_gaze::interaction_direction().map_or([0.0; 4], |d| [d[0], d[1], d[2], 1.0]);
        }
    }
}
pub(crate) unsafe extern "C" fn settings(_ctx: *mut c_void, frame: *mut StackFrame, out: *mut c_void, _: i64) {
    let (mut on, mut ms) = (false, 75.0f32);
    // SAFETY: matching registered parameter and result types.
    unsafe {
        if let Some(f) = frame.as_mut() {
            f.get_parameter(&mut on); f.get_parameter(&mut ms); f.finish_params();
        }
        MENUS.store(on, Relaxed);
        SMOOTH_MS.store(if ms.is_finite() { ms.clamp(0.0, 250.0) as u32 } else { 75 }, Relaxed);
        if let Some(o) = out.cast::<bool>().as_mut() { *o = true; }
    }
}

pub(crate) unsafe extern "C" fn menu_open(_ctx: *mut c_void, frame: *mut StackFrame, out: *mut c_void, _: i64) {
    // SAFETY: VM frame and Bool result slot.
    unsafe {
        if let Some(f) = frame.as_mut() { f.finish_params(); }
        if let Some(o) = out.cast::<bool>().as_mut() { *o = super::world_touch::MENU_MOD_OPEN.load(Relaxed); }
    }
}

/// A scanner-only placement request, not a targeting or menu input override.
pub(crate) unsafe extern "C" fn scanner_anchor(_ctx: *mut c_void, frame: *mut StackFrame, out: *mut c_void, _: i64) {
    let mut token = 0i32;
    // SAFETY: matching the registered Int32 parameter and Bool result.
    unsafe {
        if let Some(f) = frame.as_mut() { f.get_parameter(&mut token); f.finish_params(); }
        #[cfg(feature = "vrik")]
        cvr_render::hud_frame::scanner_anchor_request(token);
        if let Some(o) = out.cast::<bool>().as_mut() { *o = cfg!(feature = "vrik"); }
    }
}

/// Direction-aware scanner anchor; the legacy one-argument native remains registered.
pub(crate) unsafe extern "C" fn scanner_anchor_at(_ctx: *mut c_void, frame: *mut StackFrame, out: *mut c_void, _: i64) {
    let mut token = 0i32;
    let mut direction = [0.0f32; 4];
    unsafe {
        if let Some(f) = frame.as_mut() { f.get_parameter(&mut token); f.get_parameter(&mut direction); f.finish_params(); }
        #[cfg(feature = "vrik")]
        let ok = cvr_render::hud_frame::scanner_anchor_request_at(token, Some(direction));
        #[cfg(not(feature = "vrik"))]
        let ok = false;
        if let Some(o) = out.cast::<bool>().as_mut() { *o = ok; }
    }
}

#[derive(Default)]
pub(super) struct State {
    pub active: bool,
    armed: bool,
    filtered: Option<(V3, Instant)>,
    last_valid: Option<Instant>,
}
#[derive(Clone, Copy)]
pub(super) struct Ray { pub o: V3, pub d: V3 }
impl State {
    /// Without any usable tracking retain the original menu input. A short
    /// dropout hides the gaze cursor and cannot confirm; sustained loss lets
    /// the original controller operate the menu again.
    pub fn wants_gaze(&self) -> bool {
        enabled() && (cvr_xr::eye_gaze::interaction_direction().is_some() ||
            self.active && self.last_valid.is_some_and(|at| at.elapsed().as_secs_f64() < 0.5))
    }
    /// Read one gaze sample in world axes. Smooth the direction in world space,
    /// not the head-local ray (avoids dragging a fixation along with head turns).
    pub fn ray(&mut self) -> Option<Ray> {
        let Some(d) = cvr_xr::eye_gaze::interaction_direction() else { self.filtered = None; return None; };
        let (o, q) = sp::view_world().or_else(super::menu_bits::active_camera)?;
        if !o.iter().chain(q.iter()).all(|v| v.is_finite()) { self.filtered = None; return None; }
        let qn = q.iter().map(|v| v * v).sum::<f64>().sqrt();
        if qn < 0.001 { self.filtered = None; return None; }
        // OpenXR x right, y up, -z forward -> game x right, y forward, z up.
        let raw = norm(super::belt::qrot(q.map(|v| v / qn), [d[0] as f64, -d[2] as f64, d[1] as f64]));
        let now = Instant::now();
        let tau = f64::from(SMOOTH_MS.load(Relaxed)) / 1000.0;
        let d = match self.filtered {
            Some((prev, at)) if tau > 0.0 && now.duration_since(at).as_secs_f64() < 0.25 => {
                let a = 1.0 - (-now.duration_since(at).as_secs_f64() / tau).exp();
                // Large saccades settle promptly rather than sweeping across unrelated buttons.
                if dot(prev, raw) < 0.94 { raw } else { norm(add(mul(prev, 1.0-a), mul(raw, a))) }
            }
            _ => raw,
        };
        self.filtered = Some((d, now));
        self.last_valid = Some(now);
        Some(Ray { o, d })
    }
    /// Only a fresh physical A rising edge can confirm. Invalid gaze, unavailable
    /// controller input and opening a menu with A held cannot click anything.
    pub fn confirm(&mut self, valid: bool) -> bool {
        // Use the same raw XR controller snapshot as the original menu pointers,
        // including in the pregame lobby where XInput polling is not guaranteed.
        let mut input = cvr_xr::input::ControllerState::default();
        // SAFETY: stack result of the declared ControllerState type.
        let have_input = unsafe { cvr_xr::input::cvr_xr_controller_state(&mut input, true) };
        let sample = have_input.then_some(input.buttons & 0x1000 != 0);
        if !valid || sample.is_none() { self.armed = false; return false; }
        if sample == Some(false) { self.armed = true; return false; }
        let fire = self.armed;
        self.armed = false;
        fire
    }
}
/// Same plane convention as VRMenuPointer. UV is the actual quad, not a desktop cursor.
pub(super) fn intersect(ray: Ray, c: V3, r: V3, u: V3, w: f64, h: f64) -> Option<(f64,f64,f64)> {
    let n = cross(r,u);
    let front = dot(sub(ray.o,c),n);
    let into = dot(ray.d,n);
    if front <= 0.0 || into >= -0.001 || w <= 0.01 || h <= 0.01 { return None; }
    let t = -front / into;
    if !(t > 0.0 && t < 6.0) { return None; }
    let hit = sub(add(ray.o,mul(ray.d,t)),c);
    let x = 0.5 + dot(hit,r)/w;
    let y = 0.5 - dot(hit,u)/h;
    if !(0.0..=1.0).contains(&x) || !(0.0..=1.0).contains(&y) { return None; }
    Some((x,y,t))
}
