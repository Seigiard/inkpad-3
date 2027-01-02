# 0034 Test firmware recovery after a running desktop exits

Diagnostic only, 2027-01-01. Extends [0020](0020-persistent-home.md) and
[0024](0024-home-usb-runtime.md).

The Home guard clears after a portrait frame and task manager detection. A local
ARM simulation repeated four launches after four simulated deaths past that
point. The firmware monitor contains a restart path for the desktop. Its
behavior on this PB740 still needs observation. A frozen Kaft screen does not
prove that Home exited.

Use the existing wrapper and a separate build from
`./launcher/build.sh --home-probe`. Do not add a resident process or
automatically trigger a failure. Back up the current Launcher privately. Install
`build/launcher/Launcher-probe.app` as `applications/Launcher.app` and create an
empty `applications/launcher-poc/probe.once` only if absent. Verify and eject.

1. Disconnect USB and stop sync. Wait for Home. Open Settings, cancel the
   failure dialog once and check that controls work.
2. Select **Имитировать сбой Launcher** and confirm once. The probe checks the
   manager, sync and USB, consumes the ticket and flushes storage before sending
   SIGKILL to itself. No other task receives a signal.
3. Wait 30 seconds without attaching a cable. Check that Settings opens, the
   command disappeared and long Home opens the task manager. Record any manual
   intervention. If stuck, hold power for 10–12 seconds and turn the reader on.
4. Reconnect and inspect private `applications/launcher-poc/home.log`. Compare
   kill, init and ready PIDs and monotonic times. A new process with boot_seen=1
   is consistent with same-boot recovery. USB disconnect can also restart Home.
   Require a working screen before reconnecting. Ready means the first frame and
   manager check completed. It does not measure touch response.
5. Restore the backed-up executable, remove any unused probe ticket and verify
   before ejecting. Use [stock recovery](../recovery.md#persistent-home) if
   necessary.

This test covers process death only. Leave restart limits and hang detection
unchanged until the firmware behavior is known.

## Result on PB740 U740.6.8.4473

One controlled process death recovered without a separate supervisor or manual
restart. The owner observed the return before USB reconnection. See the
[device log](../device-log.md) for timings and limits. This confirms a single
restart only.

[0035](0035-home-crash-loop.md#two-manual-failures-on-pb740) adds an optional
second manual confirmation for testing repeated failures.
