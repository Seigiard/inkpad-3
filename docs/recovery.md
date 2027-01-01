# Transfer and recovery

The USB volume `/Volumes/PB740` maps to `/mnt/ext1` on this reader. Wake it and choose PC connection. If no volume appears, check `diskutil list external` and `ioreg -p IOUSB` before assuming a filesystem error. The device runs U740.6.8.4473.

## Before writing

1. Close Kaft and KOReader. Confirm the volume, current firmware and installed versions. Compare live files with the intended changes.
2. Save just the affected files outside the repository. Preserve their paths. Record absent files as additions. Verify each backup against its source.
3. Build on the Mac. Compare the output with the last deployed version. Transfer only the required differences. Avoid Finder's Replace operation on application folders.

## Transfer order

1. Install the separate `applications/kaft/` tree and `applications/kaft.app`. Preserve existing settings, history, dictionaries and metadata. Set **Settings → Library → Books folder** to `/mnt/ext1/Books`. For this installation `document_metadata_folder` is `dir`.
2. The sync plugin needs a paired installation at `applications/syncthing/`. The standalone button uses `applications/sync.app`. Preserve local pairing. The overlay contains the script for reference.
3. Install `system/bin/kaft.app`. Compare both format tables with the live `system/config/extensions.cfg`. Merge any unrelated mappings. Change associations last.
4. Compare each transferred file with its source. Use `diskutil eject /Volumes/PB740`. Run the hardware checks in the log.

## Restore KOReader as default

Confirm that `applications/koreader.app` and `system/bin/koreader.app` still exist. Compare the live format table with [the Kaft mapping](../overlay/system/config/extensions.cfg). If identical, restore [the previous table](../rollback/extensions.cfg) to `system/config/extensions.cfg`. Otherwise restore only the matching rows. Verify the file and open a book from the stock library after ejecting.

## Undo the Home and plugin changes

Restore the pre-default backup of `applications/kaft.app` and the five Lua files named by [patch 02](../patches/02-library.patch). The trial launcher expects the original `KaftBooks` folder. If it is gone, retain the current launcher. Move the added `applications/kaft/plugins/syncthing.koplugin/` and `system/bin/kaft.app` to a private backup after restoring KOReader associations. Keep the standalone Sync script.

Without the private backup, reverse patch 02 in a fresh build directory using `patch -R -p1 -F 0 < /absolute/path/to/patches/02-library.patch`. Compare the result before transfer. Never apply patches directly on the USB volume.

## Resume and desktop

Generate the two desktop files on the Mac with `python3 desktop.py /Volumes/PB740/system/config/desktop build/desktop`. Use a fresh destination. The source can have the KOReader or Kaft shortcut. Run `./icons.sh build/kaft.XXXXXX` with the actual output path from the build. This requires librsvg and ImageMagick 7. Transfer the four BMPs under `applications/icons/` before the JSON files. Inspect the JSON changes before transfer. Install the Kaft application and TXT association before changing the desktop.

Launch Kaft once after ejecting. Power off from the library without exiting Kaft. On boot the firmware should reopen the registered marker. Check the Reading shelf selection and record the result. If the desktop appears, check the last timestamps in `applications/kaft/crash.log` and the firmware setting for opening the last book. Keep book paths private.

## Undo resume and the shortcut

Restore the two saved desktop files and the three files from patch 03. Alternatively, reverse patch 03 in a fresh build before reversing patch 02. Move `applications/kaft/resume.txt` to a private backup. Verify both shortcuts and the previous Kaft behavior. To retain Kaft as default, leave the format table in place.

## Replace the sync plugin

Exit Kaft. Back up `applications/kaft/plugins/syncthing.koplugin/main.lua` and any existing `session.lua`. Copy the plugin from the overlay, with `session.lua` first and `main.lua` last. The paired Syncthing directory and standalone script stay in place.

After ejecting, start a sync from the library. Leave and reopen the screen, cancel once and check that Wi-Fi turns off. Repeat with one new book and check the library. Keep `applications/syncthing/kaft-sync.log` private.

Restore the two saved files to roll back. If the previous version had no session module, move the added file out. The original wrapper is also available in commit `8fc94f1`.

## Disable autostart

Open **Applications → Kaft-Autostart** once to toggle the delayed launch. Read the confirmation. The disabled state is an empty file named `system/kaft-autostart.disabled`. This does not change PocketBook's own last-book preference.

For full rollback over USB, compare `system/bin/bookshelf.app` with the [installed wrapper](../optional/autostart/system/bin/bookshelf.app). If it still matches, move it off the volume. Move `applications/Kaft-Autostart.app` off the volume too. Both paths were absent before installation. Eject and restart. Leave the firmware and other launchers alone.

For diagnosis, inspect `applications/kaft/boot.log` after reboot. A missing log can indicate that the override never ran or could not write. The start line confirms an attempt only. Compare the latest entry in Kaft's private crash log with the observed screen. Verify USB access with a data cable. macOS may add AppleDouble sidecars such as `._bookshelf.app`. Exclude them from transfers.

## Undo foreground and shutdown changes

Restore the three files from the private pre-focus backup. Alternatively reverse patch 04 on a fresh local build and restore the autostart wrapper from commit `e6b3fb6`. Copy the matching versions together. Reverse patch 04 before 03 when rolling back further.

For diagnostics, check `applications/kaft/boot.log` for the launch attempt. Check `applications/kaft/crash.log` for `Kaft boot focus request` and `Kaft boot active`. A rendered book alone does not establish that it was visible.
