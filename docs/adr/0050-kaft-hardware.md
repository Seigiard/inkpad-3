# 0050 Plan four Kaft hardware trials on InkPad 3

2027-01-02. Accepted plan. Implementation and hardware measurements are pending.
Complements [0049](0049-kaft-performance.md) for Kaft 1.2.6 on PB740 with
firmware U740.6.8.4473.

## Context

The [InkPad 3 profile](https://github.com/maxvoltar/kaft-koreader/blob/1.2.6/frontend/device/pocketbook/device.lua#L807-L831)
uses InkView for input and a monochrome display. The Pro model has a separate
input profile. The PocketBook release already targets ARMv7-A with NEON in
LuaJIT, the graphics library and both EPUB and PDF engines. These build
attributes do not establish which operations limit performance on PB740.

## Decision

Run the four trials independently, starting with page turns. Confirm each
code path on the device before changing it. Compare each candidate with
the same verified build and settings. Keep PB740-specific changes local.
Apply [0049](0049-kaft-performance.md) to fixes in shared code.

### 1. Combine page and footer updates when they use the same display mode

[Kaft separates the footer](https://github.com/maxvoltar/kaft-koreader/blob/1.2.6/frontend/apps/reader/modules/readerview.lua#L825-L839)
from the text on some page turns. The [PocketBook driver](https://github.com/koreader/koreader-base/blob/7500d3034f3c248cd9adf21fdf3bc969c507d211/ffi/framebuffer_pocketbook.lua#L208-L230)
maps both `partial` and `ui` to `PartialUpdate` on PB740.

Count InkView calls over 20 ordinary EPUB page turns with the footer visible.
Stop if the refresh queue already combines them. If two calls recur, try one
partial update covering both regions. Preserve scheduled full refreshes.
Compare the same transitions on video from button press to stable text.
Check footer flicker, ghosting, fast turns, night mode and PDF pages.
Keep the change only if the page settles sooner without more artifacts.

### 2. Respect the firmware SMARTlight schedule in Kaft

[Kaft checks its own schedule](https://github.com/maxvoltar/kaft-koreader/blob/1.2.6/frontend/ui/kaft/light.lua#L39-L43).
[Launcher reads the firmware schedule](0011-screen-light.md). With Kaft's
schedule off, compare manual warmth controls in both apps with the firmware
schedule on and off. Check the panel and right-edge gesture after Home and
wake. Allow for [delayed firmware readback](0048-smartlight-readback.md).

If Kaft permits manual warmth during automatic control, read the firmware
mode on resume, panel opening and gesture start. Respect either active
schedule. Keep brightness available. When firmware state is unavailable,
offer the stock light dialog. Verify that changing apps preserves the
schedule and that manual control returns at the actual warmth. Reject a
change that writes a guessed value or requires continuous polling.

### 3. Shorten adaptive standby delay during frequent input

The [PocketBook standby plugin](https://github.com/maxvoltar/kaft-koreader/blob/1.2.6/plugins/autostandby.koplugin/main.lua#L27-L50)
can defer standby for up to 30 seconds with default settings. At or below
60% charge it [releases its own hold](https://github.com/maxvoltar/kaft-koreader/blob/1.2.6/plugins/autostandby.koplugin/main.lua#L95-L143).
Other tasks can still prevent sleep. Losing focus also triggers a Suspend
event, so counting those events cannot establish time asleep.

Confirm that the plugin is active and the delay grows. Compare the original
limit with five seconds in matched reading sessions above 60% charge.
Keep lighting, network state and page cadence constant. Repeat discharge
measurements. Check the first key press and touch after 1, 5 and 30 seconds
of inactivity. Keep the shorter limit only if it saves charge without missed
input or slower wake. Leave system sleep and other standby holds intact.

### 4. Combine copying and inversion for night-mode EPUB pages

[EPUB rendering](https://github.com/maxvoltar/kaft-koreader/blob/1.2.6/frontend/document/credocument.lua#L832-L861)
copies a page into the display buffer. The [graphics library](https://github.com/koreader/koreader-base/blob/7500d3034f3c248cd9adf21fdf3bc969c507d211/ffi/blitbuffer.lua#L1496-L1513)
can then invert the same region in a second pass.

Confirm the two passes and time them separately from layout and panel
updates. If the cost is material, try one pass for non-overlapping,
unrotated 8-bit grayscale buffers with opposite inversion flags. Respect
both row strides and handle the last pixels of each row. Retain the current
path for other formats, rotations and overlapping regions. Require identical
pixels, including illustrations, unchanged row padding and a repeatable
speedup. Check day mode and rotated pages for regressions.

## Alternatives and consequences

A global switch to fast updates risks degraded text. Direct input would
require validating touch orientation, keys and wake on this model. A full
rebuild adds maintenance without isolating the cost. Keep InkView, the
existing ARM calling convention and the [firmware-specific LuaJIT guard](https://github.com/koreader/koreader-base/blob/7500d3034f3c248cd9adf21fdf3bc969c507d211/ffi/framebuffer_pocketbook.lua#L129-L155).
Separate trials allow each change to be dropped without losing the others.

## Reversal

Withdraw any pending trial independently. For a device trial, back up only
the affected files, keep traces private and record the results in the
[device log](../device-log.md). Restore the previous verified files and
original settings, remove trial probes and repeat the affected scenario.
