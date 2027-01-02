#!/bin/sh
: "${log:?}" "${base:?}" "${usb:?}" "${lab:?}" "${bin:?}"
peer_summary() {
    flags=unknown
    if [ -r /sys/class/net/lo/flags ]; then read -r flags </sys/class/net/lo/flags; fi
    summary="lo=$flags"
    for peer in sender receiver; do
        output=sender.log
        if [ "$peer" = receiver ]; then output=$log; fi
        network=unknown
        while IFS= read -r line; do
            case "$line" in
                *"Established secure connection"*|*"Established connection"*) network=connected; break ;;
                *"network is unreachable"*|*"no route to host"*) network=no-route ;;
                *"cannot assign requested address"*) network=no-address ;;
                *"connection refused"*) network=refused ;;
                *"address already in use"*) network=port ;;
                *"TLS handshake"*) network=handshake ;;
                *"listener starting"*) network=listening ;;
            esac
        done <"$output"
        summary="$summary $peer=$network"
    done
    trace "$summary"
}

fail_stage() {
    reason=unknown
    case "$1" in
        sender|receiver)
            output=$log
            if [ "$1" = sender ]; then output=sender.log; fi
            while IFS= read -r line; do
                case "$line" in
                    *"no space left"*) reason=space ;;
                    *"permission denied"*) reason=permission ;;
                    *"cannot allocate memory"*|*"out of memory"*) reason=memory ;;
                    *"address already in use"*) reason=port ;;
                    *"read-only file system"*) reason="readonly" ;;
                    *"unknown flag"*|*"environment variable"*) reason=options ;;
                    *"database"*) reason=database ;;
                esac
            done <"$output" ;;
    esac
    trace "failed stage=$1 rc=$2 reason=$reason"
    if [ ! -f "$base.export" ] && [ ! -f "$usb" ] && [ -d /mnt/ext1/applications/launcher-poc ]; then
        echo "usb-test failed stage=$1 rc=$2 reason=$reason" >>/mnt/ext1/applications/launcher-poc/home.log
    fi
    finish failed
}
trace "setup"
report peer
mkdir "$lab" || fail_stage "mkdir" "$?"
created=yes
trace "lab created=$created"
cd "$lab" || fail_stage "cd" "$?"
export HOME="$lab" GOMAXPROCS=1 GOMEMLIMIT=32MiB STNOUPGRADE=1 STNORESTART=1 STMONITORED=yes
cp "$bin" "$lab/syncthing" || fail_stage "copy-binary" "$?"
chmod 700 "$lab/syncthing" || fail_stage "chmod" "$?"
mkdir -p in/.stfolder out/.stfolder || fail_stage "folders" "$?"
dd if=/dev/urandom of=out/sample.bin bs=4096 count=1024 2>/dev/null || fail_stage "payload" "$?"
check_stop
@PROFILES@
: "${sender:?}" "${receiver:?}" "${version:?}"
configure() {
    cat >"$1/config.xml" <<XML
<configuration version="$version">
<folder id="usb-test" path="$lab/$2" type="$3" fsWatcherEnabled="false" rescanIntervalS="300">
<device id="$sender"/><device id="$receiver"/><minDiskFree unit="%">0</minDiskFree>
</folder>
<device id="$sender" name="sender"><address>tcp://127.0.0.1:28401</address></device>
<device id="$receiver" name="receiver"><address>tcp://127.0.0.1:28402</address></device>
<gui enabled="false"/>
<options>
<listenAddress>tcp://127.0.0.1:$4</listenAddress>
<globalAnnounceEnabled>false</globalAnnounceEnabled><localAnnounceEnabled>false</localAnnounceEnabled>
<relaysEnabled>false</relaysEnabled><natEnabled>false</natEnabled>
<urAccepted>-1</urAccepted><crashReportingEnabled>false</crashReportingEnabled>
<autoUpgradeIntervalH>0</autoUpgradeIntervalH><minHomeDiskFree unit="%">0</minHomeDiskFree>
<limitBandwidthInLan>true</limitBandwidthInLan><maxSendKbps>64</maxSendKbps>
</options>
</configuration>
XML
}
configure sender out sendonly 28401 || fail_stage "sender-config" "$?"
configure receiver in receiveonly 28402 || fail_stage "receiver-config" "$?"
check_stop
./syncthing --home="$lab/sender" >sender.log 2>&1 &
agent=$!
trace "sender started pid=$agent"
check_stop
