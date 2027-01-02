# 0025 Cancel the shared sync worker on USB connection

The timer is superseded by [0027](0027-event-usb.md). See
[0026](0026-usb-link-probe.md) for the diagnostic comparison of cable and PC
link.

Experimental on PB740 U740.6.8.4473, 2027-01-01. Extends
[0013](0013-launcher-sync.md) and [0024](0024-home-usb-runtime.md).

A successful PC link produced background and exit events with IsUSBconnected
returning 1. No EVT_USBSTORE_IN was recorded. Depending only on that event could
leave the shared worker writing during export. Cancelling every background
transition would also cancel reading during sync.

Launcher checks USB before starting a session and on hide, background and exit.
It also checks on a 250 ms weak timer during sync while InkView delivers
callbacks. Explicit USB storage events still request cancellation. Cable
detection can include charging. Prefer cancellation when the cable is reported
as USB.

Use a PID-specific USB request in /tmp for the lock owner and a just-forked
worker. The worker checks it before starting network work and Syncthing, and
during regular cancellation checks. It stops its own processes, restores Wi-Fi
under the existing policy and suppresses its completion dialog during handoff.
Launcher waits up to about three seconds per handoff for child exit and lock
release and traces the result. It never signals an unrelated daemon.

This is best effort. Firmware owns storage export. Timer suspension, missed
events, a blocked worker or a slow shutdown can leave a race. A released lock
alone does not establish that the storage is idle. The standalone shortcut
outside a running Launcher has no InkView monitor. Stop sync before ordinary USB
use. Validate export timing with an isolated test folder and disposable data
before relying on automatic cancellation.

Restore both files from the private pre-change backup to undo. See
[the device log](../device-log.md).
