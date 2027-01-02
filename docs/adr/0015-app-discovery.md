# 0015 Share installed apps across both launcher menus

Experimental on PB740 U740.6.8.4473, 2027-01-01. Updates
[0014](0014-launcher-footer.md).

The owner wants newly installed apps available for direct launch and for the
primary button without rebuilding Launcher. File associations and
reader-specific state remain independent.

Scan the top level of `/mnt/ext1/applications/` each time either menu opens.
Include executable regular files with a case-insensitive .app extension. Skip
hidden files, AppleDouble sidecars, links, directories and Launcher itself. Use
the filename stem for new labels. Show eight entries per page. Retain known
firmware shortcuts if present. Scanning every firmware executable would expose
background services. The PocketBook library uses a system request and remains a
separate action in Applications.

Save the selected path in `applications/launcher-poc/reader` by replacing it
with a completed temporary file. Validate the choice on use. A missing target
reopens the chooser. With no saved path, honor the old KOReader marker and
otherwise default to Kaft. The existing reboot shortcut goes through Launcher
confirmation even when selected as the primary action.

To undo, restore the previous Launcher executable and move the new preference to
a private backup. The old marker remains untouched. Verify both menus, paging,
persistence and recovery from a missing target on hardware.

[0032](0032-native-launcher-ui.md) replaces manual paging and confirmation menus
with native InkView lists and dialogs.
