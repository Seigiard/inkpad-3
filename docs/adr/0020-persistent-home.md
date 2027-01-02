# 0020 Keep Launcher as Home after a successful service check

Amended by [0024](0024-home-usb-runtime.md) for execution outside the exported
volume, [0023](0023-check-services-early.md) for early service checks,
[0021](0021-early-usb.md) for early USB storage requests and
[0022](0022-early-power.md) for confirmed power actions.

Experimental on PB740 U740.6.8.4473, 2027-01-01. Supersedes
[0017](0017-one-shot-home.md) for normal use.

The one-shot trial confirmed Home, the task manager, sleep and a PC link.
Restoring the previous wrapper on every launch also ended the trial at shutdown.
A permanent unconditional exec risks repeated failure before firmware services
start.

Use [the Home wrapper](../../launcher/home.sh) on user storage. Leave the
firmware desktop installed. Before exec, create and flush an exclusive directory
named `applications/launcher-poc/home.pending`. The process keeps the Home PID.
Launcher requests firmware services after its first portrait frame. Only a
successful task manager check 15 seconds later removes the directory. With a
missing frame or manager, Launcher closes. Any later desktop request with the
directory still present starts the stock executable. This also covers a crash
before InkView initialization. A manual return creates a separate persistent
`home.disabled` file before requesting reboot.

PC link can close Launcher. Firmware may request Home again on disconnect. An
interruption during the check can conservatively select stock. A task manager
process does not prove that USB works. A hang after the check cannot be detected
by the guard. Use [recovery](../recovery.md#persistent-home) and verify repeated
cable cycles on hardware.

[0035](0035-home-crash-loop.md) adds a guard for repeated failures after the
initial service check.

[0043](0043-stock-handoff.md) replaces the reboot on manual desktop return.
