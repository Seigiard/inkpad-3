# Refresh SMARTlight state after a schedule change

2027-01-02. Verified on PB740. Extends [0011](0011-screen-light.md).

On PB740 the control locked at 37% and showed 10% only after the next tap.
The firmware can expose the mode and temperature at different times. One
immediate read can leave a stale value until the next minute refresh.

After a schedule tap, read the firmware immediately and again at approximately
150, 500, 1250, 2500 and 5000 ms. The reducer tracks remaining checks. Use
one weak timer, restart the sequence on another tap and cancel on hide, USB
export or exit. Each sample updates the shared light state. Only changed
values trigger a redraw. Keep the device's actual value when manual control
resumes. Do not write an inferred temperature or run a permanent poll.

ARM simulation covered delayed temperature changes in both themes. The owner
confirmed the fix on PB740. Restore the previous Launcher to revert.
