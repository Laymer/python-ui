-- Component "dungeon": the window for a dungeon or raid (Dungeon.lua, DungeonLoot.lua), in the art of the theme. It
-- opens inside and closes when the player leaves. All frames are our own, so it may change in combat.
local _, ns = ...
local L = ns.L

local window = {
    id = "dungeon", title = "Dungeon Window",
    defaults = { enabled = true, scale = 1, locked = false, minimized = false, raids = true, time = true, quests = true, bosses = true, deaths = true, upgrades = true },
    options = {
        { type = "toggle", key = "locked", label = L.locked },
        { type = "toggle", key = "raids", label = "Also in raids" },
        { type = "toggle", key = "time", label = "Time of the run",
            tooltip = "Counted from when you enter. It goes on after a reload, or when you die and run back." },
        { type = "toggle", key = "quests", label = "My quests here",
            tooltip = "Every quest of your log for this dungeon, also those that you do not track, with what your group has. A \"!\" stands beside each boss that you still need." },
        { type = "toggle", key = "bosses", label = "Bosses",
            tooltip = "Killed ones with the time, open ones, and tries. If the game gives no list, only bosses that you fought are shown." },
        { type = "toggle", key = "deaths", label = "Deaths of you and your group" },
        { type = "toggle", key = "upgrades", label = "Your upgrades here",
            tooltip = "Items from this dungeon on the gear lists of your specialization and level that you do not have yet." },
    },
}
ns.DungeonWindow = window

local WIDTH, RIM, HEADER = 250, 24, 31
local CONTENT = WIDTH - 2 * RIM
local PANEL_SCALE = 0.5
local GROUND = 14 -- from the edge of the panel, under its rim
local ROW, ITEM, ICON, DOT, MARK = 15, 29, 24, 8, 13
local ROWS, ITEMS, QUESTS = 14, 5, 9  -- lines for bosses, upgrades and quests
local BUTTONS = "Interface\\Buttons\\UI-"
local PLACE = { x = 0.985, y = 0.33 } -- below the minimap, where the battleground window stands
local GREEN, RED, GRAY, GOLD = { 0.45, 0.9, 0.45 }, { 1, 0.5, 0.45 }, { 0.72, 0.72, 0.72 }, { 1, 0.82, 0.24 }

local db, theme, class, key, preview
local enabled = false

local function clock(seconds) return ns.TrackerParts.clock(math.floor(seconds)) end

local function model() return preview or ns.Dungeon end

---------------------------------------------------------------------------
-- Place
---------------------------------------------------------------------------

local function part(value) return ns:Readable(value) and type(value) == "number" and value >= 0 and value <= 1 end

function window:Place()
    local saved = db.place
    local own = type(saved) == "table" and part(saved.x) and part(saved.y)
    local place = own and saved or PLACE
    local width, height = UIParent:GetSize()
    local w, h = WIDTH * self.scale, self.root:GetHeight() * self.scale
    local x = math.max(0, math.min(place.x * width - (own and 0 or w), width - w))
    local y = math.max(0, math.min(place.y * height, height - h))
    if ns.QuestTracker then x, y = ns.QuestTracker:Beside(x, y, w, h) end
    self.root:ClearAllPoints()
    self.root:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / self.scale, -y / self.scale)
end

function window:FinishDrag()
    if not self.dragging then return end
    self.dragging = false
    self.root:StopMovingOrSizing()
    local left, bottom, _, h = self.root:GetRect()
    local width, height = UIParent:GetSize()
    if ns:Readable(left) and ns:Readable(bottom) and left and bottom and width > 0 and height > 0 then
        db.place = { x = math.max(0, math.min(1, left * self.scale / width)),
            y = math.max(0, math.min(1, (height - (bottom + h) * self.scale) / height)) }
    end
    self:Place()
end

function window:Reset()
    db.place = nil
    if self.root then self:Place() end
end

---------------------------------------------------------------------------
-- Parts
---------------------------------------------------------------------------

local pools, used = { line = {}, item = {} }, {}

local function label(frame, font, align)
    local text = frame:CreateFontString(nil, "OVERLAY", font)
    text:SetJustifyH(align)
    text:SetWordWrap(false)
    return text
end

local function take(kind, create)
    used[kind] = used[kind] + 1
    local item = pools[kind][used[kind]]
    if not item then
        item = create()
        pools[kind][used[kind]] = item
    end
    item.frame:Show()
    return item
end

local function newLine()
    local frame = CreateFrame("Frame", nil, window.body)
    local item = { frame = frame, dot = frame:CreateTexture(nil, "ARTWORK") }
    item.dot:SetSize(DOT, DOT)
    item.dot:SetPoint("LEFT", 0, 0)
    item.mark = frame:CreateTexture(nil, "OVERLAY") -- a quest needs this boss
    item.mark:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
    item.mark:SetSize(MARK, MARK)
    item.mark:SetPoint("LEFT", -2, 0)
    item.name, item.value = label(frame, "GameFontHighlightSmall", "LEFT"), label(frame, "GameFontHighlightSmall", "RIGHT")
    item.value:SetPoint("RIGHT", 0, 0)
    return item
end

-- options: font, height, color, dot = color, value, tint = color of the value, middle = true, inset, mark = true: a "!" and no dot
function window:Line(text, options)
    local item, height = take("line", newLine), options.height or ROW
    local color, tint = options.color or { 1, 1, 1 }, options.tint or options.color or { 1, 1, 1 }
    item.frame:SetPoint("TOPLEFT", 0, -self.y)
    item.frame:SetSize(CONTENT, height)
    local left = options.inset or options.dot and DOT + 6 or 0
    item.name:ClearAllPoints()
    item.name:SetPoint("LEFT", left, 0)
    item.name:SetWidth(CONTENT - left - (options.value and 62 or 0))
    item.name:SetJustifyH(options.middle and "CENTER" or "LEFT")
    item.name:SetFontObject(options.font or "GameFontHighlightSmall")
    item.name:SetTextColor(color[1], color[2], color[3])
    item.name:SetText(text)
    item.value:SetText(options.value or "")
    item.value:SetTextColor(tint[1], tint[2], tint[3])
    item.dot:SetShown(options.dot ~= nil and not options.mark)
    item.mark:SetShown(options.mark and true or false)
    if options.dot then item.dot:SetColorTexture(options.dot[1], options.dot[2], options.dot[3], options.faint and 0.45 or 1) end
    self.y = self.y + height
    return item
end

local function newItem()
    local frame = CreateFrame("Button", nil, window.body)
    local item = { frame = frame, icon = frame:CreateTexture(nil, "ARTWORK") }
    item.icon:SetSize(ICON, ICON)
    item.icon:SetPoint("LEFT", 0, 0)
    item.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    item.name, item.from = label(frame, "GameFontHighlightSmall", "LEFT"), label(frame, "GameFontHighlightSmall", "LEFT")
    for i, text in ipairs({ item.name, item.from }) do
        text:SetWidth(CONTENT - ICON - 6)
        text:SetPoint("TOPLEFT", ICON + 6, i == 1 and -2 or -15)
    end
    frame:SetScript("OnEnter", function()
        GameTooltip:SetOwner(frame, "ANCHOR_LEFT")
        GameTooltip:SetHyperlink("item:" .. item.item)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return item
end

function window:Item(upgrade, dead)
    local item = take("item", newItem)
    item.item = upgrade.item
    item.frame:SetPoint("TOPLEFT", 0, -self.y)
    item.frame:SetSize(CONTENT, ITEM - 2)
    local picture = ns.Battle.Read(C_Item and C_Item.GetItemIconByID, upgrade.item)
    item.icon:SetTexture(picture or "Interface\\Icons\\INV_Misc_QuestionMark")
    item.icon:SetVertexColor(dead and 0.45 or 1, dead and 0.45 or 1, dead and 0.45 or 1)
    local color = upgrade.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[upgrade.quality]
    local light = dead and 0.6 or 1
    item.name:SetTextColor((color and color.r or 1) * light, (color and color.g or 1) * light, (color and color.b or 1) * light)
    item.name:SetText(upgrade.name)
    local from = upgrade.boss == "Trash" and L.dungeonTrash or upgrade.boss or L.dungeonSomewhere
    item.from:SetText(upgrade.level and L.dungeonLevel:format(upgrade.level, from) or from)
    item.from:SetTextColor(GRAY[1] * light, GRAY[2] * light, GRAY[3] * light)
    self.y = self.y + ITEM
end

---------------------------------------------------------------------------
-- What it says
---------------------------------------------------------------------------

local function count(dungeon)
    local killed, all = dungeon:Count()
    if dungeon.listed then return L.dungeonBosses:format(killed, all), killed .. "/" .. all end
    if killed > 0 then return (killed == 1 and L.dungeonKilledOne or L.dungeonKilled):format(killed), nil end
end

-- The bosses that fit: if there are too many, the ones killed first go, then the last ones.
local function visible(bosses)
    local list, hidden = {}, 0
    local over = #bosses > ROWS and #bosses - ROWS + 1 or 0
    for _, boss in ipairs(bosses) do
        if over > hidden and boss.killed then hidden = hidden + 1 else list[#list + 1] = boss end
    end
    while over > hidden do
        list[#list] = nil
        hidden = hidden + 1
    end
    return list, hidden
end

-- What the player can still do here comes first. Too many lines: the last quests are only counted.
function window:Quests(run)
    local list = preview and preview.quests or ns.DungeonQuests:List(run.id, run.name)
    if #list == 0 then return end
    local r, g, b = unpack(theme.colors.glow or theme.colors.accent)
    self:Line(L.dungeonQuests, { font = "GameFontNormal", height = 18, color = { r, g, b } })
    local used = 0
    for i, quest in ipairs(list) do
        local lines = quest.done and {} or ns.DungeonQuests:Lines(quest) -- one line is enough for what is ready
        if used > 0 and used + 1 + #lines > QUESTS then
            self:Line(L.dungeonMore:format(#list - i + 1), { color = GRAY })
            break
        end
        used = used + 1 + #lines
        self:Line(quest.title, { color = quest.done and GREEN or quest.failed and RED or GOLD, value = quest.done and L.dungeonQuestReady or nil })
        for _, line in ipairs(lines) do
            self:Line(line.text, { inset = 10, value = line.value, color = line.done and GREEN or line.group and GRAY or nil, height = ROW - 1 })
        end
    end
    self.y = self.y + 5
end

function window:Bosses(run)
    local list, hidden = visible(run.bosses)
    for _, boss in ipairs(list) do
        local options = { value = "", dot = GRAY }
        if boss.killed then
            options.dot, options.color, options.faint = GREEN, { 0.62, 0.62, 0.62 }, false
            options.value, options.tint = type(boss.killed) == "number" and clock(boss.killed) or L.dungeonDone, GREEN
        elseif boss.fight then
            options.dot, options.value, options.tint = RED, L.dungeonFight, RED
        elseif boss.tries > 0 then
            options.dot, options.value, options.tint = RED, (boss.tries == 1 and L.dungeonTry or L.dungeonTries):format(boss.tries), RED
        end
        options.mark = db.quests and not boss.killed and (boss.needed or not preview and #ns.DungeonQuests:Needs(run.id, run.name, boss.name) > 0)
        self:Line(boss.name, options)
    end
    if hidden > 0 then self:Line(L.dungeonMore:format(hidden), { color = GRAY }) end
    if #list > 0 then self.y = self.y + 4 end
end

local function dead(run, name)
    if not name then return false end
    name = name:lower()
    for _, boss in ipairs(run.bosses) do
        if boss.killed then
            local other = boss.name:lower()
            if other:find(name, 1, true) or name:find(other, 1, true) then return true end
        end
    end
    return false
end

function window:Upgrades(run)
    if preview then self.list, self.known = preview.upgrades, true end
    if not preview and self.stale ~= false then
        self.stale, self.list, self.known = false, nil, nil
        local level = ns.Battle.Read(UnitLevel, "player")
        local dungeon = ns.DungeonLoot:Known(run.id, run.name)
        if dungeon and class and key and key ~= "DEFAULT" and type(level) == "number" then
            self.list, self.known = ns.DungeonLoot:Upgrades(dungeon, class, key, level), true
        end
    end
    if not self.known then return end
    local r, g, b = unpack(theme.colors.glow or theme.colors.accent)
    self:Line(#self.list > 0 and L.dungeonUpgrades or L.dungeonNoUpgrades, { font = "GameFontNormal", height = 18, color = { r, g, b } })
    self.waits = {}
    -- What can still drop comes first.
    local order, late = {}, {}
    for _, upgrade in ipairs(self.list) do
        if upgrade.waits then self.waits[upgrade.item] = true end
        local gone = dead(run, upgrade.boss)
        table.insert(gone and late or order, { upgrade, gone })
    end
    for _, row in ipairs(late) do order[#order + 1] = row end
    for i = 1, math.min(#order, ITEMS) do self:Item(order[i][1], order[i][2]) end
    if #order > ITEMS then self:Line(L.dungeonMore:format(#order - ITEMS), { color = GRAY }) end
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
    -- The panel lets a little of the world through: this ground does not.
    self.ground = self.panel:CreateTexture(nil, "BACKGROUND", nil, -1)
    self.ground:SetColorTexture(0.05, 0.045, 0.04, 1)
    self.ground:SetPoint("TOPLEFT", GROUND, -GROUND)
    self.ground:SetPoint("BOTTOMRIGHT", -GROUND, GROUND)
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
    self.close:SetSize(CONTENT / 2, 20)
    self.close:SetText(L.setupDone)
    self.close:SetScript("OnClick", function() self:Example(false) end)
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

function window:Draw()
    if not (db and theme) then return end
    local dungeon = model()
    local run = dungeon.run
    if not (enabled and run and (preview or db.raids or run.kind ~= "raid")) then
        if self.root then
            self:FinishDrag()
            self.root:Hide()
        end
        return
    end
    if not self.root then self:Create() end
    local open = not db.minimized
    local sign = open and "MinusButton-" or "PlusButton-"
    self.toggle:SetNormalTexture(BUTTONS .. sign .. "Up")
    self.toggle:SetPushedTexture(BUTTONS .. sign .. "Down")
    self.panel:SetShown(open)
    self.body:SetShown(open)
    if self.aura then self.aura:SetShown(open and theme ~= ns.Neutral) end
    for kind in pairs(pools) do used[kind] = 0 end
    self.y = 0
    local time, bosses, short = clock(dungeon:Seconds()), count(dungeon)
    if open then
        self.name:SetText(run.name)
        if db.time then self:Line(time, { font = "GameFontNormalLarge", height = 20, middle = true }) end
        if db.bosses and bosses then self:Line(bosses, { middle = true, color = GRAY }) end
        if db.deaths then
            local own, group = run.own, run.group
            self:Line(own + group == 0 and L.dungeonAlive or L.dungeonDeaths:format(own, group), { middle = true, color = own + group > 0 and RED or GRAY })
        end
        if self.y > 0 then self.y = self.y + 4 end
        if db.quests then self:Quests(run) end
        if db.bosses then self:Bosses(run) end
        if db.upgrades then self:Upgrades(run) end
        if self.y == 0 then self:Line(L.dungeonEmpty, { middle = true, color = GRAY }) end
        if preview then
            self.y = self.y + 6
            self.close:SetPoint("TOPLEFT", CONTENT / 4, -self.y)
            self.y = self.y + 22
        end
    else
        local text = (db.time and time or run.name) .. (db.bosses and short and "  ·  " .. short or "")
        self.name:SetText(text)
    end
    for kind, pool in pairs(pools) do
        for i = used[kind] + 1, #pool do pool[i].frame:Hide() end
    end
    self.close:SetShown(preview ~= nil)
    local height = open and HEADER + 6 + self.y + RIM or HEADER + 4
    if height ~= self.height or not self.shown then
        self.height, self.shown = height, true
        self.root:SetHeight(height)
        if not self.dragging then self:Place() end
    end
    local new = not self.root:IsShown()
    self.root:Show()
    if new then self.root:Raise() end -- in front of what stands there
end

function window:Refresh()
    self.stale = true
    if model().run then self:Draw() end
end

function window:Enter(run)
    if run then preview = nil end
    self.stale, self.shown = true, false
    self:Draw()
end

---------------------------------------------------------------------------
-- An example outside of dungeons
---------------------------------------------------------------------------

function window:Example(on)
    if on and not enabled then return ns:Report(L.dungeonOff) end
    preview = nil
    if on and not ns.Dungeon.run then
        local bosses = { { name = "Rhahk'Zor", killed = 412, tries = 0 }, { name = "Sneed", killed = 803, tries = 0 }, { name = "Gilnid", killed = 1127, tries = 1 },
            { name = "Mr. Smite", tries = 2 }, { name = "Captain Greenskin", tries = 0 }, { name = "Edwin VanCleef", tries = 0, needed = true }, { name = "Cookie", tries = 0 } }
        preview = setmetatable({ listed = true, Seconds = function() return 1390 end,
            run = { name = "The Deadmines", kind = "party", own = 1, group = 3, bosses = bosses },
            quests = { { id = 0, title = "The Defias Brotherhood", objectives = { { text = "Head of VanCleef" } } },
                { id = 0, title = "Red Silk Bandanas", objectives = { { text = "Red Silk Bandana", have = 7, need = 10 } } } },
            upgrades = { { item = 5191, name = "Cruel Barb", quality = 3, boss = "Edwin VanCleef" }, { item = 5202, name = "Corsair's Overshirt", quality = 3, boss = "Edwin VanCleef", level = 19 },
                { item = 872, name = "Rockslicer", quality = 3, boss = "Rhahk'Zor" } } }, { __index = ns.Dungeon })
        db.minimized = false
    end
    self.stale, self.shown = true, false
    self:Draw()
end

window.actions = {
    { title = window.title, label = L.battlePreview, run = function() window:Example(true) end },
    { title = window.title, label = L.reset, run = function() window:Reset() end },
}

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

-- New gear, or the game has loaded an item that was asked for
local events, queued = CreateFrame("Frame"), false
events:SetScript("OnEvent", function(_, event, item)
    if not (ns.Dungeon.run and enabled and db.upgrades) then return end
    if event == "GET_ITEM_INFO_RECEIVED" and not (ns:Readable(item) and item and window.waits and window.waits[item]) then return end
    if queued then return end
    queued = true -- many of them come at once
    C_Timer.After(0.5, function()
        queued = false
        ns:Try("dungeon", window.Refresh, window)
    end)
end)
for _, event in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "PLAYER_LEVEL_UP" }) do pcall(events.RegisterEvent, events, event) end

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

function window:ApplyTheme(now, newClass, newKey)
    theme, class, key = now, newClass, newKey
    if self.root then self:Paint() end
    self.stale, self.shown = true, false
    self:Draw()
end

ns.Components:Register(window)
