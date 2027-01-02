# 0005 Show Syncthing progress in Kaft

Accepted 2027-01-01. Supersedes the plugin design in [0003](0003-syncthing.md).

The standalone script displays PocketBook dialogs over Kaft. The user wants one
interface for starting, monitoring and stopping a transfer. Keep both existing
menu entries and render a Kaft Page. Run the new Lua session in a child process
so network waits and filesystem scans do not block navigation. The standalone
button remains a fallback.

Use the existing paired Syncthing binary and PocketBook network agent. A
temporary state file carries the current phase and change count. The Stop button
signals the worker. The worker stops the process it started and requests Wi-Fi
shutdown. Kaft reloads the library when the worker exits. The separate
PocketBook scanner is only part of the old button's workflow.

A quiet log is an estimate. A file can change more than once. The count includes
deletions. The screen does not claim a percentage or a verified match with the
peer. The network agent may show firmware prompts if no network is saved.

To revert, restore the previous plugin as described in
[recovery](../recovery.md#restore-the-kaft-sync-plugin).

[ADR 0013](0013-launcher-sync.md) moves synchronization to the launcher and
removes the Kaft plugin.
