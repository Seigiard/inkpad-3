"""Generate a temporary loopback-only worker from the deployed sync script."""

import os
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

root = Path(__file__).resolve().parents[2]
build = root / "build/launcher"
os.umask(0o077)


def profiles():
    lines = ['mkdir sender receiver || fail_stage profiles "$?"']
    with tempfile.TemporaryDirectory(dir=build) as temp:
        subprocess.run(
            [
                "docker",
                "run",
                "--rm",
                "--network",
                "none",
                "--platform",
                "linux/arm/v7",
                "-v",
                f"{build}/sync-device-bin:/syncthing:ro",
                "-v",
                f"{temp}:/lab",
                "arm32v7/debian:bookworm-slim",
                "sh",
                "-ec",
                'for side in sender receiver; do /syncthing generate --home="/lab/$side" >/dev/null; done',
            ],
            check=True,
        )
        for side in ("sender", "receiver"):
            folder = Path(temp) / side
            config = ET.parse(folder / "config.xml").getroot()
            device = config.find("device")
            if device is None:
                raise ValueError(f"Missing device in {side} profile")
            lines.append(f"{side}={device.attrib['id']}")
            for name in ("cert.pem", "key.pem"):
                pem = (folder / name).read_text().strip()
                lines.extend(
                    [
                        f"cat >{side}/{name} <<'PEM' || fail_stage profile-write \"$?\"",
                        pem,
                        "PEM",
                    ]
                )
        lines.append(f"version={int(config.attrib['version'])}")
    return "\n".join(lines)


source = (root / "overlay/applications/sync.app").read_text()
setup = (Path(__file__).with_name("loopback.sh")).read_text()
setup = setup.replace("@PROFILES@", profiles())
start = source.index('[ -x "$home/syncthing" ]')
end = source.index("STMONITORED=yes", start)
source = source[:start] + setup + source[end:]
source = source.replace(
    "home=/mnt/ext1/applications/syncthing",
    """bin=/mnt/ext1/applications/syncthing/syncthing
created=no
lab=/tmp/inkpad-usb-$$
home=$lab/receiver
trace() {
    read -r up rest </proc/uptime
    echo "usb-test $up $1" >>/tmp/inkpad-home/events
}""",
)
source = source.replace(
    'stamp=$(birth "$$") || exit 1',
    'trace "worker entered"\nstamp=$(birth "$$") || { trace "cannot read process start"; exit 1; }',
)
source = source.replace(
    "if ! claim; then", 'if ! claim; then\n    trace "claim failed"'
)
source = source.replace("net=/ebrmain/bin/netagent", "net=/bin/false")
source = source.replace(
    '    stop_owned "$daemon"',
    '''    if [ -f "$base.export" ] || [ -f "$usb" ]; then trace "USB requested"; fi
    trace "stop result=$result receiver=$daemon sender=$agent"
    stop_owned "$daemon"
    trace "receiver waited result=$result"''',
)
source = source.replace(
    '    stop_owned "$agent"',
    """    stop_owned "$agent"
    trace "sender waited result=$result"
    if [ "$created" = yes ]; then cd /tmp && rm -rf "$lab"; fi""",
)
source = source.replace('"$home/syncthing"', '"$lab/syncthing"')
source = (
    source[: source.index("activity=$start")]
    + """trace "started receiver=$daemon sender=$agent"
seen=no
sampled=no
while :; do
    check_stop
    kill -0 "$daemon" 2>/dev/null || { wait "$daemon"; fail_stage receiver "$?"; }
    kill -0 "$agent" 2>/dev/null || { wait "$agent"; fail_stage sender "$?"; }
    elapsed=$(($(date +%s)-start))
    if [ "$elapsed" -ge 10 ] && [ "$sampled" = no ]; then peer_summary; sampled=yes; fi
    if [ "$elapsed" -ge 90 ]; then
        peer_summary
        if [ ! -f "$base.export" ] && [ ! -f "$usb" ] && [ -d /mnt/ext1/applications/launcher-poc ]; then
            echo "usb-test timeout elapsed=$elapsed partial=$seen $summary" >>/mnt/ext1/applications/launcher-poc/home.log
        fi
        finish timeout
    fi
    if [ -f "$lab/in/.syncthing.sample.bin.tmp" ] && [ "$seen" = no ]; then
        seen=yes
        peer_summary
        trace "partial file present"
        report transfer
    fi
    if [ -f "$lab/in/sample.bin" ]; then trace "transfer completed before USB"; finish cancelled; fi
    sleep 1
done
"""
)
assert "/Books" not in source and "netagent" not in source
out = root / "build/launcher/usb-test.app"
out.unlink(missing_ok=True)
out.write_text(source)
