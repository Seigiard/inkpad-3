# Launcher proof of concept on InkPad 3

Historical standalone trial · 2027-01-01 · PB740 · U740.6.8.4473

Launcher now runs as Home. Use the [current plan](minimal-launcher.md#next-steps)
for remaining checks and the [device log](../device-log.md) for hardware results.
The instructions below describe the original trial.

Would you use this screen every day to open a reader and adjust the light? Try
it as a normal PocketBook application before deciding whether to replace Home.

## Owner walkthrough

Allow about five minutes after installation. Start offline. Disable delayed Kaft
startup as described in the [installation manifest](../../launcher/README.md).
Open **Приложения → Launcher**. Use the firmware task manager to return to the
prototype from a reader. If the prototype closed, open it again from
Applications.

| Try this | What to look for |
| --- | --- |
| 1. Find the reading action without instructions. | One screen fits in portrait. **Открыть читалку** stands out. No scrolling or reader selection is needed. |
| 2. Tap it twice quickly. Turn a page or open the library. | Kaft responds to input. A second copy does not appear. The book or library choice belongs to Kaft. |
| 3. Return via the task manager. Tap **Открыть читалку** again. | The existing Kaft task accepts input. Reading position is outside this trial. |
| 4. Set brightness high, then low. Turn the light off and on. | The panel light changes. The previous nonzero level returns. Old digits disappear. Can you hit the scale comfortably with one hand? |
| 5. Turn on **Тёмная тема**. Repeat the light adjustment. Put the device to sleep and wake it. | Labels and values remain legible. Wake restores the active screen without opening a reader. The reader keeps its own theme. |
| 6. Restore the original light level. Choose **Выйти**. | The prototype closes. The existing PocketBook interface and task manager remain available. |

Record your first impression before reading the technical checks. A failed step
needs only its number, the expected action and what actually happened.

- Would I use this daily? Yes / after changes / no
- The first thing I would remove or move is …
- The action I missed most was …
- I had to tap twice or wait at step …
- The least readable item was …

## What to build for this trial

Deliver a native InkView application, a file manifest and removal instructions.
Use the [design system](design-system.md) at 1404 × 1872. Keep the following
order on one screen.

1. Current time and battery level from firmware.
2. One fixed **Открыть читалку** button. Request Kaft only on a tap. Leave
   reader selection for a later trial.
3. Real frontlight switch and brightness scale with a numeric value. Read back
   the system value on return. Leave warmth and automatic schedules untouched.
4. Launcher-only **Тёмная тема** switch.
5. **Выйти** closes the prototype. Store the theme in the private directory.

Defer reader choice, Wi-Fi, Syncthing, warmth, power commands, app browsing and
Home replacement. Keep Home, file associations and pairing intact. See the
[longer-term plan](minimal-launcher.md).

## Technical checks before accepting the trial

| Question | Evidence on this device |
| --- | --- |
| Is the launcher ready in one second? | Run five fresh process starts offline. Use a monotonic clock from process entry until input is enabled and the initial screen is drawn. Check visible response with video and an early tap. Report all five times and the maximum. If panel completion cannot be observed, mark visible readiness unverified. Keep firmware and reader startup times separate. |
| Does one tap reach the right task? | For Kaft, try a stopped instance and an existing background instance. Record task identity before and after, foreground input and duplicate count. A successful launch request alone is insufficient. |
| Can the user recover? | Simulate a missing target off-device. Verify an error, a usable retry via the same button, working light controls and exit. Never rename installed readers. |
| Does the panel stay readable? | Check both themes, target edges and gaps, and a change from 100 % to 5 %. Record missed taps, stale digits and full-screen flashes. |
| Does USB still work? | Compare with the pre-install baseline. Try charge only and PC link through the stock prompt. Transfer a disposable file outside Books, verify its contents and eject. Confirm the prototype stops writes during export. Record the foreground app after disconnect. |

Record the [installed wrapper](../adr/0009-desktop-restart.md) baseline before
the trial. Verify that delayed startup is disabled after disconnect. If Kaft
starts before a tap, investigate firmware restoration separately.

## Installation boundary and decision

Before installing, follow the [device instructions](../../CLAUDE.md). Reserve a
new application entry and private settings directory. Stop on a path collision.
Record the exact paths, firmware, build and initial light level. Keep backups
private. Eject before testing.

Stop the trial on lost USB access, repeated launches or an unresponsive exit.
Use the existing firmware task manager or restart. The prototype has no boot
entry. Restore the light level and remove only files created by the trial using
its manifest. Verify the baseline again. Record results and rollback in the
[device log](../device-log.md) without book names or identifiers.

- **Continue** when the owner wants the screen, all five starts meet the
  one-second target and the technical checks pass. Proceed to the remaining
  controls in normal app mode.
- **Revise** when a step fails, evidence is missing or the owner wants a layout
  change. Record the smallest change and repeat the affected steps.
- **Stop** when the owner prefers the existing workflow. Remove the trial.

Passing this trial leaves Home unchanged. A future desktop trial still requires
the [deployment gates](minimal-launcher.md#deployment-gates).
