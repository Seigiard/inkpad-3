# 0022 Check Home readiness on confirmed power actions

Experimental on PB740 U740.6.8.4473, 2027-01-01. Extends
[0020](0020-persistent-home.md).

After a reboot to stock, the last entry was a service request with the guard
still present. The old build reproduced this on ARM when reboot was confirmed
before the timer. The device log did not identify the exit event.

On confirmed Launcher shutdown or reboot during the startup window, check for
the task manager immediately. Clear and flush the guard only if the service
request was sent and the manager is present. Otherwise keep recovery available.
Do not clear the guard unconditionally on exit. Physical resets and power
actions outside Launcher retain their existing behavior.

Restore the previous Launcher executable to undo. Verify an early menu reboot
and another after 20 seconds on hardware.
