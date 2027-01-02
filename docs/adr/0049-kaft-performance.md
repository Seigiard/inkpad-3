# 0049 Plan Kaft optimizations for InkPad 3

2027-01-02. Accepted plan. Implementation and measurements are pending.
Applies to Kaft 1.2.6 on PB740 with firmware U740.6.8.4473.

## Context

The [device log](../device-log.md) records 6–8 seconds from Kaft initialization
to input restoration and 0–1 second from Launcher going into the background
to input restoration in a running Kaft. The timestamps have one-second
resolution. They do not isolate book selection or measure panel response.
Kaft 1.2.7 retains the same selection, cover and slider code.

## Decision

Keep process reuse. Pursue four changes independently. Keep the resume policy
local. For covers and sliders, trace each issue through
[Kaft](https://github.com/maxvoltar/kaft-koreader). If the cause and fix
are in shared code and independent of our patches and PocketBook APIs,
consider a separate upstream PR for each fix. Explain why the fix applies
across devices and report the reproduction steps and results on PB740.
Testing on PB740 alone is sufficient. Keep device-specific changes local.

### 1. Select the current book without building every shelf

The [resume patch](../../patches/03-resume.patch) calls `Books.load()` for
one path. When startup feels slow, time selection separately from document
opening and input restoration. Compare cold resume with opening the same
file directly. Also check the first library visit for deferred work.

If selection accounts for a material delay, try recent history first.
Preserve [the Reading shelf order](0004-resume.md), including hidden and
finished book exclusions, on-hold books and files outside the library.
Fall back to the full calculation when history is incomplete or times tie.
Keep explicit file opens and [boot policy](0028-kaft-resume.md) unchanged.

### 2. Limit work when covers arrive

[Cover extraction](https://github.com/maxvoltar/kaft-koreader/blob/1.2.6/frontend/ui/kaft/books.lua#L546-L610)
processes up to six books per batch. A single missing metadata entry can
trigger a query over the entire table when the library rebuilds its shelves.
Read changed entries together. Refresh only affected covers when shelf
membership, labels and order stay the same. Rebuild when metadata changes
the layout. Compare query counts, time to the last cover and refresh areas
with twelve new books. Check series changes and a second visit.

### 3. Track the last applied slider value

The [Kaft control panel](https://github.com/maxvoltar/kaft-koreader/blob/1.2.6/frontend/ui/kaft/controlpanel.lua#L101-L126)
compares each drag position with the initial level. Drag from 30% to 50%,
hold, then return to 30% before releasing. Verify the actual level and the
reopened panel for brightness and manual warmth. Keep automatic warmth locked.

Compare against the last applied level. Skip redundant redraws and refresh
the changed row and icon together. Check both themes for stale digits and
ghosting. Count panel updates separately from drawing into memory.
[Launcher light controls](0048-smartlight-readback.md) are independent.

### 4. Measure background Wi-Fi and timers before changing them

Separate Kaft's 30-second keepalive after a successful Wi-Fi connection
from [Launcher sync](../../overlay/applications/sync.app). The worker can
search the book tree every three seconds while connected. Only include the
[minute clock](https://github.com/maxvoltar/kaft-koreader/blob/1.2.7/frontend/ui/kaft/panel.lua#L216-L230)
in a separate 1.2.7 trial.

On PB740, repeat equal idle intervals of at least five minutes with Launcher
alone, the Kaft library visible and Kaft behind Home. Hold lighting and
sleep settings constant. Repeat offline and after connecting through Kaft.
Count timer callbacks, network pings and display updates. Record process CPU
time, time connected and final radio state. Check sleep and wake separately.
Use matched longer discharge runs before claiming a battery benefit.

Measure sync separately with Wi-Fi initially on and off. Count directory
scans during the 45-second quiet period and a slow transfer. Verify normal
completion, cancellation and manual radio control. Keep raw traces private.
Publish only aggregate results in the device log.

Change only activity with a repeatable cost. Repeat the same measurements
afterward. Preserve active transfers, [radio ownership](0039-usb-wifi.md)
and [asynchronous network queries](0040-async-wifi.md).

## Alternatives and consequences

Opening the last path unconditionally can reopen a finished book. Disabling
keepalives or reducing sync checks without evidence risks interrupted
transfers. Smaller cover caches can increase decoding work. Leave memory
limits unchanged. Separate patches let us drop local copies as upstream
releases include them.

## Reversal

Withdraw any unimplemented item independently. For a deployed change, stop
sync, restore the previous verified build of the affected component and
remove temporary probes. Recheck the affected scenario on PB740.
