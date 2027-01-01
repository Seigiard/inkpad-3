#!/bin/sh
set -eu
umask 077
out=/mnt/ext1/applications/launcher-poc/reader-inspect
mkdir "$out"
for name in reader_controller.app monitor.app; do
    src=/ebrmain/bin/$name
    size=$(wc -c < "$src")
    [ "$size" -gt 0 ] && [ "$size" -le 16777216 ] || exit 1
    cat "$src" > "$out/$name.bin"
    [ "$(wc -c < "$out/$name.bin")" -eq "$size" ] || exit 1
done
touch "$out/complete"
sync
