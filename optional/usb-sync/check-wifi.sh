#!/bin/sh
set -eu
lab=${1:?Pass the private build directory printed by wifi.py}
cd "$(dirname "$0")/../.."
for initial in off on; do
docker run -e "INITIAL=$initial" --platform linux/arm/v7 --rm -i \
    -v "$lab/sync.app:/worker:ro" \
    -v "$PWD/build/launcher/sync-device-bin:/mnt/ext1/applications/syncthing/syncthing:ro" \
    arm32v7/debian:bookworm-slim sh -es <<'ARM'
# #given
mkdir -p /tmp/inkpad-home /ebrmain/bin /test
export PATH=/test:$PATH
cat >/ebrmain/bin/netagent <<'NET'
#!/bin/sh
echo "$*" >>/tmp/radio-calls
case "$2" in
    on) touch /tmp/radio-on ;;
    off) rm -f /tmp/radio-on ;;
esac
NET
printf '%s\n' '#!/bin/sh' 'test -f /tmp/radio-on && echo "inet addr"' >/test/ifconfig
chmod +x /ebrmain/bin/netagent /test/ifconfig
if [ "$INITIAL" = on ]; then touch /tmp/radio-on; fi
worker=/worker
if [ "$INITIAL" = off ]; then
    echo '1000.00 0' >/tmp/clock
    sed 's|/proc/uptime|/tmp/clock|g' /worker >/tmp/worker
    worker=/tmp/worker
    printf '%s\n' '#!/bin/sh' 'cut -d. -f1 /tmp/clock' >/test/date
    chmod +x /test/date
fi
sh "$worker" --launcher "$INITIAL" &
owner=$!
file=/tmp/inkpad-wifi-$owner/in/.syncthing.sample.bin.tmp
trap 'cat /tmp/inkpad-home/events /tmp/inkpad-sync.state' EXIT
if [ "$INITIAL" = off ]; then
    for n in $(seq 1 100); do
        grep -q 'receiver started' /tmp/inkpad-home/events 2>/dev/null && break
        sleep .1
    done
    echo '1149.00 0' >/tmp/next
    mv /tmp/next /tmp/clock
fi
for n in $(seq 1 40); do
    kill -0 "$owner" || exit 1
    grep -q " transfer " /tmp/inkpad-sync.state 2>/dev/null && break
    sleep 1
done
test -f "$file"
test -f /tmp/radio-on
first=$(du -k "$file" | cut -f1)
if [ "$INITIAL" = off ]; then
    echo '1151.00 0' >/tmp/next
    mv /tmp/next /tmp/clock
fi
sleep 5
test -f "$file"
second=$(du -k "$file" | cut -f1)
echo "$first -> $second KiB"
test "$second" -gt "$first"
kill -0 "$owner"
# #when
touch /tmp/inkpad-sync.export
wait "$owner"
# #then
test ! -e /tmp/inkpad-sync.lock
test ! -e "/tmp/inkpad-wifi-$owner"
test ! -e /mnt/ext1/Books
if grep -l '^syncthing$' /proc/[0-9]*/comm; then exit 1; fi
grep -q ' cancelled ' /tmp/inkpad-sync.state
grep -q 'USB during transfer' /tmp/inkpad-home/events
if [ "$INITIAL" = off ]; then
    test "$(cat /tmp/radio-calls)" = "$(printf 'net on\nnet off')"
    test ! -f /tmp/radio-on
else
    test ! -e /tmp/radio-calls
    test -f /tmp/radio-on
fi
echo "initial Wi-Fi $INITIAL restored"
ARM
done
