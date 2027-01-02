#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
root=$PWD
zig=${ZIG:-$PWD/build/launcher/tools/ziglang/zig}
out=${LAUNCHER_OUT:-$PWD/build/launcher}
"$zig" build-obj launcher/stock-sim.zig -target arm-linux-gnueabi -mcpu cortex_a7 \
    -O ReleaseSmall -lc -I"$out/sdk" -femit-bin="$out/stock-sim.o"
cd "$out/sdk"
"$zig" ld.lld --dynamic-linker /lib/ld-linux.so.3 -o ../stock-sim \
    crt1.o crti.o ../stock-sim.o libc-2.23.so libc_nonshared.a ld-2.23.so crtn.o
cd "$root/launcher"
docker run -i --rm --network none --platform linux/arm/v7 \
    -v "$out:/app:ro" \
    -v "$PWD/home.sh:/persistent:ro" \
    -v "$PWD/home-once.sh:/trial:ro" \
    -v "$PWD/../optional/autostart/system/bin/bookshelf.app:/previous:ro" \
    arm32v7/debian@sha256:b1e01ee52612a4fc28103db8e354ff22b638dc1c9ff95f6ba3157c295ee397eb sh -es <<'TEST'
# #given
mkdir -p /mnt/ext1/applications/launcher-poc /mnt/ext1/system/bin /ebrmain/bin
cd /mnt/ext1
desktop=system/bin/bookshelf.app
previous=applications/launcher-poc/home.previous
touch system/kaft-autostart.disabled
printf '%s\n' '#!/bin/sh' 'echo stock >>/tmp/events' >/ebrmain/bin/bookshelf.app
printf '%s\n' '#!/bin/sh' 'echo "trial $1" >>/tmp/events' 'exit 42' >applications/Launcher.app
chmod +x /ebrmain/bin/bookshelf.app applications/Launcher.app
stage() {
    cp /previous "$previous"
    cp /trial "$desktop"
    chmod +x "$previous" "$desktop"
}
stage
# #when
rc=0
"$desktop" || rc=$?
# #then
test "$rc" = 42
cmp /previous "$desktop"
"$desktop"
test "$(cat /tmp/events)" = "$(printf 'trial --home-trial\nstock')"

# #given
stage
touch /tmp/inkpad-home-armed
: >/tmp/events
# #when
"$desktop"
# #then
cmp /previous "$desktop"
test "$(cat /tmp/events)" = stock

# #given
stage
rm /tmp/inkpad-home-armed "$previous"
: >/tmp/events
# #when
"$desktop"
# #then
test "$(cat /tmp/events)" = stock

cp /persistent "$desktop"
chmod +x "$desktop"
: >/tmp/events
rc=0
"$desktop" || rc=$?
test "$rc" = 42
"$desktop"
"$desktop"
test "$(cat /tmp/events)" = "$(printf 'trial --home\nstock\nstock')"

# #given
rmdir applications/launcher-poc/home.pending
cat >applications/Launcher.app <<'APP'
#!/bin/sh
set -eu
mv /mnt/ext1/applications/Launcher.app /mnt/ext1/applications/offline
for link in /proc/$$/cwd /proc/$$/exe /proc/$$/fd/*; do
    case "$(readlink "$link")" in /mnt/ext1*) exit 12 ;; esac
done
echo running >>/tmp/events
APP
# #when
"$desktop"
# #then
test "$(tail -1 /tmp/events)" = running

# #given
mv applications/offline applications/Launcher.app
rmdir applications/launcher-poc/home.pending
# #given A ready Home that dies without a normal InkView exit.
cat >applications/Launcher.app <<'APP'
#!/bin/sh
set -eu
touch /tmp/inkpad-home/running
rmdir /mnt/ext1/applications/launcher-poc/home.pending
echo ready >>/tmp/events
kill -KILL $$
APP
: >/tmp/events
# #when
for n in 1 2; do
    rc=0
    "$desktop" || rc=$?
    test "$rc" = 137
done
"$desktop"
# #then
test "$(cat /tmp/events)" = "$(printf 'ready\nready\nstock')"
# A cold boot clears RAM but must not re-enable a crashing Home.
rm -rf /tmp/inkpad-home
"$desktop"
test "$(tail -1 /tmp/events)" = stock
rmdir applications/launcher-poc/home.pending

# #given A prior restart at least one minute ago.
mkdir /tmp/inkpad-home
read -r uptime rest </proc/uptime
echo "$((${uptime%%.*} - 60))" >/tmp/inkpad-home/last-failure
touch /tmp/inkpad-home/running
: >/tmp/events
# #when
rc=0
"$desktop" || rc=$?
# #then
test "$rc" = 137
test "$(cat /tmp/events)" = ready
rm -rf /tmp/inkpad-home

# #given
mkdir /tmp/fail
printf '%s\n' '#!/bin/sh' 'exit 1' >/tmp/fail/cp
chmod +x /tmp/fail/cp
# #when
PATH=/tmp/fail:$PATH "$desktop"
# #then
test "$(tail -1 /tmp/events)" = stock

# #given A temporary return must survive Home requests but not a cold boot.
rmdir applications/launcher-poc/home.pending
mkdir -p /tmp/inkpad-home
mkdir -p system/config
echo 'openlastbook=1' >system/config/global.cfg
cp /app/sdk/ld-2.23.so /lib/ld-linux.so.3
chmod +x /lib/ld-linux.so.3
ln -s /app/sdk/libc-2.23.so /tmp/libc.so.6
cat >applications/Launcher.app <<'APP'
#!/bin/sh
rmdir /mnt/ext1/applications/launcher-poc/home.pending
echo launcher >>/tmp/events
APP
: >/tmp/events
# #when
LD_LIBRARY_PATH=/tmp /app/stock-sim
"$desktop"
rm -rf /tmp/inkpad-home
"$desktop"
# #then
test "$(cat /tmp/events)" = "$(printf 'stock\nstock\nlauncher')"

# #given A permanent return survives two cold boots.
: >/tmp/events
# #when
LD_LIBRARY_PATH=/tmp /app/stock-sim permanent
for boot in 1 2; do
    rm -rf /tmp/inkpad-home
    "$desktop"
done
# #then
test "$(cat /tmp/events)" = "$(printf 'stock\nstock\nstock')"
test "$(cat system/config/global.cfg)" = 'openlastbook=1'

# #given A manual disable and a separate crash guard.
mkdir applications/launcher-poc/home.pending
: >/tmp/events
# #when
rc=0
LD_LIBRARY_PATH=/tmp /app/stock-sim enable launcher || rc=$?
"$desktop"
# #then
test "$rc" = 2
test "$(cat /tmp/events)" = stock
test -d applications/launcher-poc/home.pending
test -f applications/launcher-poc/home.disabled

# #given Only the manual disable remains.
rmdir applications/launcher-poc/home.pending
: >/tmp/events
# #when
LD_LIBRARY_PATH=/tmp /app/stock-sim enable launcher
rm -rf /tmp/inkpad-home
"$desktop"
# #then
test "$(cat /tmp/events)" = launcher
test "$(cat system/config/global.cfg)" = 'openlastbook=1'

# #given The stock executable exists but its interpreter cannot start.
printf '%s\n' '#!/missing-interpreter' >/ebrmain/bin/bookshelf.app
: >/tmp/events
# #when
LD_LIBRARY_PATH=/tmp /app/stock-sim permanent
"$desktop"
# #then
test "$(cat /tmp/events)" = "$(printf 'launcher\nlauncher')"
TEST
