# 0021 Accept a USB storage request during Home startup

Experimental on PB740 U740.6.8.4473, 2027-01-01. Amends
[0020](0020-persistent-home.md).

The Mac mounted the reader while a Home startup check was pending. A simulated
USB storage event before the timer reproduced the unwanted return to stock. The
previous hardware log did not record the event itself.

When InkView delivers EVT_USBSTORE_IN during the check, cancel the timer, log
the request and clear the persistent guard before closing. A later USB event
needs no further guard write. Keep the guard on crashes, ordinary exits during
startup and failed checks. Clearing it on every exit would hide startup
failures. Firmware that terminates Home without delivering the event can still
trigger stock recovery.

To revert, restore the previous Launcher executable. Test by plugging in
immediately after Home appears, safely ejecting and checking the next desktop.
Repeat after 20 seconds.

[0037](0037-sync-ownership.md) also handles a PC-connected exit without a
storage event.
