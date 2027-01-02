report peer
mkdir "$lab" || finish failed
created=yes
cd "$lab" || finish failed
export HOME="$lab" GOMAXPROCS=1 GOMEMLIMIT=32MiB STNOUPGRADE=1 STNORESTART=1 STMONITORED=yes
cp "$bin" "$lab/syncthing" || finish failed
chmod 700 "$lab/syncthing" || finish failed
mkdir -p in/.stfolder out/.stfolder || finish failed
dd if=/dev/urandom of=out/sample.bin bs=65536 count=64 2>/dev/null || finish failed
for side in sender receiver; do
    check_stop
    ./syncthing generate --home="$lab/$side" >generate.log 2>&1 || finish failed
done
device_id() {
    sed -n 's/^    <device id="\([^"]*\)".*/\1/p' "$1/config.xml" | head -n 1
}
sender=$(device_id sender)
receiver=$(device_id receiver)
[ -n "$sender" ] && [ -n "$receiver" ] && [ "$sender" != "$receiver" ] || finish failed
configure() {
    version=$(sed -n 's/^<configuration version="\([0-9]*\)".*/\1/p' "$1/config.xml")
    [ -n "$version" ] || return 1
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
configure sender out sendonly 28401 || finish failed
configure receiver in receiveonly 28402 || finish failed
check_stop
./syncthing --home="$lab/sender" >sender.log 2>&1 &
agent=$!
check_stop
