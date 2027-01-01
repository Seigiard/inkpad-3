# 0016 Measure native menus and share screen regions

Experimental on PB740 U740.6.8.4473, 2027-01-01. Extends [0014](0014-launcher-footer.md).

Photos showed a fixed anchor pushing short and long menus toward the bottom right. The owner prefers firmware controls when available. Keep InkView OpenMenu for navigation and power confirmations. Use GetMenuRect for each page and center its reported size on screen. A custom modal would duplicate firmware input and cancellation handling. Check actual positioning on hardware.

Use the home mockup proportions for the main screen. Keep shared bounds for input and redraw. Update only the content inside the larger sync row during a transfer. Draw footer symbols with InkView frame, circle and fill operations. No new timers or background tasks. Power consumption remains unmeasured.

Restore the previous Launcher executable to undo. No preference migration is required.
