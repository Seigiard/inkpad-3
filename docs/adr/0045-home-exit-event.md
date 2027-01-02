# 0045 Hand off Home before InkView terminates the process

2027-01-02. Both handoffs verified on PB740 after this change. Amends [0043](0043-stock-handoff.md).

The owner reported a return to Launcher after the stock desktop overlay.
The mounted PB740 log contained a temporary selection and a later Launcher
start. It contained no permanent selection. The manual disable file was
absent. The exact device failure remains unconfirmed.

The pinned SDK library can deliver EVT_EXIT and terminate the process inside
InkViewMain. Waiting for its return missed both handoffs in an ARM harness
that exited immediately after that event. Complete the pending handoff once
at the end of EVT_EXIT after cleanup. Keep the return path for runtimes that
omit the event. USB export cancels the immediate handoff. Record preparation
failures to distinguish a rejected selection from an exit problem.

A local harness exercised returning and terminating event loops, cancellation,
both desktop modes, USB at exit and re-enabling Launcher. The stand-in desktop
does not verify PocketBook task registration. On PB740 check the foreground
desktop, Home and USB after selection. Verify the next boot separately.
Restore the previous Launcher executable to reverse this change.
