# 0017 Restore the desktop entry before starting a one-shot Home trial

Superseded for regular use by [0020](0020-persistent-home.md).

Experimental on PB740 U740.6.8.4473, 2027-01-01. Extends
[0010](0010-launcher-poc.md) and keeps [0009](0009-desktop-restart.md) as the
rollback target.

A desktop restart can follow USB export in the same boot. Starting Launcher as a
child of the original desktop would leave both running. Permanently overriding
Home before verifying service startup risks losing USB and the task manager.

[Washi on PB740 U740.6.5.1379](https://github.com/Porfik/washi/blob/faa38bc7ed2692dfdd8a292b4c881b18da04d600/docs/device.md)
reports that the firmware monitor assigns Home to the process it started. The
desktop asks the monitor to start services after its first screen. The
PocketBook SDK declares both iv_ipc_cmd and MSG_START_SERVICES. This is a
hypothesis for 6.8.4473. Test it on the device before considering persistent
replacement.

## One attempt

1. Stage Launcher, a private copy of the active desktop wrapper and the trial
   script. Leave the live wrapper and the disabled Kaft startup flag alone. A
   regular start sends no service request.
2. On explicit confirmation, check for active sync, the running task manager,
   the service API, required commands, executables, the disabled flag and
   matching script bytes. Write a same-boot guard in /tmp. Rename the staged
   script over the wrapper on the same filesystem. Flush and request a reboot.
   If reboot does not occur, the override remains armed until the next desktop
   request.
3. Before executing Launcher, move the saved wrapper back to its original path
   and flush. Fall back to the stock executable if the restore fails, the guard
   still exists or prerequisites are missing. Use exec to keep the monitor's
   PID. The trial consumes the staging files.
4. Only in trial mode, ask for firmware services once after the first portrait
   frame. Leave the trial if the frame or task manager is missing after its
   respective 15-second deadline. InkView timers require a working event loop.
   They cannot recover a hard hang.
5. Exit lets the monitor request the restored desktop. A new boot also reads the
   restored wrapper, even if Launcher failed before initialization. No
   persistent launcher retry or additional watchdog. Keep the existing Kaft key
   handling for the first compatibility check.

Do not infer USB availability from a visible screen or task manager. Verify USB,
short and long Home, foreground tasks, sleep and recovery independently. The
older Kaft patch may consume Home. Keep Syncthing stopped for USB tests. See
[trial and rollback](../recovery.md#one-shot-home-trial).
