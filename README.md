# PocketBook InkPad 3

This setup runs [Kaft 1.2.6](https://github.com/maxvoltar/kaft-koreader) beside KOReader on a PB740 with firmware U740.6.8.4473. Kaft is the default for 18 formats. KOReader stays available through **Open with**.

The owner confirmed that the separate Kaft installation runs. A restart returned to the PocketBook desktop. The subsequent resume fix, Home and Syncthing still need [hardware checks](docs/device-log.md).

- [Minimal launcher specification](docs/specs/minimal-launcher.md)
- [Launcher proof of concept and owner walkthrough](docs/specs/launcher-poc.md)
- [Launcher design system](docs/specs/design-system.md) and [interactive component catalog](docs/specs/components.html)
- [Device layout and recovery](docs/recovery.md)
- [Changes on the reader](docs/device-log.md)
- [Design decisions](docs/adr/)
- [Agent instructions](CLAUDE.md)

## Rebuild on a Mac

Download [kaft-pocketbook-1.2.6.zip](https://github.com/maxvoltar/kaft-koreader/releases/download/1.2.6/kaft-pocketbook-1.2.6.zip). The PB740 uses the regular PocketBook build. The `pocketbookhf` package targets other models.

```sh
./build.sh ~/Downloads/kaft-pocketbook-1.2.6.zip
```

The script verifies the archive digest and prints a fresh output directory under `build/`. It never writes to the reader. It applies the numbered patches in order and adds the files from `overlay/`. Keep the device's existing settings and paired Syncthing installation. Review the [deployment order](docs/recovery.md) before copying files.

## Daily use

Open **+ → Sync with Syncthing** in the Kaft library or **Settings → Plugins → Sync with Syncthing**. The Kaft screen shows the network state and file change count. Tap **Stop sync** to cancel. Back leaves the transfer running. Open the same menu to check it again. The session requests Wi-Fi shutdown when it ends. The separate PocketBook Sync button remains available. Close one reader before starting the other.

The patches modify [Kaft](https://github.com/maxvoltar/kaft-koreader), a fork of [KOReader](https://github.com/koreader/koreader). See [AGPL v3](COPYING) for the upstream license. The firmware-specific format tables are configuration examples for this device.
