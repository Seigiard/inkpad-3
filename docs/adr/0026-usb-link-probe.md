# 0026 Compare the USB cable and PC link flags

Diagnostic only, 2027-01-01. Extends [0025](0025-sync-usb.md). No change to
cancellation policy.

In the [pinned SDK](../../launcher/sdk.sha256), IsUSBconnected delegates to
hw_isusbconnected. It reads bit 0 of a status word. The function hw_usblink sets
bit 1 in the same word. The getter hw_isusblinked reads bit 1. The USB storage
attachment and mount getters read other bits. The SDK does not establish when
the firmware on PB740 U740.6.8.4473 sets or clears bit 1 relative to disk
export.

Resolve only the getter at runtime. Log link=-1 when unavailable. Sample at
foreground, Settings, background, exit and relevant filesystem events. Record
the event before waiting for sync cancellation. Keep the existing RAM trace and
copy it to the private log on the next Home start. No new timer or USB mode
change.

With sync stopped, use the same host and cable. Compare unplugged, charge only
and PC link. Open Launcher settings for a sample while unplugged and again while
charging. After PC link, eject and reconnect without reboot to recover the RAM
trace. Check the flag at background and exit and after disconnect. A positive
flag only at exit cannot establish time for safe cancellation. Repeat with the
reader foregrounded. Do not infer firmware behavior from simulated getter
values.

To remove the probe, restore the previous Launcher executable. No device
configuration changes are required.
