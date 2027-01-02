# InkPad 3 launcher design system

Proposed for the [minimal launcher](minimal-launcher.md) on PocketBook PB740.
The dimensions below need a physical trial.

Open the [component catalog](components.html) in a browser. It works offline and
simulates device actions. It scales examples to the available width. Its
two-column layout, theme switch, touch outlines and reset button are catalog
tools. The launcher screen layout is defined in the launcher specification.

## Scope

Build these six controls in InkView as screens need them. Keep one set of
metrics and theme values for the launcher. Each control takes state and bounds,
draws the state and emits a user action. The screen handles device calls and
passes confirmed values or errors back to the control. Drawing must never start
a device operation.

Keep the primary label **Открыть читалку** and the book symbol fixed. Show the
selected reader only in settings. Leave the library, reading view and firmware
dialogs to their owners.

## Starting values for the panel

Use panel pixels at 1404 × 1872 in portrait. Measure text with the installed
font before layout. Use fonts with Cyrillic glyphs. Allow labels to wrap before
reducing type size.

| Role | Initial value | Use |
| --- | --- | --- |
| Spacing | 12 px unit | 24 px inside controls, 36 px between groups, 60 px screen margins |
| Title | 84 px serif | Screen heading |
| Heading | 56 px semibold sans | Section or dialog heading |
| Label | 48 px sans | Buttons, rows and values. Reserve space for 100 % |
| Detail | 40 px sans | Explanations, status and errors |
| Geometry | 2 px dividers, 4 px outlines, 18 px corner radius | Use a 48 px outline icon with a text label |
| Target | At least 96 × 96 px | Include the label in the target for switches and choices |

| Tone | Light | Dark | Use |
| --- | --- | --- | --- |
| Paper | #FFFFFF | #111111 | Background |
| Ink | #131313 | #FFFFFF | Text, symbols, outlines and primary fill |
| Secondary | #545454 | #CCCCCC | Supporting text |
| Rule | #ABABAB | #777777 | Separators |
| Tint | #EEEEEE | #303030 | Inactive surface |

Map the reference tones to available InkView grays. Keep each action
identifiable in black and white. Invert ink and paper on press. Use a dashed
border or an explicit reason for unavailable items. Show selection by knob
position or a filled circle. Show progress with words and no animation. Keep a
visible outline for keyboard focus.

## Control contract

For each control, specify its content, hit area, supported states, input,
emitted action and redraw region. Use the same control for the same interaction
across screens. The following table defines the minimum behavior.

| Control | States and input | Observable result |
| --- | --- | --- |
| Button | Idle, pressed, busy, disabled. Press and release inside to activate. | One action per tap. Release outside cancels. Ignore further taps while busy. Show failure and restore the action when retry is safe. |
| Toggle | Off, on, pending, disabled. Tap the label or switch. | Both targets perform the same single change. Show the confirmed state after success or restore the previous state on failure. |
| Slider | Enabled, dragging, disabled. Tap or drag on the track. | Show the numerical value. Endpoints select the device limits. Coalesce motion updates and apply the final value on release. Automatic SMARTlight disables manual warmth input. |
| Status row | Idle, active, success, error. One optional action. | Keep the current state and action visible. A long network name may truncate. Keep the error and recovery action readable. |
| Choice list | Current, available, unavailable. Select or go back. | Mark exactly one valid current choice, if any. Cancel preserves the previous choice. |
| Confirmation dialog | Open, confirm, cancel. | Name the consequence. Back cancels. Block input to the screen below and restore focus to the invoking control on dismissal. |

## Layout and verification

- Define shared text styles, spacing, stroke widths, monochrome colors and touch
  sizes in one place. Use a visible shape, label or mark for each state in both
  themes.
- **Provisional sizing for the first PB740 prototype.** At 300 dpi, try a
  minimum touch area of 96 × 96 pixels (about 8 mm). A small glyph can sit
  inside a larger touch area. Keep adjacent hit areas disjoint. Validate the
  size on the physical reader before freezing it.
- Use one layout calculation for drawing and hit testing. Touch the center,
  inside edges and gap between adjacent controls. Each touch must activate only
  its intended target. Disabled controls emit no action.
- Redraw the changed area including the previous value. An unchanged value must
  not request a refresh. Reserve full refreshes for screen or theme changes and
  visible ghosting. Check for stale digits when changing from 100% to 5%.
- Before accepting a control, render its supported states in both themes with
  Russian labels at 1404 × 1872. Include a long network name and a sync error.
  Check clipping, contrast, input feedback and ghosting on the PB740. Record
  proposed size adjustments separately from verified results.

## Interaction checks

| Action | Expected result |
| --- | --- |
| Select KOReader, then launch twice in quick succession | The fixed button enters its busy state once. The request names KOReader. |
| Set warmth, enable automatic SMARTlight, then disable automatic mode | Manual input is blocked during automatic mode. Show the current device value when manual input resumes. |
| Turn off the frontlight | Both sliders stop accepting input. Show that the light is off. |
| Start sync with Wi-Fi off, then stop it | Show progress and a stop action. Restore Wi-Fi to off. Repeat with Wi-Fi on and verify it stays on. |
| Fail a network request | Show the error and a retry action. Keep the primary action available. |
| Open the restart dialog and press Back | No restart occurs. Restore the screen under the dialog and focus the original button. |

Use the browser examples to review wording and state changes. Verify actual
device calls, touch geometry, refresh behavior and physical buttons separately
on hardware. Record firmware version, theme, observed result and any revised
metrics with the device trial.
