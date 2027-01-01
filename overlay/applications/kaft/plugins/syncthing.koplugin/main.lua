local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local InfoMessage = require("ui/widget/infomessage")
local util = require("ffi/util")

local Syncthing = WidgetContainer:extend{ name = "syncthing", is_doc_only = false }
local running

local function message(text)
    UIManager:show(InfoMessage:new{ text = text, timeout = 3 })
end

local function poll()
    if not util.isSubProcessDone(running) then
        UIManager:scheduleIn(3, poll)
        return
    end
    running = nil
    UIManager:allowStandby()
    local library = require("ui/kaft/library").instance
    if library then library:reload() end
end

function Syncthing:startSync()
    if running or os.execute("pidof syncthing >/dev/null 2>&1") == 0 then
        message("Syncthing is already running.")
        return
    end
    local script = io.open("/mnt/ext1/applications/sync.app", "r")
    if not script then
        message("Cannot find applications/sync.app.")
        return
    end
    script:close()
    running = util.runInSubProcess(function()
        os.execute("unset LD_LIBRARY_PATH KO_HOME; exec /bin/sh /mnt/ext1/applications/sync.app")
    end)
    if not running then
        message("Could not start Syncthing.")
        return
    end
    UIManager:preventStandby()
    UIManager:scheduleIn(3, poll)
end

return Syncthing
