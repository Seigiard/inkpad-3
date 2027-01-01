# 0003 Reuse the PocketBook Sync script

Accepted 2027-01-01. Hardware validation pending.

The device already has a paired Syncthing installation. The original setup could not reach its API over loopback. A second client would duplicate pairing and compete for files.

The plugin starts the existing script in a subprocess. It blocks repeat starts in Kaft, requests that Kaft stay awake and reloads the library when the process ends. The native dialog reports the result. A reload alone does not prove a transfer.

The script estimates completion from the log and temporary files. It waits up to three minutes for a peer and 45 quiet seconds after connection. Its transfer loop has a 30-minute limit. It stops Syncthing and turns off Wi-Fi. Avoid starting the separate Sync app during a run.

To revert, restore the previous Kaft menus and move the plugin out of the plugins directory. The standalone script remains usable.

[ADR 0005](0005-native-sync.md) supersedes the Kaft integration. The standalone Sync button still uses this script.
