# 0014 Keep system actions in the standalone launcher

Experimental on PB740 U740.6.8.4473, 2027-01-01. Extends [0010](0010-launcher-poc.md).

The standalone trial needs access to system apps and power controls while the firmware owns Home. The SDK provides no documented entry point to the full desktop app grid. Use an InkView menu with the library request and available firmware shortcuts. Check executable paths on tap. Keep the desktop accessible through Settings and Back. Verify the library request and shortcuts on this firmware.

Settings offers PocketBook settings and a reader choice. Default to Kaft. An empty marker at `applications/launcher-poc/koreader` selects KOReader for the primary action only. Keep file associations, boot and both readers unchanged. If the task request fails, offer the chooser again.

Use a separate confirmation menu with Cancel first for both power actions. Reject them during a launcher sync session. Use the same firmware power and reboot calls as Kaft. A simulated request does not verify firmware behavior.

To reverse, select Kaft, exit and restore the previous executable. If the launcher is unavailable, remove only the new empty preference marker and restore the saved executable over USB.

[ADR 0015](0015-app-discovery.md) replaces the two-reader chooser with a shared app catalog.

[0032](0032-native-launcher-ui.md) replaces manual paging and confirmation menus with native InkView lists and dialogs.
