#!/bin/sh
set -eu
repo=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)
archive=${1:?Pass the PocketBook 1.2.6 zip path}
expected=5a555dbdacafea478c2d13e36dca870b36cb2b339375a3996f87373fc2148e86
actual=$(shasum -a 256 "$archive")
[ "${actual%% *}" = "$expected" ] || { echo "Unexpected Kaft archive" >&2; exit 1; }
mkdir -p "$repo/build"
work=$(mktemp -d "$repo/build/kaft.XXXXXX")
unzip -q "$archive" 'applications/*' -d "$work"
cd "$work"
mv applications/koreader applications/kaft
mv applications/koreader.app applications/kaft.app
for change in 01-side-by-side 02-library 03-resume 04-boot-focus; do
    patch -s -p1 -F 0 < "$repo/patches/$change.patch"
done
cp -R "$repo/overlay/." .
chmod +x applications/kaft.app applications/sync.app system/bin/kaft.app
sh -n applications/kaft.app
sh -n applications/sync.app
sh -n system/bin/kaft.app
echo "$work"
