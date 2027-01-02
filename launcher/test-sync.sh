#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
docker run -i --rm --network none --platform linux/arm/v7 \
    -v "$PWD/overlay/applications/sync.app:/worker:ro" arm32v7/debian@sha256:b1e01ee52612a4fc28103db8e354ff22b638dc1c9ff95f6ba3157c295ee397eb sh -es <<'ARM'
base=/tmp/inkpad-sync
home=/mnt/ext1/applications/syncthing
mkdir -p "$home" /test /ebrmain/bin
export PATH=/test:$PATH
echo configured >"$home/config.xml"
printf '%s\n' '#!/bin/sh' 'echo "inet addr"' >/test/ifconfig
cat >/test/pidof <<'SH'
#!/bin/sh
if [ "$SESSION" = contender ]; then
    touch /tmp/claimed
    while [ ! -e /tmp/go ]; do sleep .05; done
fi
exit 1
SH
cat >/test/cat <<'SH'
#!/bin/sh
/bin/cat "$@"
if [ "$SESSION" = recovery ] && [ "$1" = /tmp/inkpad-sync.lock ]; then
    touch /tmp/read
    while [ ! -e /tmp/go ]; do sleep .05; done
fi
SH
cat >"$home/syncthing" <<'SH'
#!/bin/sh
[ "$STMONITORED" = yes ] || exit 1
if [ "$SESSION" = slow ]; then trap '' TERM; fi
echo $$ >>/tmp/started
exec sleep 25
SH
chmod +x /test/* "$home/syncthing"
await_file() {
    for i in $(seq 1 100); do [ -s "$1" ] && return 0; sleep .05; done
    echo "Missing $1" >&2
    exit 1
}
# #given A child ignores graceful shutdown.
SESSION=slow sh /worker --launcher on &
owner=$!
await_file /tmp/started
daemon=$(cat /tmp/started)
# #when
touch "$base.$owner.usb"
for i in $(seq 1 30); do [ -f "$base.lock" ] || break; sleep .1; done
# #then
test ! -f "$base.lock"
if kill -0 "$daemon" 2>/dev/null; then echo 'released a live daemon' >&2; exit 1; fi
wait "$owner"
echo 'slow shutdown OK'
# #given Pause a contender after it reads the old owner, then retire that owner.
rm /tmp/started
sh /worker --launcher on &
owner=$!
await_file /tmp/started
SESSION=recovery sh /worker --launcher on &
b=$!
for i in $(seq 1 100); do [ -e /tmp/read ] && break; sleep .05; done
test -e /tmp/read
touch "$base.$owner.stop"
wait "$owner"
# #when
SESSION=contender sh /worker --launcher on &
c=$!
for i in $(seq 1 100); do [ -e /tmp/claimed ] && break; kill -0 "$c" 2>/dev/null || break; sleep .05; done
touch /tmp/go
for i in $(seq 1 100); do [ "$(wc -l </tmp/started)" -ge 2 ] && break; sleep .05; done
sleep .3
# #then
test "$(wc -l </tmp/started)" = 2
touch "$base.$b.stop" "$base.$c.stop"
wait "$b"
wait "$c"
test ! -e "$base.lock"
echo 'exclusive recovery OK'

# #given A different process has reused the stale owner's PID.
echo "$$ 0" >"$base.lock"
rm /tmp/started
# #when
sh /worker --launcher on &
owner=$!
await_file /tmp/started
kill -TERM "$owner"
wait "$owner"
# #then
test ! -f "$base.lock"
! kill -0 "$(cat /tmp/started)" 2>/dev/null || exit 1
grep -q "^$owner cancelled " "$base.state"
echo 'recycled PID and worker termination OK'
# #given
mkdir -p /tmp/inkpad-home
events=/tmp/inkpad-home/events
: >"$events"
: >/tmp/started
# #when
for reason in stop usb; do
    sh /worker --launcher on &
    owner=$!
    for i in $(seq 1 100); do
        [ -s /tmp/started ] && break
        sleep .05
    done
    test -s /tmp/started
    daemon=$(cat /tmp/started)
    touch "$base.$owner.$reason"
    wait "$owner"
    echo "worker=$owner start" >>/tmp/expected
    echo "worker=$owner receiver=$daemon" >>/tmp/expected
    echo "worker=$owner end cause=$reason result=cancelled" >>/tmp/expected
    : >/tmp/started
done
# #then
sed -E 's/^sync uptime=[0-9.]+ //' "$events" >/tmp/actual
diff -u /tmp/expected /tmp/actual
echo 'sync trace OK'
ARM
