# Device log

## 2027-01-02 · PB740 · U740.6.8.4473

**SMARTlight readback trial.** The owner saw 37% after enabling automatic
warmth and 10% after disabling it. Installed 1e3b50c for
[0048](adr/0048-smartlight-readback.md). Verified firmware, wrapper,
startup markers and prior Launcher. Saved and verified only
`applications/Launcher.app` under private PB740-warm-20270102-r_eq4mlx.
Restore it to revert. Used `applications/Launcher.warm-new` and removed
generated `applications/._Launcher.app` after signature verification.
Verified executable access, identical bytes and SHA-256
1c60035b27aa43b19eaeb04ef49a5952fd04999ad5e1337484ca5fa6936d2755.
Ejected. Delayed readback passed in ARM simulation. The owner confirmed
that warmth updates correctly when toggling the schedule on PB740.

**Frontlight redraw trial.** Installed 3f9f091 after verifying firmware,
Home wrapper, startup markers and previous Launcher. Saved and verified
only `applications/Launcher.app` under private PB740-slider-20270102-_o_of7ty.
Restore that file to revert. Used `applications/Launcher.slider-new` and
removed generated `applications/._Launcher.app` after signature verification.
Verified executable access, identical bytes and SHA-256
08a8c99724061a7e941634fcd7dade30249e0a752958b6746d05c27528d6f0df.
Ejected. ARM InkView simulation confirmed that changing one slider from
100% to 5% clears and updates 1284 × 172 instead of 1284 × 496 in both
themes. Repeated values did not refresh. Power toggles refreshed the block.
Panel ghosting and perceived speed require hardware observation.

**Pre-trial timing baseline.** The last five Launcher process starts took
418, 460, 517, 468 and 471 ms through the first FullUpdate return (max
517 ms). This excludes firmware boot and cannot establish panel or input
readiness. The last five Kaft initialization-to-input intervals were 8, 8,
6, 6 and 6 seconds (max 8). During the reuse trial the last five intervals
from Launcher background to Kaft input restoration were 0, 1, 0, 1 and 0
seconds (max 1). Both Kaft series use second-resolution timestamps and
exclude the preceding tap. Zero means the same timestamp second.

**Isolated Kaft exit verified.** The trace reached prompt, exiting and
trial-exit. The owner saw Launcher return and opened regular Kaft.
Kaft logged initialization and input restoration. USB storage mounted.
This covers abrupt exit of the isolated process. The regular wrapper's
crash retry policy was outside the trial.

Verified firmware, Home wrapper, Launcher and shortcut. Saved and verified
`applications/KaftRecovery.app` and `applications/launcher-poc/recovery.log`
under private PB740-kaft-recovered-20270102-3ponxhwx. Removed both and
confirmed absence. Restore only the shortcut to repeat the trial. Left USB
mounted.

**Kaft exit prompt.** The second trial recorded sample-open and inactive.
InkView reported an inactive task when the timer fired. The test skipped
the exit. Installed b781cfa to request confirmation in the sample reader.
ARM LuaJIT with simulated UI callbacks exercised confirmation, no input,
cancellation, a different book and a document change. Panel results pending.

Verified firmware, wrapper, Launcher and previous trial hash. Saved and
verified `applications/KaftRecovery.app` and
`applications/launcher-poc/recovery.log` under private
PB740-kaft-prompt-20270102-0h40uqej. Restore both to revert.
Installed via `applications/KaftRecovery.prompt-new`. Removed verified
AppleDouble `applications/._KaftRecovery.app` and the saved result.
Verified executable access, identical bytes and SHA-256
94b19a0e8f5ae380eddaef3a09a62bf69293ef99da473f583c4e6651a27b60f3.
Ejected.

**Kaft exit timer retry.** The owner saw no automatic exit.
`applications/launcher-poc/recovery.log` contained only `started`.
The original timer missed a delayed book open in ARM simulation. The
device cause is unknown. The updated trial waits for the sample document
and logs progress. ARM simulation covered late opening, a different file,
a replaced document and an inactive task. Physical recovery remains open.

Verified firmware, wrapper, Launcher and previous shortcut. Backed up and
verified `applications/KaftRecovery.app` and the result under private
PB740-kaft-timer-20270102-oo4f2lhz. Restore both to revert. Installed
c599f68 via `applications/KaftRecovery.timer-new`. Removed verified
AppleDouble `applications/._KaftRecovery.app` and the saved result to allow
one retry. Verified executable access, identical bytes and SHA-256
d5533ee0c347e31222b666406878ea8de91d94964d38eb004a77650668737788.
Ejected.

**Isolated Kaft exit trial staged.** Verified firmware, Home wrapper,
Launcher hash and Kaft resources. Installed only
`applications/KaftRecovery.app` from 3223ca3 for the
[exit trial](../optional/kaft-recovery/README.md). The shortcut and
`applications/launcher-poc/recovery.log` were absent. No backup was needed.
Removed generated `applications/._KaftRecovery.app` after signature
verification. Verified executable access, identical bytes and SHA-256
71cb59263de2461d6c06da87e4391068e0a2e96f77f861944d440a47f14d0716.
Ejected. ARM LuaJIT with simulated UI callbacks exercised the active sample,
wrong document and hidden task. Hardware recovery awaits observation.
Save the result privately and remove the shortcut and result to revert.

**Kaft reuse verified.** The first mount had no completed trace. The repeat
captured 229 samples over 60.101 seconds. The first 11 had no reader.
From 2.885 seconds onward, all 218 samples showed the same reader PID
and start tick with one parent shell. Launcher retained its identity throughout.
No second reader appeared. The longest sample interval was 279 ms, so shorter
overlaps could escape detection. Kaft logged one initialization and repeated
input restoration. Unexpected exit recovery is a separate trial.

Verified firmware, Launcher, wrapper and both probe hashes. Saved and verified
private copies under PB740-kaft-reuse-20270102-r6v9lhsy. Removed only
`applications/KaftCheck.app`, `applications/launcher-poc/memory-probe` and
`applications/launcher-poc/kaft.tsv`. Confirmed absence. Restore the first two
to repeat the trial. Left USB mounted.

**Kaft reuse probe staged.** Verified firmware, Home wrapper, Launcher
hash and Kaft entry points. Installed the [temporary sampler](../optional/memory/README.md#kaft-reuse-trial)
from 838d21e. Both destinations and `applications/launcher-poc/kaft.tsv`
were absent. No existing file needed a backup. Verified executable access,
byte equality and SHA-256 for both additions.

- `applications/KaftCheck.app`
  9609d95104bb612853dfbcfa729aa7d51f2881f732b4ae81268721392bd0b306
- `applications/launcher-poc/memory-probe`
  5bb1196deb6797639f89e20356735315c78945a503d4846e5e4524718c821bb0

Removed generated `applications/._KaftCheck.app` and
`applications/launcher-poc/._memory-probe` after signature checks. Ejected.
ARM Linux recorded 240 samples with zero, one and two simulated readers.
PB740 task reuse and input await verification. To revert, save the trace
privately if present and remove the two additions and generated trace.

**Desktop dialog with the original power menu.** Installed 96b9376 for
[0046](adr/0046-desktop-dialog.md) after the owner reported the old desktop
menu. Verified firmware, Home wrapper, startup markers and prior hash.
Saved and verified only `applications/Launcher.app` under private
PB740-desktop-dialog-20270102-xlvnr2ot. Restore that file to revert.
Installed via `applications/Launcher.desktop-new`. Removed generated
`applications/._Launcher.app` after signature verification. Verified
executable access, identical bytes and SHA-256
7345445cfdb489a195ee1e2bcae511b1bfbb4f54510385872d99d9aaaf525939.
Ejected. ARM simulation passed cancellation and both desktop choices.
The owner confirmed that the desktop dialog and power menu work on PB740.

**Restored the original power menu.** Rebuilt 3a64b7d and matched the
pre-experiment backup byte for byte. Verified firmware, wrapper, startup
markers and installed hash. Saved and verified `applications/Launcher.app`
under private PB740-restore-power-20270102-q0fznacz. Restoring that file
would bring back the rejected dialog. Replaced only this executable via
`applications/Launcher.restore-new`. Removed generated
`applications/._Launcher.app` after signature verification. Verified
executable access, identical bytes and SHA-256
47280c67190f3d34dcfc9ed7f1187baf3e8eba35b38705982c97dd996df54d1f.
Ejected. The restored menu has not been opened since transfer.

**Power dialog rejected on hardware.** Tested [0047](adr/0047-power-dialog.md)
on 3a64b7d with only the power menu replaced by InkView Dialog3.
The owner could not dismiss it without choosing a power action.
The ARM simulation tested callback handling only. The previous desktop
menu remains installed. Rollback follows in the entry above.
Verified firmware, Home wrapper, disabled delayed startup, absence of
pending and disable markers, and prior executable hash. Saved and verified
only `applications/Launcher.app` under private PB740-power-20270102-4lim7ah3.
Restore that file to revert. Installed via `applications/Launcher.power-new`.
Removed generated `applications/._Launcher.app` after signature verification.
Verified executable access, identical bytes and SHA-256
d8f2e18ea62e9ad94adf71b03032627e10f4755851e6a7e8824d6b4499a6c181.
Ejected.

**Desktop switching verified by the owner on 3a64b7d.** Temporary stock
Home returned to Launcher on reboot. Permanent stock Home survived reboot.
Opening Launcher from PocketBook Applications and confirming reactivation
restored Launcher after reboot. These results cover the previous menu flow.
The single dialog in 3be0ad1 still needs a panel check.

**Stock desktop retry.** The owner saw the overlay disappear and Launcher
respond again. Verified firmware, matching Home wrapper, previous executable,
delayed startup disabled, openlastbook=1 and no pending or disabled marker.
Saved and verified only `applications/Launcher.app` under private
PB740-stock-exit-20270102-nhbm1l50. Restore it to revert. Installed 3a64b7d
via `applications/Launcher.exit-new` for [0045](adr/0045-home-exit-event.md)
and specific rejection notices. Removed generated `applications/._Launcher.app`
after signature verification. Verified executable access, identical bytes
and SHA-256
47280c67190f3d34dcfc9ed7f1187baf3e8eba35b38705982c97dd996df54d1f.
Ejected. Permanent selection and return to Launcher await hardware checks.

**On-device return to Launcher.** Verified firmware, matching Home wrapper,
delayed startup disabled, no pending or manual disable marker and previous
Launcher. Saved and verified only `applications/Launcher.app` under private
PB740-enable-home-20270102-x9ajz_7t. Restore it to revert. Installed 2011703
via `applications/Launcher.enable-new` for [0044](adr/0044-enable-launcher.md).
Removed generated `applications/._Launcher.app` after signature verification.
Verified executable access, identical bytes and SHA-256
05a4c05e128970e8e6b34dfae3b11784faac1ab77ec91a7307c219155eefa853.
Ejected. ARM simulation passed cancellation, confirmation and crash guard
checks. Physical desktop switching and reboot remain unverified.

**Stock Home handoff trial.** Verified firmware, previous wrapper and
Launcher. Saved verified copies and existing wrapper AppleDouble metadata
under private PB740-stock-handoff-20270102-_reh44mj. Restore both original
executables to revert. Installed e569935 per [0043](adr/0043-stock-handoff.md)
via the .handoff-new suffix, wrapper first. Verified executable access,
identical bytes and SHA-256 for both files.

- `system/bin/bookshelf.app`
  7ea814089608e313397ce766e7076d6f00cf25180a5ce7e9128a4e47955725b2
- `applications/Launcher.app`
  b26a10582278db43ebc4d1dbccb70aa28592b6e207348dd6ef51f243638ba69d

Removed generated `applications/._Launcher.app` after signature verification.
Confirmed openlastbook=1, delayed startup disabled and no pending or disabled
Home marker. Ejected. Both handoff modes await hardware checks.

**Sync diagnostics verified.** After a USB disconnect and reconnect, the
Home log showed exactly two sessions. Manual Stop cancelled the first after
5.17 seconds, before the receiver started. The second started its receiver
after 8.20 seconds and completed normally after 60.47 seconds. No third
session appeared before USB export. No device files changed during inspection.

**Sync diagnostics trial.** The owner reported no obvious issue during the
touch trial. The old logs could not establish the number of sessions.
Verified firmware, Home wrapper, Launcher and previous worker. Saved and
verified only `applications/sync.app` under private
PB740-sync-trace-20270102-cuwc34zt. Restore this file to roll back.
Installed 881af32 via `applications/sync.trace-new` for session and cancellation
logging per [0042](adr/0042-sync-diagnostics.md). Removed the generated
`applications/._sync.app` after verifying its AppleDouble signature.
Verified executable access, identical bytes and SHA-256
918d02561ad24f409e91573c693038255fa253ff1de1941f8c07ea99d1572e93.
Ejected. Hardware traces of manual stop and normal completion remain pending.

**Sync touch trial.** Verified firmware, Home wrapper, regular sync worker
and previous Launcher. Saved and verified only `applications/Launcher.app`
in private PB740-sync-touch-20270102-nl2e8ryb. Restore this file to roll back.
Installed build 5f5448c via `applications/Launcher.touch-new` to prevent a
Stop gesture from starting or stopping a different session per
[0041](adr/0041-sync-touch.md). Removed the generated
`applications/._Launcher.app` after checking its AppleDouble signature.
Verified executable access, identical bytes and SHA-256
f7b5c9915eb29329cb1fe27258c0581a491ee328958f6bebd75351bc71425a6a.
Ejected. Normal stop and release after completion await hardware checks.

**Wi-Fi trial follow-up.** The owner confirmed Wi-Fi toggling, network name
after returning from Kaft and sync starting with Wi-Fi off. USB mounted.
Latest recorded startup took 460 ms. Task manager present. Syncthing databases
had fresh timestamps. The current RAM trace and final sync result were not
available on this mount.

Verified firmware, Home wrapper, Launcher and sync worker. Verified AppleDouble
signature, backed up and removed only `applications/._Launcher.app`. To undo,
restore it from private PB740-wifi-query-20270102-yvsxh3aw/metadata.
Rechecked Launcher bytes and executable access. Left USB mounted.

**Wi-Fi responsiveness trial.** Verified firmware, Home wrapper, regular sync
worker and previous Launcher. Saved and verified only
`applications/Launcher.app` in private PB740-wifi-query-20270102-yvsxh3aw.
Restore that file to roll back. Installed the [0040](adr/0040-async-wifi.md)
build via `applications/Launcher.wifi-new`. Verified executable access, identical
bytes and SHA-256
b88ae3b6eae8636fa335943c89497c419c5fce80e8414ed4ee53042dc5d2a419.
Ejected. macOS left `applications/._Launcher.app`. Check its AppleDouble
signature and remove the generated sidecar on remount. Hardware checks for
network display, toggling and sync are pending.

**Follow-up trace for the Wi-Fi trial.** The worker started with Wi-Fi off,
reported network readiness after 8.18 s and observed a partial file. At uptime
170.69 s it stopped due to timeout, 9.08 s after observing the file. The
receiver wait completed at 171.72 s before the logged USB background and exit
events. The worker reported restore=yes result=timeout at 173.77 s. Launcher
confirmed lock release. This confirms a Wi-Fi shutdown request without a final
radio reading. USB cancellation during active transfer remains unverified. The
regular worker still matched the overlay on remount.

**PC connection during Wi-Fi transfer.** The owner connected USB while Launcher
displayed the receiving status. After restarting the expired test sender, the
Mac logged a peer connection at 09:28:05 CET and EOF at 09:28:17. The container
reported 1.23 MB of outgoing traffic. PB740 mounted. Receiver exit, lock
release and Wi-Fi restoration still need the RAM trace after Home restarts. The
sample was in RAM.

Verified firmware, wrapper, Launcher and test worker. Saved the outgoing
`applications/sync.app` in private PB740-usb-wifi-end-20270102-ubm2e6tg.
Restored regular sync from PB740-usb-wifi-20270102-uj5emqb3 via
`applications/sync.restore-new`. Removed generated AppleDouble after signature
verification. Verified executable access, identical bytes to the overlay and
SHA-256 e456a4ca3038ebc2534b06a6a3cef34b5b11565cf5089a07388dc6ba1d5e61f5.
Ejected. Removed both test containers and private build directories. To repeat,
generate a fresh pair per [0039](adr/0039-usb-wifi.md).

**Automatic Wi-Fi restored in the test worker.** The previous generator omitted
the network setup block. The ARM check reproduced the missing enable request.
With the corrected [0039](adr/0039-usb-wifi.md) worker the simulated agent
received on then off for an initially disabled radio and no commands for an
enabled radio. Both transfers grew before USB cancellation. Actual radio
behavior remains pending.

Verified firmware, wrapper, Launcher and previous probe. Saved the outgoing
`applications/sync.app` under private PB740-usb-auto-20270102-g_yq5nl7. The
previous sender is stopped. Restore normal sync from verified
PB740-usb-wifi-20270102-uj5emqb3 instead. Replaced only `applications/sync.app`
via `applications/sync.auto-new`, removed generated AppleDouble after signature
verification, verified executable access and identical bytes with SHA-256
ab5a0b9b1071f2bfc20a2a70fca522ee1fc7d91627ffa385c306f446994df359. Ejected.

**Wi-Fi cancellation probe installed.** Verified firmware, wrapper, Launcher,
regular worker and Syncthing executable. Two ARM container receivers connected
in succession through the Mac LAN address. Both partial files grew from 512 to
768 KiB. Each receiver wait completed 1.06 seconds after cancellation. Both
released the lock. PB740 transfer and cancellation remain pending.

Saved and verified `applications/sync.app` in private
PB740-usb-wifi-20270102-uj5emqb3. Restore that file for normal sync and verify
SHA-256 e456a4ca3038ebc2534b06a6a3cef34b5b11565cf5089a07388dc6ba1d5e61f5.
Installed the temporary [0039](adr/0039-usb-wifi.md) receiver via
`applications/sync.wifi-new`, removed generated AppleDouble after signature
verification, verified executable access and identical bytes with SHA-256
dd1feef0f4e72412cc287b02b9df5e9d0527b9b40d91efc0bd0ae9be13136553. Ejected. Real
pairing and books unchanged.

**Restored normal sync after the loopback test.** The trace showed lo=0x8 and
both peers reported no-address. USB cancellation started at uptime 593.28 s.
The receiver wait completed at 594.30 s. There was no sender wait or lock
release record. The Mac mounted the volume. This confirms cancellation during
peer wait only. See [0038](adr/0038-usb-loopback.md).

Verified firmware, wrapper, Launcher and diagnostic bytes. Saved and verified
the outgoing `applications/sync.app` under private
PB740-usb-end-20270102-wg108zde for diagnostic rollback. Restored the regular
worker from PB740-usb-test-20270102-el3ky62s via
`applications/sync.restore-new`. Removed the generated AppleDouble entry after
signature verification. Verified executable access, identical bytes to the
overlay and SHA-256
e456a4ca3038ebc2534b06a6a3cef34b5b11565cf5089a07388dc6ba1d5e61f5. Kept Launcher
and USB mount unchanged. Active transfer cancellation remains unverified.

**USB test timeout diagnostics installed.** The owner saw the waiting state
followed by a misleading 30-minute message. The test allows 90 seconds after
spawning the receiver. The latest RAM trace was unavailable at mount. The
previous generation error predates the offline profiles. No current connection
failure cause established.

Verified firmware, wrapper and prior hashes. Saved verified copies of
`applications/Launcher.app` and `applications/sync.app` under private
PB740-usb-timeout-20270102-8z13xm23. Restore both for the previous probe or
restore only the original worker from PB740-usb-test-20270102-el3ky62s for
normal sync. Installed the duration-neutral Launcher and
[0038](adr/0038-usb-loopback.md) diagnostic via suffix .timeout-new. Removed
two generated AppleDouble entries after signature checks. Verified executable
access, identical bytes and SHA-256
078f344ebace71669c9d5be7bbb4175a0d31a9847fc31e229ae54c6198058fda and
aff1cef8f698a8b61330d7f1014ccf5cc5980f163a93649d4763384f8c9e4b12 respectively.
Ejected. ARM simulation showed connected peers and cancellation. Hardware
connection and cancellation remain pending.

**Offline profiles installed for the USB retry.** Verified firmware, Launcher,
wrapper, Syncthing executable and previous worker. Saved and verified only
`applications/sync.app` in private PB740-usb-profiles-20270102-vc85hsuz.
Installed the tested [0038](adr/0038-usb-loopback.md) worker from f783c80 via
`applications/sync.profiles-new` to skip on-device profile generation. Removed
the generated AppleDouble entry after signature verification. Verified
executable access, identical bytes and SHA-256
027123627906cc5b4b56d20af921cece88666eab1f07a42202a8373a7643dcfe. Ejected.
Hardware transfer and cancellation pending. Restore normal sync from the
verified PB740-usb-test-20270102-el3ky62s backup of `applications/sync.app`
after testing.

**Sender generation failed on PB740.** The installed diagnostic reported
generate-sender rc=1 in applications/launcher-poc/home.log. Neither transfer
nor USB cancellation was exercised. The original Syncthing error output was
unavailable. The [updated probe](adr/0038-usb-loopback.md) prepares disposable
identities offline. In the ARM container the partial file grew from 512 to 768
KiB and both processes exited after cancellation. The reader disconnected
before transfer of the revised probe. No device writes in this check.

**Loopback setup diagnostics.** The owner saw a generic startup or connection
failure. The persistent trace only showed the preceding idle USB background and
exit. The failing step remains unknown. Verified firmware, wrapper, Launcher
and test worker. Saved and verified the first diagnostic script under private
PB740-usb-diag-20270102-n2jnhxl4. Updated only `applications/sync.app` via
`applications/sync.diag-new`. Removed the generated AppleDouble entry after
signature verification. Verified bytes, executable access and SHA-256
13455464a743c729869ee04c75890d26e4c1da9f39f81d07fed171b4ed86d8aa. Ejected.
Restore normal sync from PB740-usb-test-20270102-el3ky62s as below.

The diagnostic records failure stage and exit code in the RAM trace and appends
the error to `applications/launcher-poc/home.log` if no USB cancellation marker
exists. It reads generated XML fields with shell builtins. The ARM container
passed both cancellation during transfer and missing-executable diagnostics.
Awaiting PB740 retry.

**Temporary loopback worker installed.** The Mac mounted PB740 during the idle
check. Two Launcher starts reached the task manager. The last USB trace was
still in RAM. Verified firmware, Launcher, wrapper and original worker. Backed
up only `applications/sync.app` to private PB740-usb-test-20270102-el3ky62s.
Restore this file from the backup and verify SHA-256
e456a4ca3038ebc2534b06a6a3cef34b5b11565cf5089a07388dc6ba1d5e61f5 before normal
sync.

Installed [0038](adr/0038-usb-loopback.md) via
`applications/sync.usb-test-new`, removed generated AppleDouble after signature
verification, checked identical bytes, executable access and SHA-256
71e9d87a324b4480ddc841cb816a99655fec86169ce2b24eb0a6b1623c419448. Ejected. In
the offline ARM run, allocation rose from 384 to 640 KiB. Both waits finished
2.09 seconds after the worker observed cancellation. Hardware cancellation
remains unverified.

**USB handoff update installed.** Verified firmware, matching Home wrapper,
disabled legacy autostart and absent startup guards and probe tickets. Backed
up and verified only `applications/Launcher.app` and `applications/sync.app` in
private PB740-usb-sync-20270102-eelxsmih. Restore both from that backup with
sync stopped to undo.

Installed [0037](adr/0037-sync-ownership.md) from 2e5439f via temporary files
with suffix `.usb-new`. Removed the two generated AppleDouble entries after
checking their signatures. Verified bytes and executable access for Launcher
(SHA-256 454ab22bf5c2a93f3baee6497253c48bf4105cc9540eb13b00b94afa0e8d3cbe) and
sync (e456a4ca3038ebc2534b06a6a3cef34b5b11565cf5089a07388dc6ba1d5e61f5).
Verified unchanged wrapper and ejected. Pairing and books unchanged. Pending
idle PC connection, then isolated cancellation under load. USB events reach the
persistent log on the next Home launch.

**Bounded stall on PB740.** The owner saw the completion message and a
responsive interface. The same process logged a 15.001 s pause and the
two-second InkView timer callback at +15.069 s, 68 ms after the pause. USB was
absent at all three samples. No restart occurred during the pause.

Verified the installed probe, wrapper and consumed ticket. Restored
`applications/Launcher.app` from private PB740-stall-probe-20270102-47u81zdc via
`applications/Launcher.restore-new`. Removed generated
`applications/._Launcher.app` after signature verification. Checked identical
bytes, executable access, SHA-256
24f7c254092febc5631cf880c0f2ab4b082abf53b5afd086efe5e210dd4f6ea4 and unchanged
wrapper. Left USB mounted. Follow [0036](adr/0036-home-stall-probe.md) to
repeat.

**Bounded stall probe installed.** Verified firmware, installed Launcher and
wrapper hashes, inactive legacy autostart and absence of guards and crash
tickets. Saved and verified `applications/Launcher.app` under private
PB740-stall-probe-20270102-47u81zdc. Staged the
[0036 diagnostic build](adr/0036-home-stall-probe.md) from 3045956 at
`applications/Launcher.stall-new`, replaced the executable and created empty
`applications/launcher-poc/probe.stall`. Removed generated
`applications/._Launcher.app` and `applications/launcher-poc/._probe.stall`
after AppleDouble signature checks. Verified ticket, executable access,
identical bytes, SHA-256
90bbf4357aa97658fa7375745b80adbc295571409a595da32d7068eb1b620dfd and unchanged
wrapper. Ejected. Restore the saved executable and remove any unused stall
ticket to revert. Hardware response and timer delivery are pending.

**Crash loop fallback confirmed on PB740.** Two manual process deaths were 6.042
seconds apart. After the first, the new process entered initialization at +227
ms and passed the frame and manager checks at +330 ms. After the second, the
wrapper logged stock fallback. The owner saw PocketBook and rebooted. USB
mounted with the empty persistent guard still present, both tickets consumed and
no manual disable flag.

Verified firmware, wrapper and diagnostic hashes. Restored
`applications/Launcher.app` from private PB740-double-probe-20270102-r41r5gin
via `applications/Launcher.restore-new`. Removed generated
`applications/._Launcher.app` after signature verification. Saved the empty
`applications/launcher-poc/home.pending` directory in the same backup and
cleared it after verifying the regular executable. Checked identical bytes,
executable access, absence of the guard and unchanged wrapper. Ejected. Recreate
the empty guard to retain stock Home or follow
[0035](adr/0035-home-crash-loop.md) to repeat the test.

**Two manual failures staged.** Verified firmware, installed Launcher and
wrapper hashes and absence of guards and tickets. Saved and verified
`applications/Launcher.app` under private PB740-double-probe-20270102-r41r5gin.
Staged the [0035 diagnostic build](adr/0035-home-crash-loop.md) from e63841d at
`applications/Launcher.probe-new`, replaced the executable and created empty
`applications/launcher-poc/probe.extra` and
`applications/launcher-poc/probe.once`. Removed generated
`applications/._Launcher.app`, `applications/launcher-poc/._probe.extra` and
`applications/launcher-poc/._probe.once` after AppleDouble signature checks.
Verified both tickets, executable access, identical bytes, SHA-256
f5507be2077963fc797f38ac61804caa8ecd9ffbd4ca07aae0d8679c04e99413 and unchanged
wrapper. Ejected. Hardware result pending. Restore the saved executable, remove
unused tickets and follow [recovery](recovery.md#persistent-home) after
verifying the expected fallback.

**Crash loop guard, normal operation.** The owner confirmed reboot, Kaft, Home
and USB reconnection. The saved trace shows a Kaft request, return to Launcher,
PC-link exit and subsequent task manager detection. The Mac mounted the reader
again. Neither failure message nor a pending or disabled guard was present.
Verified both installed hashes and ejected without changing device files. Two
consecutive crashes remain simulation-only.

**Crash loop guard installed.** Verified firmware, previous executable and
wrapper hashes, disabled legacy startup and absence of pending, disabled or
probe markers for Launcher. Backed up and verified both files and existing
wrapper metadata under private PB740-home-loop-20270102-789_jljw. Installed
[0035](adr/0035-home-crash-loop.md) from c630281. Staged
`applications/Launcher.loop-new` and `system/bin/bookshelf.loop-new`, then
replaced `applications/Launcher.app` before `system/bin/bookshelf.app`. Removed
generated `applications/._Launcher.app` after AppleDouble signature
verification. Existing `system/bin/._bookshelf.app` stayed identical.

Verified executable access, identical bytes and SHA-256 for Launcher
(24f7c254092febc5631cf880c0f2ab4b082abf53b5afd086efe5e210dd4f6ea4) and wrapper
(d2505c95f9fdfafe693681ee79bcf0d57a8f9d9988b445de350a5d06aa482676). Ejected.
Restore the saved wrapper first and Launcher second to revert. ARM simulation
covered repeated failures and USB exits. Boot, Home, repeated PC links and
fallback still need hardware confirmation on this build.

## 2027-01-01 · PB740 · U740.6.8.4473

**Home recovery confirmed once.** The owner saw Launcher restart before
reconnecting. After the controlled SIGKILL, a different PID entered InkView
initialization at +442 ms and passed the first-frame and task manager checks at
+549 ms. The same-boot marker persisted and USB was absent at all three samples.
Touch latency, hangs and crash loops remain untested. PC link mounted afterward.

Verified the probe and wrapper hashes and absence of the consumed ticket and
Home guards. Restored `applications/Launcher.app` from private
PB740-home-probe-20270101-sd4j5z7_ via `applications/Launcher.restore-new`.
Removed generated `applications/._Launcher.app` after AppleDouble signature
verification. Checked identical bytes, executable access, SHA-256
63a00e10db5aff39997e2468b1cd07a783d2c7886f5c9f8dd83422b5ea02c628 and unchanged
wrapper. Ejected. To repeat, follow [0034](adr/0034-home-recovery-probe.md).

**One-shot Home recovery probe installed.** Verified firmware, previous Launcher
and Home wrapper hashes and absence of pending or disabled Home flags. Saved and
verified `applications/Launcher.app` under private
PB740-home-probe-20270101-sd4j5z7_. Staged the
[diagnostic build](adr/0034-home-recovery-probe.md) from 404e25f at
`applications/Launcher.probe-new`, replaced the executable and created an empty
`applications/launcher-poc/probe.once`. Removed generated
`applications/._Launcher.app` and `applications/launcher-poc/._probe.once` after
AppleDouble signature checks. Verified executable access, identical bytes
(SHA-256 3ab2faa9d5dff27b730756c649dee4b1430df610c3876a4ab3691fcdfff88469),
ticket and unchanged wrapper. Ejected. Restore the saved executable and remove
any unused ticket to revert. ARM simulation used a manual relaunch. Hardware
recovery and timing remain untested.

**Gallery removal and Home trial.** The owner could not leave Kaft or use
physical Home. The startup log reported a task manager. Neither log establishes
whether Launcher later exited. Verified firmware, Launcher and Home wrapper
hashes and the gallery against its local build. Saved and verified
InkViewGallery.app and the previous Kaft input handler in private
PB740-gallery-removal-20270101-6yuomi98. Removed only the test gallery from
applications and verified absence. Installed [0033](adr/0033-system-home.md)
after comparing the old handler with the prior build. Verified the new handler
against Kaft 1.2.6 and ejected. Restore either file to its original path to
revert that change. The owner reported normal operation after reboot. The cause
of the earlier freeze remains unconfirmed.

**Native UI acceptance.** The owner reported that the integrated Launcher worked
on the device. Individual hardware scenarios were not recorded separately.

**Native Launcher UI.** The owner confirmed the updated gallery worked. Verified
the previous Launcher, gallery and Home wrapper hashes. Backed up and verified
`applications/Launcher.app` under private PB740-native-ui-20270101. Restore that
executable to revert. Staged [0032](adr/0032-native-launcher-ui.md) at
`applications/Launcher.native-new`, replaced the executable and removed the
generated `applications/._Launcher.app` after AppleDouble header verification.
Checked executable access, identical bytes, SHA-256
63a00e10db5aff39997e2468b1cd07a783d2c7886f5c9f8dd83422b5ea02c628 and unchanged
Home wrapper. Ejected. Kept the gallery and all preferences.

Both host modes passed 16 tests. The ARM harness simulated 21 apps, list exit,
the library request, reader persistence, selection marking, Kaft launch, shade
request, power cancellation and confirmation, fallback and USB sync handoff.
Hardware checks remain for native event delivery, layout, Home and USB while
browsing.

**Gallery editor and control panel.** The owner reported no visible return from
the demo editor and no response from OpenFrontLightConfig. The editor now
redraws on completion or activation. The lighting example requests the firmware
control panel and reports a missing task. Verified existing Launcher and wrapper
hashes. Backed up and verified `applications/InkViewGallery.app` under private
PB740-gallery-panel-20270101. Restore that file to revert. Staged
`applications/InkViewGallery.panel-new`, replaced the executable and removed the
generated AppleDouble file `applications/._InkViewGallery.app` after header
verification. Checked executable access and identical bytes (SHA-256
456ca8f13375fcd83ceedfa374b606736a984e0191ca34fcc07a659103bf7ea1). Ejected.

The ARM harness simulated callback delivery, activation, returning to another
gallery example and a missing panel task. It cannot verify delivery of native
events, panel visibility or actual lighting controls on this firmware. Both
interactions need hardware confirmation.

**InkView Gallery list exit.** The owner could not leave OpenList using the
corner Home icon. The callback ignored LIST_EXIT. Backed up and verified
`applications/InkViewGallery.app` under private PB740-gallery-exit-20270101.
Restore the saved executable to revert. Staged
`applications/InkViewGallery.exit-new`, replaced the executable and removed the
generated `applications/._InkViewGallery.app` after checking the AppleDouble
header. Verified executable access and identical bytes (SHA-256
4addf1f32fa828133f59c02fd39af151c0bba52e512046f091fdce3f81f545f4). Ejected.
Launcher unchanged.

The ARM simulation checked handler restoration for LIST_EXIT with and without a
row index, both return rows, reopening the list and the remaining gallery
examples. Check the real Home icon on PB740.

**InkView Gallery trial.** Installed
[the standalone gallery](../optional/inkview-gallery/README.md) at the unused
`applications/InkViewGallery.app` path. No previous file to back up. Removed the
generated `applications/._InkViewGallery.app` after verifying the AppleDouble
header. Checked executable access, identical bytes and SHA-256
178ad499fdedfdf5aba478399c1d418e83fa3f899babebce035c1bd5f215a79a. Launcher and
the Home wrapper matched their previous hashes before and after transfer.
Ejected. Remove the matching gallery executable to reverse.

The ARM simulation used a substitute InkView library. It checked the 12 touch
targets, swipe cancellation, timers, exit and temporary config cleanup. Native
rendering and interaction still need hardware confirmation. The frontlight
sample opens live system controls.

**Shared overlay.** The owner confirmed dimming, reboot and book opening with
the previous build. Verified both Launcher and Home wrapper hashes. Backed up
and verified `applications/Launcher.app` under private
PB740-shared-overlay-20270101. Restore that binary to revert. Staged
[0031](adr/0031-shared-overlay.md) at `applications/Launcher.overlay-new`,
replaced the executable and removed the verified AppleDouble file
`applications/._Launcher.app`. Verified executable access, identical bytes and
SHA-256 23011a7691e11410a207663c85ea6866c1799ebbb51149480bef677fa154ccdc.
Ejected. No boot or preference changes.

All 15 host tests passed in both modes. ARM simulation checked the unchanged
button and centered caption after dimming on manual and automatic launch, Home,
timeout and power actions. Hardware confirmation of the reader overlay is
pending.

**Power feedback.** Confirmed the previous Launcher and Home wrapper hashes.
Backed up and verified `applications/Launcher.app` under private
PB740-power-overlay-20270101. Restore that executable to roll back. Staged
[0030](adr/0030-power-overlay.md) at `applications/Launcher.power-new`, renamed
it over the executable and removed the generated AppleDouble file
`applications/._Launcher.app` after checking its header. Verified executable
access, identical bytes and SHA-256
f0829cc09f61e3f6b060c893de51be651e18fcc206078507752c6bed732eea52. Ejected. No
settings or boot files changed.

All 15 host tests passed in both modes. ARM simulation checked caption, dimming
and panel wait before power requests, timeout recovery, Home fallback, Kaft and
USB during sync. Actual E Ink feedback after confirmation remains unverified.

**Launcher state and launch feedback.** The owner confirmed Kaft opened at boot
on the previous build. The log showed service readiness before the Kaft request.
Verified openlastbook=1, the unchanged Home wrapper and the prior Launcher hash.
Backed up `applications/Launcher.app` and the verified AppleDouble file
`applications/._Launcher.app` in the private PB740-launcher-state-20270101
backup. To roll back, restore only the previous executable. Staged
[0029](adr/0029-launcher-state.md) as `applications/Launcher.state-new`, renamed
it over the executable and removed the AppleDouble sidecar. Verified bytes,
executable access, SHA-256
753396c3361b1240edad98744c58eda0fc5fb24a7730342d39b5244cace7ea88 and no
duplicate. Ejected. No firmware preference changes.

Both host modes passed 13 tests. ARM simulation checked the dim call and opening
caption before task launch, blocked taps, Home, timeout, USB during sync and
fallback. Physical contrast, timing, input and USB on this build await
confirmation.

**Kaft resume installation.** Verified the Home wrapper and old Launcher hashes,
the disabled legacy hook and openlastbook=0. Saved and verified the previous
`applications/Launcher.app` in the private PB740-kaft-resume-20270101 backup.
Restore that binary to roll back. Rebuilt 4e109b7, staged it as
`applications/Launcher.resume-new`, then renamed it over
`applications/Launcher.app`. Verified executable access and identical bytes
(SHA-256 bfe11e0155677183b6afbf09c79b756f92e4274660f3aef5c812c4a09850b0be).
Ejected with a new `applications/._Launcher.app` sidecar still present. Verify
AppleDouble and remove on the next connection to avoid a duplicate stock menu
entry. Firmware settings unchanged. Cold boot and USB behavior pending hardware
verification.

**Reader controller inspection.** Checked the installed desktop and Launcher
hashes. Installed [inspect.sh](../optional/reader-check/inspect.sh) as
`applications/ReaderInspect.app` on an unused path. Verified bytes and
executable access and ejected. The next connection provided
`applications/launcher-poc/reader-inspect/{monitor.app.bin,reader_controller.app.bin,complete}`.
Verified all four files against private copies under
PB740-reader-inspect-20270101, removed those files and the empty output
directory and ejected. This restores the original state. No Launcher or settings
changes on hardware.

The monitor names the system controller and logs its start. In the controller,
firstRunReaderStatic passes true to runReader. The call at 0x159bc passes
/ebrmain/bin/eink-reader.app to NewTaskEx with --firsttime on the first-run
branch. sendOpenBookToClient sends a message and waits for a response. A
forwarding script would miss that protocol. Whether NewTaskEx internally remaps
paths remains unknown.

**Stock reader comparison and cleanup.** The owner changed the firmware startup
preference from last book to main menu and rebooted. Both ReaderCheck samples
found eink-reader.app with --firsttime, including 23 seconds after reboot with
openlastbook=0. Launcher, scanner and reader controller were present both times.
The controller contains the system reader path and --firsttime. None of the
inspected components showed the literal user reader path. The monitor contains
user paths for bookshelf and scanner. These strings do not prove execution order
or exclude constructed paths. No reader override was installed. Kept the owner's
main menu preference. Verified private copies under PB740-reader-check-20270101,
removed `applications/ReaderCheck.app` and
`applications/launcher-poc/reader-check.log`, then ejected. Reinstall
[ReaderCheck](../optional/reader-check/README.md) to repeat.

**Stock reader investigation.** Verified openlastbook=1 on the mounted volume.
Added [ReaderCheck](../optional/reader-check/README.md) to the unused
`applications/ReaderCheck.app` path. No previous file to back up. Verified
executable access and bytes, then ejected. ARM simulation checked both
preference values, path matching, recognition of the firsttime argument and
exclusion of unrelated arguments. No changes to the desktop wrapper, file
associations, scanner or firmware settings. Hardware comparison pending. Remove
the matching executable and its private
`applications/launcher-poc/reader-check.log` after collecting results.

**Memory sample and cleanup.** Eight complete samples spanned 71.35 seconds of
uptime. The scheduled 50 and 60 second samples were absent. Use the actual
uptime delta because the two clocks diverged. The final sample captured teardown
around USB connection. In the first seven samples one Launcher PID stayed
present (11.9–12.0 MiB RSS, 7.0–8.4 MiB PSS). No bookshelf.app appeared. The
firmware reader eink-reader.app stayed at 50.3 MiB RSS and used 0.24 CPU seconds
in 66.35 seconds. Its PSS and executable path were unavailable. Kaft kept the
same LuaJIT process across the settings visit. After settings, Kaft including
its shell used 51.8 MiB RSS and 42.0 MiB PSS. Minimum MemFree was 653.2 MiB of
1000.2 MiB. No service changes.

Verified private copies of `applications/Memory.app`,
`applications/launcher-poc/memory-probe` and
`applications/launcher-poc/memory.tsv` under PB740-memory-20270101. Removed the
three verified temporary files and ejected. To repeat, reinstall
[the probe](../optional/memory/README.md) and allow extra time for sleep.

**One-minute memory probe staged.** Added
[the temporary sampler](../optional/memory/README.md) at
`applications/Memory.app` and `applications/launcher-poc/memory-probe`. Both
paths and the output path were absent. No existing files required backup.
Verified bytes and executable access. No changes to Home, startup or sync. The
first simulation omitted process rows because of a field count error. Corrected
the parser before installing. The ARM simulation recorded ten samples in one
minute despite a duplicate start. Ejected after installation. Hardware results
pending. Collect `applications/launcher-poc/memory.tsv` privately and remove
only the verified sampler files and its saved output after measurement.

**Event-driven USB checks installed.** Verified and backed up the prior
`applications/Launcher.app` privately under PB740-event-usb-20270101. Rebuilt
and installed [the event-driven Launcher](adr/0027-event-usb.md) from ba44818.
Verified byte equality, executable access and absence of duplicate sidecars,
then ejected. The Home wrapper, USB mode and sync worker are unchanged. Restore
the saved executable to undo. ARM simulation passed USB cancellation and Home
recovery. Physical cancellation timing during an active transfer remains
unverified.

**USB link probe results.** In one [probe cycle](adr/0026-usb-link-probe.md),
the Settings samples (USB, charging, link) were (0, 0, 0) unplugged and (0, 1,
0) on a separate charger. PC link produced (1, 1, 0) at background and (1, 1, 1)
at exit within the same timestamp second. macOS mounted storage again after
reconnect. No USB storage event was logged. The link flag was first observed at
exit. This does not establish a safe stop interval. Charge-only mode on the same
Mac remains untested. No device writes during inspection.

**USB link probe installed.** Verified the previous `applications/Launcher.app`
against the USB cancellation build and backed it up privately under
PB740-link-probe-20270101. Rebuilt and installed
[the diagnostic Launcher](adr/0026-usb-link-probe.md) from f1101e8. Verified
matching bytes, executable access and absence of duplicate sidecars, then
ejected. USB mode, sync cancellation and the Home wrapper were unchanged.
Compare unplugged, charge only and PC link on hardware with sync stopped.
Restore the saved executable to undo.

**USB cancellation installed.** Verified private backup of
`applications/Launcher.app` and `applications/sync.app` under
PB740-usb-sync-20270101. Installed
[cable detection and worker cancellation](adr/0025-sync-usb.md), compared bytes
and executable access, checked for duplicate sidecars and ejected. Restore both
saved files together to undo. No changes to books, pairing or the Home wrapper.

The ARM simulation reproduced an active worker after USB background on the old
build. The new build passed USB background, exit only, explicit storage event,
immediate cancellation, Wi-Fi startup cancellation and a background transition
without USB. The worker fixture also covered busy, duplicate, manual
cancellation and restoration of Wi-Fi. These used simulated InkView and network
processes. Physical export timing during sync remains unverified.

**PC link after reboot and reconnect.** With the
[runtime copy](adr/0024-home-usb-runtime.md), macOS mounted PB740 read-write
after reboot and again after safe eject and cable reconnection without reboot.
The previous handoff logged background and exit with USB and charging detected,
then another Home start. No USB storage event was recorded. Neither startup
guard was present. This verifies one reconnect cycle. It does not establish the
cause of the earlier failure. No device files were changed during inspection.

**Open sync check.** Launcher requests sync cancellation on EVT_USBSTORE_IN. The
observed sequence does not establish that the worker stops writing before PC
link. Keep sync stopped during ordinary USB transfers until this is verified.
See [the acceptance scenarios](specs/minimal-launcher.md#acceptance-on-pb740).

**Intermittent USB failure and runtime experiment.** macOS saw no USB device
during a later connection. The owner returned to stock from Launcher settings.
The volume mounted and `applications/launcher-poc/home.disabled` was present.
Verified a private PB740-usb-runtime-20270101 backup of that flag,
`applications/Launcher.app`, `system/bin/bookshelf.app` and the wrapper sidecar.
Installed
[the runtime copy and event diagnostics](adr/0024-home-usb-runtime.md), removed
the disable flag, verified both files and executable access, and ejected. ARM
tests covered working directory and file references, copy failure, repeated
starts, USB events, reboot and recovery. Hardware reconnection is pending.
[Rollback](recovery.md#persistent-home).

**Persistent Home and PC link confirmed after early checks.** The owner rebooted
and connected the PB740 again. The installed Launcher matched the early-check
build. The last two launches recorded the manager within the same timestamp
second and one second later. macOS mounted the volume read-write. Neither the
pending guard nor the disable flag was present. Ejected without changing device
files. This confirms PC link in this sequence. Charge-only mode, active sync
during USB and recovery after a hard hang remain unverified.

**Early service detection.** The owner confirmed Launcher after reboot. The log
confirmed the manager five seconds after the service request at reboot
confirmation. USB then mounted with another pending guard and no recorded USB
event. Verified a private backup of `applications/Launcher.app` and the empty
`applications/launcher-poc/home.pending` directory under PB740-ready-20270101.
Installed [early checks](adr/0023-check-services-early.md), compared bytes and
executable access, removed the stale empty guard and ejected. ARM simulation
reproduced fallback on a silent exit and passed the same scenario after the fix,
including recovery when services stayed unavailable. Physical reconnect pending.
Restore the saved executable to undo. Recreate the empty guard to force stock.

**Early menu reboot.** The owner saw stock after reboot. USB mounted and the
last Home service request had no recorded result. Verified a private backup
under PB740-power-20270101 of `applications/Launcher.app` and the empty
`applications/launcher-poc/home.pending` directory. Installed
[the power check](adr/0022-early-power.md), verified bytes and executable
access, removed the stale empty guard and ejected. ARM simulation reproduced the
early reboot failure before the change. Early reboot, shutdown, USB, missing
services, crash and manual recovery passed after it. Hardware reboot pending.
Restore the saved executable to undo. Recreate the empty guard to force stock.

**Early USB recovery.** The Mac mounted PB740. The first persistent launch
logged the task manager. The next recorded only a service request and left an
empty guard. Backed up `applications/Launcher.app` and the empty
`applications/launcher-poc/home.pending` directory privately under
PB740-usb-20270101. Installed [the USB fix](adr/0021-early-usb.md), verified
executable access and matching bytes, removed the stale empty guard and ejected.
The desktop wrapper was unchanged. ARM simulation reproduced the old failure and
passed early and late USB, subsequent Home launch, startup failures and manual
recovery with the fix. Physical early reconnect remains unverified. Restore the
saved executable to undo. Recreating the empty guard selects stock.

**Persistent Home installed.** Verified private backup of
`applications/Launcher.app`, `system/bin/bookshelf.app`, its AppleDouble
metadata and `applications/reboot.app`. Installed
[persistent Home](adr/0020-persistent-home.md) in the first two paths and
removed the separate reboot script. The Power menu requests reboot directly.
Verified executable access, matching bytes and removal, then ejected. ARM
simulation covered repeated startup, USB exit, missing services, missing frame,
crash, cancellation and explicit stock recovery. Physical USB reconnect and cold
boot still need confirmation. [Recovery](recovery.md#persistent-home).

**Cover export.** The owner saw the expected book cover. The file at
`system/logo/offlogo/cover.bmp` was an 8-bit 1404 × 1872 BMP. This does not
establish which image the firmware will show after the next book change.

**Kaft only.** Both firmware logo preferences read `@logo_none` before and after
the change. Verified a private Mac backup against all 1,334 source files.
Removed `applications/koreader/`, `applications/koreader.app`,
`applications/koreader_default.app`, `system/bin/koreader.app`,
`applications/Заставки.app` and the four BMPs in `applications/icons/` named
`desktop_app_koreader`, `desktop_app_koreader_f`, `koreader_app` and
`koreader_app_f`. Removed KOReader from `system/config/desktop/view.json` and
all 18 rows of `system/config/extensions.cfg`. Enabled
[Kaft BMP export](adr/0019-kaft-only.md) in
`applications/kaft/settings.reader.lua`. Parsed staged settings with Lua,
verified installed bytes and removals, then ejected. Books and existing logo
images were untouched. Open a book with a cover and check the new BMP and
subsequent cold boot on hardware.
[Rollback](recovery.md#undo-the-standalone-koreader-removal).

**Cover logo trial.** Found both firmware logo settings on book cover mode.
KOReader had cover export enabled and a JPEG payload at the configured BMP path.
Its log reported failed startup image writes. Kaft had no enabled cover export
setting. Saved verified private backups of `system/config/global.cfg`,
`system/logo/bookcover`, `system/logo/offlogo/cover.bmp` and
`applications/koreader/settings.reader.lua`. Changed only KOReader's
`cover_image_enabled` to false and added `applications/Заставки.app`. Removed
the two generated AppleDouble sidecars after signature checks. Compared bytes,
verified executable access and ejected. No USB edit to firmware config or cached
images.

Build with `sh optional/logos/build.sh` after the launcher SDK setup. The helper
uses InkView to set both `bootlogo` and `offlogo` to `@logo_none` or restore
`@cover_logo`. ARM simulation covered apply, restore, cancel and refusal on
custom values. Run **Заставки → Убрать обе обложки** and verify shutdown and
cold boot. Actual firmware support and any previously stored boot bitmap remain
unverified. For rollback select **Вернуть обложки**, re-enable KOReader cover
export if desired and move the helper off the device. Never overwrite newer
unrelated settings.

**Sleep and wake confirmed.** The owner saw the firmware sleep overlay on
Launcher, the power LED went out and waking returned to Launcher. No full-screen
wallpaper appeared. The
[PB740 manual, pp. 106–107 and 112](https://support.pocketbook-int.com/fw/740/u/6.8.4473/manual/cis/User_Manual_InkPad_3_RU.pdf#page=106)
describes the wallpaper as a power-off image and lists separate lock and
shutdown timers. No power draw measurement or device writes in this step.

**Sleep trial staged.** Updated `applications/Launcher.app` for
[firmware sleep](adr/0018-sleep.md). Restaged
`applications/launcher-poc/home.previous` and
`applications/launcher-poc/home.new` for another optional one-shot boot.
Verified private backups of Launcher and `system/bin/bookshelf.app`. Left the
active wrapper unchanged. Removed three new AppleDouble files after checking
signatures, verified bytes and executable access and ejected. ARM simulation
confirmed a single lock request, power cancellation and Home recovery. Verify
wake on hardware.
[Restore the previous Launcher and move the staged files off the device](recovery.md#one-shot-home-trial)
to undo.

**Second Home trial.** The owner confirmed that Launcher appeared at boot, long
Home opened the task manager and short Home returned from Kaft to Launcher.
Choosing shutdown and switching the device on again restored the stock desktop.
The log confirmed the task manager and the live wrapper matched the original.
Sleep and wake remain unverified.

**First Home trial and repeat staging.** The trial logged a service request 14
seconds after arming and found the task manager 15 seconds later. The owner
reported PC link and the Mac mounted the PB740 volume. The original
`system/bin/bookshelf.app` matched both the private backup and repository. Both
trial files had been consumed. This confirms file restoration. Check the visible
stock desktop separately.

Saved the current Launcher, wrapper and two timing and trial logs privately.
Restaged only `applications/launcher-poc/home.previous` and
`applications/launcher-poc/home.new` for the Home and sleep checks. Removed
their newly generated AppleDouble sidecars after signature checks. Verified both
files, executable access and unchanged desktop wrapper, then ejected. No trial
armed from the Mac. [Rollback](recovery.md#one-shot-home-trial).

**One-shot Home trial staged, not armed.** Installed 19b528d over
`applications/Launcher.app`. Added `applications/launcher-poc/home.previous`
(verified desktop wrapper) and `applications/launcher-poc/home.new` (trial
script). Both paths were absent. Confirmed `system/bin/bookshelf.app` stayed
byte-identical to the previous wrapper and Kaft delayed startup was disabled.
Saved a verified private snapshot of launcher and desktop files before writing.
Removed the three new AppleDouble sidecars after signature checks. Compared
bytes, checked executable access and ejected. See
[decision](adr/0017-one-shot-home.md) and
[rollback](recovery.md#one-shot-home-trial).

Seven previous standalone startup samples across builds measured 138, 138, 163,
179, 163, 152 and 167 ms through the first FullUpdate return. Maximum 179 ms.
Physical input readiness remains unmeasured.

Initial ARM simulation refused a generated non-executable script. Staged an
executable script instead. ARM simulation then covered cancellation, wrapper
mismatch, same-boot restart, first-frame failure, missing task manager, service
request and a crash before initialization. Removing restoration from a
disposable script copy made the rollback test fail. Hardware trial pending.
Check the task manager, Home from Kaft, USB and stock recovery before
considering a persistent change.

**Layout and menu trial.** Owner photos confirmed app discovery and showed
crowded lower controls and off-center firmware menus. Installed the
[layout build](adr/0016-native-menu-layout.md) over `applications/Launcher.app`
(SHA-256 `24067581beebcd78ff4d3d0cc48d6ad50b6d65366b5d1888d234637d0b15045e`).
Verified and privately backed up the previous catalog build. Removed the new
`applications/._Launcher.app` after checking its AppleDouble signature. Verified
executable access, byte equality and absence of duplicate entries before
ejection. Restore the saved executable to undo.

Eight input tests passed in both build modes. ARM simulation exercised both
themes, paging, power cancellation and centering with simulated menu sizes. The
owner confirmed that the revised layout and native menu positioning looked right
on PB740.

**Dynamic app menus.** Installed f57391e over `applications/Launcher.app` for
discovery in Applications and the reader chooser. Verified the previous footer
build and backed it up privately. Neither reader preference was present. Removed
the newly created `applications/._Launcher.app` after verifying its AppleDouble
signature. Checked installed bytes, executable access and absence of duplicate
app entries, then ejected. Restore the saved executable and move any new
`applications/launcher-poc/reader` preference to a private backup to undo.

ARM simulation covered discovery, paging, launch and a missing selection. Check
both menus and selection persistence on PB740. See
[ADR 0015](adr/0015-app-discovery.md).

**Footer trial.** Replaced only `applications/Launcher.app` with the
[footer build](adr/0014-launcher-footer.md) (SHA-256
`2e746c6888971bd1f82b38da519b4b6c322c89c88ca184e305cb951b4dd74872`). Verified
the sync build against its private backup before replacement. The reader
preference marker was absent. The first duplicate check caught a newly created
`applications/._Launcher.app`. Verified its AppleDouble signature and removed
it. Rechecked bytes, executable access and absence of duplicate app entries,
then ejected. Restore the saved executable and clear the new preference as
described in the ADR to undo.

Eight input tests passed in both build modes. ARM simulation exercised both
reader choices, firmware requests, cancellation and the sync guard. Verify
menus, library, settings, reader focus, saved choice and cancellation on
hardware. No physical power action tested.

**Launcher sync trial.** The owner confirmed that sync worked on PB740.
Individual error and cancellation scenarios remain unconfirmed. Installed
a9748ed to run Syncthing from Launcher and the stock Sync shortcut. Updated
`applications/Launcher.app`, `applications/sync.app` and the Kaft menus in
`applications/kaft/frontend/ui/kaft/{library,settings}.lua`. Removed
`applications/kaft/plugins/syncthing.koplugin/`. Preserved pairing, books and
the disabled Kaft startup marker. Verified the seven originals against a private
backup, compared all installed bytes, checked for duplicate app sidecars and
ejected. Use the
[backup to roll back](recovery.md#restore-the-kaft-sync-plugin).

Host tests and an ARM simulation passed. Check a real transfer with Wi-Fi
initially off, a cancellation with Wi-Fi on and the new book in the reopened
library. Stop sync before USB export. See [ADR 0013](adr/0013-launcher-sync.md).

**Wi-Fi feedback.** The owner confirmed that the Wi-Fi label and switch turned
Wi-Fi off. Tapping the connected network name showed no dialog. Installed
64d6c23 over `applications/Launcher.app` to make the name read-only and remove
the arrow. Verified the previous build and saved a private copy for rollback.
Compared installed bytes and ejected. Host tests and ARM simulation passed.
Hardware check pending. Restore the saved executable to undo.

**Wi-Fi trial.** The owner reported that the second screen build worked. The
second startup sample was 138 ms through FullUpdate. Backed up the matching
second executable privately. Installed 8fc1771 over `applications/Launcher.app`
for manual Wi-Fi control. Verified bytes and executable access, found no
duplicate app entries and ejected. The desktop wrapper and disabled startup
marker remain in place.

Nine host tests passed in both build modes. ARM simulation exercised switching,
a missing agent, duplicate taps and a simulated chooser. Verify actual network
selection, name display, return to Launcher and power off on PB740. Restore the
previous radio setting and the backed-up second executable to undo. See
[ADR 0012](adr/0012-wifi.md).

**Second standalone launcher build.** Updated only `applications/Launcher.app`
to d81174c for the status line, manual warmth and SMARTlight trial. Verified the
installed first build against the saved executable and backed it up privately
before replacement. The USB settings exposed saved brightness values but no live
warmth or automatic mode. The desktop wrapper matched and delayed Kaft launch
remained disabled. Compared the installed bytes, verified no duplicate app
sidecars and ejected.

Six host tests passed in both build modes. ARM simulation exercised manual and
scheduled warmth and fallback to the firmware dialog. Check the real schedule
state before adjusting warmth, then verify device readback, charging, wake and
Kaft focus. Restore the original light mode and saved executable to roll back.
See [ADR 0011](adr/0011-screen-light.md).

**Applications menu cleanup.** Verified AppleDouble signatures on
`applications/._Launcher.app`, `applications/._Kaft-Autostart.app` and
`applications/._kaft.app`. Backed up all three privately as the original app
names with an extra `.appledouble` suffix, compared bytes and removed only these
sidecars. Restore each backup to its original dot-underscore path to reverse.
All three executable files stayed byte-identical. No dot-underscore app entries
remained before ejection. The owner confirmed that the duplicate entries
disappeared after ejection. Check for new sidecars after future Mac transfers.

Kaft appears in both the General group and the pinned bar in the device
configuration. Both icon files exist. The observed menu omits all three pinned
apps from General. The first launcher timing sample was 138 ms from main through
the first FullUpdate call. Physical refresh and input readiness remain
unmeasured.

**First launcher test.** The owner confirmed startup, frontlight control, dark
theme and opening Kaft. The Applications screen also showed `@._Launcher`,
`@._kaft` and `@._Kaft-Autostart`. The first Launcher entry did nothing. Check
for AppleDouble metadata in `applications/` on the next USB connection. Verify
the file signatures and save copies privately before removing any sidecars. Keep
the actual apps. Startup timing, wake and duplicate launch suppression still
need hardware checks.

**Standalone launcher trial.** Installed `applications/Launcher.app` from
f04dc95, created `applications/launcher-poc/` for the theme marker and timing
log, and added the empty `system/kaft-autostart.disabled` flag to pause delayed
Kaft startup. All three paths were absent. Saved the baseline privately. No
existing files needed copying. The installed desktop wrapper matched the
repository. Home, USB mode and firmware book restoration remain unchanged.

Compared the 10,108-byte executable byte for byte, checked the empty flag and
ejected successfully. Hardware launch, foreground input, brightness, theme, wake
and visible startup time remain unverified. Follow the
[walkthrough](specs/launcher-poc.md). To roll back, restore the previous light
state and remove only the trial files and flag per the
[manifest](../launcher/README.md#first-install-and-rollback).

**Restart after USB.** At 11:16:07 the desktop started again. The wrapper logged
“already attempted this boot” and skipped Kaft. The owner saw no reader. The
earlier guard consumed the boot attempt even when Kaft was already running at
11:15:11. Reproduced that sequence on the Mac. With the new guard the second
request launched Kaft after the earlier process exited. Two overlapping requests
launched one copy.

Backed up and replaced only `system/bin/bookshelf.app`. ShellCheck and syntax
checks passed. Verified the transferred bytes and ejected. The owner confirmed
that Kaft appeared on the first USB disconnect test after this change. Restore
the wrapper from `c982011` to revert. [Decision](adr/0009-desktop-restart.md).

**One foreground launch confirmed on hardware.** The owner saw Kaft open. At
11:12:46 the desktop requested startup. The wrapper started Kaft at 11:12:54.
The book opened at 11:13:01. The focus request returned zero and InkView
reported the task active at 11:13:02. A later kill had no crash retry in the
log.

On the next startup Kaft opened a book at 11:14:59. The desktop request arrived
at 11:15:03. At 11:15:11 the wrapper detected the running instance and skipped a
duplicate launch. The logs do not establish which component started the earlier
instance. The empty Reading shelf case remains unverified. No device files
changed during this check.

**No fresh startup record.** The owner saw the desktop after restart. Both logs
still ended before the foreground fix. The installed wrapper matched the
previous commit. No evidence yet that the new focus code ran. A retained
temporary directory reproduced the missing log in simulation. The device cause
remains unknown.

Saved the previous `system/bin/bookshelf.app` privately, updated that file alone
and verified it after transfer. ShellCheck and simulations passed with and
without a kernel boot ID. Check for a dated desktop request after a full power
cycle. To revert, restore the wrapper from `933c760`.
[Decision](adr/0008-boot-marker.md).

**Foreground and shutdown fix.** The boot log confirmed the task manager was
ready and the wrapper started Kaft. The reader log confirmed book rendering
while the owner still saw the native desktop. The manual task had flags 0x80.
The boot task had flags 0. Both shutdown and USB export coincided with a killed
reader and the launcher's fallback code 42.

Backed up and updated `system/bin/bookshelf.app`, `applications/kaft.app` and
`applications/kaft/frontend/device/pocketbook/device.lua`. Compared all three
with staging. On macOS an isolated shell process killed by signal 9 exited with
137 without a crash restart. An ordinary failure still entered crash handling.
Simulated one activation request for an inactive boot task and none for manual
or already active tasks. Verify foreground, shutdown and USB on hardware.
[Decision](adr/0007-foreground.md) ·
[Rollback](recovery.md#undo-foreground-and-shutdown-changes).

**Autostart trial.** A restart again showed the native desktop. Added
`system/bin/bookshelf.app` and `applications/Kaft-Autostart.app` from
[optional/autostart](../optional/autostart/). Both paths were absent, so no
existing files needed copying. Compared both files byte for byte and ejected.
macOS also created a hidden AppleDouble file beside the wrapper.

ShellCheck and syntax checks passed. Simulated the stock launcher and reader on
macOS with shell stand-ins. Verified argument forwarding, one attempt, a failed
reader, toggling, missing reader, an existing reader process and an unavailable
task manager. On the first trial the owner saw a crash screen during shutdown or
restart. The visible log showed a book opened and then the process was killed.
On power-up the native desktop stayed visible for at least one minute. The photo
alone does not establish whether the boot wrapper ran.
[Decision](adr/0006-boot.md) · [Rollback](recovery.md#disable-autostart).

**Owner check after the shortcut change.** A restart showed the native desktop.
The owner launched Kaft there. Sleep and wake returned to the open reader. Cold
boot from an active Kaft book or library remains unverified. There is no
independent startup service.

**Native Syncthing screen.** The owner found the menu. The previous session log
recorded connections and file transfers. To keep status and cancellation inside
Kaft, replaced `applications/kaft/plugins/syncthing.koplugin/main.lua` and added
`session.lua` in the same folder. Saved the old main module privately. Verified
the two installed files against the rebuilt tree. The standalone button and
pairing remain unchanged.

On the Mac, simulated ten outcomes, navigation and cancellation. Ran the worker
with local stand-ins for the network agent and daemon. Confirm a real transfer
and Wi-Fi shutdown on the reader.
[Rollback](recovery.md#restore-the-kaft-sync-plugin) ·
[ADR 0005](adr/0005-native-sync.md).

**Shortcut icon.** The owner saw a broken icon and confirmed that Kaft opened.
The log shows a book opened. The launch trigger is unknown. Generated four
uncompressed 106 × 128 indexed BMPs from Kaft's bundled logo in
`applications/icons/`. Added normal and focused icon paths to
`system/config/desktop/view.json`. Verified the files and references. Check the
rendered result on hardware. Restore the private pre-icon view and move the four
added files out to undo this change.

**Resume change after the failed restart.** Installed
[patch 03](../patches/03-resume.patch) and `applications/kaft/resume.txt`.
Changed `system/config/desktop/view.json` and `apps.json` with
[desktop.py](../desktop.py). The bottom bar points to Kaft. KOReader remains in
Applications. A private backup holds the five previous files. The marker was
new. All six deployed files matched the staging copy. Five simulated startup
cases passed on the Mac. The native boot path remains unverified.
[Rollback](recovery.md#undo-resume-and-the-shortcut).

**Boot observation.** The owner restarted the reader after the default change.
PocketBook showed its desktop with the existing KOReader shortcut. The required
result is the most recently read book still in progress, or the Kaft library if
none qualifies. File associations alone did not guarantee this. See
[ADR 0002](adr/0002-native-launch.md).

**Default change.** Installed [patch 02](../patches/02-library.patch), the
Syncthing plugin in `applications/kaft/plugins/`, `system/bin/kaft.app` and
`system/config/extensions.cfg`. The table lists Kaft first for 18 formats.
Removed the test folder requirement. The library already pointed to
`/mnt/ext1/Books`. Preserved the native global settings and standalone Sync
button.

Backed up affected files privately before writing. Verified all ten deployed
files. Simulated the plugin subprocess, duplicate start and library refresh on
the Mac. The simulated run did not transfer books. [Recovery](recovery.md)
covers both mappings and application files.

**Trial.** Installed Kaft 1.2.6 under `applications/kaft/` with
`applications/kaft.app`, separate settings and three sample copies under
`KaftBooks/`. The owner confirmed it launched. A local backup contains KOReader
and selected launch settings. The book library was excluded.

### Hardware checks still needed

1. From PocketBook, open a book with Kaft and confirm KOReader remains available
   under Open with.
2. Press Home while reading and while a Kaft menu is open. Check whether the
   firmware delivers the key.
3. Use **+ → Sync with Syncthing**. Confirm that a new file arrives, the library
   refreshes and Wi-Fi turns off.
4. Cold boot with a book in progress. Repeat with no books in progress. Record
   the displayed screen for each case.

## 2026-10-28 · PB740 · historical setup

The original session configured KOReader, its format associations, desktop
shortcuts, cover export and a plugin for PocketBook progress. Syncthing replaced
Dropbox for book delivery. The reader receives files in `/mnt/ext1/Books`. The
original changes used `system/backup-2026-10-28/` on the device. Check that
backup before relying on it. Kaft does not inherit the KOReader plugins
automatically.
