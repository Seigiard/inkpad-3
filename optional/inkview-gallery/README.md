# InkView Gallery

Standalone PB740 experiment for comparing firmware widgets before changing
Launcher. Run `./launcher/build.sh` to prepare the pinned SDK and Zig. Then run
`sh optional/inkview-gallery/build.sh` from the repository root. Copy only
`build/launcher/InkViewGallery.app` to an unused
`applications/InkViewGallery.app` path. Verify the copy and eject. Open
Applications → InkViewGallery in portrait.

| Pair | What to check on hardware |
| --- | --- |
| OpenMenu and OpenMenuEx | Compare placement, check mark icon, bold font, separator, unavailable row and bullet |
| Dialog and Dialog3 | Check button order and dismissal. Neither callback issues commands |
| OpenList and OpenConfigEditor | Select an example and use the corner Home icon. Reopen the list and test the return rows at both ends. Change the checkbox, choice and title in a temporary config |
| OpenProgressbar and ShowHourglassForce | Check refresh, cancellation and automatic dismissal |
| Message and OpenKeyboard | Check text size, keyboard and dismissal. Use sample text only |
| SetPanelType and OpenControlPanel | Toggle the panel twice. The frontlight window changes real device settings |

The index and list row contents are drawn by the app. InkView owns the dialogs,
list navigation and editor. The panel toggle is local to the app. The editor
uses a unique file in /tmp and removes it on normal exit. The shade controls
real device settings. Close it without changing them. The earlier
OpenFrontLightConfig call showed no window on PB740.

Use the top-right exit action or Back. To uninstall, remove the verified gallery
executable. No desktop, association or startup edits are required.
