# 0024 Run persistent Home outside the exported volume

Extended by [0025](0025-sync-usb.md) for sync cancellation on USB.

Experimental on PB740 U740.6.8.4473, 2027-01-01. Amends
[0020](0020-persistent-home.md).

After successful PC links, the host saw no USB device during a later connection.
The last two Home starts had detected the task manager. The owner selected the
stock desktop and the host mounted storage again. Neither the device log nor
this sequence establishes why enumeration failed.

Running Home directly from the exported filesystem keeps a mapped executable
there. An inherited working directory can also keep that filesystem busy. For
persistent Home only, change directory to a private runtime location under /tmp,
copy Launcher to a staging file, make it executable, rename and exec it.
Preserve the PID. On preparation failure start stock. Keep the existing guard
and service request. Do not force a USB switch or restart firmware services on a
timer.

Record the service request result. Stage hide, background, USB storage and exit
events with cable and charging state in /tmp. Save them to the private Home log
at the next Launcher start or explicit stock return. A reboot can discard
pending events. The USB value is -1 when the SDK function is unavailable. A
missing event does not prove that the cable was absent.

This removes two possible mount references. It cannot guarantee that firmware
offers PC link, that other applications release storage or that the host
enumerates the reader. Test repeated cable cycles and the explicit return to
stock. See [recovery](../recovery.md#persistent-home).
