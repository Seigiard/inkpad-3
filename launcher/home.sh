#!/bin/sh
# A failed or interrupted launch leaves the next desktop request with PocketBook.
dir=/mnt/ext1/applications/launcher-poc
launcher=/mnt/ext1/applications/Launcher.app
if [ -f /mnt/ext1/system/kaft-autostart.disabled ] &&
    [ ! -e "$dir/home.disabled" ] && [ -x "$launcher" ] &&
    mkdir "$dir/home.pending" 2>/dev/null && sync; then
    exec "$launcher" --home
fi
exec /ebrmain/bin/bookshelf.app "$@"
