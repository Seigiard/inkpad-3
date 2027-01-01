local Session = {}
Session.terminal = { done=true, cancelled=true, offline=true, unreachable=true, timeout=true,
    failed=true, busy=true, missing=true, cleanup=true, errors=true }

function Session.prefix(pid)
    return "/tmp/kaft-sync-" .. tostring(pid)
end

local home = "/mnt/ext1/applications/syncthing"
local net = "/ebrmain/bin/netagent net "
local function run(command)
    return os.execute("unset LD_LIBRARY_PATH KO_HOME; " .. command .. " >/dev/null 2>&1") == 0
end

local function stopProcess(pid)
    if not pid or not run("kill -0 " .. pid) then return true end
    run("kill -TERM " .. pid)
    for _ = 1, 8 do
        if not run("kill -0 " .. pid) then return true end
        run("sleep 1")
    end
    return false
end

function Session.run(pid)
    local prefix = Session.prefix(pid)
    local count, last, last_count = 0
    local wifi, agent, daemon
    local function spawn(command)
        local file = prefix .. ".pid"
        assert(os.execute("unset LD_LIBRARY_PATH KO_HOME; " .. command .. " </dev/null & echo $! >" .. file) == 0)
        local f = assert(io.open(file, "r"))
        local child = f:read("*n")
        f:close()
        os.remove(file)
        return assert(child)
    end
    local function report(state)
        if last == state and last_count == count then return end
        local f = assert(io.open(prefix .. ".new", "w"))
        f:write(state, "\n", count, "\n")
        f:close()
        assert(os.rename(prefix .. ".new", prefix))
        last, last_count = state, count
    end
    local function cancelled()
        local f = io.open(prefix .. ".stop", "r")
        if f then f:close() return true end
    end
    local function sync()
        if run("pidof syncthing") then return "busy" end
        if not run("test -x " .. home .. "/syncthing && test -s " .. home .. "/config.xml") then return "missing" end
        wifi = true
        report("wifi")
        agent = spawn(net .. "on >/dev/null 2>&1")
        local start = os.time()
        while not run("ifconfig eth0 2>/dev/null | grep -q 'inet addr'") do
            if cancelled() then return "cancelled" end
            if os.time() - start >= 60 then return "offline" end
            run("sleep 2")
        end
        if cancelled() then return "cancelled" end
        if run("pidof syncthing") then wifi = false return "busy" end
        report("peer")
        local log = home .. "/kaft-sync.log"
        daemon = spawn(home .. "/syncthing --home=" .. home .. " >" .. log .. " 2>&1")
        local connected, activity, errors
        local offset = 0
        start = os.time()
        while true do
            run("sleep 3")
            if cancelled() then return "cancelled" end
            if not run("kill -0 " .. daemon) then return "failed" end
            local now = os.time()
            if now - start >= 1800 then return "timeout" end
            local f = assert(io.open(log, "r"))
            f:seek("set", offset)
            for line in f:lines() do
                if line:find("Established secure connection", 1, true) then
                    connected, activity = true, now
                elseif line:find("Synced file", 1, true) or line:find("Deleted file", 1, true) then
                    activity, count = now, count + 1
                elseif line:find("Failed to sync", 1, true) or line:find("Failed to pull", 1, true) then
                    errors = true
                end
            end
            offset = f:seek()
            f:close()
            if not connected then
                if now - start >= 180 then return "unreachable" end
            else
                if run("find /mnt/ext1/Books -name '.syncthing.*.tmp' 2>/dev/null | grep -q .") then
                    activity = now
                end
                report(now == activity and "transfer" or "quiet")
                if now - activity >= 45 then return errors and "errors" or "done" end
            end
        end
    end
    local ok, result = pcall(sync)
    local stopped = stopProcess(daemon)
    if wifi then
        local agentStopped = stopProcess(agent)
        if not run(net .. "off") or not agentStopped then stopped = false end
    end
    report(not stopped and "cleanup" or ok and result or "failed")
end

return Session
