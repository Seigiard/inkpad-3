# 0038 Test USB cancellation with two local Syncthing peers

2027-01-02. Temporary PB740 diagnostic for [0037](0037-sync-ownership.md).

An interrupted transfer to the live library could affect books. Use two
disposable Syncthing identities on loopback with discovery, relays, NAT,
reporting and the GUI disabled. Copy the executable into a private directory in
/tmp. Transfer 4 MiB of random data at 64 KiB/s. Use the existing Launcher,
lock, cancellation checks and child cleanup. The sender takes the place of the
network helper. No external peer or Wi-Fi is required. This tests cancellation
during actual transfer. It cannot establish when firmware unmounts storage or
how disk writes behave on USB export.

Copy only the installed Syncthing executable to build/launcher/sync-device-bin.
Run sh optional/usb-sync/check.sh from the repository root. It builds the
diagnostic worker, checks the assembled shell script, observes partial file
growth in an offline ARM container and checks shutdown after the USB marker.
The loopback shell fragment depends on variables defined by the worker.

Back up applications/sync.app and temporarily replace it with
build/launcher/usb-test.app. Verify bytes and eject. Unplug, start sync from
Home and connect USB during «Получение книг…». After mounting, eject and
disconnect again without reboot. Home copies the RAM trace to
applications/launcher-poc/home.log on startup. Reconnect and verify partial
file creation, USB request, both waits and lock release. Treat timeouts or
missing evidence as inconclusive. Restore the verified backup of
applications/sync.app before normal sync. A reboot clears leftover temporary
files but does not restore the script.

## PB740 profile generation failure

The device returned exit code 1 from Syncthing generate for the sender before
either peer ran. The original stderr was discarded. Generate both disposable
identities with the same executable in an offline ARM container during the
build. Embed only their test credentials, IDs and configuration version in the
ignored diagnostic worker. Never publish this generated file or use the
identities for ordinary sync. Both peers still run on the reader. Restore the
regular worker after testing. The diagnostic logs a category for recognized
peer startup errors without saving raw output.

## Distinguish probe timeout from production timeout

Launcher displays a duration-neutral timeout because the test allows 90 seconds
and the regular worker allows 30 minutes. The test clock starts after the
receiver spawns. Sample loopback flags and classify each peer's log after ten
seconds and when a partial file appears. On timeout, record elapsed seconds,
partial file observation and peer categories if no USB cancellation marker
exists. Missing log patterns are inconclusive. Keep peer IDs and raw logs
private.

## PB740 result

On firmware U740.6.8.4473 both peers reported no-address. The loopback flags
were 0x8 (IFF_LOOPBACK without IFF_UP). The probe never observed a partial
file. USB triggered cancellation during peer wait. The trace confirmed the
receiver wait but ended before confirmation of sender exit or lock release. Do
not repeat this test under the same network conditions. A transfer test needs a
working route between disposable peers.
