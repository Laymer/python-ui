-- "/pythonui record": writes down what the game shows in battlegrounds, to check the timers of Battle.lua. It is off
-- until the player asks for it. Only numbers of the score display and the map and the names of places are kept,
-- no names of players and no chat. One match for each battleground, in the saved settings on this computer.
local _, ns = ...
local L = ns.L

local Record = {}
ns.BattleRecord = Record

local MOST = 1500 -- lines of one match
local HONOR = 1792 -- the currency

local function read(...) return ns.Battle.Read(...) end

local function word(value)
    if not ns:Readable(value) then return "secret" end
    return value == nil and "-" or tostring(value)
end

function Record:Enter(map)
    self.log, self.last = nil, nil
    if not (map and ns.database and ns.database.recording) then return end
    if type(ns.database.record) ~= "table" then ns.database.record = {} end
    self.log = { "# " .. map.id .. " " .. tostring(read(GetServerTime)) .. " " .. tostring(read(GetBuildInfo)) .. " own=" .. ns.Battle:Own() }
    ns.database.record[map.id] = self.log
end

function Record:Write(text)
    local log, clock = self.log, ns.Battle:Clock()
    if log and #log < MOST then log[#log + 1] = ("%.1f %s"):format(clock or 0, text) end
end

-- Everything the timers are made of, in one line
local function state(battle)
    local parts, widgets = {}, C_UIWidgetManager or {}
    local function add(...) parts[#parts + 1] = table.concat({ ... }, ":") end
    local set = read(widgets.GetTopCenterWidgetSetID)
    for _, item in ipairs(set and read(widgets.GetAllWidgetsBySetID, set) or {}) do
        local id, kind = item.widgetID, item.widgetType
        if ns:Readable(id) and ns:Readable(kind) then
            local text = read(widgets.GetIconAndTextWidgetVisualizationInfo, id)
            local bar = read(widgets.GetDoubleStatusBarWidgetVisualizationInfo, id)
            local row = read(widgets.GetDoubleStateIconRowVisualizationInfo, id)
            if text then
                local score = ns:Readable(text.text) and tostring(text.text):match("%d+%s*/%s*%d+")
                add("i" .. id, word(text.state), word(text.orderIndex), score or "text")
            elseif bar then
                add("b" .. id, word(bar.leftBarValue), word(bar.rightBarValue), word(bar.leftBarMax))
            elseif row then
                for _, side in ipairs({ "leftIcons", "rightIcons" }) do
                    local states = {}
                    for i, icon in ipairs(ns:Readable(row[side]) and row[side] or {}) do
                        states[i] = word(icon.iconState) .. (icon.state2Tooltip == "" and "f" or "")
                    end
                    add("r" .. id, side == "leftIcons" and "A" or "H", table.concat(states))
                end
            else
                add("w" .. id, word(kind))
            end
        end
    end
    for _, point in ipairs(battle:Points()) do add("p" .. word(point.id), word(point.icon), word(point.name)) end
    for i = 1, 2 do
        local unit = "arena" .. i
        if read(UnitExists, unit) then
            add(unit, word(read(UnitFactionGroup, unit)), word(read(UnitPvpClassification, unit)), read(UnitName, unit) and "named" or "unnamed")
        end
    end
    return table.concat(parts, " ")
end

function Record:Note()
    if not self.log then return end
    local now = state(ns.Battle)
    if now ~= self.last then
        self.last = now
        self:Write(now)
    end
    if ns.Battle.over then
        self:Write("end winner=" .. word(read(C_PvP and C_PvP.GetActiveMatchWinner)))
        self.log = nil
    end
end

function Record:Toggle()
    local on = not ns.database.recording
    ns.database.recording = on or nil
    ns:Report(on and L.recordOn or L.recordOff)
    if on then self:Enter(ns.Battle.map) else self.log = nil end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, _, id, _, change)
    if Record.log and ns:Readable(id) and id == HONOR then Record:Write("honor " .. word(change)) end
end)
pcall(events.RegisterEvent, events, "CURRENCY_DISPLAY_UPDATE")
