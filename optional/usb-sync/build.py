"""Generate a temporary loopback-only worker from the deployed sync script."""
from pathlib import Path

root = Path(__file__).resolve().parents[2]
source = (root / "overlay/applications/sync.app").read_text()
setup = (Path(__file__).with_name("loopback.sh")).read_text()
start = source.index('[ -x "$home/syncthing" ]')
end = source.index('STMONITORED=yes', start)
source = source[:start] + setup + source[end:]
source = source.replace('home=/mnt/ext1/applications/syncthing', '''bin=/mnt/ext1/applications/syncthing/syncthing
created=no
lab=/tmp/inkpad-usb-$$
home=$lab/receiver
trace() {
    read -r up rest </proc/uptime
    echo "usb-test $up $1" >>/tmp/inkpad-home/events
}''')
source = source.replace('stamp=$(birth "$$") || exit 1', 'trace "worker entered"\nstamp=$(birth "$$") || { trace "cannot read process start"; exit 1; }')
source = source.replace('if ! claim; then', 'if ! claim; then\n    trace "claim failed"')
source = source.replace('net=/ebrmain/bin/netagent', 'net=/bin/false')
source = source.replace('    stop_owned "$daemon"', '''    if [ -f "$base.export" ] || [ -f "$usb" ]; then trace "USB requested"; fi
    trace "stop result=$result receiver=$daemon sender=$agent"
    stop_owned "$daemon"
    trace "receiver waited result=$result"''')
source = source.replace('    stop_owned "$agent"', '''    stop_owned "$agent"
    trace "sender waited result=$result"
    if [ "$created" = yes ]; then rm -rf "$lab"; fi''')
source = source.replace('"$home/syncthing"', '"$lab/syncthing"')
source = source[:source.index('activity=$start')] + '''trace "started receiver=$daemon sender=$agent"
seen=no
while :; do
    check_stop
    kill -0 "$daemon" 2>/dev/null || { wait "$daemon"; fail_stage receiver "$?"; }
    kill -0 "$agent" 2>/dev/null || { wait "$agent"; fail_stage sender "$?"; }
    [ $(($(date +%s)-start)) -lt 90 ] || finish timeout
    if [ -f "$lab/in/.syncthing.sample.bin.tmp" ] && [ "$seen" = no ]; then
        seen=yes
        trace "partial file present"
        report transfer
    fi
    if [ -f "$lab/in/sample.bin" ]; then trace "transfer completed before USB"; finish cancelled; fi
    sleep 1
done
'''
assert "/Books" not in source and "netagent" not in source
out = root / "build/launcher/usb-test.app"
out.write_text(source)
