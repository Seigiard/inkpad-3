# Use one progress overlay for reader and power actions

2027-01-01. Accepted for PB740. Extends [0030](0030-power-overlay.md) and
supersedes the button treatment in [0029](0029-launcher-state.md).

The owner confirmed the centered power overlay on E Ink. Changing the reader
button separately required a second rendering path. Draw the normal screen once,
including the unchanged button. When the phase supplies a caption, dim the
entire frame and draw that caption in the same centered panel for every
operation.

Boot waiting and task launch share a caption. Their transition still requires no
refresh. Keep the existing timeout, error notice and input handling. Restore the
previous executable to revert.
