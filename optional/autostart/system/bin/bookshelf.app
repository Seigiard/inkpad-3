#!/bin/sh
# The stock desktop starts USB and task management. Never wait for Kaft here.
(
    reader=/mnt/ext1/applications/kaft.app
    disabled=/mnt/ext1/system/kaft-autostart.disabled
    log=/mnt/ext1/applications/kaft/boot.log
    record() {
        echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >> "$log"
    }

    record "Desktop requested (v2)"
    boot=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)
    case "$boot" in
        ''|*[!0-9a-fA-F-]*) boot=once; record "Using temporary marker" ;;
    esac
    marker="/tmp/kaft-boot.$boot"
    if ! mkdir "$marker"; then
        if [ -d "$marker" ]; then
            record "Skipped: already attempted this boot"
        else
            record "Skipped: cannot create boot marker"
        fi
        exit 0
    fi
    sleep 8
    attempts=0
    until pidof taskmgr.app >/dev/null; do
        if [ "$attempts" -ge 10 ]; then
            record "Skipped: taskmgr.app unavailable"
            exit 0
        fi
        sleep 2
        attempts=$((attempts + 1))
    done
    record "Task manager ready"
    if [ -e "$disabled" ]; then
        record "Skipped: disabled"
        exit 0
    fi
    if [ ! -x "$reader" ] || [ ! -x /mnt/ext1/applications/kaft/reader.lua ]; then
        record "Skipped: missing Kaft"
        exit 0
    fi
    for name in kaft koreader; do
        pid=$(cat "/tmp/$name.pid" 2>/dev/null)
        case "$pid" in
            ''|*[!0-9]*) continue ;;
        esac
        if kill -0 "$pid" 2>/dev/null; then
            record "Skipped: $name already running"
            exit 0
        fi
    done
    if ! command -v setsid >/dev/null; then
        record "Skipped: setsid unavailable"
        exit 0
    fi
    record "Starting Kaft"
    export KAFT_AUTOSTART=1
    setsid "$reader"
    record "Kaft launcher exited: $?"
) </dev/null >/dev/null 2>&1 &
exec /ebrmain/bin/bookshelf.app "$@"
