//! Scanner gaze and anchoring natives; no menu or foveation overrides.
use core::ffi::c_void;
use core::sync::atomic::Ordering::Relaxed;
use red4ext_abi::stack::StackFrame;

pub(crate) unsafe extern "C" fn gaze(_ctx: *mut c_void, frame: *mut StackFrame, out: *mut c_void, _: i64) {
    // SAFETY: VM frame and Vector4 result slot.
    unsafe {
        if let Some(f) = frame.as_mut() { f.finish_params(); }
        if let Some(o) = out.cast::<[f32; 4]>().as_mut() {
            *o = cvr_xr::eye_gaze::interaction_direction().map_or([0.0; 4], |d| [d[0], d[1], d[2], 1.0]);
        }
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


/// Request the physical RB route only while the CET scanner is active; consume one fresh edge.
pub(crate) unsafe extern "C" fn scanner_lock_poll(_ctx: *mut c_void, frame: *mut StackFrame, out: *mut c_void, _: i64) {
    let mut enabled = false;
    // SAFETY: matching registered Bool parameter and Int32 output slot.
    unsafe {
        if let Some(f) = frame.as_mut() { f.get_parameter(&mut enabled); f.finish_params(); }
        let status = cvr_xr::input::scanner_lock_poll(enabled);
        if let Some(o) = out.cast::<i32>().as_mut() { *o = status; }
    }
}
