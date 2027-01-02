# 0039 Test USB cancellation with a disposable Wi-Fi sender

2027-01-02. Hardware trial following [0038](0038-usb-loopback.md). The reader
had no usable loopback address. Use the Mac as a send-only peer. Keep the
receiver database and 6 MiB sample in RAM. This verifies cancellation during
network activity but cannot establish ordering of writes to the exported
filesystem.

Copy only the device executable to build/launcher/sync-device-bin. Run `python3
optional/usb-sync/wifi.py "$(ipconfig getifaddr en0)"` on a trusted LAN after
confirming the interface. Supply the printed absolute directory to `sh
optional/usb-sync/check-wifi.sh`. The two disposable identities, generated
worker and logs stay private. The sender mounts only its profile, executable
and read-only sample folder. Docker publishes TCP 28401 on the selected
address. Discovery, relays, NAT traversal and the GUI are disabled. The sender
has a 30-minute timeout. Inspect its health and timestamped logs using the
printed container ID.

Back up applications/sync.app and temporarily install sync.app from that
directory. Verify and eject. Unplug and start sync with a saved network on the
same LAN. The probe uses the regular worker to enable Wi-Fi when needed and
wait for an address. Connect the cable while the receiving status is visible.
Check sender disconnect and mount. On a subsequent Home start, inspect the
saved RAM trace for a partial file, cancellation, receiver exit and lock
release. A disconnect alone does not establish process exit.

Restore the regular worker, verify its bytes and remove the disposable
container and private test directory after the trial. If the worker enabled
Wi-Fi, it requests shutdown during cleanup unless the owner took control. An
already enabled radio stays on. The ARM check records network agent commands
for both initial states. Verify the actual radio on hardware. A reboot alone
does not restore normal sync.

## PB740 timing result

The sender expired during peer wait. After it restarted, the receiver reached a
partial file with only 9.08 seconds remaining before timeout. The stop reason
was timeout before the USB events. For a repeat, start a fresh sender and give
the transfer a separate monotonic deadline from the first partial file. Require
a USB cancellation marker while the receiver is active. The receiving label
alone can remain visible during cleanup.

## Repeat with independent deadlines

Allow 150 seconds for peer wait, then another 150 seconds from the first
observed partial file. Use /proc/uptime to avoid clock adjustments when Wi-Fi
comes online. A completed file can end the test earlier. Log USB during
transfer only when the receiver is alive, the partial file exists and a USB
marker is present. Log timeout with the current phase. This affects the probe
only.

The ARM check advances the simulated clock to 149 seconds before the partial
file appears and to 151 seconds after it appears. Require continued file
growth, explicit USB cancellation, process exit and lock release. Repeat with
the real clock and Wi-Fi initially on.

## PB740 repeat result

The USB marker arrived with a live receiver and a partial file 27.16 seconds
after the first partial file observation. The worker cancelled and finished
waiting for the receiver 1.01 seconds later. The trace lacks a final radio
restore result and lock release confirmation. This validates cancellation
during a RAM transfer. It does not prove that the receiver exited before
firmware exported storage.

## Disposition

Closed by owner decision on 2027-01-02. Keep the existing start guard and
event-driven cancellation. The firmware controls storage export. No supported
way to delay it was found. The measured cancellation does not guarantee
write ordering. Stop sync before connecting for file transfers. Revisit only
if a failure is observed or a firmware mechanism to defer export becomes available.
