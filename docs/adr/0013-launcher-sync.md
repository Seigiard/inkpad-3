# 0013 Move Syncthing from Kaft to the launcher

Extended by [0025](0025-sync-usb.md) for sync cancellation on USB.

Experimental on PB740 U740.6.8.4473, 2027-01-01. Supersedes
[0005](0005-native-sync.md).

The owner wants synchronization outside Kaft. The old standalone script stopped
other Syncthing instances and always turned Wi-Fi off. Running two
implementations also left a window for duplicate launches during Wi-Fi startup.

Use the same shell worker for the Zig launcher and the stock Sync shortcut.
Remove the Kaft plugin and both entries. Keep the existing paired installation
and Books directory. Claim one session with an atomic link in /tmp. A second
launcher can observe and stop that session. The standalone shortcut reports a
busy session. An unrelated daemon is left alone. No shell command receives a
book name or SSID.

The launcher passes the observed Wi-Fi state. The shortcut uses the presence of
eth0 as a fallback estimate. Restore power only when the worker turned it on. An
explicit launcher Wi-Fi action cancels sync and takes precedence. The launcher
can open Kaft while the worker runs. Refresh the library on the next open.

Show changes from the log including deletions. A quiet interval of 45 seconds
ends the session without verifying peer equality. The worker keeps status and
the latest successful time in /tmp for this boot. The launcher requests
cancellation at USB export. Firmware shutdown order and the physical transfer
still require hardware checks. Stop sync before exporting storage during the
trial.

Reverse with the
[pre-migration backup](../recovery.md#restore-the-kaft-sync-plugin).

[0037](0037-sync-ownership.md) updates session ownership and USB cancellation.
