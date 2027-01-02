# 0046 Choose the stock desktop duration in one dialog

2027-01-02. Accepted on PB740. Amends [0043](0043-stock-handoff.md).

The submenu and a second confirmation made the owner choose the permanent
option twice. Use one InkView Dialog3. Cancel and dismissal keep Launcher.
The second button switches until reboot. The third confirms the permanent
choice immediately. Recheck sync before applying either choice. Keep the
separate reboot confirmation for [returning to Launcher](0044-enable-launcher.md).

ARM simulation covered all three choices. The owner confirmed the dialog
on PB740. Restore the previous Launcher executable to revert the dialog.
