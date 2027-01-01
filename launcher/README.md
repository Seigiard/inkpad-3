# Standalone InkPad 3 launcher

Local prototype for PB740 U740.6.8.4473 in portrait, 1404 × 1872. See the [walkthrough](../docs/specs/launcher-poc.md) and [decision](../docs/adr/0010-launcher-poc.md). Hardware behavior is unverified.

## Build on macOS

Run from the repository root with Python 3, pip, curl and shasum. The script downloads the SDK files listed in [sdk.sha256](sdk.sha256) from PocketBook SDK 6.5 and checks each digest. It installs Zig 0.15.2 under the ignored build directory. To reuse an existing copy, export ZIG with the absolute path to its executable.

```sh
./launcher/build.sh
build/launcher/tools/ziglang/zig test launcher/controls.zig
build/launcher/tools/ziglang/zig test launcher/controls.zig -O ReleaseSmall
```

Only copy the ARM executable. The firmware supplies the runtime libraries. The test binary runs on the host.

## First install and rollback

1. Follow [device instructions](../CLAUDE.md). Record the original light level, on/off state and USB mode. Confirm that PC link works. Check the mounted model and firmware and compare the current wrapper with [bookshelf.app](../optional/autostart/system/bin/bookshelf.app). Stop on a mismatch. Check that the Kaft launcher is installed.
2. Check both new paths below for collisions. Stop if either exists. Record whether the disable flag exists. Preserve any existing flag untouched. Keep this record and backups private.
3. If the flag was absent, create an empty file at its path. Create the private directory below. Copy the executable with macOS metadata disabled. Compare it with the build using cmp. Eject before testing.
4. Open Launcher in Applications. Use the task manager to return from Kaft. Follow the walkthrough and record actual results in the [device log](../docs/device-log.md).
5. To undo, restore the original light state, close the app and reconnect. Verify the executable against the installed build. Remove only the trial executable and the two known private files if created. Remove the directory only if empty. Remove the disable flag only if this trial created it and it is still empty. Eject and restore the original USB mode if changed. Verify the desktop and previous startup behavior.

| Relative device path | Ownership |
| --- | --- |
| applications/Launcher.app | New file from build/launcher/Launcher.app |
| applications/launcher-poc/ | New private directory |
| applications/launcher-poc/night | Empty marker while the dark theme is selected |
| applications/launcher-poc/starts.log | One duration per process, from main to return of the first portrait FullUpdate call |
| system/kaft-autostart.disabled | Existing wrapper switch, create only if absent |

The log excludes firmware startup, time to load the executable and physical panel completion. Use video and a tap to verify visible readiness. The app reads the clock on redraw and never wakes the device for a clock update. Brightness changes on release. The last nonzero level is remembered in memory. If the firmware provides no previous intensity, switching on uses 25%. The app does not set warmth or schedules.
