# PocketBook InkPad 3

This setup runs [Kaft 1.2.6](https://github.com/maxvoltar/kaft-koreader) on a
PB740 with firmware U740.6.8.4473. Kaft is the default for 18 formats. The
standalone KOReader installation was removed.
[Kaft exports book covers](docs/adr/0019-kaft-only.md).

The owner confirmed that the separate Kaft installation runs. A restart returned
to the PocketBook desktop. The subsequent resume fix, Home and Syncthing still
need [hardware checks](docs/device-log.md).

- [Minimal launcher specification](docs/specs/minimal-launcher.md)
- [Launcher proof of concept and owner walkthrough](docs/specs/launcher-poc.md)
- [Launcher design system](docs/specs/design-system.md) and
  [interactive component catalog](docs/specs/components.html)
- [Device layout and recovery](docs/recovery.md)
- [Changes on the reader](docs/device-log.md)
- [Design decisions](docs/adr/)
- [Agent instructions](CLAUDE.md)

## Check a change

Install [mise](https://mise.jdx.dev/), review `mise.toml` and `hk.pkl`, then run
these commands from the repository root in a full Git clone.

```sh
mise trust
mise install
mise exec -- hk install --mise
mise run check
```

The commit hook checks staged files. Before a push, the full check also scans
the history reachable from HEAD and runs the launcher tests in Debug and
ReleaseSmall. GitHub Actions runs the same command on pull requests and pushes
to main. It needs no device, private files or Kaft archive.

Use `mise exec -- arbitre update --diff --freeze --min-age 7` to review action
updates. Run the separate ARM simulation with `sh launcher/test-home.sh` on a
Docker host that supports ARMv7.

## Rebuild on a Mac

Download
[kaft-pocketbook-1.2.6.zip](https://github.com/maxvoltar/kaft-koreader/releases/download/1.2.6/kaft-pocketbook-1.2.6.zip).
The PB740 uses the regular PocketBook build. The `pocketbookhf` package targets
other models.

```sh
./build.sh ~/Downloads/kaft-pocketbook-1.2.6.zip
```

The script verifies the archive digest and prints a fresh output directory under
`build/`. It never writes to the reader. It applies the numbered patches in
order and adds the files from `overlay/`. Keep the device's existing settings
and paired Syncthing installation. Review the
[deployment order](docs/recovery.md) before copying files.

## Daily use

Open **Launcher → Синхронизировать** to start a session. The same button stops
it. The launcher shows the phase and number of file changes, including
deletions. Open Kaft to read during a transfer. Reopen its library to see new
books. The stock Sync shortcut uses the same worker. Leave the separate
Syncthing start and stop utilities alone during a session.

The launcher restores Wi-Fi if it enabled it. Stop sync before USB export during
the hardware trial. See [launcher build instructions](launcher/README.md) and
[ADR 0013](docs/adr/0013-launcher-sync.md).

The patches modify [Kaft](https://github.com/maxvoltar/kaft-koreader), a fork of
[KOReader](https://github.com/koreader/koreader). See [AGPL v3](COPYING) for the
upstream license. The firmware-specific format tables are configuration examples
for this device.
