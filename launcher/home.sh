#!/bin/sh
# A failed or interrupted launch leaves the next desktop request with PocketBook.
dir=/mnt/ext1/applications/launcher-poc
launcher=/mnt/ext1/applications/Launcher.app
# The firmware restarts Home. Count only requests following an unclean exit.
allow_restart() {
    [ -e running ] || return 0
    read -r uptime rest </proc/uptime || return 1
    now=${uptime%%.*}
    case "$now" in ''|*[!0-9]*) return 1 ;; esac
    if [ -f last-failure ]; then
        read -r last <last-failure || return 1
        case "$last" in ''|*[!0-9]*) return 1 ;; esac
        if [ "$now" -ge "$last" ] && [ "$((now - last))" -lt 60 ]; then
            echo "uptime=$now repeated Home failure; using PocketBook" >>"$dir/home.log"
            rm -f running last-failure
            return 1
        fi
    fi
    echo "$now" >last-failure && rm -f running || return 1
    echo "uptime=$now unexpected Home exit; retrying" >>"$dir/home.log"
    return 0
}

if [ -f /mnt/ext1/system/kaft-autostart.disabled ] &&
    [ ! -e /tmp/inkpad-home/stock ] &&
    [ ! -e "$dir/home.disabled" ] && [ -x "$launcher" ] &&
    mkdir "$dir/home.pending" 2>/dev/null && sync; then
    # Leave neither the working directory nor the running executable on the USB volume.
    if cd /tmp && mkdir -p inkpad-home && cd inkpad-home && allow_restart &&
        cp "$launcher" Launcher.new && chmod 700 Launcher.new &&
        mv -f Launcher.new Launcher.app && [ -x Launcher.app ]; then
        exec /tmp/inkpad-home/Launcher.app --home
    fi
fi
exec /ebrmain/bin/bookshelf.app "$@"
