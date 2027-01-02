# 0027 Check USB on InkView events without a cable timer

2027-01-01. Supersedes the timer in [0025](0025-sync-usb.md).

In the [PB740 measurements](0026-usb-link-probe.md), the separate charger left
IsUSBconnected at zero. PC link set it by background. The link flag appeared
only at exit. Waiting for that flag would postpone cancellation.

Remove the 250 ms cable timer and the cable read during sync status refresh.
Check USB when the owner starts sync, when Launcher hides or enters the
background, and on exit. Keep explicit USB storage handling. Show a timed
warning for a blocked start so clearing the warning needs no cable polling.

A missed event can delay cancellation. The bounded wait checks worker completion
only. It cannot delay firmware export reliably. Keep sync stopped for normal PC
transfers until isolated hardware tests establish ordering. Restore the previous
Launcher executable to reinstate the timer.

[0037](0037-sync-ownership.md) updates session ownership and USB cancellation.
