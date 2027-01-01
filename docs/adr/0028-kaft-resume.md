# Resume Kaft once per boot

2027-01-01. Confirmed cold start for [persistent Home](0020-persistent-home.md). [0029](0029-launcher-state.md) supersedes the original preference timing and tap cancellation below.

PocketBook preloads its reader even when the owner selects the main menu. Its controller uses messages to open books. Keep that protocol intact. File associations already handle direct book opens.

On the first persistent Home invocation, claim a directory in volatile memory even if resume is disabled. After the first frame, task manager check and successful guard removal, read openlastbook through InkView. Only 1 requests Kaft without arguments. Kaft chooses the book. Never autorun an arbitrary app selected for the manual button. Input, hiding and USB storage cancel a pending request.

Simulation observed one Kaft task with 1, none on a second invocation, none with 0 or a missing app. Check cold boot, Home and USB on hardware. The first invocation after an upgrade can occur on USB disconnect if the old version never made the marker. Install with Main menu selected. Confirm that the firmware retains the temporary directory through USB and clears it on reboot.

Select Main menu to disable resume. Restore the previous Launcher binary to remove this behavior.
