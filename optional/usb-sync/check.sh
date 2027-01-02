#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
python3 optional/usb-sync/build.py
shellcheck -s sh build/launcher/usb-test.app
docker run --network none --platform linux/arm/v7 --rm -i \
    -v "$PWD/build/launcher/usb-test.app:/worker:ro" \
    -v "$PWD/build/launcher/sync-device-bin:/mnt/ext1/applications/syncthing/syncthing:ro" \
    arm32v7/debian:bookworm-slim sh -es <<'ARM'
# #given
mkdir /tmp/inkpad-home
sh /worker --launcher off &
owner=$!
lab=/tmp/inkpad-usb-$owner
trap 'cat /tmp/inkpad-home/events /tmp/inkpad-sync.state; tail "$lab/sender.log" /tmp/inkpad-sync.*.log 2>/dev/null || :' EXIT
for n in $(seq 1 30); do
    kill -0 "$owner" || exit 1
    grep -q ' transfer ' /tmp/inkpad-sync.state 2>/dev/null && break
    sleep 1
done
file=$lab/in/.syncthing.sample.bin.tmp
first=$(du -k "$file" | cut -f1)
sleep 4
second=$(du -k "$file" | cut -f1)
echo "$first -> $second KiB"
test "$second" -gt "$first"
# #when
touch /tmp/inkpad-sync.export
wait "$owner"
# #then
test ! -e /tmp/inkpad-sync.lock
test ! -e "$lab"
test ! -e /mnt/ext1/Books
if grep -l '^syncthing$' /proc/[0-9]*/comm; then exit 1; fi
grep -q ' cancelled ' /tmp/inkpad-sync.state
ARM

# #given No executable is available to stage.
docker run --network none --platform linux/arm/v7 --rm -i \
    -v "$PWD/build/launcher/usb-test.app:/worker:ro" \
    arm32v7/debian:bookworm-slim sh -es <<'ARM'
mkdir /tmp/inkpad-home
# #when
sh /worker --launcher off
# #then
grep 'failed stage=copy-binary rc=1' /tmp/inkpad-home/events
test ! -e /tmp/inkpad-sync.lock
ARM
