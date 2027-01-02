# 0042 Record sync sessions in the Home trace

2027-01-02. Verified on PB740 following [0041](0041-sync-touch.md).

Database timestamps after the touch trial could not show whether releasing
Stop started another session. The last status alone loses that history.
The owner saw no issue in the trial. No trace of the gestures was available.

After claiming the lock, the worker records its PID and uptime at start,
the receiver PID if spawned, and the final cause and result after cleanup.
A second start indicates a new session. A spawned receiver does not prove a
connection. The trace records observed cancellation requests, not raw taps.
USB takes priority over signals and Stop. A keep marker with Stop indicates
manual Wi-Fi control. Other outcomes use cause=worker.

Use the existing RAM trace in /tmp/inkpad-home/events. The next persistent
Launcher initialization copies it to applications/launcher-poc/home.log.
The first USB mount can lack recent events. Reboot can lose unsaved entries.
Logging is best effort. Do not retain raw Syncthing output or write diagnostic
data to the shared volume during USB handoff.

Run sh launcher/test-sync.sh and sh optional/usb-sync/check.sh. On PB740,
check manual stop and normal completion, then inspect the trace after Home
restarts. Restore the previous applications/sync.app to reverse this change.
