#!/bin/sh
set -eu
cd "$(dirname "$0")"
docker run -i --rm --network none --platform linux/arm/v7 \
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
TEST
