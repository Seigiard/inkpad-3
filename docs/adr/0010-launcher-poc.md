# 0010 Trial a standalone Zig launcher

Accepted for local development on 2027-01-01. Hardware validation pending on
PB740 U740.6.8.4473.

The first trial asks whether a fast screen for opening Kaft and changing the
light is useful. A Home replacement would also have to start firmware services.
[ADR 0006](0006-boot.md) explains the recovery risk.
[ADR 0009](0009-desktop-restart.md) can launch Kaft on USB disconnect and
confuse a manual test.

Build a Zig application against the InkView C API. Use the PocketBook SDK for
the target ABI. Request Kaft only on a tap, without a book argument. Ask the
task manager for a single active instance. Block repeated taps until the
launcher returns, launch fails or a 15-second timeout expires. A successful
request still needs a visible page or library and working input on hardware.

Keep the firmware desktop, Home mapping and USB services. Temporarily disable
the delayed Kaft launch with its existing flag during installation. Leave the
firmware's own book restoration unchanged. Defer reader selection, reading
position checks, networking, sync and desktop replacement. This trial cannot
establish the memory cost or safety of running a replacement Home.

Remove the trial and restore the previous flag and brightness as described in
the [installation manifest](../../launcher/README.md). No firmware binary
changes are required.
