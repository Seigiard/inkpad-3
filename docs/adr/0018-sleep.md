# 0018 Request sleep through the PocketBook lock action

Experimental on PB740 U740.6.8.4473, 2027-01-01. Extends
[0014](0014-launcher-footer.md).

Shutdown ended the [one-shot Home trial](0017-one-shot-home.md) as intended. A
sleep test must preserve the active session. Use the same InkView request as
Kaft's PocketBook suspend action, SendGlobalRequest(REQ_KEYLOCK). Let firmware
manage the lock screen, sleep timing and wake. Avoid forcing deep sleep or
closing Launcher.

Put **Сон** first in the power menu. Skip confirmation for sleep and retain
confirmation for shutdown and restart. Keep the existing active sync guard for
all three actions. Verify the return to Launcher after a short press of the
physical power button on hardware. The request alone does not establish a
low-power state.

Restore the previous Launcher executable to undo. No boot changes are needed.
