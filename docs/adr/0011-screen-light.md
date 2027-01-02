# 0011 Use the firmware SMARTlight schedule

Accepted for the second standalone build on 2027-01-01. See [0048](0048-smartlight-readback.md)
for the PB740 timing issue and follow-up reads.

The [first trial](0010-launcher-poc.md) confirmed manual brightness on PB740.
The next screen needs warmth and automatic control. A launcher schedule would
compete with the firmware and require a running process while reading.

Use InkView for manual color. Resolve both optional SDK exports at runtime,
`hw_is_frontlight_color_auto` and `hw_set_frontlight_color_auto_enabled`. Treat
a nonzero result as enabled. The SDK library exports these functions without
public header declarations. Verify their behavior on U740.6.8.4473 before
relying on them. If either is missing, disable manual warmth and offer the stock
frontlight dialog. Never edit firmware profiles. Read back the state after
changes. Leave brightness available during automatic warmth control.

Use a weak timer for the status line and light readback while visible. Clear it
on background, USB export and exit. Confirm sleep and wake on hardware. Keep the
existing desktop, task manager and file associations.

To reverse the trial, restore light settings in the firmware and replace only
the launcher with the saved first build. See the
[upgrade procedure](../../launcher/README.md#upgrade-from-the-first-trial).
