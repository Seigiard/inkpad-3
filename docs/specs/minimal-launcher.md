# Minimal launcher for PocketBook InkPad 3

**Status** · PB740 implementation and acceptance plan · 2027-01-02

**Target** · PB740, firmware U740.6.8.4473, 1404 × 1872 monochrome E Ink,
portrait

The owner can open the selected reader with one tap, manage the device and sync
books from one screen. Changing readers must leave the launcher, book folder and
Syncthing pairing intact.

This document describes intended behavior. See the
[device log](../device-log.md) for what has actually run on hardware.

## Next steps

1. **Kaft task reuse and recovery.** Adapt the [temporary process sampler](../../optional/memory/README.md)
   to sample around each launch. Compare PID and start tick after a cold start,
   a double tap and repeated Home returns. Check for overlapping instances and
   verify page turns. With isolated settings and a disposable book, simulate
   an unexpected exit. Check Home, relaunch and USB. Change the retry or
   chooser only if this test exposes a problem.
2. **USB during sync.** [The RAM transfer](../adr/0039-usb-wifi.md) confirmed
   cancellation. With disposable data, check whether writes stop before PC
   access, the lock clears and Wi-Fi returns to its initial state. Cover ask,
   charge only and PC link from Launcher, Kaft and active sync. Verify a
   complete file by content after a normal transfer.
3. **Timing and panel checks.** Run the [four timing measurements](#performance-and-scope)
   five times each. Verify visible readiness with an early tap. Check both
   themes, touch boundaries and stale digits after changing brightness from
   100% to 5%.

Use the [acceptance matrix](#acceptance-on-pb740) for regression testing.
The [device log](../device-log.md) records results in reverse chronological order.

## One screen

Use Russian labels, high contrast and large touch targets. Fit the layout
without scrolling or pagination. Reserve dialogs for choosing a network,
changing settings, confirming a power action or recovering from an error.

| Position | Content | Interaction |
| --- | --- | --- |
| Status line | Time, date, charge level, charging indicator, free internal space | Refresh on entry, wake and return from another app. Show removable storage separately in device information. |
| Primary action | **Открыть читалку** | Open or resume the selected reader. Keep the label fixed. No app logo or second reader button. |
| Light | **Подсветка**, **Яркость**, **Теплота**, **Авто** | Toggle light without losing its previous intensity. Allow taps on the scales. In automatic SMARTlight mode show the current warmth and disable manual adjustment. |
| Appearance | **Тёмная тема** | Toggle the launcher palette. Keep each reader's own night mode independent. |
| Network | **Wi-Fi**, current state and network name when available | Tap the Wi-Fi label or switch to toggle power. The network name and status are read-only. Choose a different network in PocketBook settings. Distinguish radio on, connecting and connected. |
| Sync | **Syncthing**, latest result and time, **Синхронизировать** | Start a session in place. Show progress and **Остановить** while active. Hide the action if the integration is absent. |
| Footer | **Приложения**, **Настройки**, **Питание** | Open the app list, settings or power menu. Offer **Сон** through the firmware lock action. Confirm restart and shutdown. |

Default to Wi-Fi and Bluetooth off. Leave Bluetooth controls in PocketBook
settings. Omit airplane mode. Respect manual changes on wake and on return from
other apps. Only a user-requested sync may turn Wi-Fi on automatically. Sync
never changes Bluetooth.

Keep the primary action reachable while offline, without a memory card and after
a sync failure. Avoid animations. Redraw only changed regions where possible. Do
not wake the device to refresh the clock.

## Shared controls

Use the [launcher design system](design-system.md) for all native controls. See
the [interactive catalog](components.html) for examples. The reader and firmware
keep their own interfaces.

## Reader selection

1. **Настройки → Читалка** lists available readers. Include Kaft and KOReader
   when installed. Allow another installed application with a known launch
   action.
2. On this PB740, preselect Kaft when present. If there is no valid selection,
   the primary button opens the chooser. Persist the selection across boots.
3. Bring an existing task to the foreground. Otherwise launch it once without a
   book argument. Ignore repeated taps while starting. Show immediate feedback
   and return control on failure.
4. The reader decides whether to resume a book or show its library. For Kaft,
   the intended result is the most recent book in progress or its library. See
   [ADR 0004](../adr/0004-resume.md).
5. If the stock reader requires a file, expose the PocketBook library as its
   entry point. Verify that selecting a book actually uses the requested reader
   before advertising that option. Until then keep the stock library accessible
   via Applications.
6. If the selected reader is missing, the primary button opens the chooser.
   A rejected launch or a 15-second timeout while Launcher stays in front
   unlocks the screen and shows a retry notice. Retry with the primary button
   or change the reader in Settings. A failed boot request for Kaft shows
   the notice even when Kaft is missing. Keep device controls usable.

Reader selection changes only the primary action. Keep the existing file
associations intact. An explicit, reversible association editor can follow
later. Never infer the active reader from a book filename.

## Startup and physical controls

Use the PocketBook startup preference as the single source of truth
([ADR 0028](../adr/0028-kaft-resume.md)). Main menu leaves Launcher visible.
With openlastbook=1, Launcher requests Kaft once after the service check.
Keep this setting in firmware. The manual reader choice is independent.

| Event | Required outcome |
| --- | --- |
| Cold boot with autostart enabled | Once the system is ready, request Kaft once per boot. On failure stay in the launcher. |
| Home in a reader | Return to the launcher. The next primary tap resumes the existing task. |
| Home in the launcher | Remain on the launcher. A return from Home must never trigger autostart. |
| Long Home | Preserve the firmware task manager. |
| Long Menu | Preserve the firmware light shortcut where supported. |
| Page keys | Leave their reading behavior to the active reader. |
| Power button, cover close and wake | Preserve firmware sleep and wake behavior. Resume the active screen without starting a second reader. |
| USB export or shutdown | Suppress launch attempts, restart loops and focus requests. |

The old Kaft-specific Home behavior needs an explicit compatibility check.
Prefer the system Home action when this launcher is the home task. Keep library
navigation inside the reader.

## Sync belongs to the device

Use the paired Syncthing installation and its existing Books folder. Share one
session across Launcher and the stock Sync shortcut. Keep sync outside Kaft.
Show current progress in Launcher. If another client owns the process, report it
as busy and leave it alone.

- Remember the initial Wi-Fi state. Enable Wi-Fi if needed. Restore the initial
  state after completion, cancellation or error unless the user explicitly
  changed it.
- Show connecting, waiting for a peer, receiving, checking for changes and the
  final result. Show file changes, including deletions. Never derive a
  percentage from a log.
- Use the existing timing defaults as a starting point. Allow 60 seconds for
  Wi-Fi, 180 seconds for a peer and 45 quiet seconds after connection. Cap the
  transfer loop at 30 minutes. A transfer in progress resets the quiet timer.
- Report a quiet session as finished. Claim verified synchronization only when
  the service confirms it. Keep failures visible and preserve the time of the
  last successful run.
- Allow reading during a transfer. Refresh the library through a supported
  reader action or on its next open. Avoid indexing books in the launcher.
- On USB export, stop writes and release storage before handing it to the
  computer. Do not resume a cancelled session on disconnect.

Never publish pairing data, book names or raw logs.

## System access and safe recovery

Keep normal firmware controls available through
**Настройки → Настройки PocketBook**. Delegate SMARTlight schedules, network
credentials, profiles, key assignments, rotation, sleep timers, USB mode,
language, clock, LED, screensaver and updates to firmware where supported.
Preserve access to stock apps, including notes, dictionary and library.

Use the stock USB service and dialog. Verify all three modes — ask, charge only
and PC link. A replacement home task must complete firmware startup so task
management, Home and USB remain available. A visible launcher alone does not
establish this.

### One resident desktop

In persistent home mode the minimal launcher owns Home. Boot directly into it
without starting the stock desktop in the background. Keep the launcher
available while the reader is active. The firmware task manager, USB handling,
network and power services must continue to work. Opening system settings must
not leave a second desktop running.

The firmware startup setting controls only the reader. Turning it off
keeps the minimal launcher as Home. Disable any earlier delayed-launch wrapper
when making the launcher the home task.

Under **Настройки → Рабочий стол PocketBook**, offer both choices in one
native dialog with **Отмена**. Each choice takes effect immediately.

| Choice | Current session | Next cold boot |
| --- | --- | --- |
| **До перезагрузки** | Hand Home to the stock desktop and exit the minimal launcher. Sleep and wake keep the stock desktop. | Restore the minimal launcher and its saved reader preference. |
| **Сделать основным** | Disable the custom home override. Preserve the firmware startup setting. Hand Home to the stock desktop. | Keep stock Home until the user explicitly enables the minimal launcher again. |

Cancel leaves the active desktop and boot choice unchanged. A failed handoff
must leave one working desktop. Do not delete the launcher, reader settings,
books or sync pairing. Preserve any previous user override in the backup.
Restoring that override is a separate rollback action.

If the launcher fails to initialize or repeatedly crashes, automatically fall
back to stock Home. Stop retrying the failing launcher. Keep recovery active
across restarts until the user explicitly retries. A reader crash alone must
return to the minimal launcher.

### Deployment gates

These are rollout criteria. The [standalone trial](launcher-poc.md) preceded
the current persistent Home installation.

1. Run as a normal application first. Verify all controls, reader switching and
   USB. Keep stock Home available.
2. Before a home replacement trial, identify and back up any current
   `system/bin/bookshelf.app`. A previous boot wrapper may occupy that path.
   Prepare a recovery path independent of the new UI and USB. Verify the
   fallback on a failed launch before testing on the device.
3. Test the home role with a one-shot trial that defaults back to the previous
   working desktop on the next boot. Never run two autostart mechanisms. Keep
   firmware binaries unchanged.
4. Enable persistent home replacement only after USB, Home, sleep, wake and
   failure recovery pass on the target firmware. Repeated failed starts must
   return to the stock desktop. Preserve a documented USB rollback and an
   on-device escape.
5. Record hardware results, firmware, changed paths and rollback in the device
   log. Record implementation decisions in ADRs. Keep personal backups outside
   Git.

## Performance and scope

Target one second from launcher process entry to a visible, tappable first
screen. Measure firmware startup, launcher readiness, warm task switching and
cold reader startup separately. Report five runs and the slowest result for
each. The one-second target applies only to launcher readiness.

Prefer native C and InkView. Use a small settings file. Keep network requests,
application discovery and book scanning off the startup path. Do not add a
resident launcher service. Exclude a book database, covers, reading history,
format rendering, OPDS, accounts, widgets, dynamic reader branding and automatic
sync on charge from the MVP.

## Acceptance on PB740

| Scenario | Evidence required |
| --- | --- |
| First boot offline | One screen fits. The primary action responds. Record the four timing measurements separately. |
| Switch readers when a second reader is installed | The selected app becomes visible and accepts input. Selection survives reboot. File associations and pairing stay unchanged. |
| Missing reader or repeated taps | One launch at most. A failed launch leaves a usable chooser and controls. |
| Light and power | Manual brightness, warmth and automatic mode survive switching apps. Sleep and wake preserve the foreground task. |
| Sync with Wi-Fi initially on and off | Verify a real received file, cancellation, unreachable peers and duplicate requests. Check the final radio state in each case. |
| USB from launcher, reader and active sync | Check all USB modes. In PC mode copy a test file, verify its contents, eject and reconnect. Confirm no writes during export. |
| Desktop residency | Check task identity and executable paths after boot, while reading and after leaving settings. Only the selected desktop remains resident. A shared executable name is insufficient evidence. |
| Temporary return | Switch to stock Home, sleep, wake and reboot. Verify both transitions, the saved reader choice and USB access. |
| Persistent return | Cancel first, then confirm. Verify stock Home after two cold boots with Main menu selected. Check that the firmware preference is unchanged. Re-enable the launcher explicitly. |
| Failure recovery | Simulate a failed start and repeated crashes. Verify automatic stock fallback, no retry loop, working Home and USB, and recovery without a factory reset. |
| Controls | Verify the [control contract](design-system.md#control-contract) on the panel in both themes. Check short and long Home and stock settings. |
| Firmware startup setting | Verify disabled and enabled cold boots. Check the actual foreground screen. No extra launch after wake, USB or Home. |

## Evidence and limits

- [PB740 manual, firmware 6.8.4473](https://support.pocketbook-int.com/fw/740/u/6.8.4473/manual/cis/User_Manual_InkPad_3_RU.pdf)
  — hardware and buttons on pp. 14–19, light on pp. 24–25, system controls on
  pp. 97–115.
- [Washi device notes](https://github.com/Porfik/washi/blob/faa38bc7ed2692dfdd8a292b4c881b18da04d600/docs/device.md)
  and
  [InkView adapter](https://github.com/Porfik/washi/blob/faa38bc7ed2692dfdd8a292b4c881b18da04d600/src/platform/inkview.c)
  — Home, service startup, Wi-Fi and display timing. Measurements on other
  firmware require confirmation here.
- [EinkHome reader selection](https://github.com/dgalli1/EinkHome/blob/HEAD/eh_ui/crates/eh_app/src/reader.rs)
  — example of a launcher delegating reading.
- [VerseShelf startup](https://github.com/pashamakeyev/mypocketbook/blob/547e512f8356be1fde36c5f6bce2bbf8ddb3dee4/integration/bookshelf.app)
  — delayed launch on another PocketBook model.
