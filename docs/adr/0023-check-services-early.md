# 0023 Check for the task manager as soon as services start

Experimental on PB740 U740.6.8.4473, 2027-01-01. Amends [0020](0020-persistent-home.md).

The host mounted storage with a pending guard and no logged USB event. The log cannot distinguish a missed event from an interrupted write. Waiting 15 seconds for the first check leaves the guard in place even when services already work.

Check immediately after the service request and retry at nominal elapsed times of 0.5, 1, 2, 3, 5, 8, 11 and 15 seconds. Stop on success. Keep the USB and power handlers. A restart can still select stock before the first successful check. After success, use the menu or USB for recovery. A process check alone cannot establish USB health.

Restore the previous executable to undo. Verify a fast cable reconnect after reboot and check the log and guard.
