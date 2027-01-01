local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local Page = require("ui/kaft/page")
local Notification = require("ui/widget/notification")
local util = require("ffi/util")
local worker = dofile("plugins/syncthing.koplugin/session.lua")

local Syncthing = WidgetContainer:extend{ name = "syncthing", is_doc_only = false }
local page, running, phase, count
local labels = {
    wifi = "Connecting to Wi-Fi", peer = "Waiting for Mac or HomeLab",
    transfer = "Receiving books", quiet = "Checking for more changes",
    stopping = "Stopping sync", done = "Sync finished", cancelled = "Sync stopped",
    busy = "Syncthing is already running", offline = "Could not connect to Wi-Fi",
    unreachable = "Mac and HomeLab are unreachable", timeout = "Sync reached 30 minutes",
    failed = "Sync failed", missing = "Syncthing is not configured",
    cleanup = "Check Syncthing and Wi-Fi", errors = "Some files failed to sync",
}

local function refresh()
    if page and not page.closed then page:refresh() end
end

local function stop()
    if not running then return end
    local f = io.open(worker.prefix(running) .. ".stop", "w")
    if f then
        f:close()
        phase = "stopping"
        refresh()
    end
end

local function rows()
    local items = {
        { icon = "cloud", text = labels[phase], desc = running and "You can leave this screen while syncing." or nil },
        { text = "File changes", value = tostring(count) },
    }
    if running and phase ~= "stopping" then
        table.insert(items, { kind = "button", text = "Stop sync", tap = stop })
    elseif not running then
        table.insert(items, { kind = "button", text = "Done", tap = function() page:back() end })
    end
    return items
end

local function poll()
    local prefix = worker.prefix(running)
    local ended = util.isSubProcessDone(running)
    local file = io.open(prefix, "r")
    local state, changes
    if file then
        state, changes = file:read("*l", "*n")
        file:close()
    end
    if not ended then
        if state and labels[state] and phase ~= "stopping" and (state ~= phase or changes ~= count) then
            phase, count = state, changes or 0
            refresh()
        end
        UIManager:scheduleIn(2, poll)
        return
    end
    running = nil
    UIManager:allowStandby()
    os.remove(prefix)
    os.remove(prefix .. ".stop")
    phase = worker.terminal[state] and state or "failed"
    count = changes or count
    require("ui/kaft/books").changed()
    local library = require("ui/kaft/library").instance
    if library then library:reload() end
    if page and not page.closed then
        refresh()
    else
        Notification:notify(labels[phase] .. " · " .. count, Notification.SOURCE_ALWAYS_SHOW)
    end
end

function Syncthing:startSync()
    if not running then
        count, phase = 0, "wifi"
        running = util.runInSubProcess(worker.run)
        if running then
            UIManager:preventStandby()
            UIManager:scheduleIn(1, poll)
        else
            phase = "failed"
        end
    end
    page = Page:new{ level = { title = "Syncthing", rows = rows } }
    UIManager:show(page, "ui")
end

return Syncthing
