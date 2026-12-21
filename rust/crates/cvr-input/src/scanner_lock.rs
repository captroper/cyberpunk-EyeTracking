//! The scanner's exclusive lease on the Steam Frame's physical right bumper.
//! No grip, synthetic gadget or virtual XInput button is routed through this state.
use core::sync::atomic::{AtomicU64, Ordering::{Acquire, AcqRel}};

const FRESH_MS: u64 = 250;
const PRESS_MS: u64 = 200;

/// The game-thread input merge publishes a fresh scanner context. A new epoch
/// invalidates events even if the scanner closes/reopens between XR samples.
pub struct ScanGate(AtomicU64);

impl ScanGate {
    pub const fn new() -> Self { Self(AtomicU64::new(0)) }

    pub fn publish(&self, eligible: bool, now: u64) {
        let now32 = now as u32;
        let _ = self.0.fetch_update(AcqRel, Acquire, |old| {
            let stamp = old as u32;
            let epoch = (old >> 32) as u32;
            // Stamp zero means closed (also fail closed for one ms at wrap).
            let open = eligible && now32 != 0;
            let was_fresh = stamp != 0 && u64::from(now32.wrapping_sub(stamp)) <= FRESH_MS;
            let changed = if open { !was_fresh } else { stamp != 0 };
            let next = if changed { epoch.wrapping_add(1) } else { epoch };
            Some((u64::from(next) << 32) | if open { u64::from(now32) } else { 0 })
        });
    }

    pub fn epoch(&self, now: u64) -> Option<u32> {
        let value = self.0.load(Acquire);
        let stamp = value as u32;
        (stamp != 0 && u64::from((now as u32).wrapping_sub(stamp)) <= FRESH_MS)
            .then_some((value >> 32) as u32)
    }
}

impl Default for ScanGate {
    fn default() -> Self { Self::new() }
}

pub static SCANNER_LOCK_GATE: ScanGate = ScanGate::new();

fn fresh(stamp: Option<u64>, now: u64, ttl: u64) -> bool {
    stamp.is_some_and(|then| now >= then && now - then <= ttl)
}

/// One XR producer and one CET consumer, synchronized by the XR input module.
/// Ownership of a claimed physical press lasts through its actual release.
#[derive(Default)]
pub struct ScannerLockRoute {
    lease: Option<u64>,
    epoch: Option<u32>,
    ready: Option<u64>,
    pending: Option<u64>,
    armed: bool,
    claimed: bool,
}

impl ScannerLockRoute {
    pub const fn new() -> Self {
        Self { lease: None, epoch: None, ready: None, pending: None, armed: false, claimed: false }
    }
    fn context(&mut self, epoch: Option<u32>) {
        if self.epoch != epoch {
            self.epoch = epoch;
            self.armed = false;
            self.ready = None;
            self.pending = None;
        }
    }

    /// Poll renews the Lua lease only when the feature is enabled. -1 = route
    /// unavailable, 0 = idle, 1 = one fresh RB press. Never synthesize a press.
    pub fn poll(&mut self, enabled: bool, epoch: Option<u32>, now: u64) -> i32 {
        if !enabled || !fresh(self.lease, now, FRESH_MS) {
            self.context(None);
        }
        self.lease = enabled.then_some(now);
        self.context(if enabled { epoch } else { None });
        if self.epoch.is_none() || !fresh(self.ready, now, FRESH_MS) {
            self.pending = None;
            self.armed = false;
            return -1;
        }
        let pending = self.pending.take();
        if fresh(pending, now, PRESS_MS) { 1 } else { 0 }
    }

    /// Some(down) means a valid physical right bumper sample, None means its
    /// action is inactive/unavailable. Return true only for a claimed press.
    pub fn sample(&mut self, down: Option<bool>, epoch: Option<u32>, now: u64) -> bool {
        if down.is_none() || !fresh(self.lease, now, FRESH_MS) {
            self.context(None);
        } else {
            self.context(epoch);
        }
        let Some(down) = down else { return self.claimed };
        if !down {
            self.claimed = false;
        }
        if self.epoch.is_some() {
            self.ready = Some(now);
            if !down {
                self.armed = true;
            } else if self.armed {
                self.armed = false;
                self.claimed = true;
                self.pending = Some(now);
            }
        }
        // An RB held before scanner entry is not ours. A claimed hold will
        // never turn into an ordinary gameplay RB merely because scanner closes.
        down && self.claimed
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn gate_expires_and_reopen_changes_epoch() {
        let g = ScanGate::new();
        assert_eq!(g.epoch(100), None);
        g.publish(true, 100);
        let first = g.epoch(100);
        assert!(first.is_some());
        g.publish(true, 180);
        assert_eq!(g.epoch(180), first);
        assert_eq!(g.epoch(431), None);
        g.publish(true, 432);
        let second = g.epoch(432);
        assert_ne!(second, first);
        g.publish(false, 435);
        assert_eq!(g.epoch(436), None);
        g.publish(true, 440);
        assert_ne!(g.epoch(440), second);
    }

    #[test]
    fn press_once_then_rearm_on_release() {
        let mut r = ScannerLockRoute::new();
        assert_eq!(r.poll(true, Some(1), 100), -1);
        assert!(!r.sample(Some(false), Some(1), 101));
        assert_eq!(r.poll(true, Some(1), 102), 0);
        assert!(r.sample(Some(true), Some(1), 103));
        assert_eq!(r.poll(true, Some(1), 104), 1);
        assert!(r.sample(Some(true), Some(1), 105));
        assert_eq!(r.poll(true, Some(1), 106), 0);
        assert!(!r.sample(Some(false), Some(1), 107));
        assert!(r.sample(Some(true), Some(1), 108));
        assert_eq!(r.poll(true, Some(1), 109), 1);
    }

    #[test]
    fn already_held_passthrough_and_claim_does_not_leak() {
        let mut r = ScannerLockRoute::new();
        assert!(!r.sample(Some(true), None, 100));
        r.poll(true, Some(1), 101);
        assert!(!r.sample(Some(true), Some(1), 102));
        assert_eq!(r.poll(true, Some(1), 103), 0);
        assert!(!r.sample(Some(false), Some(1), 104));
        assert!(r.sample(Some(true), Some(1), 105));
        assert_eq!(r.poll(true, Some(1), 106), 1);
        assert!(r.sample(Some(true), None, 107));
        assert_eq!(r.poll(false, None, 108), -1);
        assert!(r.sample(None, None, 109)); // loss is not a known release
        assert!(r.sample(Some(true), None, 110));
        assert!(!r.sample(Some(false), None, 111));
        assert!(!r.sample(Some(true), None, 112));
    }

    #[test]
    fn stale_lease_event_and_changed_context_fail_closed() {
        let mut r = ScannerLockRoute::new();
        r.poll(true, Some(1), 100);
        r.sample(Some(false), Some(1), 101);
        r.sample(Some(true), Some(1), 102);
        assert_eq!(r.poll(true, Some(2), 103), -1);
        assert!(r.sample(Some(true), Some(2), 104));
        assert_eq!(r.poll(true, Some(2), 105), 0);
        r.sample(Some(false), Some(2), 106);
        r.sample(Some(true), Some(2), 107);
        assert_eq!(r.poll(true, Some(2), 308), 0); // event expired
        assert!(r.sample(Some(true), Some(2), 559)); // lease stale: no new press
        assert_eq!(r.poll(true, Some(2), 560), -1);
        assert!(r.sample(Some(true), Some(2), 561)); // held cannot rearm
        assert_eq!(r.poll(true, Some(2), 562), 0);
    }
}
