# 0037 Serialize sync ownership during USB handoff

2027-01-02. Partial PB740 verification. See [0039](0039-usb-wifi.md). Amends
[0013](0013-launcher-sync.md), [0021](0021-early-usb.md) and
[0027](0027-event-usb.md).

A contender could remove a newer lock after reading a retired PID. A slow
daemon could also outlive its lock. Serialize all claims with a short directory
lock. Keep the session lock until the worker has waited for its own children.
Check parentage before signaling. Identify the owner by PID and Linux start
ticks. Defer signal handling until child PIDs are recorded. Run Syncthing with
STMONITORED=yes to avoid a separate monitor. Allow eight seconds for each child
to exit after TERM. During USB handoff, escalate to KILL for the file writer
after one second and wait for it. Forced termination can interrupt a transfer.
Check the next sync for incomplete files. Network cleanup can outlast the UI
wait. A killed claimant can leave the directory behind. Reboot to clear
volatile locks. Do not remove locks while sync may be active.

Route sync shortcuts through the same start checks as the main control. Mark
export in temporary storage and signal cancellation on background or hide with
a PC link. Only the storage event or final exit waits for release, for about
three seconds. A PC-connected exit during startup clears the boot guard even if
the storage event was missing. A new Launcher start, storage release,
foreground transition or start request clears the export marker after a
confirmed disconnect. This avoids repeated waits and continuous cable polling.
Firmware controls export and may proceed before cleanup finishes. Stop sync
before transferring real files.

An isolated ARM container ran the PB740 Syncthing 2.1.7 executable with a
disposable configuration and no network. The usual invocation started two
processes. The monitored invocation started one. In one idle run the worker
released its lock 1.63 seconds after the export marker appeared. No Syncthing
process remained. This does not measure shutdown under write load.

Run launcher/test-sync.sh for delayed shutdown and overlapping claims. Verify
PC handoff with disposable data before normal use. To revert, restore the
previous Launcher and sync worker together with sync stopped, then reboot.
