# 0040 Keep Wi-Fi queries off the Launcher event loop

2027-01-02. Experimental on PB740. Amends [0012](0012-wifi.md).

The pinned InkView library runs netagent net info through a pipe in NetInfo.
Waiting for output can stall input and USB handling. A switch command that
ignores termination can also prevent all later attempts to change Wi-Fi.

Keep QueryNetwork and GetNetState on the event loop. Run the same firmware
agent directly in a child for connection details. This avoids calling InkView
from a worker thread or from a forked copy of its runtime. Keep only the last
result in memory. Read less than 4 KiB after the child exits. Never log the
network name. Cancel the lookup on hide, USB export or a switch request.

Check a pending lookup every 250 ms in the foreground. Stop it after three
seconds. A switch command has 60 seconds, then two seconds after SIGTERM
before SIGKILL. Check deadlines when the foreground loop runs. Reap the old
switch process before accepting another tap. A hidden Launcher can defer
cleanup until it returns.

Run ./launcher/build.sh and sh launcher/test-wifi.sh with Docker. The ARM
simulation covers stalled queries, cancellation on hide, return with closed
standard streams and a switch that ignores SIGTERM. On hardware, check the
network name after returning from Kaft, toggle Wi-Fi twice and start sync
with Wi-Fi off. Hardware verification is pending.

Restore the previous Launcher executable to reverse this change. No firmware
settings or saved networks change during installation.
