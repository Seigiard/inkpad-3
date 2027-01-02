# Choose a power action in one native dialog

2027-01-02. Reversed on PB740. Tested a change to [0030](0030-power-overlay.md).

The footer menu required another dialog for shutdown and restart.
Use InkView Dialog3 for **Сон**, **Выключить** and **Перезагрузить**.
The selection authorizes the action immediately. Ignore dismissal and
unknown replies. Check for active sync before showing the dialog and
again before acting. Keep the firmware lock request for sleep and the
existing power overlays for shutdown and restart.

All three buttons perform actions. Check dismissal on the PB740 before
relying on it. If dismissal is inaccessible, restore the previous power
menu and its confirmations. The separate reboot shortcut keeps its prompt.

## Hardware result and reversal

On 2027-01-02 the owner could not dismiss the dialog without choosing
an action. The simulated callback only tested how Launcher handles a
dismissal. Restore the native menu with its close button and keep the
shutdown and restart confirmations from [0030](0030-power-overlay.md).
