# Check stock reader startup on PB740

Build with `sh optional/reader-check/build.sh` after the launcher toolchain
setup. Install the output as `applications/ReaderCheck.app` on an unused path.
Run from Applications with the stock reader closed. Wait ten seconds. Repeat
after changing the firmware startup preference to the main menu and rebooting.
Do not edit the checksummed configuration over USB.

The app has no window. Each run appends a block to
`applications/launcher-poc/reader-check.log`. Check for a final end marker, the
actual openlastbook value, process names and the firsttime flag. A value of -1
means unavailable. Only the matching flag is recorded from the argument list.
Keep the output private.

The SDK defines USERBOOKSHELF and SYSTEMBOOKSHELF but only a system
READER_APP_PATH. The probe checks for specific literal paths and option names in
readable firmware components. A match does not prove execution. A missing
literal does not rule out a constructed path. Never install a dummy reader to
infer which program runs.

Restore the previous startup preference through firmware settings if needed.
Save the log privately and remove the verified probe and its output.
