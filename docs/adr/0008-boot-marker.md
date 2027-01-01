# 0008 Log the desktop request before checking the boot marker

Experimental on PB740 U740.6.8.4473, 2027-01-01. Updates [0006](0006-boot.md).

The desktop appeared without fresh launch records. The previous wrapper silently exited if it could not create a fixed temporary directory. Keeping this directory across simulated boots reproduced the symptom. The USB volume does not expose the live temporary directory.

Append a timestamped entry before checking the guard. Use the kernel boot ID for the temporary directory name when available. Otherwise retain the fixed directory and record the fallback. Record duplicate requests and directory creation failures separately. Removing the guard entirely could relaunch Kaft each time the desktop restarts.

Absence of the new entry can mean the wrapper did not run or could not write. The log grows with each desktop request. Restore the wrapper from commit `933c760` to reverse this change.

[ADR 0009](0009-desktop-restart.md) replaces the boot-scoped marker after a missed launch on USB disconnect.
