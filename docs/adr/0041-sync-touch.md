# 0041 Bind a sync gesture to the displayed action

2027-01-02. See [0042](0042-sync-diagnostics.md) for PB740 session results. Extends
[0029](0029-launcher-state.md) and [0037](0037-sync-ownership.md).

A transfer can finish between touch down and release. A generic toggle based
on the latest worker status could start a second transfer when the user tried
to stop the first. A different worker could also receive the stop request.

Derive the command from the session displayed by Launcher. Cancel a held
gesture if an observation changes the command or the target PID. Keep it
valid when the same worker moves from waiting to transferring. Ignore taps
while stopping. Recheck the PID after polling before sending a stop request.
Start keeps the existing ownership and USB checks.

Freezing all updates during a touch would hide progress and leave a race
after release. The UI compares PIDs within one gesture. It cannot distinguish
reuse of the same PID without an intervening status change.

Run the state tests in [the build guide](../../launcher/README.md).
On PB740, hold Stop through completion and release. Check that the session
stays finished. Restore the previous Launcher executable to roll back.
