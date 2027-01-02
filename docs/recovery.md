# Transfer and recovery

The USB volume `/Volumes/PB740` maps to `/mnt/ext1` on this reader. Wake it and
choose PC connection. If no volume appears, check `diskutil list external` and
`ioreg -p IOUSB` before assuming a filesystem error. The device runs
U740.6.8.4473.

## Before writing

1. Close Kaft and KOReader. Confirm the volume, current firmware and installed
   versions. Compare live files with the intended changes.
2. Save just the affected files outside the repository. Preserve their paths.
   Record absent files as additions. Verify each backup against its source.
3. Build on the Mac. Compare the output with the last deployed version. Transfer
   only the required differences. Avoid Finder's Replace operation on
   application folders.

## Transfer order

1. Install the separate `applications/kaft/` tree and `applications/kaft.app`.
   Preserve existing settings, history, dictionaries and metadata. Set
   **Settings → Library → Books folder** to `/mnt/ext1/Books`. For this
   installation `document_metadata_folder` is `dir`.
2. The shared Sync worker needs a paired installation at
   `applications/syncthing/`. The standalone button uses
   `applications/sync.app`. Preserve local pairing. The overlay contains the
   script for reference.
3. Install `system/bin/kaft.app`. Compare both format tables with the live
   `system/config/extensions.cfg`. Merge any unrelated mappings. Change
   associations last.
4. Compare each transferred file with its source. Use
   `diskutil eject /Volumes/PB740`. Run the hardware checks in the log.

## Undo the standalone KOReader removal

Use the private Mac backup with prefix `PB740-kaft-only-20270101-`. Verify the
files against `sha256.json`. Restore `applications/koreader/`, both KOReader app
files under `applications/`, the four KOReader icons under `applications/icons/`
and `system/bin/koreader.app`. Merge the saved KOReader entries into
`system/config/desktop/view.json` and `system/config/extensions.cfg`. This
restores Kaft as the first choice with KOReader available. Restore
`applications/Заставки.app` separately only if needed.

To undo Kaft export, revert the [cover settings](adr/0019-kaft-only.md) in
`applications/kaft/settings.reader.lua` using the saved copy. Preserve any newer
preferences. Restore the saved `system/logo/offlogo/cover.bmp` if needed. A
startup image already written by firmware can persist after export stops.

## Restore KOReader as default

Confirm that `applications/koreader.app` and `system/bin/koreader.app` still
exist. Compare the live format table with the saved dual-reader mapping or
[the Kaft mapping](../overlay/system/config/extensions.cfg). If identical,
restore [the previous table](../rollback/extensions.cfg) to
`system/config/extensions.cfg`. Otherwise restore only the matching rows. Verify
the file and open a book from the stock library after ejecting.

## Undo the Home and plugin changes

Restore the pre-default backup of `applications/kaft.app` and the two Lua files
named by [patch 02](../patches/02-library.patch). The trial launcher expects the
original `KaftBooks` folder. If it is gone, retain the current launcher. Move
`system/bin/kaft.app` to a private backup after restoring KOReader associations.
Keep the standalone Sync script.

Without the private backup, reverse patch 02 in a fresh build directory using
`patch -R -p1 -F 0 < /absolute/path/to/patches/02-library.patch`. Compare the
result before transfer. Never apply patches directly on the USB volume.

## Resume and desktop

Generate the two desktop files on the Mac with
`python3 desktop.py /Volumes/PB740/system/config/desktop build/desktop`. Use a
fresh destination. The source can have the KOReader or Kaft shortcut. Run
`./icons.sh build/kaft.XXXXXX` with the actual output path from the build. This
requires librsvg and ImageMagick 7. Transfer the four BMPs under
`applications/icons/` before the JSON files. Inspect the JSON changes before
transfer. Install the Kaft application and TXT association before changing the
desktop.

Launch Kaft once after ejecting. Power off from the library without exiting
Kaft. On boot the firmware should reopen the registered marker. Check the
Reading shelf selection and record the result. If the desktop appears, check the
last timestamps in `applications/kaft/crash.log` and the firmware setting for
opening the last book. Keep book paths private.

## Undo resume and the shortcut

Restore the two saved desktop files and the three files from patch 03.
Alternatively, reverse patch 03 in a fresh build before reversing patch 02. Move
`applications/kaft/resume.txt` to a private backup. Verify both shortcuts and
the previous Kaft behavior. To retain Kaft as default, leave the format table in
place.

## Restore the Kaft sync plugin

Stop the session and close both apps. Restore the private pre-migration copies
of `applications/Launcher.app`, `applications/sync.app`, the Kaft
`frontend/ui/kaft/library.lua` and `settings.lua` files and the entire
`applications/kaft/plugins/syncthing.koplugin/` folder. Compare each restored
file with its backup. Do not copy the Books folder or overwrite pairing data.
Eject and verify the Kaft menus.

## Disable autostart

Open **Applications → Kaft-Autostart** once to toggle the delayed launch. Read
the confirmation. The disabled state is an empty file named
`system/kaft-autostart.disabled`. This does not change PocketBook's own
last-book preference.

For full rollback over USB, compare `system/bin/bookshelf.app` with the
[installed wrapper](../optional/autostart/system/bin/bookshelf.app). If it still
matches, move it off the volume. Move `applications/Kaft-Autostart.app` off the
volume too. Both paths were absent before installation. Eject and restart. Leave
the firmware and other launchers alone.

For diagnosis, inspect `applications/kaft/boot.log` after reboot. A missing log
can indicate that the override never ran or could not write. The start line
confirms an attempt only. Compare the latest entry in Kaft's private crash log
with the observed screen. Verify USB access with a data cable. macOS may add
AppleDouble sidecars such as `._bookshelf.app`. Exclude them from transfers.

## Undo foreground and shutdown changes

Restore the three files from the private pre-focus backup. Alternatively reverse
patch 04 on a fresh local build and restore the autostart wrapper from commit
`e6b3fb6`. Copy the matching versions together. Reverse patch 04 before 03 when
rolling back further.

For diagnostics, check `applications/kaft/boot.log` for the launch attempt.
Check `applications/kaft/crash.log` for `Kaft boot focus request` and
`Kaft boot active`. A rendered book alone does not establish that it was
visible.

## One-shot Home trial

Run `./launcher/build.sh` and `sh launcher/test-home.sh` on the Mac. The second
command uses an isolated ARM Docker container. Check the installed wrapper
against [the previous version](../optional/autostart/system/bin/bookshelf.app).
Require the disabled Kaft startup flag and a working stock desktop. Back up the
current Launcher and wrapper privately. Stop on any unexpected file. Stage these
files relative to the USB volume and verify their bytes and executable access.

| Target | Source |
| --- | --- |
| applications/Launcher.app | build/launcher/Launcher.app |
| applications/launcher-poc/home.previous | Exact copy of system/bin/bookshelf.app |
| applications/launcher-poc/home.new | [Trial script](../launcher/home-once.sh) |

Eject and unplug. Check normal reader switching and task recovery before the
trial. Stop Syncthing. Open **Launcher → Настройки → Пробный запуск Launcher**.
Cancel first. To arm once, repeat and choose **Перезагрузить и попробовать**. Do
not disconnect power during restart. If the restart request fails, do not arm
again. Restart normally. A same-boot desktop restart consumes the trial and
returns to stock.

Wait 20 seconds. Check long Home for the task manager. Open Kaft and test Home,
then sleep and wake. Try the stock USB prompt with charging first. PC link can
end this trial. For an explicit exit use **Настройки → Вернуться в PocketBook**.
Verify the stock desktop on the next boot. The private
`applications/launcher-poc/home.log` records trial checkpoints. Keep it off Git.

If the UI is unavailable, restart using the physical power button. The original
wrapper is restored before Launcher runs. If USB works and the active override
still matches the trial script, restore the verified original wrapper from the
private backup. Verify matching bytes before ejection. To remove an unused
trial, restore the saved Launcher and move only the two matching staging files
off the device. Leave reader settings and the disabled Kaft startup flag intact.

## Persistent Home

With [0035](adr/0035-home-crash-loop.md), two unclean restarts less than a
minute apart leave PocketBook as Home. Check the private
`applications/launcher-poc/home.log` for “repeated Home failure”. Keep stock
active until the cause is understood. To retry over USB, back up and move the
empty `applications/launcher-poc/home.pending` directory off the device, eject
and reboot. Leave any intentional `home.disabled` in place unless explicitly
re-enabling Launcher.

For the [USB runtime experiment](adr/0024-home-usb-runtime.md), the
PB740-usb-runtime-20270101 backup contains the prior wrapper, executable and
empty disable flag. To undo, restore `applications/launcher-poc/home.disabled`
first, then the matching `system/bin/bookshelf.app` and
`applications/Launcher.app`. Verify and eject. Reboot to clear temporary files.
After a successful PC link, inspect `applications/launcher-poc/home.log` on the
following connection for events saved across the previous handoff.

Stop sync and open **Настройки → Рабочий стол PocketBook** in the
[handoff build](adr/0043-stock-handoff.md).

- **До перезагрузки** selects PocketBook until the next cold boot. Sleep
  and USB do not reset this choice.
- **Сделать основным** immediately confirms the change and creates
  `applications/launcher-poc/home.disabled`. To re-enable Launcher, open
  **Приложения → Launcher → Настройки → Сделать Launcher основным** and
  confirm the reboot. If the request fails after the change, reboot manually.
  If the option is missing, check the wrapper and guards over USB. Keep any
  crash guard in place until the cause is understood. For manual recovery,
  back up and move the empty disable file off the device, eject and reboot.

Both choices preserve the firmware startup preference. On the earlier build,
**Настройки → Вернуться в PocketBook** disables Launcher and requests a reboot.

If Launcher hangs during startup, restart with the power button. A pending
launch sends the next desktop request to PocketBook. The guard can clear
immediately after the first frame. A forced restart after that point does not
guarantee recovery. Use the menu or USB when available. Avoid interrupting any
storage transfer. A broken filesystem or a hang before the wrapper runs is
outside this mechanism.

With USB access, create an empty `applications/launcher-poc/home.disabled` to
select stock. For a full rollback, verify the live wrapper against
[home.sh](../launcher/home.sh). Restore `system/bin/bookshelf.app` first and
then `applications/Launcher.app` from the private PB740-home-20270101 backup.
Restore `applications/reboot.app` only if wanted. Keep
`system/kaft-autostart.disabled`. Verify and eject.

To reinstall, build Launcher, run the Home checks and back up the current files.
Install and verify the matching executable before copying
[home.sh](../launcher/home.sh) to `system/bin/bookshelf.app`. Check the cause of
any fallback before moving the disabled file and empty
`applications/launcher-poc/home.pending` directory off the device. Wait 20
seconds after each start. Test Home, PC link, safe eject, reconnect and a full
power cycle with sync stopped.
