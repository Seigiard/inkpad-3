fail_stage() {
    trace "failed stage=$1 rc=$2"
    if [ ! -f "$base.export" ] && [ ! -f "$usb" ] && [ -d /mnt/ext1/applications/launcher-poc ]; then
        echo "usb-test failed stage=$1 rc=$2" >>/mnt/ext1/applications/launcher-poc/home.log
    fi
    finish failed
}
trace "setup"
report peer
mkdir "$lab" || fail_stage "mkdir" "$?"
created=yes
cd "$lab" || fail_stage "cd" "$?"
export HOME="$lab" GOMAXPROCS=1 GOMEMLIMIT=32MiB STNOUPGRADE=1 STNORESTART=1 STMONITORED=yes
cp "$bin" "$lab/syncthing" || fail_stage "copy-binary" "$?"
chmod 700 "$lab/syncthing" || fail_stage "chmod" "$?"
mkdir -p in/.stfolder out/.stfolder || fail_stage "folders" "$?"
dd if=/dev/urandom of=out/sample.bin bs=4096 count=1024 2>/dev/null || fail_stage "payload" "$?"
for side in sender receiver; do
    check_stop
    ./syncthing generate --home="$lab/$side" >generate.log 2>&1 || fail_stage "generate-$side" "$?"
done
device_id() {
    while IFS= read -r line; do
        case "$line" in
            *'<device id="'*) value=${line#*'<device id="'}; echo "${value%%\"*}"; return ;;
        esac
    done < "$1/config.xml"
}
sender=$(device_id sender)
receiver=$(device_id receiver)
[ -n "$sender" ] && [ -n "$receiver" ] && [ "$sender" != "$receiver" ] || fail_stage "identities" 1
configure() {
    IFS= read -r line < "$1/config.xml" || return 1
    value=${line#*'version="'}
    version=${value%%\"*}
    case "$version" in ''|*[!0-9]*) return 1 ;; esac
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
check_stop
