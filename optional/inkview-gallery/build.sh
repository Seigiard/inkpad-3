#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
root=$PWD
out=$root/build/launcher
zig=${ZIG:-$out/tools/ziglang/zig}
cd "$out/sdk"
shasum -a 256 -c "$root/launcher/sdk.sha256"
"$zig" cc -target arm-linux-gnueabi -mcpu=cortex_a7 -Os -Wall -Wextra -Werror -I. -c "$root/optional/inkview-gallery/gallery.c" -o ../gallery.o
"$zig" ld.lld -s --dynamic-linker /lib/ld-linux.so.3 -o ../InkViewGallery.app \
    crt1.o crti.o ../gallery.o libinkview.so libc-2.23.so libc_nonshared.a \
    --as-needed libgcc_s.so.1 ld-2.23.so crtn.o
shasum -a 256 ../InkViewGallery.app
