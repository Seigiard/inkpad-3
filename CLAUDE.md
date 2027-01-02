# Maintaining this InkPad 3

This public repository tracks a PocketBook PB740. Launcher owns Home.
Kaft is the only installed third-party reader. Keep personal data private.

For remaining work, use [Next steps](docs/specs/minimal-launcher.md#next-steps).
Check newer entries in the [device log](docs/device-log.md) before treating
a trial or a pending ADR check as open.

- Run `mise run check` before finishing. All checks must pass.
- Regenerate files under `build/` with the build scripts. Never edit them by hand.
- Keep lint rules enabled. Get human approval for each exception and document
  the specific path, rule and reason.
- Before device work, read [the latest device log](docs/device-log.md) and
  [recovery steps](docs/recovery.md). Check the mounted model, firmware and
  current files against the recorded state. The optional context.md file in the
  private directory lists local backups and the original setup session.
- Before changing launch, input, storage or sync behavior, read
  [the ADRs](docs/adr/). Record each new durable decision in a numbered ADR.
  Include date, status, context, choice, alternatives, consequences and
  reversal. Link superseded decisions in both directions.
- For every device write, record a dated entry in
  [the device log](docs/device-log.md) before handoff. Include firmware, exact
  paths, reason, backup, rollback, checks and open questions. Record failed
  changes and rollbacks too. Separate copied files, simulations and
  owner-confirmed hardware results.
- Keep patches and overlay files in sync with deployed changes. Rebuild from the
  pinned archive. Compare the changed files byte for byte after transfer. Eject
  the USB volume before a hardware test.
- Back up only the files being changed outside Git. Keep books, reading history,
  device identifiers, credentials, personal settings, logs and raw backups
  private. Review staged paths and contents before publishing. Use sanitized
  recovery files or reversible patches here.
