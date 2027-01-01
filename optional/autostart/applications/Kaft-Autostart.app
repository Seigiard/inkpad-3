#!/bin/sh
flag=/mnt/ext1/system/kaft-autostart.disabled
if [ -e "$flag" ]; then
    if rm "$flag"; then
        message="Kaft will start on the next boot."
    else
        message="Could not enable Kaft autostart."
    fi
elif touch "$flag"; then
    message="Kaft autostart disabled."
else
    message="Could not disable Kaft autostart."
fi
exec /ebrmain/bin/dialog 1 "Kaft" "$message" "OK"
