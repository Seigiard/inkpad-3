# 0007 Request the foreground once on boot

Experimental on PB740 U740.6.8.4473, 2027-01-01. Extends [0006](0006-boot.md).

The autostart process opened a book but PocketBook kept the desktop on screen.
Waiting longer did not show the book. Mark only the delayed launch with
`KAFT_AUTOSTART`. At the first book or library notification, ask InkView to
activate its current task if inactive. Use the same iv2sh command as the
existing launcher. Log the active state one second later. Avoid recurring focus
requests that would interrupt Home or USB.

On shutdown and USB export the process was killed without writing the expected
exit file. The wrapper interpreted this as a crash and tried to reopen the book.
Stop on shell status 137 and preserve that status. This also prevents retries
after other SIGKILL events such as memory pressure. Other errors retain the
crash handler.

Restore the three prior files to reverse both changes. See
[recovery](../recovery.md#undo-foreground-and-shutdown-changes).
