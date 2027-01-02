# 0037 Serialize sync ownership during USB handoff

2027-01-02. Local implementation, pending PB740 verification. Amends [0013](0013-launcher-sync.md) and [0027](0027-event-usb.md).

A contender could remove a newer lock after reading a retired PID. A slow daemon could also outlive its lock. Serialize all claims with a short directory lock. Keep the session lock until the worker has waited for its own children. Check parentage before signaling. Allow eight seconds for graceful shutdown of each child before escalation. A killed claimant can leave the directory behind. Reboot to clear volatile locks. Do not remove locks while sync may be active.

Route sync shortcuts through the same start checks as the main control. Mark export in temporary storage and signal cancellation on background or hide with a PC link. Only the storage event or final exit waits for release, for about three seconds. A new Launcher start, foreground transition or start request clears the export marker after a confirmed disconnect. This avoids repeated waits and continuous cable polling. Firmware controls export and may proceed before cleanup finishes. Stop sync before transferring real files.

Run launcher/test-sync.sh for delayed shutdown and overlapping claims. Verify PC handoff with disposable data before normal use. To revert, restore the previous Launcher and sync worker together with sync stopped, then reboot.
