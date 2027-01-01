# 0035 Stop repeated Home failures after startup

2027-01-01. ARM simulation passed. PB740 validation pending. Extends [0020](0020-persistent-home.md) after [0034](0034-home-recovery-probe.md).

The firmware restarted Home after a single process death. The previous guard cleared at service readiness, so repeated deaths after that point could keep reopening Launcher. Use the existing firmware restart path. A separate supervisor would add a process and would need to distinguish USB and sleep from failure.

Persistent Launcher creates `/tmp/inkpad-home/running` before removing `home.pending`. A normal InkView exit or explicit USB storage event removes the RAM marker. Hiding for Kaft leaves it in place. A new Home request with the marker means an unclean exit. The wrapper records the request time in `/tmp/inkpad-home/last-failure` using whole seconds from /proc/uptime. It allows one retry. The existing boot marker prevents a second Kaft autostart.

If the next unclean restart comes less than 60 seconds later, the wrapper runs stock Home and keeps the existing persistent startup guard. Stock remains selected across reboots. A cold boot clears RAM history. A clean exit does not count as a failure. If firmware terminates Launcher without either exit or USB storage notification, it can count as an unclean exit. A live but unresponsive process does not trigger this mechanism.

The ARM wrapper test covers repeated deaths, a cold boot after fallback and expiry. A separate simulated InkView run exercised the compiled Launcher with SIGKILL, three USB storage events without exit callbacks and normal exits. Hardware checks remain for repeated USB connections, foreground input, and the second failure. Do not infer touch readiness from service detection.

Install the verified executable before the wrapper. Restore the previous wrapper first and then the matching executable to roll back. Follow [persistent Home recovery](../recovery.md#persistent-home) before retrying.
