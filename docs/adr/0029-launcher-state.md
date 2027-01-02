# Drive the Launcher screen from one state tree

2027-01-01. Accepted for PB740. Revises the timing and input policy in
[0028](0028-kaft-resume.md).

Kaft used to start directly from Home. Only the manual button changed its
caption. Other controls stayed active during launch. A second caption update
would still leave separate input and rendering rules.

[State](../../launcher/state.zig) owns the visible screen, orientation, header,
theme, light and gestures, network, sync snapshot, selected reader and launch
phase. The reducer consumes actions and returns an effect without calling the
firmware. Dispatch compares the previous and current states, renders first and
then runs the effect. Device readings and completion events feed back as
actions. Keep timer handles, worker processes, boot guards and native menu
internals outside the tree.

Read the boot preference before the first frame. Waiting for services and
opening the reader both show a dimmed background and block taps. The initial
full-contrast button was superseded by [0031](0031-shared-overlay.md). Only
request Kaft after the service check and guard removal. A manual tap uses the
selected reader. Choosing Kaft in Applications uses the same launch effect. Hide
and USB discard the request. Failure or a 15-second timeout restores the
controls. Home returns to idle.

Full frames cost more on E Ink. Update only changed rows between full frames.
While busy, keep device readings current without drawing over the dimmed
background. Use the latest snapshot on return.

Run the state tests in [the build guide](../../launcher/README.md). Check the
first physical frame, taps during launch, Home, missing reader and USB on
hardware. Restore the previous executable to reverse this change. The preference
format and Home wrapper are unchanged.
