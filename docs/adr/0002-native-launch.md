# 0002 Use PocketBook file associations and last-book startup

Accepted 2027-01-01. Hardware validation pending.

The firmware already has `openlastbook=1`. Put Kaft first in each existing book
association. Preserve all fallback handlers. A wrapper in `system/bin` forwards
file arguments to the same launcher as the app menu.

This avoids editing the checksummed global configuration or replacing the system
desktop. Startup depends on the firmware reopening a supported book. It does not
force the library to open at every boot.

Handle Home in Kaft through InkView and the Kaft panels. The firmware may
intercept the key before Kaft sees it. Keep the system mapping intact. Restore
the old association table and reverse patch 02 to undo these changes.

[ADR 0004](0004-resume.md) supersedes the assumption that file associations
alone provide startup.

[ADR 0033](0033-system-home.md) revises how Kaft reports Home to InkView.
