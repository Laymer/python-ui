-- Component "battle": the window with the trackers and timers of a battleground (Battle.lua), in the art of the
-- theme. It opens in a battleground and closes when the player leaves. It can be dragged and keeps one place for
-- each battleground. All frames are our own, so it may change in combat.
local _, ns = ...
local L = ns.L
local Battle = ns.Battle

local window = {
    id = "battle", title = "Battleground Window",
    defaults = { enabled = true, scale = 1, locked = false, minimized = false, wsg = true, ab = true, av = true, ds = true,
        captures = true, flags = true, finish = true, general = true, carriers = true },
    options = {
        { type = "toggle", key = "locked", label = L.locked },
        { type = "toggle", key = "wsg", label = "In Warsong Gulch" },
        { type = "toggle", key = "ab", label = "In Arathi Basin" },
        { type = "toggle", key = "av", label = "In Alterac Valley" },
        { type = "toggle", key = "ds", label = "On the Darkspear Islands" },
        { type = "toggle", key = "captures", label = "Timers for bases, towers and graveyards" },
        { type = "toggle", key = "flags", label = "Timers for flags" },
        { type = "toggle", key = "finish", label = "Who wins and when",
            tooltip = "Arathi Basin and Darkspear Islands: calculated from the score and the bases that each side holds." },
        { type = "toggle", key = "general", label = "Time until the generals get weaker",
            tooltip = "In Alterac Valley the generals are stronger for the first 20 minutes." },
        { type = "toggle", key = "carriers", label = "Who carries a flag" },
    },
}
ns.BattleWindow = window

local WIDTH, RIM, HEADER = 250, 20, 31
local CONTENT = WIDTH - 2 * RIM
local PANEL_SCALE = 0.5
local BAR, BAR_GAP, CELL, DOT = 16, 3, 15, 10
local STEP = 0.2       -- seconds between two pictures of the timers
local LAST = 10        -- the last seconds stand out
local BUTTONS = "Interface\\Buttons\\UI-"
local COLORS = { alliance = { 0.30, 0.58, 1 }, horde = { 1, 0.27, 0.22 }, none = { 0.62, 0.62, 0.62 }, other = { 0.95, 0.74, 0.3 } }
local CODES = { alliance = "|cff66a3ff", horde = "|cffff6157" }
local PLACE = { x = 0.985, y = 0.33 } -- below the minimap
local ORDER = { "wsg", "ab", "av", "ds" }

local db, theme, preview
local enabled = false

local function clock(seconds)
    seconds = math.max(0, math.ceil(seconds))
    if seconds >= 3600 then return ("%d:%02d:%02d"):format(math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60) end
    return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

local function model() return preview or Battle end

---------------------------------------------------------------------------
-- Place
---------------------------------------------------------------------------

local function part(value) return ns:Readable(value) and type(value) == "number" and value >= 0 and value <= 1 end

function window:Place()
    local map = model().map
    if not map then return end
    local saved = db.places and db.places[map.id]
    local place = type(saved) == "table" and part(saved.x) and part(saved.y) and saved or PLACE
    local width, height = UIParent:GetSize()
    local w, h = WIDTH * self.scale, self.root:GetHeight() * self.scale
    local x = math.max(0, math.min(place.x * width - (saved == place and 0 or w), width - w))
    local y = math.max(0, math.min(place.y * height, height - h))
    if ns.QuestTracker then x, y = ns.QuestTracker:Beside(x, y, w, h) end
    self.root:ClearAllPoints()
    self.root:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / self.scale, -y / self.scale)
end

function window:FinishDrag()
    if not self.dragging then return end
    self.dragging = false
    self.root:StopMovingOrSizing()
    local map = model().map
    local left, bottom, _, h = self.root:GetRect()
    local width, height = UIParent:GetSize()
    if map and ns:Readable(left) and ns:Readable(bottom) and left and bottom and width > 0 and height > 0 then
        if type(db.places) ~= "table" then db.places = {} end
        db.places[map.id] = { x = math.max(0, math.min(1, left * self.scale / width)),
            y = math.max(0, math.min(1, (height - (bottom + h) * self.scale) / height)) }
    end
    self:Place()
end

function window:Reset()
    db.places = nil
    if self.root then self:Place() end
end

---------------------------------------------------------------------------
-- Parts. Every kind has a pool; Begin() starts to use it from the first one again.
---------------------------------------------------------------------------

local pools = { text = {}, bar = {}, cell = {} }
local used = {}

local function begin() for kind in pairs(pools) do used[kind] = 0 end end

local function finish()
    for kind, pool in pairs(pools) do
        for i = used[kind] + 1, #pool do pool[i].frame:Hide() end
    end
end

local function take(kind, create)
    used[kind] = used[kind] + 1
    local item = pools[kind][used[kind]]
    if not item then
        item = create(CreateFrame("Frame", nil, window.body))
        pools[kind][used[kind]] = item
    end
    item.frame:Show()
    return item
end

local function label(frame, font, align)
    local text = frame:CreateFontString(nil, "OVERLAY", font)
    text:SetJustifyH(align)
    text:SetWordWrap(false)
    return text
end

local function put(frame, x, y, width, height)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", window.body, "TOPLEFT", x, -y)
    frame:SetSize(width, height)
end

local function newText(frame)
    local text = label(frame, "GameFontHighlight", "CENTER")
    text:SetAllPoints()
    return { frame = frame, text = text }
end

function window:Text(text, font, height, r, g, b)
    local item = take("text", newText)
    put(item.frame, 0, self.y, CONTENT, height)
    item.text:SetFontObject(font)
    item.text:SetTextColor(r or 1, g or 1, b or 1)
    item.text:SetText(text)
    self.y = self.y + height
    return item
end

local function newBar(frame)
    local item = { frame = frame }
    item.ground = frame:CreateTexture(nil, "BACKGROUND")
    item.ground:SetAllPoints()
    item.fill = frame:CreateTexture(nil, "BORDER")
    item.fill:SetPoint("TOPLEFT")
    item.name = label(frame, "GameFontHighlightSmall", "LEFT")
    item.name:SetPoint("LEFT", 5, 0)
    item.name:SetWidth(CONTENT - 50)
    item.time = label(frame, "GameFontHighlightSmall", "RIGHT")
    item.time:SetPoint("RIGHT", -5, 0)
    return item
end

local function fillBar(item, now)
    local timer = item.timer
    local left = math.max(0, timer.ends - now)
    local color, near = COLORS[timer.side or "other"], left <= LAST
    item.fill:SetSize(math.max(1, CONTENT * math.min(1, left / timer.length)), BAR)
    item.fill:SetColorTexture(color[1], color[2], color[3], near and 0.95 or 0.6)
    item.time:SetText((timer.about and "~" or "") .. clock(left))
end

function window:Bar(timer, now)
    local item = take("bar", newBar)
    local color = COLORS[timer.side or "other"]
    put(item.frame, 0, self.y, CONTENT, BAR)
    item.timer = timer
    item.ground:SetColorTexture(color[1] * 0.25, color[2] * 0.25, color[3] * 0.25, 0.75)
    item.name:SetText(timer.name)
    fillBar(item, now)
    self.y = self.y + BAR + BAR_GAP
end

-- A square in the color of the owner. The middle shows who attacks.
local function newCell(frame)
    local item = { frame = frame }
    item.dot = frame:CreateTexture(nil, "ARTWORK")
    item.dot:SetSize(DOT, DOT)
    item.dot:SetPoint("LEFT", 0, 0)
    item.core = frame:CreateTexture(nil, "OVERLAY")
    item.core:SetSize(DOT - 4, DOT - 4)
    item.core:SetPoint("LEFT", 2, 0)
    item.name = label(frame, "GameFontHighlightSmall", "LEFT")
    item.name:SetPoint("LEFT", DOT + 5, 0)
    return item
end

function window:Cell(base, column, y)
    local item, width = take("cell", newCell), CONTENT / 2
    put(item.frame, column * width, y, width, CELL)
    item.name:SetWidth(width - DOT - 8)
    local owner = COLORS[base.side or "none"]
    item.dot:SetColorTexture(owner[1], owner[2], owner[3], base.gone and 0.25 or 1)
    item.core:SetShown(base.by ~= nil or base.side == nil)
    if base.by then
        local by = COLORS[base.by]
        item.core:SetColorTexture(by[1], by[2], by[3], 1)
        item.name:SetTextColor(by[1] * 0.6 + 0.4, by[2] * 0.6 + 0.4, by[3] * 0.6 + 0.4)
    else
        item.core:SetColorTexture(0.06, 0.06, 0.07, 1)
        local light = base.gone and 0.45 or 1
        item.name:SetTextColor(light, light, light)
    end
    item.name:SetText(base.name)
end

-- Cells in two columns: one after the other, or the Alliance on the left and the Horde on the right
function window:Cells(bases, group)
    local rows = { 0, 0 }
    local count = 0
    for _, base in ipairs(bases) do
        if base.group == group then
            local column = group and (base.home == "horde" and 1 or 0) or count % 2
            self:Cell(base, column, self.y + rows[column + 1] * CELL)
            rows[column + 1], count = rows[column + 1] + 1, count + 1
        end
    end
    self.y = self.y + math.max(rows[1], rows[2]) * CELL
    return count
end

---------------------------------------------------------------------------
-- What it says
---------------------------------------------------------------------------

local function score(battle)
    local points = battle.score
    if battle.map.id == "av" then
        if #battle.bases == 0 then return end
        return L.battleTowers:format(CODES.alliance .. battle:Standing("alliance") .. "|r", CODES.horde .. battle:Standing("horde") .. "|r")
    end
    if points then return CODES.alliance .. points.alliance .. "|r  :  " .. CODES.horde .. points.horde .. "|r" end
end

local function winner(battle)
    local race = db.finish and battle:Race()
    if not race then return end
    return (race.winner == battle:Own() and L.battleWin or L.battleLose):format(clock(race.seconds)), race
end

function window:Finish(battle)
    if not (db.finish and battle.map.rates) then return end
    local text, race = winner(battle)
    if not race then return end
    local own = battle:Own()
    local good = race.winner == own
    self:Text(text .. "  " .. L.battleFinal:format(battle.score.max, race.loser), "GameFontHighlightSmall", 14, good and 0.45 or 1, good and 1 or 0.5, 0.45)
    local need = battle:Need()
    if need then
        self:Text(L.battleHold:format(need, need == 1 and L.battleOne or L.battleMany, battle:Held(own)), "GameFontHighlightSmall", 14)
    end
end

-- "2 : 2, the next one wins"
function window:Next(battle)
    local points = battle.score
    if battle.map.id ~= "wsg" or not points then return end
    local own, last = battle:Own(), points.max - 1
    local mine, theirs = points[own] == last, points[Battle.OTHER[own]] == last
    if points[own] > last or points[Battle.OTHER[own]] > last then return end
    local text = mine and theirs and L.battleNextBoth or mine and L.battleNextOwn or theirs and L.battleNextOther
    if text then self:Text(text, "GameFontHighlightSmall", 14, theirs and 1 or 0.45, mine and 1 or 0.5, 0.45) end
end

function window:Carriers(battle)
    if not (db.carriers and battle.map.back and battle.flagsKnown) then return end
    for _, side in ipairs(Battle.SIDES) do
        local carries, who = battle.carrying[side], battle.carriers[side]
        local wsg = battle.map.id == "wsg"
        if wsg or carries then
            local item = take("cell", newCell)
            put(item.frame, 0, self.y, CONTENT, CELL)
            item.name:SetWidth(CONTENT - DOT - 8)
            -- In Warsong Gulch a line belongs to a flag, and the other side is the one that carries it.
            local flag = wsg and Battle.OTHER[side] or nil
            local color = COLORS[flag or "other"]
            item.dot:SetColorTexture(color[1], color[2], color[3], 1)
            item.core:SetShown(carries and true or false)
            local by = COLORS[side]
            item.core:SetColorTexture(by[1], by[2], by[3], 1)
            local class = who and who.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[who.class]
            local r, g, b = 1, 1, 1
            if class then r, g, b = class.r, class.g, class.b end
            item.name:SetTextColor(r, g, b)
            local name = flag and L.battleFlags[flag] or L.battleFlag
            local waits = battle.timers.flag or battle.timers["flag:" .. side]
            item.name:SetText(name .. (carries and (who and who.name or L.battleCarried[side]) or waits and L.battleAway or L.battleBaseFlag))
            self.y = self.y + CELL
        end
    end
end

local SHOWN = { capture = "captures", flag = "flags", general = "general" }

local function timers(battle)
    local list = {}
    for _, timer in pairs(battle.timers) do
        if db[SHOWN[timer.kind]] then list[#list + 1] = timer end
    end
    table.sort(list, function(a, b)
        if a.ends ~= b.ends then return a.ends < b.ends end
        return a.name < b.name
    end)
    return list
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

function window:Create()
    local root = CreateFrame("Frame", nil, UIParent)
    self.root = root
    root:Hide()
    root:SetSize(WIDTH, 120)
    root:SetScale(self.scale)
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    if ns.Aura then
        self.aura = ns.Aura.New(root, { smoke = 0.35, keep = true })
        self.aura.frame:SetFrameLevel(root:GetFrameLevel())
        self.aura.frame:SetPoint("TOPLEFT", root, "TOPLEFT", 14, -14)
        self.aura.frame:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -14, 14)
    end
    self.panel = CreateFrame("Frame", nil, root)
    self.panel:SetScale(PANEL_SCALE)
    self.panel:SetAllPoints()
    self.surface = self.panel:CreateTexture(nil, "BACKGROUND")
    self.surface:SetAllPoints()

    local header = CreateFrame("Frame", nil, root)
    header:SetSize(WIDTH, HEADER)
    header:SetPoint("TOP", 0, -2)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if db.locked or InCombatLockdown() then return end
        root:StartMoving()
        self.dragging = true
    end)
    header:SetScript("OnDragStop", function() self:FinishDrag() end)
    header:RegisterEvent("PLAYER_REGEN_DISABLED")
    header:SetScript("OnEvent", function() self:FinishDrag() end)
    self.banner = header:CreateTexture(nil, "ARTWORK")
    self.banner:SetAllPoints()
    self.name = label(header, "GameFontNormal", "CENTER")
    self.name:SetPoint("CENTER")
    self.name:SetWidth(WIDTH - 104)
    self.toggle = CreateFrame("Button", nil, header)
    self.toggle:SetSize(16, 16)
    self.toggle:SetPoint("RIGHT", -32, 0)
    self.toggle:SetHighlightTexture(BUTTONS .. "PlusButton-Hilight", "ADD")
    self.toggle:SetScript("OnClick", function()
        db.minimized = not db.minimized
        self:Draw()
    end)
    self.body = CreateFrame("Frame", nil, root)
    self.body:SetPoint("TOPLEFT", RIM, -HEADER - 6)
    self.body:SetSize(CONTENT, 1)
    self.close = CreateFrame("Button", nil, self.body, "UIPanelButtonTemplate") -- only for the example
    self.close:SetSize((CONTENT - 4) / 2, 20)
    self.close:SetText(L.setupDone)
    self.close:SetScript("OnClick", function() self:Preview(nil) end)
    self.more = CreateFrame("Button", nil, self.body, "UIPanelButtonTemplate")
    self.more:SetSize((CONTENT - 4) / 2, 20)
    self.more:SetText(L.battleNextMap)
    self.more:SetScript("OnClick", function() self:NextPreview() end)
    local wait = 0
    root:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + elapsed
        if wait < STEP then return end
        wait = 0
        self:Tick()
    end)
    if theme then self:Paint() end
end

function window:Paint()
    local neutral = theme == ns.Neutral
    self.name:SetTextColor(unpack(theme.colors.text))
    self.banner:SetTexture(theme.textures.windowHeader)
    self.banner:SetVertexColor(unpack(neutral and theme.colors.primary or { 1, 1, 1, 1 }))
    self.surface:SetTexture(theme.textures.windowPanel)
    if neutral then
        self.surface:ClearTextureSlice()
        self.surface:SetVertexColor(unpack(theme.colors.secondary))
    else
        self.surface:SetTextureSliceMargins(48, 48, 48, 48)
        self.surface:SetVertexColor(1, 1, 1, 1)
    end
    if self.aura and not neutral then self.aura:Paint(theme, { motion = true }) end
end

-- Between two looks at the game only the times move.
function window:Tick()
    local battle, now = model(), GetTime()
    for i = 1, used.bar or 0 do fillBar(pools.bar[i], now) end
    local time = battle.Clock and battle:Clock()
    if self.clock then self.clock.text:SetText(time and L.battleClock:format(clock(math.floor(time))) or "") end
end

function window:Wanted()
    local map = model().map
    return enabled and map ~= nil and (preview ~= nil or db[map.id] == true)
end

function window:Draw()
    if not db then return end
    if not self:Wanted() then
        if self.root then self.root:Hide() end
        return
    end
    if not self.root then self:Create() end
    local battle, now = model(), GetTime()
    local open, points = not db.minimized, score(battle)
    local sign = open and "MinusButton-" or "PlusButton-"
    self.toggle:SetNormalTexture(BUTTONS .. sign .. "Up")
    self.toggle:SetPushedTexture(BUTTONS .. sign .. "Down")
    self.panel:SetShown(open)
    self.body:SetShown(open)
    if self.aura then self.aura:SetShown(open and theme ~= ns.Neutral) end
    begin()
    self.y, self.clock = 0, nil
    if open then
        self.name:SetText(battle.map.title)
        if points then self:Text(points, "GameFontNormalLarge", 18) end
        self:Finish(battle)
        self:Next(battle)
        self.clock = self:Text("", "GameFontHighlightSmall", 14, 0.75, 0.75, 0.75)
        self.y = self.y + 3
        for _, timer in ipairs(timers(battle)) do self:Bar(timer, now) end
        self:Carriers(battle)
        if battle.map.id == "av" then
            for _, group in ipairs({ "tower", "graveyard", "mine" }) do
                if self:Cells(battle.bases, group) > 0 then self.y = self.y + 4 end
            end
        else
            self:Cells(battle.bases)
        end
        if #battle.bases == 0 and not battle.score then self:Text(L.battleWaits, "GameFontHighlightSmall", 14) end
        if preview then
            self.y = self.y + 6
            self.more:SetPoint("TOPLEFT", 0, -self.y)
            self.close:SetPoint("TOPLEFT", (CONTENT + 4) / 2, -self.y)
            self.y = self.y + 22
        end
        self:Tick()
    else
        local text = winner(battle)
        self.name:SetText((points or battle.map.title) .. (text and "  " .. text or ""))
    end
    finish()
    self.more:SetShown(preview ~= nil)
    self.close:SetShown(preview ~= nil)
    local height = open and HEADER + 6 + self.y + RIM or HEADER + 4
    if height ~= self.height or not self.shown then
        self.height, self.shown = height, true
        self.root:SetHeight(height)
        if not self.dragging then self:Place() end
    end
    self.root:Show()
end

function window:Enter(map)
    if map then preview = nil end
    self.shown = false
    self:Draw()
end

---------------------------------------------------------------------------
-- An example outside of battlegrounds
---------------------------------------------------------------------------

local EXAMPLE = {
    wsg = function(e, now)
        e.score, e.flagsKnown, e.carrying = { alliance = 1, horde = 2, max = 3 }, true, { horde = true }
        e.timers = { ["flag:alliance"] = { kind = "flag", name = L.battleReturns.horde, side = "horde", ends = now + 8, length = 10 } }
    end,
    ab = function(e, now)
        e.score = { alliance = 1240, horde = 980, max = 2000 }
        e.bases = { { name = "Blacksmith", side = "alliance" }, { name = "Farm", side = "horde" }, { name = "Gold Mine", side = "horde", by = "alliance" },
            { name = "Lumber Mill", side = "alliance" }, { name = "Stables", side = "alliance" } }
        e.timers = { { kind = "capture", name = "Gold Mine", side = "alliance", ends = now + 42, length = 61 } }
    end,
    av = function(e, now)
        for i, item in ipairs(Battle.VALLEY) do e.bases[i] = { name = item[1], group = item[2], home = item[3], side = item[2] ~= "mine" and item[3] or nil } end
        e.bases[7].side, e.bases[7].gone = nil, true
        e.bases[5].by, e.bases[11].by = "alliance", "horde"
        e.timers = { { kind = "capture", name = Battle:Label(Battle.VALLEY[5]), side = "alliance", ends = now + 201, length = 301 },
            { kind = "capture", name = Battle:Label(Battle.VALLEY[11]), side = "horde", ends = now + 64, length = 301 },
            { kind = "general", name = L.battleGeneral, ends = now + 700, length = 1200 } }
        e.clock = 500
    end,
    ds = function(e, now)
        e.score, e.flagsKnown, e.carrying = { alliance = 910, horde = 1130, max = 2000 }, true, { alliance = true }
        e.bases = { { name = "Abandoned Tower", side = "horde" }, { name = "Camp", side = "alliance" }, { name = "Ruins", side = "horde" },
            { name = "Shipwreck Cove", side = "alliance", by = "horde" } }
        e.timers = { { kind = "capture", name = "Shipwreck Cove", side = "horde", ends = now + 27, length = 60 } }
    end,
}

-- id: "wsg", "ab", "av" or "ds". nil: ends the example
function window:Preview(id)
    preview = nil
    if id and not Battle.map then
        local now = GetTime()
        preview = setmetatable({ bases = {}, timers = {}, carrying = {}, carriers = {}, ticks = {}, clock = 754, clockAt = now }, { __index = Battle })
        for _, map in pairs(Battle.MAPS) do if map.id == id then preview.map = map end end
        EXAMPLE[id](preview, now)
        db.minimized = false
    end
    self.shown = false
    self:Draw()
end

function window:NextPreview()
    if not enabled then return ns:Report(L.battleOff) end
    if Battle.map then return end
    local at = 0
    for i, id in ipairs(ORDER) do if preview and preview.map.id == id then at = i end end
    self:Preview(ORDER[at % #ORDER + 1])
end

window.actions = {
    { title = window.title, label = L.battlePreview, run = function() window:NextPreview() end },
    { title = window.title, label = L.reset, run = function() window:Reset() end },
}

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

function window:OnInitialize(saved)
    db = saved
    self.scale = db.scale
end

function window:SetScale(scale)
    self.scale = scale
    if not self.root then return end
    self.root:SetScale(scale)
    self:Place()
end

function window:SetEnabled(on)
    enabled = on and true or false
    if not enabled then preview = nil end
    self.shown = false
    self:Draw()
end

function window:ApplyTheme(now)
    theme = now
    if self.root then self:Paint() end
    self.shown = false
    self:Draw()
end

ns.Components:Register(window)
