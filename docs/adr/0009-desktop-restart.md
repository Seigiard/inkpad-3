# 0009 Check the reader on each desktop start

Experimental on PB740 U740.6.8.4473, 2027-01-01. Supersedes the guard in
[0008](0008-boot-marker.md).

PocketBook can start its desktop again after USB export within the same kernel
boot. The previous guard skipped this request before checking for a live reader.
A longer startup delay would leave this behavior unchanged.

Keep the desktop handoff and delay. Check both reader processes on each request.
Serialize overlapping requests with a temporary directory during the process
checks and first two seconds of launch. Release it before waiting for Kaft to
exit. There is no retry loop. A later desktop restart can launch Kaft again
after a deliberate exit. Use the existing toggle to disable that behavior.

To roll back, restore the previous wrapper from commit `c982011`.
