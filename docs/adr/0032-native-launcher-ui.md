# Use native InkView lists, menus and confirmations in Launcher

2027-01-01. Experimental on PB740 U740.6.8.4473. Updates [0014](0014-launcher-footer.md) and [0015](0015-app-discovery.md).

The owner confirmed the [gallery](../../optional/inkview-gallery/README.md) after the editor and lighting fixes. Native controls can replace manual paging and confirmation menus. Keep the existing quick controls, inline sync status and [shared overlay](0031-shared-overlay.md). A second settings editor would duplicate controls. The sync worker does not provide an accurate completion percentage.

Use OpenMenuEx for Settings and Power. Size and center each menu using GetMenuRectEx. Use Dialog with Cancel first. Only the second button can confirm shutdown, reboot, desktop restore or a trial. Check the sync guard again on confirmation. Keep sleep and the existing boot safeguards.

Use OpenList for Applications and reader selection. Scan on each open and mark the selected path. Keep the PocketBook library outside the reader chooser. Handle LIST_EXIT independently of row bounds. Both end rows also return to Launcher. Restore the panel separator and event handler, then apply the selection once on EVT_SHOW. InkView owns the list while Launcher is hidden.

Use OpenControlPanel from Settings and as a fallback when the schedule API is unavailable. The older OpenFrontLightConfig showed no window on this device. The shade changes live device settings.

Verify native input on PB740. Cancel a power dialog before testing a confirmed reboot. Open the list twice, exit via the corner icon, choose a reader, launch Kaft and return via Home. Check USB while the list is visible. Restore the previous Launcher executable to revert. The wrapper and preference format are unchanged.
