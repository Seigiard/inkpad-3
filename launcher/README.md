# InkPad 3 launcher

PB740 U740.6.8.4473, portrait, 1404 × 1872. See the [current plan](../docs/specs/minimal-launcher.md#next-steps),
[hardware results](../docs/device-log.md) and [original standalone trial](../docs/specs/launcher-poc.md).

## Build on macOS

Run from the repository root with Python 3, pip, curl and shasum. The script
downloads the SDK files listed in [sdk.sha256](sdk.sha256) from PocketBook SDK
6.5 and checks each digest. It installs Zig 0.15.2 under the ignored build
directory. To reuse an existing copy, export ZIG with the absolute path to its
executable.

```sh
./launcher/build.sh
build/launcher/tools/ziglang/zig test launcher/state.zig
build/launcher/tools/ziglang/zig test launcher/state.zig -O ReleaseSmall
build/launcher/tools/ziglang/zig test launcher/controls.zig
build/launcher/tools/ziglang/zig test launcher/controls.zig -O ReleaseSmall
build/launcher/tools/ziglang/zig test launcher/radio.zig
build/launcher/tools/ziglang/zig test launcher/radio.zig -O ReleaseSmall
```

Only copy the ARM executable. The firmware supplies the runtime libraries. The
test binary runs on the host.

## First install and rollback

1. Follow [device instructions](../CLAUDE.md). Record the original light level,
   on/off state and USB mode. Confirm that PC link works. Check the mounted
   model and firmware and compare the current wrapper with
   [bookshelf.app](../optional/autostart/system/bin/bookshelf.app). Stop on a
   mismatch. Check that the Kaft launcher is installed.
2. Check both new paths below for collisions. Stop if either exists. Record
   whether the disable flag exists. Preserve any existing flag untouched. Keep
   this record and backups private.
3. If the flag was absent, create an empty file at its path. Create the private
   directory below. Copy the executable with macOS metadata disabled. Compare it
   with the build using cmp. Eject before testing.
4. Open Launcher in Applications. Use the task manager to return from Kaft.
   Follow the walkthrough and record actual results in the
   [device log](../docs/device-log.md).
5. To undo, restore the original light state, close the app and reconnect.
   Verify the executable against the installed build. Remove only the trial
   executable and the two known private files if created. Remove the directory
   only if empty. Remove the disable flag only if this trial created it and it
   is still empty. Eject and restore the original USB mode if changed. Verify
   the desktop and previous startup behavior.

| Relative device path | Ownership |
| --- | --- |
| applications/Launcher.app | New file from build/launcher/Launcher.app |
| applications/launcher-poc/ | New private directory |
| applications/launcher-poc/night | Empty marker while the dark theme is selected |
| applications/launcher-poc/starts.log | One duration per process, from main to return of the first portrait FullUpdate call |
| system/kaft-autostart.disabled | Existing wrapper switch, create only if absent |

The log excludes firmware startup, time to load the executable and physical
panel completion. Use video and a tap to verify visible readiness. The app
refreshes the status line on redraw and with a weak minute timer while visible.
Brightness changes on release. The last nonzero level is remembered in memory.
If the firmware provides no previous intensity, switching on uses 25%. The
second build adjusts warmth and enables or disables the firmware schedule. It
does not edit the schedule itself.

## Upgrade from the first trial

1. Confirm PB740 U740.6.8.4473, the private directory, the disabled startup flag
   and the stock desktop handoff. Record the current light state, brightness,
   warmth and automatic setting before testing.
2. Compare the installed executable with the first build (SHA-256
   `fba56150890b7daa2ec3be1815b9f9ca9fc0843b0ccfeeaf65c3d92680288ecb`). Stop on
   a mismatch. Back it up privately and verify the backup.
3. Replace only `applications/Launcher.app`. Compare bytes, check for
   AppleDouble duplicates and eject. Preserve the existing theme, logs and
   startup flag.
4. Check the clock, Russian date, charging indicator and internal free space.
   Compare warmth and automatic mode with the firmware panel. During automatic
   control, check that only brightness responds. Disable automatic control and
   try the warmth slider again. Check both themes, sleep, wake and return from
   Kaft.
5. For rollback, restore the original light settings and the saved executable.
   Verify the bytes and eject. Record each device write in the device log.
