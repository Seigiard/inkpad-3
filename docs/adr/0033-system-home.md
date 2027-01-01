# 0033 Keep the upstream InkView return value for Home

Accepted 2027-01-01. Revises [0002](0002-native-launch.md).

Kaft queued Home and reported it handled even when the panel could not respond. Restore the upstream input callback in `applications/kaft/ffi/input_pocketbook.lua`. Keep the library binding. Kaft can still receive the event. InkView now receives zero for Home as it does for other keys.

Check short Home from a book and the library, then long Home for the task manager. The change cannot recover a stalled event loop or restart a missing desktop. Restore the saved input handler and restart Kaft to roll back.
