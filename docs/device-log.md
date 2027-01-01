# Device log

## 2027-01-01 · PB740 · U740.6.8.4473

**Persistent Home installed.** Verified private backup of `applications/Launcher.app`, `system/bin/bookshelf.app`, its AppleDouble metadata and `applications/reboot.app`. Installed [persistent Home](adr/0020-persistent-home.md) in the first two paths and removed the separate reboot script. The Power menu requests reboot directly. Verified executable access, matching bytes and removal, then ejected. ARM simulation covered repeated startup, USB exit, missing services, missing frame, crash, cancellation and explicit stock recovery. Physical USB reconnect and cold boot still need confirmation. [Recovery](recovery.md#persistent-home).

**Cover export.** The owner saw the expected book cover. The file at `system/logo/offlogo/cover.bmp` was an 8-bit 1404 × 1872 BMP. This does not establish which image the firmware will show after the next book change.

**Kaft only.** Both firmware logo preferences read `@logo_none` before and after the change. Verified a private Mac backup against all 1,334 source files. Removed `applications/koreader/`, `applications/koreader.app`, `applications/koreader_default.app`, `system/bin/koreader.app`, `applications/Заставки.app` and the four BMPs in `applications/icons/` named `desktop_app_koreader`, `desktop_app_koreader_f`, `koreader_app` and `koreader_app_f`. Removed KOReader from `system/config/desktop/view.json` and all 18 rows of `system/config/extensions.cfg`. Enabled [Kaft BMP export](adr/0019-kaft-only.md) in `applications/kaft/settings.reader.lua`. Parsed staged settings with Lua, verified installed bytes and removals, then ejected. Books and existing logo images were untouched. Open a book with a cover and check the new BMP and subsequent cold boot on hardware. [Rollback](recovery.md#undo-the-standalone-koreader-removal).

**Cover logo trial.** Found both firmware logo settings on book cover mode. KOReader had cover export enabled and a JPEG payload at the configured BMP path. Its log reported failed startup image writes. Kaft had no enabled cover export setting. Saved verified private backups of `system/config/global.cfg`, `system/logo/bookcover`, `system/logo/offlogo/cover.bmp` and `applications/koreader/settings.reader.lua`. Changed only KOReader's `cover_image_enabled` to false and added `applications/Заставки.app`. Removed the two generated AppleDouble sidecars after signature checks. Compared bytes, verified executable access and ejected. No USB edit to firmware config or cached images.

Build with `sh optional/logos/build.sh` after the launcher SDK setup. The helper uses InkView to set both `bootlogo` and `offlogo` to `@logo_none` or restore `@cover_logo`. ARM simulation covered apply, restore, cancel and refusal on custom values. Run **Заставки → Убрать обе обложки** and verify shutdown and cold boot. Actual firmware support and any previously stored boot bitmap remain unverified. For rollback select **Вернуть обложки**, re-enable KOReader cover export if desired and move the helper off the device. Never overwrite newer unrelated settings.

**Sleep and wake confirmed.** The owner saw the firmware sleep overlay on Launcher, the power LED went out and waking returned to Launcher. No full-screen wallpaper appeared. The [PB740 manual, pp. 106–107 and 112](https://support.pocketbook-int.com/fw/740/u/6.8.4473/manual/cis/User_Manual_InkPad_3_RU.pdf#page=106) describes the wallpaper as a power-off image and lists separate lock and shutdown timers. No power draw measurement or device writes in this step.

**Sleep trial staged.** Updated `applications/Launcher.app` for [firmware sleep](adr/0018-sleep.md). Restaged `applications/launcher-poc/home.previous` and `applications/launcher-poc/home.new` for another optional one-shot boot. Verified private backups of Launcher and `system/bin/bookshelf.app`. Left the active wrapper unchanged. Removed three new AppleDouble files after checking signatures, verified bytes and executable access and ejected. ARM simulation confirmed a single lock request, power cancellation and Home recovery. Verify wake on hardware. [Restore the previous Launcher and move the staged files off the device](recovery.md#one-shot-home-trial) to undo.

**Second Home trial.** The owner confirmed that Launcher appeared at boot, long Home opened the task manager and short Home returned from Kaft to Launcher. Choosing shutdown and switching the device on again restored the stock desktop. The log confirmed the task manager and the live wrapper matched the original. Sleep and wake remain unverified.

**First Home trial and repeat staging.** The trial logged a service request 14 seconds after arming and found the task manager 15 seconds later. The owner reported PC link and the Mac mounted the PB740 volume. The original `system/bin/bookshelf.app` matched both the private backup and repository. Both trial files had been consumed. This confirms file restoration. Check the visible stock desktop separately.

Saved the current Launcher, wrapper and two timing and trial logs privately. Restaged only `applications/launcher-poc/home.previous` and `applications/launcher-poc/home.new` for the Home and sleep checks. Removed their newly generated AppleDouble sidecars after signature checks. Verified both files, executable access and unchanged desktop wrapper, then ejected. No trial armed from the Mac. [Rollback](recovery.md#one-shot-home-trial).

**One-shot Home trial staged, not armed.** Installed 19b528d over `applications/Launcher.app`. Added `applications/launcher-poc/home.previous` (verified desktop wrapper) and `applications/launcher-poc/home.new` (trial script). Both paths were absent. Confirmed `system/bin/bookshelf.app` stayed byte-identical to the previous wrapper and Kaft delayed startup was disabled. Saved a verified private snapshot of launcher and desktop files before writing. Removed the three new AppleDouble sidecars after signature checks. Compared bytes, checked executable access and ejected. See [decision](adr/0017-one-shot-home.md) and [rollback](recovery.md#one-shot-home-trial).

Seven previous standalone startup samples across builds measured 138, 138, 163, 179, 163, 152 and 167 ms through the first FullUpdate return. Maximum 179 ms. Physical input readiness remains unmeasured.

Initial ARM simulation refused a generated non-executable script. Staged an executable script instead. ARM simulation then covered cancellation, wrapper mismatch, same-boot restart, first-frame failure, missing task manager, service request and a crash before initialization. Removing restoration from a disposable script copy made the rollback test fail. Hardware trial pending. Check the task manager, Home from Kaft, USB and stock recovery before considering a persistent change.

**Layout and menu trial.** Owner photos confirmed app discovery and showed crowded lower controls and off-center firmware menus. Installed the [layout build](adr/0016-native-menu-layout.md) over `applications/Launcher.app` (SHA-256 `24067581beebcd78ff4d3d0cc48d6ad50b6d65366b5d1888d234637d0b15045e`). Verified and privately backed up the previous catalog build. Removed the new `applications/._Launcher.app` after checking its AppleDouble signature. Verified executable access, byte equality and absence of duplicate entries before ejection. Restore the saved executable to undo.

Eight input tests passed in both build modes. ARM simulation exercised both themes, paging, power cancellation and centering with simulated menu sizes. The owner confirmed that the revised layout and native menu positioning looked right on PB740.

**Dynamic app menus.** Installed f57391e over `applications/Launcher.app` for discovery in Applications and the reader chooser. Verified the previous footer build and backed it up privately. Neither reader preference was present. Removed the newly created `applications/._Launcher.app` after verifying its AppleDouble signature. Checked installed bytes, executable access and absence of duplicate app entries, then ejected. Restore the saved executable and move any new `applications/launcher-poc/reader` preference to a private backup to undo.

ARM simulation covered discovery, paging, launch and a missing selection. Check both menus and selection persistence on PB740. See [ADR 0015](adr/0015-app-discovery.md).

**Footer trial.** Replaced only `applications/Launcher.app` with the [footer build](adr/0014-launcher-footer.md) (SHA-256 `2e746c6888971bd1f82b38da519b4b6c322c89c88ca184e305cb951b4dd74872`). Verified the sync build against its private backup before replacement. The reader preference marker was absent. The first duplicate check caught a newly created `applications/._Launcher.app`. Verified its AppleDouble signature and removed it. Rechecked bytes, executable access and absence of duplicate app entries, then ejected. Restore the saved executable and clear the new preference as described in the ADR to undo.

Eight input tests passed in both build modes. ARM simulation exercised both reader choices, firmware requests, cancellation and the sync guard. Verify menus, library, settings, reader focus, saved choice and cancellation on hardware. No physical power action tested.

**Launcher sync trial.** The owner confirmed that sync worked on PB740. Individual error and cancellation scenarios remain unconfirmed. Installed a9748ed to run Syncthing from Launcher and the stock Sync shortcut. Updated `applications/Launcher.app`, `applications/sync.app` and the Kaft menus in `applications/kaft/frontend/ui/kaft/{library,settings}.lua`. Removed `applications/kaft/plugins/syncthing.koplugin/`. Preserved pairing, books and the disabled Kaft startup marker. Verified the seven originals against a private backup, compared all installed bytes, checked for duplicate app sidecars and ejected. Use the [backup to roll back](recovery.md#restore-the-kaft-sync-plugin).

Host tests and an ARM simulation passed. Check a real transfer with Wi-Fi initially off, a cancellation with Wi-Fi on and the new book in the reopened library. Stop sync before USB export. See [ADR 0013](adr/0013-launcher-sync.md).

**Wi-Fi feedback.** The owner confirmed that the Wi-Fi label and switch turned Wi-Fi off. Tapping the connected network name showed no dialog. Installed 64d6c23 over `applications/Launcher.app` to make the name read-only and remove the arrow. Verified the previous build and saved a private copy for rollback. Compared installed bytes and ejected. Host tests and ARM simulation passed. Hardware check pending. Restore the saved executable to undo.

**Wi-Fi trial.** The owner reported that the second screen build worked. The second startup sample was 138 ms through FullUpdate. Backed up the matching second executable privately. Installed 8fc1771 over `applications/Launcher.app` for manual Wi-Fi control. Verified bytes and executable access, found no duplicate app entries and ejected. The desktop wrapper and disabled startup marker remain in place.

Nine host tests passed in both build modes. ARM simulation exercised switching, a missing agent, duplicate taps and a simulated chooser. Verify actual network selection, name display, return to Launcher and power off on PB740. Restore the previous radio setting and the backed-up second executable to undo. See [ADR 0012](adr/0012-wifi.md).

**Second standalone launcher build.** Updated only `applications/Launcher.app` to d81174c for the status line, manual warmth and SMARTlight trial. Verified the installed first build against the saved executable and backed it up privately before replacement. The USB settings exposed saved brightness values but no live warmth or automatic mode. The desktop wrapper matched and delayed Kaft launch remained disabled. Compared the installed bytes, verified no duplicate app sidecars and ejected.

Six host tests passed in both build modes. ARM simulation exercised manual and scheduled warmth and fallback to the firmware dialog. Check the real schedule state before adjusting warmth, then verify device readback, charging, wake and Kaft focus. Restore the original light mode and saved executable to roll back. See [ADR 0011](adr/0011-screen-light.md).

**Applications menu cleanup.** Verified AppleDouble signatures on `applications/._Launcher.app`, `applications/._Kaft-Autostart.app` and `applications/._kaft.app`. Backed up all three privately as the original app names with an extra `.appledouble` suffix, compared bytes and removed only these sidecars. Restore each backup to its original dot-underscore path to reverse. All three executable files stayed byte-identical. No dot-underscore app entries remained before ejection. The owner confirmed that the duplicate entries disappeared after ejection. Check for new sidecars after future Mac transfers.

Kaft appears in both the General group and the pinned bar in the device configuration. Both icon files exist. The observed menu omits all three pinned apps from General. The first launcher timing sample was 138 ms from main through the first FullUpdate call. Physical refresh and input readiness remain unmeasured.

**First launcher test.** The owner confirmed startup, frontlight control, dark theme and opening Kaft. The Applications screen also showed `@._Launcher`, `@._kaft` and `@._Kaft-Autostart`. The first Launcher entry did nothing. Check for AppleDouble metadata in `applications/` on the next USB connection. Verify the file signatures and save copies privately before removing any sidecars. Keep the actual apps. Startup timing, wake and duplicate launch suppression still need hardware checks.

**Standalone launcher trial.** Installed `applications/Launcher.app` from f04dc95, created `applications/launcher-poc/` for the theme marker and timing log, and added the empty `system/kaft-autostart.disabled` flag to pause delayed Kaft startup. All three paths were absent. Saved the baseline privately. No existing files needed copying. The installed desktop wrapper matched the repository. Home, USB mode and firmware book restoration remain unchanged.

Compared the 10,108-byte executable byte for byte, checked the empty flag and ejected successfully. Hardware launch, foreground input, brightness, theme, wake and visible startup time remain unverified. Follow the [walkthrough](specs/launcher-poc.md). To roll back, restore the previous light state and remove only the trial files and flag per the [manifest](../launcher/README.md#first-install-and-rollback).

**Restart after USB.** At 11:16:07 the desktop started again. The wrapper logged “already attempted this boot” and skipped Kaft. The owner saw no reader. The earlier guard consumed the boot attempt even when Kaft was already running at 11:15:11. Reproduced that sequence on the Mac. With the new guard the second request launched Kaft after the earlier process exited. Two overlapping requests launched one copy.

Backed up and replaced only `system/bin/bookshelf.app`. ShellCheck and syntax checks passed. Verified the transferred bytes and ejected. The owner confirmed that Kaft appeared on the first USB disconnect test after this change. Restore the wrapper from `c982011` to revert. [Decision](adr/0009-desktop-restart.md).

**One foreground launch confirmed on hardware.** The owner saw Kaft open. At 11:12:46 the desktop requested startup. The wrapper started Kaft at 11:12:54. The book opened at 11:13:01. The focus request returned zero and InkView reported the task active at 11:13:02. A later kill had no crash retry in the log.

On the next startup Kaft opened a book at 11:14:59. The desktop request arrived at 11:15:03. At 11:15:11 the wrapper detected the running instance and skipped a duplicate launch. The logs do not establish which component started the earlier instance. The empty Reading shelf case remains unverified. No device files changed during this check.

**No fresh startup record.** The owner saw the desktop after restart. Both logs still ended before the foreground fix. The installed wrapper matched the previous commit. No evidence yet that the new focus code ran. A retained temporary directory reproduced the missing log in simulation. The device cause remains unknown.

Saved the previous `system/bin/bookshelf.app` privately, updated that file alone and verified it after transfer. ShellCheck and simulations passed with and without a kernel boot ID. Check for a dated desktop request after a full power cycle. To revert, restore the wrapper from `933c760`. [Decision](adr/0008-boot-marker.md).

**Foreground and shutdown fix.** The boot log confirmed the task manager was ready and the wrapper started Kaft. The reader log confirmed book rendering while the owner still saw the native desktop. The manual task had flags 0x80. The boot task had flags 0. Both shutdown and USB export coincided with a killed reader and the launcher's fallback code 42.

Backed up and updated `system/bin/bookshelf.app`, `applications/kaft.app` and `applications/kaft/frontend/device/pocketbook/device.lua`. Compared all three with staging. On macOS an isolated shell process killed by signal 9 exited with 137 without a crash restart. An ordinary failure still entered crash handling. Simulated one activation request for an inactive boot task and none for manual or already active tasks. Verify foreground, shutdown and USB on hardware. [Decision](adr/0007-foreground.md) · [Rollback](recovery.md#undo-foreground-and-shutdown-changes).

**Autostart trial.** A restart again showed the native desktop. Added `system/bin/bookshelf.app` and `applications/Kaft-Autostart.app` from [optional/autostart](../optional/autostart/). Both paths were absent, so no existing files needed copying. Compared both files byte for byte and ejected. macOS also created a hidden AppleDouble file beside the wrapper.

ShellCheck and syntax checks passed. Simulated the stock launcher and reader on macOS with shell stand-ins. Verified argument forwarding, one attempt, a failed reader, toggling, missing reader, an existing reader process and an unavailable task manager. On the first trial the owner saw a crash screen during shutdown or restart. The visible log showed a book opened and then the process was killed. On power-up the native desktop stayed visible for at least one minute. The photo alone does not establish whether the boot wrapper ran. [Decision](adr/0006-boot.md) · [Rollback](recovery.md#disable-autostart).

**Owner check after the shortcut change.** A restart showed the native desktop. The owner launched Kaft there. Sleep and wake returned to the open reader. Cold boot from an active Kaft book or library remains unverified. There is no independent startup service.

**Native Syncthing screen.** The owner found the menu. The previous session log recorded connections and file transfers. To keep status and cancellation inside Kaft, replaced `applications/kaft/plugins/syncthing.koplugin/main.lua` and added `session.lua` in the same folder. Saved the old main module privately. Verified the two installed files against the rebuilt tree. The standalone button and pairing remain unchanged.

On the Mac, simulated ten outcomes, navigation and cancellation. Ran the worker with local stand-ins for the network agent and daemon. Confirm a real transfer and Wi-Fi shutdown on the reader. [Rollback](recovery.md#replace-the-sync-plugin) · [ADR 0005](adr/0005-native-sync.md).

**Shortcut icon.** The owner saw a broken icon and confirmed that Kaft opened. The log shows a book opened. The launch trigger is unknown. Generated four uncompressed 106 × 128 indexed BMPs from Kaft's bundled logo in `applications/icons/`. Added normal and focused icon paths to `system/config/desktop/view.json`. Verified the files and references. Check the rendered result on hardware. Restore the private pre-icon view and move the four added files out to undo this change.

**Resume change after the failed restart.** Installed [patch 03](../patches/03-resume.patch) and `applications/kaft/resume.txt`. Changed `system/config/desktop/view.json` and `apps.json` with [desktop.py](../desktop.py). The bottom bar points to Kaft. KOReader remains in Applications. A private backup holds the five previous files. The marker was new. All six deployed files matched the staging copy. Five simulated startup cases passed on the Mac. The native boot path remains unverified. [Rollback](recovery.md#undo-resume-and-the-shortcut).

**Boot observation.** The owner restarted the reader after the default change. PocketBook showed its desktop with the existing KOReader shortcut. The required result is the most recently read book still in progress, or the Kaft library if none qualifies. File associations alone did not guarantee this. See [ADR 0002](adr/0002-native-launch.md).

**Default change.** Installed [patch 02](../patches/02-library.patch), the Syncthing plugin in `applications/kaft/plugins/`, `system/bin/kaft.app` and `system/config/extensions.cfg`. The table lists Kaft first for 18 formats. Removed the test folder requirement. The library already pointed to `/mnt/ext1/Books`. Preserved the native global settings and standalone Sync button.

Backed up affected files privately before writing. Verified all ten deployed files. Simulated the plugin subprocess, duplicate start and library refresh on the Mac. The simulated run did not transfer books. [Recovery](recovery.md) covers both mappings and application files.

**Trial.** Installed Kaft 1.2.6 under `applications/kaft/` with `applications/kaft.app`, separate settings and three sample copies under `KaftBooks/`. The owner confirmed it launched. A local backup contains KOReader and selected launch settings. The book library was excluded.

### Hardware checks still needed

1. From PocketBook, open a book with Kaft and confirm KOReader remains available under Open with.
2. Press Home while reading and while a Kaft menu is open. Check whether the firmware delivers the key.
3. Use **+ → Sync with Syncthing**. Confirm that a new file arrives, the library refreshes and Wi-Fi turns off.
4. Cold boot with a book in progress. Repeat with no books in progress. Record the displayed screen for each case.

## 2026-10-28 · PB740 · historical setup

The original session configured KOReader, its format associations, desktop shortcuts, cover export and a plugin for PocketBook progress. Syncthing replaced Dropbox for book delivery. The reader receives files in `/mnt/ext1/Books`. The original changes used `system/backup-2026-10-28/` on the device. Check that backup before relying on it. Kaft does not inherit the KOReader plugins automatically.
