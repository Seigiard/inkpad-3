# 0004 Let Kaft select the current book

Accepted 2027-01-01. Supersedes the startup assumption in [0002](0002-native-launch.md). Hardware confirmation pending.

The first restart showed the native desktop. Neither reader logged a new start. The PocketBook integration clears `/tmp/.current` when a book closes. An association alone cannot give firmware a file to reopen.

While the library is open, register a local text marker through the existing [PocketBook book-state mechanism](https://github.com/koreader/koreader/pull/6617). The default TXT handler launches Kaft. With this marker or no argument, use the first item on Kaft's Reading shelf, sorted by recent activity. Open the library if the shelf is empty or cannot load. Respect explicit file selections. Keep the actual book registered while reading.

This depends on firmware restoring an active task. A shutdown outside Kaft can still show the desktop. Provide a Kaft shortcut there too. Avoid replacing firmware services. See [recovery](../recovery.md) to restore the previous behavior.

[ADR 0006](0006-boot.md) adds an independent launch attempt and keeps the shelf selection above.
