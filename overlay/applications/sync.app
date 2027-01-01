#!/bin/sh
# Launcher invokes this same worker with /bin/sh and a confirmed radio state.
umask 077
base=/tmp/inkpad-sync
home=/mnt/ext1/applications/syncthing
net=/ebrmain/bin/netagent
log=$base.$$.log
stop=$base.$$.stop
usb=$base.$$.usb
changes=0
agent=
daemon=
restore=no
result=failed
standalone=yes
if [ "${1:-}" = --launcher ]; then standalone=no; fi

notify() {
    if [ "$standalone" = yes ]; then
        /ebrmain/bin/dialog 1 Syncthing "$1" OK
    fi
}

# Link a complete PID file so competing starts never observe a half-written owner.
echo "$$" > "$base.$$.owner" || exit 1
if [ -f "$base.lock" ] && mkdir "$base.recover" 2>/dev/null; then
    owner=$(cat "$base.lock" 2>/dev/null)
    case "$owner" in
        ''|*[!0-9]*) : ;;
        *) if ! kill -0 "$owner" 2>/dev/null; then rm -f "$base.lock"; fi ;;
    esac
    rmdir "$base.recover"
fi
if ! ln "$base.$$.owner" "$base.lock" 2>/dev/null; then
    rm -f "$base.$$.owner"
    notify "Синхронизация уже запущена"
    exit 0
fi
rm -f "$base.$$.owner"

report() {
    printf '%s %s %s %s\n' "$$" "$1" "$changes" "$(date +%s)" > "$base.$$.new" &&
        mv -f "$base.$$.new" "$base.state"
}

finish() {
    result=$1
    exit 0
}

stop_owned() {
    [ -n "$1" ] && kill -0 "$1" 2>/dev/null || return 0
    kill -TERM "$1" 2>/dev/null || return 0
    retries=8
    while kill -0 "$1" 2>/dev/null; do
        [ "$retries" -gt 0 ] || return 1
        retries=$((retries-1))
        sleep 1
    done
    wait "$1" 2>/dev/null || :
}

cleanup() {
    trap - EXIT
    trap '' TERM INT HUP
    stop_owned "$daemon" || result=cleanup
    stop_owned "$agent" || result=cleanup
    if [ "$restore" = yes ] && [ ! -f "$base.$$.keep" ]; then
        "$net" net off >/dev/null 2>&1 || result=cleanup
    fi
    if [ "$result" = "done" ]; then
        date +%s > "$base.last.new" && mv -f "$base.last.new" "$base.last"
    fi
    report "$result"
    if [ -f "$usb" ]; then standalone=no; fi
    rm -f "$log" "$usb" "$stop" "$base.$$.keep" "$base.$$.new" "$base.lock"
    case "$result" in
        done) notify "Сеанс завершён. Изменений: $changes" ;;
        busy) notify "Syncthing уже работает" ;;
        cancelled) notify "Синхронизация остановлена" ;;
        *) notify "Синхронизация не завершена. Проверьте сеть и Syncthing." ;;
    esac
}
trap cleanup EXIT
trap 'finish cancelled' TERM INT HUP

check_stop() {
    if [ -f "$usb" ] || [ -f "$stop" ]; then finish cancelled; fi
}

check_stop
if pidof syncthing >/dev/null 2>&1; then finish busy; fi
[ -x "$home/syncthing" ] && [ -s "$home/config.xml" ] || finish missing
report wifi
if [ "${2:-}" = off ] || { [ "$standalone" = yes ] && [ ! -d /sys/class/net/eth0 ]; }; then
    restore=yes
    "$net" net on >/dev/null 2>&1 &
    agent=$!
fi
start=$(date +%s)
while ! ifconfig eth0 2>/dev/null | grep -q 'inet '; do
    check_stop
    [ $(($(date +%s)-start)) -lt 60 ] || finish offline
    sleep 1
done
check_stop
if pidof syncthing >/dev/null 2>&1; then restore=no; finish busy; fi
report peer
check_stop
STNORESTART=1 STNOUPGRADE=1 "$home/syncthing" --home="$home" >"$log" 2>&1 &
daemon=$!
start=$(date +%s)
activity=$start
connected=no
while :; do
    check_stop
    kill -0 "$daemon" 2>/dev/null || finish failed
    now=$(date +%s)
    [ $((now-start)) -lt 1800 ] || finish timeout
    if [ "$connected" = no ]; then
        if grep -q 'Established secure connection' "$log"; then
            connected=yes
            activity=$now
        elif [ $((now-start)) -ge 180 ]; then
            finish unreachable
        fi
    fi
    if [ "$connected" = yes ]; then
        total=$(grep -cE 'Synced file|Deleted file' "$log")
        if [ "$changes" != "$total" ] || find /mnt/ext1/Books -name '.syncthing.*.tmp' 2>/dev/null | grep -q .; then
            changes=$total
            activity=$now
            report transfer
        else
            report quiet
        fi
        if [ $((now-activity)) -ge 45 ]; then
            if grep -qE 'Failed to sync|Failed to pull' "$log"; then finish errors; fi
            finish "done"
        fi
    fi
    for _ in 1 2 3; do
        check_stop
        sleep 1
    done
done
