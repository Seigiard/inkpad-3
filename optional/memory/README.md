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

## Kaft reuse trial

Use the same build command and binary destination. Install
`applications/KaftCheck.app` instead of Memory.app. Check that the shortcut,
binary and `applications/launcher-poc/kaft.tsv` are absent first. Leave
Launcher, Kaft and startup settings unchanged.

1. Exit Kaft if open. Start **Приложения → KaftCheck** once.
2. Wait five seconds, double-tap **Открыть читалку** and turn a page.
3. Press Home, reopen Kaft and turn a page. Repeat three times.
4. Stay awake and offline. Connect USB at least 75 seconds after starting
   KaftCheck. Copy the completed trace privately and remove the three files.

The probe sleeps 250 ms between scans for one minute. It buffers results in
RAM and creates the trace once, without replacing an earlier result. Require
a final `end` line. Sample times are elapsed monotonic milliseconds. Task
columns are PID, parent PID, start tick, command name and CPU ticks.
On this PB740 the kaft.app shell owns a reader.lua child. Count the reader,
not its shell. Check the initial absence of a reader, then compare PID and
start tick across samples. Check parentage for any luajit candidates.
Sampling can miss short overlaps and cannot establish foreground input.
Record page turns separately. This trial does not terminate any process.
