#!/ebrmain/bin/run_script -clear_screen -bitmap=ci_autosync_cloud &
# One-tap Syncthing session: Wi-Fi on, sync until nothing changes for a while,
# then stop Syncthing, turn Wi-Fi off and rescan the PocketBook library.
#
# Syncthing's API is unreachable here (the reader has no loopback interface),
# so progress is read from its log and from in-flight temp files instead.

ST_HOME=/mnt/ext1/applications/syncthing
LIB=/mnt/ext1/Books
LOG="$ST_HOME/syncthing.log"
DIALOG=/ebrmain/bin/dialog
NETAGENT=/ebrmain/bin/netagent

CONNECT_TIMEOUT=180 # seconds to reach Mac or HomeLab
QUIET=45            # seconds without downloads before the session ends
MAX_TIME=1800       # hard limit for the whole session

stop_all() {
	killall syncthing 2>/dev/null
	sleep 2
	$NETAGENT net off >/dev/null 2>&1
}

rescan_library() {
	/ebrmain/bin/scanner.app &
	sleep 3
	killall scanner.app >/dev/null 2>&1
}

# Start from a clean session so the log holds only this run
killall syncthing 2>/dev/null && sleep 2
[ -f "$LOG" ] && mv -f "$LOG" "$ST_HOME/syncthing.prev.log"

timeout -t 3 $DIALOG 1 "" "Sync started. It stops by itself when done." "OK"

$NETAGENT net on >/dev/null 2>&1 &
waited=0
while [ $waited -lt 60 ]; do
	ifconfig eth0 2>/dev/null | grep -q 'inet addr' && break
	sleep 2
	waited=$((waited + 2))
done

setsid "$ST_HOME/syncthing" --home="$ST_HOME" \
	--log-file="$LOG" --log-max-size=1048576 --log-max-old-files=1 \
	>"$ST_HOME/stdout.log" 2>&1 &

start=$(date +%s)
connected=""
last_activity=$start
last_count=0
result="done"

while :; do
	sleep 5
	now=$(date +%s)

	if ! pidof syncthing >/dev/null; then
		result="crashed"
		break
	fi

	if [ -z "$connected" ]; then
		if grep -q 'Established secure connection' "$LOG" 2>/dev/null; then
			connected=1
			last_activity=$now
		elif [ $((now - start)) -ge $CONNECT_TIMEOUT ]; then
			result="no_peer"
			break
		fi
		continue
	fi

	count=$(grep -c -E 'Synced file|Deleted file' "$LOG" 2>/dev/null)
	if [ "$count" != "$last_count" ]; then
		last_count=$count
		last_activity=$now
	fi
	# A download in progress leaves .syncthing.*.tmp files in the library
	if [ -n "$(find "$LIB" -name '.syncthing.*.tmp' 2>/dev/null | head -n 1)" ]; then
		last_activity=$now
	fi

	[ $((now - last_activity)) -ge $QUIET ] && break
	if [ $((now - start)) -ge $MAX_TIME ]; then
		result="timeout"
		break
	fi
done

stop_all
rescan_library
sync

case $result in
done) $DIALOG 1 "" "Sync done. Files updated: $last_count." "OK" ;;
no_peer) $DIALOG 3 "" "Sync stopped: Mac and HomeLab are not reachable." "OK" ;;
crashed) $DIALOG 3 "" "Sync stopped: Syncthing exited. See applications/syncthing/syncthing.log." "OK" ;;
timeout) $DIALOG 2 "" "Sync stopped after 30 minutes. Files updated: $last_count. Run it again to continue." "OK" ;;
esac
