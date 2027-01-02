#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
zig=${ZIG:-$PWD/build/launcher/tools/ziglang/zig}
out=${LAUNCHER_OUT:-$PWD/build/launcher}
"$zig" build-obj launcher/wifi-sim.zig -target arm-linux-gnueabi -mcpu cortex_a7 \
    -O ReleaseSmall -lc -I"$out/sdk" -femit-bin="$out/wifi-sim.o"
cd "$out/sdk"
"$zig" ld.lld --dynamic-linker /lib/ld-linux.so.3 -o ../wifi-sim \
    crt1.o crti.o ../wifi-sim.o libc-2.23.so libc_nonshared.a ld-2.23.so crtn.o
docker run --network none --platform linux/arm/v7 --rm -i -v "$out:/app:ro" \
    arm32v7/debian@sha256:b1e01ee52612a4fc28103db8e354ff22b638dc1c9ff95f6ba3157c295ee397eb sh -es <<'ARM'
# #given
mkdir -p /ebrmain/bin
cp /app/sdk/ld-2.23.so /lib/ld-linux.so.3
chmod +x /lib/ld-linux.so.3
ln -s /app/sdk/libc-2.23.so /tmp/libc.so.6
cat >/ebrmain/bin/netagent <<'AGENT'
#!/bin/sh
if mkdir "/tmp/first-$2" 2>/dev/null; then
    trap '' TERM
    echo $$ >"/tmp/pid-$2"
    exec sleep 30
fi
echo "$2" >>/tmp/retried
printf 'bssid=test\nssid=Test Network\nwpa_state=COMPLETED\n'
AGENT
chmod +x /ebrmain/bin/netagent
# #when
timeout 5 env LD_LIBRARY_PATH=/tmp /app/wifi-sim
timeout 5 env LD_LIBRARY_PATH=/tmp /app/wifi-sim resume 0<&- 1>&-
timeout 12 env LD_LIBRARY_PATH=/tmp /app/wifi-sim toggle
# #then
for op in info on; do
    test -f "/tmp/pid-$op"
    if kill -0 "$(cat "/tmp/pid-$op")" 2>/dev/null; then exit 1; fi
    grep -qx "$op" /tmp/retried
done
ARM
