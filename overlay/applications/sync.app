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
cause=worker
standalone=yes
if [ "${1:-}" = --launcher ]; then standalone=no; fi

notify() {
    if [ "$standalone" = yes ]; then
        /ebrmain/bin/dialog 1 Syncthing "$1" OK
    fi
}

cancelled=no
trap 'cancelled=yes' TERM INT HUP

# Field 22 follows the parenthesized process name and 19 other fields.
birth() {
    read -r line <"/proc/$1/stat" || return 1
    fields=${line##*) }
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19; do fields=${fields#* }; done
    echo "${fields%% *}"
}

# Every claimant must pass the same gate, including when the old owner exits
# between reading its PID and removing a stale lock.
claim() {
    mkdir "$base.recover" 2>/dev/null || return 1

    if [ -f "$base.lock" ]; then
        token=$(cat "$base.lock" 2>/dev/null)
        owner=${token%% *}
        case "$owner" in
            ''|*[!0-9]*) : ;;
            *) if ! kill -0 "$owner" 2>/dev/null ||
                { [ "$token" != "$owner" ] && stamp=$(birth "$owner") && [ "$token" != "$owner $stamp" ]; }; then
                rm -f "$base.lock"
            fi ;;
        esac
    fi
    claimed=no
    if echo "$identity" > "$base.$$.owner" && ln "$base.$$.owner" "$base.lock" 2>/dev/null; then
        claimed=yes
    fi
    rm -f "$base.$$.owner"
    rmdir "$base.recover"
    [ "$claimed" = yes ]
}

if [ "$standalone" = yes ] && [ -f "$base.export" ]; then
    notify "Отключите USB и откройте Launcher"
    exit 0
fi
stamp=$(birth "$$") || exit 1
identity="$$ $stamp"
if ! claim; then
    notify "Синхронизация уже запущена"
    exit 0
fi

record_sync() {
    [ -d /tmp/inkpad-home ] || return 0
    read -r uptime _ </proc/uptime || return 0
    printf 'sync uptime=%s worker=%s %s\n' "$uptime" "$$" "$1" 2>/dev/null >>/tmp/inkpad-home/events || :
}

report() {
    printf '%s %s %s %s\n' "$$" "$1" "$changes" "$(date +%s)" > "$base.$$.new" &&
        mv -f "$base.$$.new" "$base.state"
}

finish() {
    result=$1
    exit 0
}

# Check parentage before signaling because the shell can reap a child early.
owned() {
    [ -n "$1" ] && [ -r "/proc/$1/stat" ] || return 1
    read -r stat <"/proc/$1/stat" || return 1
    fields=${stat##*) }
    fields=${fields#* }
    [ "${fields%% *}" = "$$" ]
}

await_child() {
    retries=$2
    while owned "$1" && [ "$retries" -gt 0 ]; do
        retries=$((retries-1))
        sleep 1
        if [ "$1" = "$daemon" ] && { [ -f "$usb" ] || [ -f "$base.export" ]; }; then break; fi
    done
    if owned "$1"; then
        result=cleanup
        kill -KILL "$1" 2>/dev/null || :
    fi
    wait "$1" 2>/dev/null
}

stop_owned() {
    [ -n "$1" ] || return 0
    if owned "$1"; then
        kill -TERM "$1" 2>/dev/null || :
    fi
    await_child "$1" 8 || :
}

cleanup() {
    trap - EXIT
    trap '' TERM INT HUP
    stop_owned "$daemon"
    stop_owned "$agent"
    if [ "$restore" = yes ] && [ ! -f "$base.$$.keep" ]; then
        "$net" net off >/dev/null 2>&1 &
        await_child "$!" 8 || result=cleanup
    fi
    if [ "$result" = "done" ]; then
        date +%s > "$base.last.new" && mv -f "$base.last.new" "$base.last"
    fi
    report "$result"
    record_sync "end cause=$cause result=$result"
    if [ -f "$usb" ] || [ -f "$base.export" ]; then standalone=no; fi
    rm -f "$log" "$usb" "$stop" "$base.$$.keep" "$base.$$.new"
    if [ "$(cat "$base.lock" 2>/dev/null)" = "$identity" ]; then rm -f "$base.lock"; fi
    case "$result" in
        done) notify "Сеанс завершён. Изменений: $changes" ;;
        busy) notify "Syncthing уже работает" ;;
        cancelled) notify "Синхронизация остановлена" ;;
        *) notify "Синхронизация не завершена. Проверьте сеть и Syncthing." ;;
    esac
}
trap cleanup EXIT
record_sync start

check_stop() {
    if [ -f "$base.export" ] || [ -f "$usb" ]; then
        cause=usb
    elif [ "$cancelled" = yes ]; then
        cause=signal
    elif [ -f "$stop" ]; then
        cause=stop
        if [ -f "$base.$$.keep" ]; then cause=wifi; fi
    else
        return 0
    fi
    finish cancelled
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
STMONITORED=yes STNORESTART=1 STNOUPGRADE=1 "$home/syncthing" --home="$home" >"$log" 2>&1 &
daemon=$!
record_sync "receiver=$daemon"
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
