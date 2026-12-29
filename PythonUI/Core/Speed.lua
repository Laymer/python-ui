-- "/pythonui speed": records short stops of the picture and which addon was busy at that moment. It runs only
-- when the player asks for it, until the command comes again or the player goes to another place. The result
-- goes to the chat and into the saved settings: names of addons and times, nothing else.
local _, ns = ...
local L = ns.L

local SLOW, TIMES = 0.02, 2.5   -- seconds, and how much longer than usual: both must be true
local SHARE = 0.3               -- an addon counts as the cause from this part of the picture on
local SETTLE = 3                -- seconds at the beginning that do not count
local LONGEST = 3600            -- it ends by itself
local KEEP, TELL = 60, 5        -- slow moments that are saved, addons that are named in the chat

local Speed = {}
ns.Speed = Speed

local frame, run, metric

local function lastTime(name)
    local ok, value = pcall(C_AddOnProfiler.GetAddOnMetric, name, metric)
    return ok and ns:Readable(value) and type(value) == "number" and value or 0
end

local function possible()
    metric = Enum and Enum.AddOnProfilerMetric and Enum.AddOnProfilerMetric.LastTime
    if not (metric and C_AddOnProfiler and C_AddOnProfiler.GetAddOnMetric and C_AddOns and C_AddOns.GetNumAddOns) then return false end
    if not C_AddOnProfiler.IsEnabled then return true end
    local ok, on = pcall(C_AddOnProfiler.IsEnabled)
    return ok and ns:Readable(on) and on and true or false
end

local function loaded()
    local names = {}
    for i = 1, C_AddOns.GetNumAddOns() do
        local name = C_AddOns.GetAddOnInfo(i)
        if ns:Readable(name) and type(name) == "string" and C_AddOns.IsAddOnLoaded(name) then names[#names + 1] = name end
    end
    return names
end

local function slowOne(elapsed)
    local total, most, who = 0, 0, nil
    for _, name in ipairs(run.names) do
        local ms = lastTime(name)
        total = total + ms
        if ms > most then most, who = ms, name end
        if ms >= elapsed * 1000 * SHARE then
            local entry = run.addons[name] or { times = 0, most = 0 }
            entry.times, entry.most = entry.times + 1, math.max(entry.most, math.floor(ms * 10 + 0.5) / 10)
            run.addons[name] = entry
        end
    end
    run.slow = run.slow + 1
    local cause = most >= elapsed * 1000 * SHARE
    if not cause then run.game = run.game + 1 end
    if #run.moments < KEEP then
        run.moments[#run.moments + 1] = { at = math.floor(run.time), ms = math.floor(elapsed * 1000 + 0.5),
            addons = math.floor(total * 10 + 0.5) / 10, first = who, firstMs = math.floor(most * 10 + 0.5) / 10, combat = InCombatLockdown() and true or false }
    end
end

local function onUpdate(_, elapsed)
    run.time = run.time + elapsed
    if run.time < SETTLE then return end
    run.pictures, run.sum = run.pictures + 1, run.sum + elapsed
    local usual = run.usual or elapsed
    if elapsed >= SLOW and elapsed >= usual * TIMES then
        slowOne(elapsed)
    else
        run.usual = usual + (elapsed - usual) * 0.05
    end
    if run.time >= LONGEST then Speed:Stop() end
end

function Speed:Start()
    if not possible() then return ns:Report(L.speedNone) end
    run = { names = loaded(), addons = {}, moments = {}, time = 0, pictures = 0, sum = 0, slow = 0, game = 0 }
    if not frame then
        frame = CreateFrame("Frame")
        frame:SetScript("OnEvent", function() if run then Speed:Stop() end end)
        frame:RegisterEvent("PLAYER_LEAVING_WORLD")
        frame:RegisterEvent("PLAYER_LOGOUT")
    end
    frame:SetScript("OnUpdate", onUpdate)
    ns:Report(L.speedStart)
end

function Speed:Stop()
    local result = run
    run = nil
    frame:SetScript("OnUpdate", nil)
    if not result then return end
    local minutes = result.time / 60
    local average = result.sum > 0 and math.floor(result.pictures / result.sum + 0.5) or 0
    if ns.database then
        ns.database.speed = { seconds = math.floor(result.time), average = average, slow = result.slow, game = result.game,
            addons = result.addons, moments = result.moments }
    end
    ns:Report(L.speedEnd:format(minutes, average, result.slow, result.game))
    local list = {}
    for name, entry in pairs(result.addons) do list[#list + 1] = { name = name, times = entry.times, most = entry.most } end
    table.sort(list, function(a, b) return a.times ~= b.times and a.times > b.times or a.times == b.times and a.name < b.name end)
    for i = 1, math.min(#list, TELL) do ns:Report(L.speedAddon:format(list[i].name, list[i].times, list[i].most)) end
end

function Speed:Toggle()
    if run then self:Stop() else self:Start() end
end
