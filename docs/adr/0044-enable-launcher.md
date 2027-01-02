# 0044 Re-enable Launcher from PocketBook Applications

2027-01-02. Reactivation verified on PB740. Extends [0043](0043-stock-handoff.md).

A permanent manual return to PocketBook previously required a computer to
undo. Use the existing Launcher entry in Applications. A separate shortcut
would duplicate the confirmation and sync checks.

In standalone mode, offer **Сделать Launcher основным** only with an empty
manual disable file, no pending crash guard, the matching Home wrapper,
an executable Launcher and delayed Kaft startup disabled. Repeat the checks
on confirmation. Block sync conflicts and USB connections. Remove only
the manual disable file, flush the change and request a reboot. If the reboot
request fails, restart manually. Keep the firmware book preference intact.

A temporary return already ends at reboot. A crash fallback still requires
inspection over USB. Follow [recovery](../recovery.md#persistent-home).
To reverse the choice, select PocketBook permanently again. Restore the
previous Launcher executable to remove this menu option.
