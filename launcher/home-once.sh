#!/bin/sh
# The monitor associates Home with this PID. Restore the next boot before exec.
run_home() {
    stock=/ebrmain/bin/bookshelf.app
    previous=/mnt/ext1/applications/launcher-poc/home.previous
    desktop=/mnt/ext1/system/bin/bookshelf.app
    launcher=/mnt/ext1/applications/Launcher.app
    if [ -s "$previous" ] && [ -x "$previous" ] &&
        mv -f "$previous" "$desktop" && sync &&
        [ ! -e /tmp/inkpad-home-armed ] &&
        [ -f /mnt/ext1/system/kaft-autostart.disabled ] &&
        [ -x "$launcher" ] && [ -x "$stock" ]; then
        exec "$launcher" --home-trial
    fi
    exec "$stock" "$@"
}
run_home "$@"
