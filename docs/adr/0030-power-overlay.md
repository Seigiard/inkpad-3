# Show confirmed power actions before handing control to firmware

2027-01-01. Accepted for PB740. Extends [0029](0029-launcher-state.md) and
preserves the [boot guard](0022-early-power.md).

The native confirmation callback issued a power request while the desktop still
looked interactive. A text field independent of the operation could go stale.
Derive the caption and tap lock from the same tagged phase in
[state.zig](../../launcher/state.zig).

| Current phase | Event | Result |
| --- | --- | --- |
| Idle or failed | Confirm shutdown, reboot, desktop restore or trial | Enter the corresponding power phase and clear any held touch |
| Idle or failed | Open reader | Enter opening and request one task |
| Waiting at boot | Services ready | Open Kaft in portrait. Otherwise return to idle |
| Waiting at boot | Service check fails | Close Launcher and retain firmware recovery |
| Opening | Launch failure or reader timeout | Show a retry message and enable input |
| Power | Preparation fails | Show the preparation error and enable input |
| Power | Firmware rejects reboot or 15 seconds elapse | Show a power error and enable input |
| Any busy phase | Tap or repeat confirmation | Ignore it |
| Any phase | Hide | Cancel timers and return to idle on next show |
| Any phase | USB storage | Close this instance. Ignore late actions |

The renderer dims the screen and centers the power caption. Wait for the panel
update before changing boot files or requesting power. Keep sleep with the
firmware lock screen. Keep the active sync check before dispatch.

The foreground traversal tests recovery on service readiness and timer delivery.
USB exit is intentional. The event loop cannot recover from a blocking firmware
call. A timeout does not cancel a pending firmware request or undo a prepared
desktop change. Check physical timing on hardware. Restore the previous
executable to revert.

[0043](0043-stock-handoff.md) replaces the reboot on manual desktop return.
