# 0036 Measure a bounded pause in the Home event handler

2027-01-02. Diagnostic build only. ARM simulation passed. PB740 measurement
recorded below.

[0035](0035-home-crash-loop.md) handles process death. A process can remain
alive while its event handler stops responding. The inspected PB740 monitor
checks process presence and services a device watchdog. Neither observation
establishes that it detects a blocked Home callback. Do not start a permanent
polling service or restart an idle reader based on missing touch events.

Use the [diagnostic build procedure](0034-home-recovery-probe.md) with only an
empty `applications/launcher-poc/probe.stall`. Verify that neither crash ticket
exists. Keep the current Home wrapper. Back up the installed executable before
transferring the probe. Verify, then eject.

1. Disconnect USB and stop sync. In Launcher settings select
   **Приостановить Launcher на 15 с**. Cancel once, then reopen and confirm.
2. Do not touch the screen, press keys, close the cover or attach USB during the
   pause. The probe consumes its ticket, sets a two-second InkView hard timer
   and sleeps in the current callback for 15 seconds. It never requests process
   termination.
3. After the pause check whether Settings responds and the command disappeared.
   Note any firmware prompt or return to Home. If still unresponsive after 30
   seconds, try long Home. If necessary, hold power for 10–12 seconds and
   restart. Record manual interventions.
4. Reconnect. Compare the PID and monotonic times of stall-start, stall-end and
   stall-timer in the private Home log. Check for a restart before the USB
   connection. Restore the regular executable, remove any unused stall ticket
   and verify before ejecting.

The simulated process resumed after 15.001 seconds and accepted a Settings tap.
The harness delivers timer callbacks manually. Only hardware can show when
InkView delivers the timer and whether the firmware intervenes. A delayed timer
cannot rescue its own blocked event loop. Missing samples alone cannot prove a
restart. This experiment does not cover indefinite hangs or a blocked Kaft
process.

## PB740 result on U740.6.8.4473

The callback scheduled for two seconds ran 15.069 seconds after the start
sample, 68 ms after the pause ended. All three samples came from one process.
The owner saw the completion message and confirmed input worked. The firmware
did not restart Launcher during this interval. A hard InkView timer cannot
reliably recover this blocked handler while it is stalled. The experiment does
not establish how firmware treats longer stalls.

Revisit a watchdog only if normal use reveals a persistent Launcher stall.
The earlier unresponsive Home incident has no confirmed cause.
