# One-minute PB740 process sample

Run `sh optional/memory/build.sh` after the launcher toolchain is installed.
Copy `Memory.app` to `applications/` and `build/launcher/memory-probe` to
`applications/launcher-poc/`. Both paths must be unused. The shortcut launches
the sampler from /tmp and returns. There is no boot entry.

Start **Applications → Memory**. Keep the launcher visible for 15 seconds. Open
a book in Kaft for 20 seconds, then press Home. At 40 seconds visit PocketBook
settings, return by 50 seconds and stay on Home. Connect USB after 70 seconds.
Do not start sync or sleep during sampling.

Keep `applications/launcher-poc/memory.tsv` private. Each sample records elapsed
target seconds, probe PID and ticks per second. Use uptime for actual elapsed
time. The first CPU row and memory counters are from procfs. Process columns are
PID, parent PID, start tick, state, user plus system ticks, resident KiB,
proportional KiB, name and executable. A dash means the executable link could
not be read. A proportional value of -1 indicates missing data. Only positive
resident sizes are listed. Do not sum resident sizes as shared pages can appear
multiple times. Match PID and start tick before comparing CPU counters. Exclude
the sampler from workload totals.

Remove the two installed files after verifying their contents and copying the
results privately. The probe exits on its own and leaves no running service.
