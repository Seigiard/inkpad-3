"""Start a disposable send-only peer and build the paired USB probe."""

import ipaddress
import os
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

root = Path(__file__).resolve().parents[2]
build = root / "build/launcher"
address = ipaddress.IPv4Address(sys.argv[1])
if not address.is_private or address.is_loopback or address.is_unspecified:
    raise ValueError("Supply the Mac's private Wi-Fi address")
os.umask(0o077)
lab = Path(tempfile.mkdtemp(prefix="wifi-", dir=build))
print(lab, flush=True)
docker = [
    "docker",
    "run",
    "--platform",
    "linux/arm/v7",
    "-v",
    f"{build}/sync-device-bin:/syncthing:ro",
]
image = "arm32v7/debian:bookworm-slim"
subprocess.run(
    docker
    + [
        "--rm",
        "--network",
        "none",
        "-v",
        f"{lab}:/lab",
        image,
        "sh",
        "-ec",
        'for side in sender receiver; do /syncthing generate --home="/lab/$side" >/dev/null; done',
    ],
    check=True,
)
send = lab / "sender"
recv = lab / "receiver"
ids = []
for side in (send, recv):
    device = ET.parse(side / "config.xml").find("device")
    if device is None:
        raise ValueError(f"Missing device in {side.name} profile")
    ids.append(device.attrib["id"])
version = int(ET.parse(send / "config.xml").getroot().attrib["version"])


def config(sender):
    mode = "sendonly" if sender else "receiveonly"
    path = "/sample" if sender else "$lab/in"
    listen = "tcp://0.0.0.0:28401" if sender else "tcp://0.0.0.0:0"
    return f"""<configuration version="{version}">
<folder id="wifi-test" path="{path}" type="{mode}" fsWatcherEnabled="false" rescanIntervalS="300">
<device id="{ids[0]}"/><device id="{ids[1]}"/><minDiskFree unit="%">0</minDiskFree>
</folder>
<device id="{ids[0]}" name="mac"><address>tcp://{address}:28401</address></device>
<device id="{ids[1]}" name="reader"><address>dynamic</address></device>
<gui enabled="false"/>
<options>
<listenAddress>{listen}</listenAddress>
<globalAnnounceEnabled>false</globalAnnounceEnabled><localAnnounceEnabled>false</localAnnounceEnabled>
<natEnabled>false</natEnabled><relaysEnabled>false</relaysEnabled><urAccepted>-1</urAccepted>
<crashReportingEnabled>false</crashReportingEnabled><autoUpgradeIntervalH>0</autoUpgradeIntervalH>
<minHomeDiskFree unit="%">0</minHomeDiskFree><limitBandwidthInLan>true</limitBandwidthInLan>
<maxSendKbps>64</maxSendKbps><reconnectionIntervalS>5</reconnectionIntervalS>
</options></configuration>"""


(send / "config.xml").write_text(config(True))
sample = lab / "sample"
(sample / ".stfolder").mkdir(parents=True)
(sample / "sample.bin").write_bytes(os.urandom(6 * 1024 * 1024))
setup = """check_stop
mkdir "$lab" || finish failed
created=yes
cd "$lab" || finish failed
export HOME="$lab" GOMAXPROCS=1 GOMEMLIMIT=32MiB
mkdir -p in/.stfolder receiver || finish failed
cp "$bin" "$lab/syncthing" || finish failed
chmod 700 "$lab/syncthing" || finish failed
check_stop
"""
for name in ("cert.pem", "key.pem"):
    setup += f"cat >receiver/{name} <<'PEM' || finish failed\n{(recv / name).read_text().strip()}\nPEM\n"
setup += f"cat >receiver/config.xml <<XML || finish failed\n{config(False)}\nXML\ncheck_stop\n"
source = (root / "overlay/applications/sync.app").read_text()
source = source.replace(
    "home=/mnt/ext1/applications/syncthing",
    """bin=/mnt/ext1/applications/syncthing/syncthing
lab=/tmp/inkpad-wifi-$$
home=$lab/receiver
created=no
trace() {
    read -r up rest </proc/uptime
    echo "wifi-test $up $1" >>/tmp/inkpad-home/events
}""",
)
source = (
    source[: source.index('[ -x "$home/syncthing" ]')]
    + setup
    + source[source.index("report wifi") :]
)
source = source.replace('"$home/syncthing"', '"$lab/syncthing"')
source = source.replace(
    "report wifi", 'trace "initial radio ${2:-standalone}"\nreport wifi'
)
source = source.replace("report peer", 'trace "network ready"\nreport peer')
source = source.replace(
    '    report "$result"',
    '    trace "restore=$restore result=$result"\n    report "$result"',
)
source = source.replace(
    '    stop_owned "$daemon"',
    """    trace "stop $result"
    stop_owned "$daemon"
    trace "receiver waited $result"
    if [ "$created" = yes ]; then cd /tmp && rm -rf "$lab"; fi""",
)
source = (
    source[: source.index("start=$(date +%s)", source.index("daemon=$!"))]
    + """phase=waiting
read -r stamp rest </proc/uptime || finish failed
deadline=$((${stamp%%.*} + 150))
trace "receiver started"
partial=$lab/in/.syncthing.sample.bin.tmp
while :; do
    kill -0 "$daemon" 2>/dev/null || finish failed
    if [ -f "$lab/in/sample.bin" ]; then trace "completed before USB"; finish cancelled; fi
    read -r stamp rest </proc/uptime || finish failed
    now=${stamp%%.*}
    if [ "$phase" = waiting ] && [ -f "$partial" ]; then
        phase=transfer
        deadline=$((now + 150))
        trace "partial file present"
        report transfer
    fi
    if [ -f "$base.export" ] || [ -f "$usb" ]; then
        if [ -f "$partial" ]; then trace "USB during transfer"; else trace "USB without partial file"; fi
        finish cancelled
    fi
    check_stop
    if [ "$now" -ge "$deadline" ]; then trace "timeout during $phase"; finish timeout; fi
    sleep 1
done
"""
)
assert "/Books" not in source and "generate --home" not in source
worker = lab / "sync.app"
worker.write_text(source)
subprocess.run(["shellcheck", "-s", "sh", worker], check=True)
subprocess.run(
    docker
    + [
        "-d",
        "--name",
        "inkpad-" + lab.name,
        "--health-cmd",
        "grep -q ':6EF1 .* 0A ' /proc/net/tcp /proc/net/tcp6",
        "--health-interval=15s",
        "--health-timeout=4s",
        "-p",
        f"{address}:28401:28401/tcp",
        "-v",
        f"{send}:/sender",
        "-v",
        f"{sample}:/sample:ro",
        "-e",
        "STMONITORED=yes",
        "-e",
        "STNOUPGRADE=1",
        "-e",
        "STNORESTART=1",
        image,
        "timeout",
        "-k",
        "5",
        "1800",
        "/syncthing",
        "--home=/sender",
    ],
    check=True,
)
