#!/bin/sh
# A failed or interrupted launch leaves the next desktop request with PocketBook.
dir=/mnt/ext1/applications/launcher-poc
launcher=/mnt/ext1/applications/Launcher.app
if [ -f /mnt/ext1/system/kaft-autostart.disabled ] &&
    [ ! -e "$dir/home.disabled" ] && [ -x "$launcher" ] &&
    mkdir "$dir/home.pending" 2>/dev/null && sync; then
    # Leave neither the working directory nor the running executable on the USB volume.
    if cd /tmp && mkdir -p inkpad-home && cd inkpad-home &&
        cp "$launcher" Launcher.new && chmod 700 Launcher.new &&
        mv -f Launcher.new Launcher.app && [ -x Launcher.app ]; then
        exec /tmp/inkpad-home/Launcher.app --home
    fi
fi
exec /ebrmain/bin/bookshelf.app "$@"
