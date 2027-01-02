# 0043 Switch to PocketBook for one boot or permanently

2027-01-02. Both modes verified on PB740. Amends [0020](0020-persistent-home.md)
and [0030](0030-power-overlay.md).

The old return path always disabled Launcher and requested a reboot.
Use a native submenu on persistent Home. A temporary choice creates
`/tmp/inkpad-home/stock`. Home requests in this boot run PocketBook before
the wrapper creates any boot guard. A cold boot clears the choice.
The permanent choice requires confirmation and uses the existing
`applications/launcher-poc/home.disabled` file. Keep the system startup
setting and the selected reader unchanged.

Block the switch during sync, startup checks and PC connection. Check the
stock executable and create the marker exclusively before closing InkView.
Replace the process after the event loop returns. This avoids starting a
second desktop in parallel. On USB storage entry or PC exit, defer startup
to the next Home request. If exec fails, remove the new marker and retry
through the wrapper. An error after a successful exec is outside this guard.

The owner confirmed that temporary selection restored Launcher on reboot,
permanent selection kept PocketBook after reboot and reactivation restored
Launcher. See the [device log](../device-log.md). These observations do not
cover every sleep, USB or repeated cold boot combination.

Back up both files before installation. Install launcher/home.sh as
`system/bin/bookshelf.app` before updating `applications/Launcher.app`.
Restore both backups for rollback. See [recovery](../recovery.md#persistent-home)
for re-enabling Launcher.

[0044](0044-enable-launcher.md) adds on-device return to Launcher.

[0045](0045-home-exit-event.md) revises the timing of the handoff.

[0046](0046-desktop-dialog.md) combines both choices in one native dialog.
