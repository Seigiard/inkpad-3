#!/bin/sh
set -eu
umask 077
app=/mnt/ext1/applications/kaft
result=/mnt/ext1/applications/launcher-poc/recovery.log
set -C
echo started > "$result"
if [ -f /tmp/kaft.pid ]; then
    read -r pid < /tmp/kaft.pid || exit 1
    case "$pid" in
        ''|*[!0-9]*) exit 1 ;;
    esac
    if [ -d "/proc/$pid" ]; then
        echo reader-active >> "$result"
        exit 1
    fi
fi
work=$(mktemp -d /tmp/kaft-recovery.XXXXXX)
cd "$work"
work=$(pwd -P)
export KO_HOME="$work" KO_EXIT_CODE="$work/exit" KO_PATH_OPEN_BOOK="$work/open"
export LC_ALL=en_US.UTF-8
export LD_LIBRARY_PATH="$app/libs${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
unset KAFT_AUTOSTART
for item in common datastorage.lua defaults.lua ffi fonts frontend git-rev jit l10n libs luajit plugins reader.lua resources setupkoenv.lua; do
    ln -s "$app/$item" "$item"
done
mkdir patches data
for asset in "$app"/data/*.css "$app/data/hyph"; do
    ln -s "$asset" data/
done
cat > settings.reader.lua <<'LUA'
return {
    language = "ru",
    home_dir = os.getenv("KO_HOME"),
    plugins_disabled = { coverimage = true },
}
LUA
cat > Trial.txt <<'BOOK'
Проверка возврата в Launcher

Через пять секунд тестовая читалка закроется сама.
BOOK
cat > patches/2-recovery.lua <<'LUA'
local home = assert(os.getenv("KO_HOME"))
assert(home:match("^/tmp/kaft%-recovery%.%w+$") or home:match("^/var/tmp/kaft%-recovery%.%w+$"))
assert(require("datastorage"):getDataDir() == home)
local device = require("device")
device.isStartupScriptUpToDate = function() return true end
device.notifyBookState = function() end
device.getDefaultCoverPath = function() return home .. "/cover.bmp" end
device.associateFileExtensions = function() end
local ui = require("ui/uimanager")
local ffi = require("ffi")
ffi.cdef[[void _exit(int status);]]
ui:nextTick(function()
    ui:scheduleIn(5, function()
        local reader = require("apps/reader/readerui").instance
        if reader and reader.document and reader.document.file == home .. "/Trial.txt"
            and require("ffi/inkview").IsTaskActive() ~= 0 then
            assert(io.open(home .. "/armed", "w")):close()
            ffi.C._exit(137)
        end
    end)
end)
LUA
rc=0
./reader.lua "$work/Trial.txt" > run.log 2>&1 || rc=$?
unset LD_LIBRARY_PATH
if [ "$rc" = 137 ] && [ -f armed ]; then
    echo trial-exit >> "$result"
else
    echo "unexpected-exit $rc" >> "$result"
fi
