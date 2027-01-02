#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
root=$PWD
out=${LAUNCHER_OUT:-$root/build/launcher}
mkdir -p "$out/sdk"
cd "$out/sdk"
sdk=https://raw.githubusercontent.com/pocketbook/SDK_6.3.0/dd8de463733a2bc0d53d1214b64734586fac427e/SDK-B288/usr/arm-obreey-linux-gnueabi/sysroot
while read -r digest file; do
    case "$file" in
        hwconfig.h|inkview.h) dir=usr/local/include ;;
        zlib.h|zconf.h) dir=usr/include ;;
        libinkview.so) dir=usr/local/lib ;;
        *.o|*.a) dir=usr/lib ;;
        *) dir=lib ;;
    esac
    if [ ! -f "$file" ] || ! echo "$digest  $file" | shasum -a 256 -c - >/dev/null 2>&1; then
        curl -fsSL --retry 2 --max-time 60 "$sdk/$dir/$file" -o "$file"
    fi
    echo "$digest  $file" | shasum -a 256 -c -
done < "$root/launcher/sdk.sha256"
zig=${ZIG:-$out/tools/ziglang/zig}
if [ -z "${ZIG:-}" ] && [ ! -x "$zig" ]; then
    python3 -m pip install --target "$out/tools" ziglang==0.15.2
fi
test "$("$zig" version)" = 0.15.2 || { echo "Expected Zig 0.15.2" >&2; exit 1; }
case "${1:-}" in
    "") app=Launcher.app; set -- ;;
    --home-probe) app=Launcher-probe.app; set -- -DINKPAD_HOME_PROBE=1 ;;
    *) echo "Usage: $0 [--home-probe]" >&2; exit 2 ;;
esac
# Use the SDK startup objects and glibc for PocketBook's soft-float ABI.
"$zig" build-obj "$root/launcher/main.zig" -target arm-linux-gnueabi -mcpu cortex_a7 \
    -O ReleaseSmall -lc -I. "$@" -femit-bin=../launcher.o
"$zig" ld.lld -s --dynamic-linker /lib/ld-linux.so.3 -o "../$app" \
    crt1.o crti.o ../launcher.o libinkview.so libdl-2.23.so libc-2.23.so libc_nonshared.a \
    --as-needed libgcc_s.so.1 ld-2.23.so crtn.o
file "../$app"
shasum -a 256 "../$app"
