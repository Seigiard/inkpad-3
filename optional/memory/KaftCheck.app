#!/bin/sh
cd /tmp || exit 1
cp /mnt/ext1/applications/launcher-poc/memory-probe inkpad-memory.new &&
    chmod 700 inkpad-memory.new &&
    mv -f inkpad-memory.new inkpad-memory || exit 1
setsid /tmp/inkpad-memory --kaft </dev/null >/dev/null 2>&1 &
