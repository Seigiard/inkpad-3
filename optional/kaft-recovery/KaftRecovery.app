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

Тестовая книга. Для проверки выберите «Завершить тест».
BOOK
cat > patches/2-recovery.lua <<'LUA'
local home = assert(os.getenv("KO_HOME"))
assert(home:match("^/tmp/kaft%-recovery%.%w+$") or home:match("^/var/tmp/kaft%-recovery%.%w+$"))
assert(require("datastorage"):getDataDir() == home)
local device = require("device")
device.isStartupScriptUpToDate = function() return true end
device.getDefaultCoverPath = function() return home .. "/cover.bmp" end
device.associateFileExtensions = function() end
local ui = require("ui/uimanager")
local ffi = require("ffi")
ffi.cdef[[void _exit(int status);]]
local function trace(stage)
    local log = io.open("/mnt/ext1/applications/launcher-poc/recovery.log", "a")
    if log then
        log:write(stage, "\n")
        log:close()
    end
end
local armed = false
device.notifyBookState = function(_, _, document)
    if armed or not document then return end
    if document.file ~= home .. "/Trial.txt" then
        trace("other-document")
        return
    end
    armed = true
    trace("sample-open")
    ui:nextTick(function()
        local box = require("ui/widget/confirmbox")
        ui:show(box:new{
            text = "Завершить тестовую читалку без сохранения?",
            ok_text = "Завершить тест",
            cancel_text = "Отмена",
            cancel_callback = function() trace("cancelled") end,
            ok_callback = function()
                local reader = require("apps/reader/readerui").instance
                if not reader or reader.document ~= document or document.file ~= home .. "/Trial.txt" then
                    trace("document-changed")
                    return
                end
                assert(io.open(home .. "/armed", "w")):close()
                trace("exiting")
                ffi.C._exit(137)
            end,
        })
        trace("prompt")
    end)
end
trace("patch-ready")
LUA
rc=0
./reader.lua "$work/Trial.txt" > run.log 2>&1 || rc=$?
unset LD_LIBRARY_PATH
if [ "$rc" = 137 ] && [ -f armed ]; then
    echo trial-exit >> "$result"
else
    echo "unexpected-exit $rc" >> "$result"
fi
