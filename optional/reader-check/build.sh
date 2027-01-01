#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
zig=${ZIG:-build/launcher/tools/ziglang/zig}
"$zig" cc -target arm-linux-musleabi -mcpu=cortex_a7 -Os -Wall -Wextra -Werror -static -s optional/reader-check/check.c -o build/launcher/ReaderCheck.app
