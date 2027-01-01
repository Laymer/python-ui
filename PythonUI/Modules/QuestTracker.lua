-- Component "questTracker": the quests of the player in a window in the art of the theme, instead of the list of the
-- game and of Questie. Those two are only hidden and come back when this one is switched off. The smoke flows around
-- the window, never behind its text. A click on a quest opens it, a right click leads there (QuestData.lua).
--
-- The window is our own and may change in combat. The buttons for quest items are protected: they stand beside it, on
-- their own, and wait for the end of a fight.
local _, ns = ...
local L, data = ns.L, ns.QuestData

local tracker = {
    id = "questTracker", title = "Quest Tracker",
    defaults = { enabled = true, scale = 1, locked = false, minimized = false, order = "tracked", sorting = "fixed", pad = false, most = 8, wide = 290, text = 1.2,
        distance = true, items = true, party = true, battle = true, smoke = true, motion = true },
    options = {
        { type = "toggle", key = "locked", label = L.locked },
        { type = "select", key = "order", label = "Which quests", tooltip = "New quests are followed by themselves. Shift and click takes one off the list.", choices = {
            { value = "tracked", label = "Quests I follow" }, { value = "zone", label = "Quests in this zone" }, { value = "all", label = "All quests" },
        } },
        { type = "select", key = "sorting", label = "Order of the quests", tooltip = "By zone: your own zone first, lowest level on top. The list stands still while you walk.", choices = {
            { value = "fixed", label = "By zone and level" }, { value = "near", label = "Nearest first" },
        } },
        { type = "slider", key = "most", label = "Quests at the same time", min = 3, max = 20, step = 1, tooltip = "Turn the mouse wheel over the window to see the others." },
        { type = "slider", key = "wide", label = "Width of the window", min = 200, max = 520, step = 10 },
        { type = "slider", key = "text", label = "Text size", min = 0.8, max = 2, step = 0.05, percent = true, tooltip = "The rows grow with the text. Size changes the whole window." },
        { type = "toggle", key = "distance", label = "Distance in yards" },
        { type = "toggle", key = "items", label = "Buttons for quest items", tooltip = "They stand beside the window. New ones appear after a fight." },
        { type = "toggle", key = "party", label = "Who in my party has the quest", tooltip = "Their names in the colors of their classes, with their progress as far as the game tells it." },
        { type = "toggle", key = "battle", label = "Hide in battlegrounds" },
        { type = "toggle", key = "pad", label = "Also with a controller", tooltip = "Off: the list of the game stays, which you can walk through with the controller." },
        { type = "toggle", key = "smoke", label = "Smoke around the window" },
        { type = "toggle", key = "motion", label = "Moving smoke" },
    },
}
ns.QuestTracker = tracker

local BAR_PICTURE = "Interface\\AddOns\\PythonUI\\Media\\Shared\\QuestBar.tga"
local GROUND_PICTURE = "Interface\\AddOns\\PythonUI\\Media\\Shared\\QuestGround.tga"
local NUMBER_PICTURE = "Interface\\AddOns\\PythonUI\\Media\\Shared\\QuestNumber.tga"
local TITLE, RIM, SHADE = 28, 10, 0.72     -- height of the title; free space around the list; strength of the dark ground
local ZONE, QUEST, LINE, BAR, GAP = 20, 17, 13, 8, 4 -- heights
local THICK = 4.6
local SIDE = 52                            -- room at the right for numbers
local APART = 10                           -- between the list and a window beside it
local ITEM, ITEMS = 28, 6                  -- quest items: size and number of buttons
local BUTTONS = "Interface\\Buttons\\UI-"
local GOLD, GREEN, RED, WHITE, GRAY = { 1, 0.82, 0.24 }, { 0.36, 0.9, 0.4 }, { 1, 0.35, 0.3 }, { 0.96, 0.96, 0.96 }, { 0.7, 0.7, 0.7 }
local PLACE = { x = 0.985, y = 0.33 }      -- below the minimap, as in the game

local db, theme, example
local enabled = false
local ts = 1                               -- size of the text, and of the rows with it
local HEADER = 34                          -- height of the title and the space below it
local texts = {}
local first = 0                            -- quests above the window, after the mouse wheel

---------------------------------------------------------------------------
-- Place
---------------------------------------------------------------------------

function tracker:Place()
    local w, h = db.wide * self.scale, self.root:GetHeight() * self.scale
    local x, y = ns.TrackerParts.Corner(db.place, PLACE, w, h)
    self.root:ClearAllPoints()
    self.root:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / self.scale, -y / self.scale)
    self.x, self.y = x, y
    self:PlaceItems()
    self:Tell()
end

function tracker:FinishDrag()
    if not self.dragging then return end
    db.place = ns.TrackerParts.Dropped(self) or db.place
    self:Place()
end

function tracker:Reset()
    db.place = nil
    if self.root then self:Place() end
end

---------------------------------------------------------------------------
-- Parts. Every kind has a pool; begin() starts to use it from the first one again.
---------------------------------------------------------------------------

local pools = { zone = {}, quest = {}, line = {} }
local used = {}

local function begin() for kind in pairs(pools) do used[kind] = 0 end end

local function finish()
    for kind, pool in pairs(pools) do
        for i = used[kind] + 1, #pool do pool[i].frame:Hide() end
    end
end

local function take(kind, create, frameKind)
    used[kind] = used[kind] + 1
    local part = pools[kind][used[kind]]
    if not part then
        part = create(CreateFrame(frameKind or "Frame", nil, tracker.body))
        pools[kind][used[kind]] = part
    end
    part.frame:Show()
    return part
end

local function label(frame, font, size, align)
    local text = frame:CreateFontString(nil, "OVERLAY", font)
    local file = text.GetFont and text:GetFont()
    if file then
        text:SetFont(file, size * ts, "")
        texts[#texts + 1] = { text = text, file = file, size = size }
    end
    text:SetJustifyH(align)
    text:SetWordWrap(false)
    return text
end

local function resize()
    if ts == db.text then return end
    ts = db.text
    for _, one in ipairs(texts) do one.text:SetFont(one.file, one.size * ts, "") end
end

local function put(frame, x, y, width, height)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", tracker.body, "TOPLEFT", x, -y)
    frame:SetSize(width, height)
end

local function tint(text, color) text:SetTextColor(color[1], color[2], color[3]) end

-- A bar with round ends: the ends of the picture keep their shape, only its middle gets longer.
local function capsule(frame, layer)
    local bar = {}
    for i = 1, 3 do
        local texture = frame:CreateTexture(nil, layer)
        texture:SetTexture(BAR_PICTURE)
        texture:SetTexCoord(i == 1 and 0 or i == 2 and 0.25 or 0.75, i == 1 and 0.25 or i == 2 and 0.75 or 1, 0, 1)
        bar[i] = texture
    end
    return bar
end

local function fit(bar, frame, inset, width, height, r, g, b, alpha)
    local ends = height -- each end of the picture is a square
    width = math.max(2 * ends, width)
    for i, texture in ipairs(bar) do
        texture:ClearAllPoints()
        texture:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", inset + (i == 1 and 0 or i == 2 and ends or width - ends), inset)
        texture:SetSize(i == 2 and math.max(0.01, width - 2 * ends) or ends, height)
        texture:SetVertexColor(r, g, b, alpha)
    end
end

local function newZone(frame)
    local part = { frame = frame, text = label(frame, "GameFontNormal", 12, "LEFT") }
    part.text:SetPoint("TOPLEFT", 0, -1)
    part.line = frame:CreateTexture(nil, "ARTWORK")
    part.line:SetTexture("Interface\\Buttons\\WHITE8X8")
    part.line:SetPoint("BOTTOMLEFT", 0, 3)
    frame:SetScript("OnClick", function() tracker:Fold(part.zone) end)
    return part
end

local function newQuest(frame)
    local part = { frame = frame, text = label(frame, "GameFontNormal", 11, "LEFT"), side = label(frame, "GameFontHighlightSmall", 10, "RIGHT") }
    part.side:SetPoint("RIGHT", 0, 0)
    -- The sign of the quest, as on both maps. A click on it follows the quest, as in the game.
    part.icon = data:NewIcon(frame, "Button")
    part.icon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    part.icon:SetScript("OnClick", function() tracker:Click(part.quest, "RightButton") end)
    part.icon:SetScript("OnEnter", function() tracker:Tip(part) end)
    part.icon:SetScript("OnLeave", function() tracker:Leave() end)
    frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    frame:SetScript("OnClick", function(_, button) tracker:Click(part.quest, button) end)
    frame:SetScript("OnEnter", function() tracker:Tip(part) end)
    frame:SetScript("OnLeave", function() tracker:Leave() end)
    return part
end

local function newLine(frame)
    local part = { frame = frame, text = label(frame, "GameFontHighlightSmall", 10, "LEFT"), side = label(frame, "GameFontHighlightSmall", 10, "RIGHT") }
    part.text:SetPoint("TOPLEFT", 0, 0)
    part.side:SetPoint("TOPRIGHT", 0, 0)
    part.trough, part.fill = capsule(frame, "BACKGROUND"), capsule(frame, "ARTWORK")
    return part
end

---------------------------------------------------------------------------
-- The list
---------------------------------------------------------------------------

local function light()
    local color = theme.colors.glow or theme.colors.accent
    return color[1], color[2], color[3]
end

-- A click on a zone folds it up, another one opens it again.
function tracker:Fold(zone)
    if example or not zone then return end
    db.folded = type(db.folded) == "table" and db.folded or {}
    db.folded[zone] = not db.folded[zone] or nil
    self:Draw()
end

local function folded(zone) return not example and type(db.folded) == "table" and db.folded[zone] == true end

-- What stands in the window: the quests, and one row for every zone that is folded up
local function rows()
    local list, last = {}, nil
    for _, quest in ipairs(example or data.list) do
        if not folded(quest.zone) then
            list[#list + 1] = quest
        elseif last and last.zone == quest.zone then
            last.hidden = last.hidden + 1
        else
            last = { zone = quest.zone, hidden = 1 }
            list[#list + 1] = last
        end
    end
    return list
end

function tracker:Zone(title, hidden)
    local part, r, g, b = take("zone", newZone, "Button"), light()
    part.zone = title
    put(part.frame, 0, self.at, self.content, ZONE * ts)
    part.text:SetWidth(self.content)
    part.text:SetText(hidden and "+ " .. title .. " (" .. hidden .. ")" or title)
    part.text:SetTextColor(r, g, b)
    part.line:SetSize(self.content * 0.8, 1.6)
    part.line:SetGradient("HORIZONTAL", CreateColor(r, g, b, 0.75), CreateColor(r, g, b, 0)) -- it thins out
    self.at = self.at + ZONE * ts
end

-- What moves with the player, without a new layout
function tracker:Ways()
    local first, r, g, b = example and example[1] or data:First(), light()
    for i = 1, used.quest or 0 do
        local part = pools.quest[i]
        local quest = part.quest
        part.icon:SetShown(quest.kind == "quest")
        if quest.kind == "quest" then data:Dress(part.icon, quest, quest == first, 15 * ts, r, g, b) end
        part.side:SetText(not quest.done and db.distance and data:Way(quest) or "")
        if part.below then part.below.side:SetText(db.distance and data:Way(quest) or "") end
    end
end

function tracker:Line(info, color)
    local part = take("line", newLine)
    local bar = info.need and not info.finished
    local width, height = self.content - 16 * ts, LINE * ts + (bar and BAR * ts or 0)
    put(part.frame, 16 * ts, self.at, width, height)
    part.text:SetWidth(width - (info.side and SIDE or bar and 36 or 0) * ts)
    part.text:SetText(info.text)
    tint(part.text, color or info.finished and GREEN or WHITE)
    part.side:SetText(bar and (info.percent and math.floor(info.have) .. "%" or info.have .. "/" .. info.need) or "")
    for i = 1, 3 do
        part.trough[i]:SetShown(bar and true or false)
        part.fill[i]:SetShown(bar and info.have > 0 or false)
    end
    if bar then
        local r, g, b = light()
        fit(part.trough, part.frame, 0, width, THICK * ts + 1.6, 0.04, 0.04, 0.05, 0.9)
        fit(part.fill, part.frame, 0.8, (width - 1.6) * math.min(1, info.have / info.need), THICK * ts, r, g, b, 1)
    end
    self.at = self.at + height
    return part
end

---------------------------------------------------------------------------
-- The party: who has the same quest and how far they are
---------------------------------------------------------------------------

local PLAYER, OBJECTIVE = 18, 8              -- kinds of lines in what the game tells about a quest of the party
local known = {}                             -- quest -> text, or false. Asked again after news

local ask = ns.Read

local function mates()
    local list, found = {}, {}
    if ask(IsInRaid) then return list, found end
    for i = 1, 4 do
        local unit = "party" .. i
        local name = ask(UnitExists, unit) and ask(UnitName, unit)
        if type(name) == "string" and name ~= "" then
            local ok, _, class = pcall(UnitClass, unit)
            local color = ok and ns:Readable(class) and class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
            list[#list + 1] = { name = name, unit = unit, color = color and color.colorStr }
            found[name] = list[#list]
        end
    end
    return list, found
end

-- "Kobold: 3/8", "3/8 Kobold" or "- Kobold"; a finished part may stand there without a number.
local function count(who, text)
    local have, need = text:match("(%d+)%s*/%s*(%d+)")
    have, need = tonumber(have), tonumber(need)
    if have and need and need > 0 then
        who.have, who.need = (who.have or 0) + math.min(have, need), (who.need or 0) + need
    end
end

function tracker:Forget() known = {} end

function tracker:Mates(id)
    if known[id] ~= nil then return known[id] end
    known[id] = false
    local list, found = mates()
    if #list == 0 then return false end
    local told = ask(C_TooltipInfo and C_TooltipInfo.GetQuestPartyProgress, id, true, true)
    local who
    for _, line in ipairs(type(told) == "table" and type(told.lines) == "table" and told.lines or {}) do
        local text = line.leftText
        if ns:Readable(line.type) and ns:Readable(text) and type(text) == "string" then
            if line.type == PLAYER then
                local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                who = found[plain:match("^%s*(.-)%s*$")] or found[plain:match("^%s*([^%-]+)") or ""]
                if who then who.has = true end
            elseif line.type == OBJECTIVE and who then
                count(who, text)
            end
        end
    end
    local parts = {}
    for _, one in ipairs(list) do
        if one.has or ask(C_QuestLog.IsUnitOnQuest, one.unit, id) then
            local name = one.color and "|c" .. one.color .. one.name .. "|r" or one.name
            parts[#parts + 1] = one.need and name .. " " .. (one.have >= one.need and L.questsPartyDone or one.have .. "/" .. one.need) or name
        end
    end
    known[id] = #parts > 0 and L.questsParty:format(table.concat(parts, ", ")) or false
    return known[id]
end

-- The colors of the game: from gray for easy to red for too hard
local function difficulty(quest)
    local color = not example and quest.level and GetQuestDifficultyColor and ask(GetQuestDifficultyColor, quest.level)
    if type(color) == "table" and color.r and color.g and color.b then return { color.r, color.g, color.b } end
    return GOLD
end

function tracker:Quest(quest)
    local part = take("quest", newQuest, "Button")
    put(part.frame, 0, self.at, self.content, QUEST * ts)
    part.quest = quest
    part.text:ClearAllPoints()
    part.text:SetPoint("LEFT", 17 * ts, 0)
    part.text:SetWidth(self.content - (17 + (not quest.done and db.distance and SIDE or 0)) * ts)
    part.text:SetText((quest.level and "[" .. quest.level .. "] " or "") .. quest.title)
    tint(part.text, quest.failed and RED or quest.done and GREEN or difficulty(quest))
    tint(part.side, GRAY)
    part.icon:ClearAllPoints()
    part.icon:SetPoint("CENTER", part.frame, "LEFT", 6 * ts, 0)
    part.below = nil
    self.at = self.at + QUEST * ts
    if quest.failed then
        self:Line({ text = L.questsFailed }, RED)
    elseif quest.done then
        local who = quest.spot and quest.spot.name
        part.below = self:Line({ text = quest.auto and L.questsClick or who and L.questsTurnIn:format(who) or L.questsReady, side = true }, GREEN)
    else
        for _, info in ipairs(quest.objectives) do self:Line(info) end
    end
    local with = quest.with or db.party and quest.kind == "quest" and not example and self:Mates(quest.id)
    if with then self:Line({ text = with }, GRAY) end
    self.at = self.at + GAP * ts
end

function tracker:Create()
    local root = CreateFrame("Frame", nil, UIParent)
    self.root = root
    root:Hide()
    root:SetScale(self.scale)
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    root:EnableMouseWheel(true)
    root:SetScript("OnMouseWheel", function(_, turn) self:Scroll(-turn) end)
    if ns.Aura then
        self.aura = ns.Aura.New(root, { smoke = 0.5, keep = true })
        self.aura.frame:SetFrameLevel(root:GetFrameLevel())
        self.aura.frame:SetPoint("TOPLEFT", root, "TOPLEFT", RIM - 2, -10)
        self.aura.frame:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -RIM + 2, 6)
    end
    -- Over the smoke, so that it is seen only around the edge.
    self.panel = CreateFrame("Frame", nil, root)
    self.panel:SetPoint("TOPLEFT", RIM - 12, -4)
    self.panel:SetPoint("BOTTOMRIGHT", -RIM + 12, 0)
    self.ground = self.panel:CreateTexture(nil, "BACKGROUND")
    self.ground:SetAllPoints()
    self.ground:SetTexture(GROUND_PICTURE)
    self.ground:SetTextureSliceMargins(24, 24, 24, 24)

    local header = CreateFrame("Frame", nil, root)
    self.header = header
    header:SetPoint("TOP", 0, 0)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if db.locked then return end
        root:StartMoving()
        self.dragging = true
    end)
    header:SetScript("OnDragStop", function() self:FinishDrag() end)
    self.banner = {} -- both ends keep their shape, however wide the window is
    for i = 1, 3 do
        self.banner[i] = header:CreateTexture(nil, "ARTWORK")
        self.banner[i]:SetTexCoord(i == 1 and 0 or i == 2 and 0.25 or 0.75, i == 1 and 0.25 or i == 2 and 0.75 or 1, 0, 1)
    end
    self.banner[1]:SetPoint("TOPLEFT")
    self.banner[2]:SetPoint("TOP")
    self.banner[3]:SetPoint("TOPRIGHT")
    self.name = label(header, "GameFontNormal", 12.5, "CENTER")
    self.name:SetPoint("CENTER")
    self.count = label(header, "GameFontHighlightSmall", 10, "RIGHT")
    self.toggle = CreateFrame("Button", nil, header)
    self.toggle:SetHighlightTexture(BUTTONS .. "PlusButton-Hilight", "ADD")
    self.toggle:SetScript("OnClick", function()
        db.minimized = not db.minimized
        self:Draw()
    end)
    -- The guide on the minimap, on and off
    self.guide = CreateFrame("Button", nil, header)
    self.guide.icon = self.guide:CreateTexture(nil, "ARTWORK")
    self.guide.icon:SetAllPoints()
    self.guide.icon:SetTexture(NUMBER_PICTURE)
    self.guide.icon:SetTexCoord(0.13, 0.87, 0.8, 0.06) -- upside down: a pin on a map
    self.guide:SetHighlightTexture(BUTTONS .. "PlusButton-Hilight", "ADD")
    self.guide:SetScript("OnClick", function()
        ns:Try("quests.guide", ns.QuestGuide.Toggle, ns.QuestGuide)
        self:Guide()
        self:GuideTip()
    end)
    self.guide:SetScript("OnEnter", function() self:GuideTip() end)
    self.guide:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    self.body = CreateFrame("Frame", nil, root)
    self.more = label(self.body, "GameFontHighlightSmall", 10, "CENTER")
    if theme then self:Paint() end
end

function tracker:Paint()
    local neutral = theme == ns.Neutral
    self.name:SetTextColor(unpack(theme.colors.text))
    for _, texture in ipairs(self.banner) do
        texture:SetTexture(theme.textures.windowHeader)
        texture:SetVertexColor(unpack(neutral and theme.colors.primary or { 1, 1, 1, 1 }))
    end
    self.ground:SetVertexColor(0.02, 0.02, 0.025, SHADE)
    if self.aura and not neutral then self.aura:Paint(theme, { motion = db.motion, smoke = db.smoke }) end
end

local function guided() return ns.QuestGuide ~= nil and ns.QuestGuide:IsOn() end

function tracker:Guide()
    local r, g, b = light()
    if not guided() then r, g, b = 0.45, 0.45, 0.45 end
    self.guide.icon:SetVertexColor(r, g, b)
    self.guide.icon:SetAlpha(guided() and 1 or 0.6)
    self.guide:SetShown(ns.QuestGuide ~= nil)
end

function tracker:GuideTip()
    if not GameTooltip then return end
    GameTooltip:SetOwner(self.guide, (self.x or 0) > UIParent:GetWidth() / 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
    GameTooltip:SetText(L.questsGuide, unpack(GOLD))
    GameTooltip:AddLine(guided() and L.questsGuideOn or L.questsGuideOff, 1, 1, 1, true)
    GameTooltip:Show()
end

function tracker:Title()
    local width = db.wide - 8
    local height = math.min(width / 8, TITLE * math.max(1, ts))
    HEADER = height + 6
    self.header:SetSize(width, height)
    for i, texture in ipairs(self.banner) do texture:SetSize(i == 2 and width - 4 * height or 2 * height, height) end
    self.count:ClearAllPoints()
    self.count:SetPoint("RIGHT", -0.72 * height, 0)
    self.toggle:SetSize(height / 2, height / 2)
    self.toggle:ClearAllPoints()
    self.toggle:SetPoint("LEFT", 1.2 * height, 0)
    self.guide:SetSize(0.72 * height, 0.72 * height)
    self.guide:ClearAllPoints()
    self.guide:SetPoint("LEFT", 1.82 * height, 0)
    self:Guide()
    self.body:ClearAllPoints()
    self.body:SetPoint("TOPLEFT", RIM, -HEADER)
end

function tracker:Scroll(turn)
    first = math.max(0, math.min(first + turn, #rows() - db.most))
    self:Draw()
end

local function inBattle()
    local _, kind = GetInstanceInfo()
    return ns:Readable(kind) and (kind == "pvp" or kind == "arena")
end

-- With a controller the game walks through its own list, which ours cannot offer: ours stays away unless it is wanted.
local function controller()
    if db and db.pad then return false end
    local ok, on = pcall(function() return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() end)
    return ok and ns:Readable(on) and on and true or false
end

function tracker:Wanted()
    return enabled and theme ~= nil and not controller() and (example ~= nil or #data.list > 0 and not (db.battle and inBattle()))
end

function tracker:Draw()
    if not db then return end
    self:Others()
    if not self:Wanted() then
        if self.root then self.root:Hide() end
        self:Items()
        self:Tell()
        return
    end
    resize()
    if not self.root then self:Create() end
    local all, open = rows(), not db.minimized
    self.content = db.wide - 2 * RIM
    self:Title()
    self.body:SetSize(self.content, 1)
    self.name:SetText(L.questsTitle)
    self.count:SetText(example and "4/25" or data.count .. "/" .. data.most)
    local sign = open and "MinusButton-" or "PlusButton-"
    self.toggle:SetNormalTexture(BUTTONS .. sign .. "Up")
    self.toggle:SetPushedTexture(BUTTONS .. sign .. "Down")
    self.panel:SetShown(open)
    self.body:SetShown(open)
    if self.aura then self.aura:SetShown(open and theme ~= ns.Neutral) end
    begin()
    self.at = 0
    if open then
        first = math.max(0, math.min(first, #all - db.most))
        local zone
        for i = first + 1, math.min(#all, first + db.most) do
            local quest = all[i]
            if quest.zone ~= zone then
                zone = quest.zone
                self:Zone(zone, quest.hidden)
            end
            if quest.hidden then self.at = self.at + GAP * ts else self:Quest(quest) end
        end
        self:Ways()
        local hidden = #all - db.most
        self.more:SetShown(hidden > 0)
        if hidden > 0 then
            self.more:SetText(L.questsMore:format(hidden))
            self.more:SetTextColor(unpack(GRAY))
            self.more:ClearAllPoints()
            self.more:SetPoint("TOPLEFT", self.body, "TOPLEFT", 0, -self.at)
            self.more:SetWidth(self.content)
            self.at = self.at + LINE * ts
        end
    end
    finish()
    self.root:SetSize(db.wide, open and HEADER + self.at + RIM or HEADER)
    if not self.dragging then self:Place() end
    self.root:Show()
    self:Items()
    self:Tell()
end

---------------------------------------------------------------------------
-- Mouse
---------------------------------------------------------------------------

local function openQuest(quest)
    if quest.kind ~= "quest" then return end
    if InCombatLockdown() then return ns:Report(L.questsLater) end
    if QuestMapFrame_OpenToQuestDetails then QuestMapFrame_OpenToQuestDetails(quest.id) end
end

function tracker:Click(quest, button)
    if example or not quest then return end
    if IsShiftKeyDown and IsShiftKeyDown() then
        data:Untrack(quest)
    elseif button == "RightButton" then
        if quest.kind == "quest" then data:Focus(quest.id) end
    elseif quest.done and quest.auto and ShowQuestComplete then
        ns:Try("quests.done", ShowQuestComplete, quest.id)
    else
        ns:Try("quests.open", openQuest, quest)
    end
end

function tracker:Tip(part)
    local quest = part.quest
    data.held = true
    if not quest or not GameTooltip then return end
    GameTooltip:SetOwner(part.frame, (self.x or 0) > UIParent:GetWidth() / 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
    GameTooltip:SetText(quest.title, GOLD[1], GOLD[2], GOLD[3])
    local done = quest.done and quest.index and GetQuestLogCompletionText and GetQuestLogCompletionText(quest.index)
    if ns:Readable(done) and type(done) == "string" and done ~= "" then
        GameTooltip:AddLine(done, GREEN[1], GREEN[2], GREEN[3], true)
    elseif not quest.done then
        for _, info in ipairs(quest.objectives) do
            local color = info.finished and GREEN or WHITE
            GameTooltip:AddLine((info.need and not info.percent and info.have .. "/" .. info.need .. " " or "") .. info.text, color[1], color[2], color[3], true)
        end
    end
    if quest.spot and quest.spot.name then GameTooltip:AddLine(L.questsWhere:format(quest.spot.name), 1, 1, 1, true) end
    if quest.kind == "quest" then
        if not guided() then GameTooltip:AddLine(L.questsGuideHint, unpack(GRAY)) end
        GameTooltip:AddLine(quest.done and quest.auto and L.questsClick or L.questsOpen, unpack(GRAY))
        GameTooltip:AddLine(quest.id == data.focus and L.questsLeadOff or L.questsLead, unpack(GRAY))
    end
    if quest.kind ~= "quest" or db.order == "tracked" then GameTooltip:AddLine(L.questsUntrack, unpack(GRAY)) end
    GameTooltip:Show()
end

function tracker:Leave()
    data.held = nil
    if GameTooltip then GameTooltip:Hide() end
end

---------------------------------------------------------------------------
-- Quest items: protected buttons at fixed places of the screen, so that nothing of the window depends on them
---------------------------------------------------------------------------

local buttons, shown = {}, {}

local function cooldown(button)
    if not button.item or not button.item.id then return end
    local ask = C_Item and C_Item.GetItemCooldown or C_Container and C_Container.GetItemCooldown or GetItemCooldown
    if not ask then return end
    local ok, start, length = pcall(ask, button.item.id)
    if ok and ns:Readable(start) and ns:Readable(length) and type(start) == "number" and type(length) == "number" then
        button.cooldown:SetCooldown(start, length)
    end
end

local function newButton()
    local button = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
    button:Hide()
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetAttribute("type", "item")
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    button.border = button:CreateTexture(nil, "OVERLAY")
    button.border:SetPoint("CENTER")
    button.cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    button.cooldown:SetAllPoints()
    button:SetScript("OnEnter", function(self)
        if not GameTooltip or not self.item then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetHyperlink(self.item.link)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    button:SetScript("OnEvent", cooldown)
    button:RegisterEvent("BAG_UPDATE_COOLDOWN")
    return button
end

local function wantedItems()
    local list = {}
    if not (db.items and tracker.root and tracker:Wanted()) or example or db.minimized then return list end
    for _, quest in ipairs(data.list) do
        if quest.item and quest.item.id and #list < ITEMS then list[#list + 1] = quest.item end
    end
    return list
end

local function setItems()
    local list = wantedItems()
    shown = list
    for i = 1, math.max(#list, #buttons) do
        local button, item = buttons[i], list[i]
        if item and not button then
            button = newButton()
            buttons[i] = button
        end
        button.item = item
        if item then
            button:SetAttribute("item", "item:" .. item.id)
            button.icon:SetTexture(item.icon)
            button:SetSize(ITEM * tracker.scale, ITEM * tracker.scale)
            button.border:SetSize(ITEM * tracker.scale * 128 / 104, ITEM * tracker.scale * 128 / 104)
            button.border:SetTexture(theme.textures.buttonBorder)
            cooldown(button)
        end
        button:SetShown(item ~= nil)
    end
    tracker.placed = nil
    tracker:PlaceItems()
end

function tracker:Items()
    if #buttons == 0 and #wantedItems() == 0 then return end
    local list, same = wantedItems(), true
    for i = 1, math.max(#list, #shown) do same = same and list[i] and shown[i] and list[i].id == shown[i].id end
    if same and self.itemTheme == theme and self.itemScale == self.scale then return end
    self.itemTheme, self.itemScale = theme, self.scale
    ns:RunOutOfCombat("questTracker.items", setItems)
end

function tracker:PlaceItems()
    if #buttons == 0 or not self.x then return end
    local size = (ITEM + 6) * self.scale
    local left = self.x > UIParent:GetWidth() / 2
    local x = left and self.x - size - 4 or self.x + db.wide * self.scale + 10
    local y = self.y + HEADER * self.scale
    local at = x .. ":" .. y
    if at == self.placed then return end
    ns:RunOutOfCombat("questTracker.itemPlace", function()
        self.placed = at
        for i, button in ipairs(buttons) do
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, -y - (i - 1) * size)
        end
    end)
end

---------------------------------------------------------------------------
-- The windows for dungeons and battlegrounds open at the same side of the screen. They ask here for their place and
-- stand beside the list, never on it.
---------------------------------------------------------------------------

function tracker:Beside(x, y, w, h)
    if not (self.root and self.root:IsShown() and self.x) then return x, y end
    local wide, high = db.wide * self.scale, self.root:GetHeight() * self.scale
    if x >= self.x + wide or x + w <= self.x or y >= self.y + high or y + h <= self.y then return x, y end
    local width = UIParent:GetWidth()
    local onRight = self.x > width / 2 -- then the quest items stand at the left of the list
    local items = #shown > 0 and (ITEM + 10) * self.scale or 0
    local left, right = self.x - APART - w - (onRight and items or 0), self.x + wide + APART + (onRight and 0 or items)
    if left >= 0 and (onRight or right + w > width) then return left, y end
    if right + w <= width then return right, y end
    return x, y
end

function tracker:Tell()
    for _, window in ipairs({ ns.DungeonWindow or false, ns.BattleWindow or false }) do
        if window and window.root and window.root:IsShown() and not window.dragging then window:Place() end
    end
    ns.RaidPanel.Settle()
end

-- Where the list is, with its buttons: x, y, width, height
function tracker:Box()
    if not (self.root and self.root:IsShown() and self.x) then return end
    local wide, items = db.wide * self.scale, #shown > 0 and (ITEM + 10) * self.scale or 0
    local onRight = self.x > UIParent:GetWidth() / 2
    return { self.x - (onRight and items or 0), self.y, wide + items, self.root:GetHeight() * self.scale }
end

---------------------------------------------------------------------------
-- The lists of the game and of Questie: hidden while ours is there. They are protected because of their item buttons.
---------------------------------------------------------------------------

local OURS = { "QuestObjectiveTracker", "CampaignQuestObjectiveTracker", "AchievementObjectiveTracker", "ProfessionsRecipeTracker" }
local hiding, gone, hooked = false, {}, {}

-- Something that ours does not show, such as the steps of a scenario
local function hasMore(frame)
    local own = {}
    for _, name in ipairs(OURS) do if _G[name] then own[_G[name]] = true end end
    for _, module in ipairs(type(frame.modules) == "table" and frame.modules or {}) do
        if not own[module] and module.HasContents then
            local ok, more = pcall(module.HasContents, module)
            if ok and ns:Readable(more) and more then return true end
        end
    end
    return false
end

local function fade(frame, alpha) if frame and frame.SetAlpha then frame:SetAlpha(alpha) end end

local function hide(frame, key)
    fade(frame, 0) -- at once, and after a fight for good
    if not frame:IsShown() then return end
    ns:RunOutOfCombat("questTracker." .. key, function()
        if hiding and frame:IsShown() and not (key == "game" and hasMore(frame)) then
            gone[key] = true
            frame:Hide()
        end
    end)
end

local function back(frame, key)
    fade(frame, 1)
    if not gone[key] then return end
    ns:RunOutOfCombat("questTracker." .. key, function()
        gone[key] = nil
        frame:Show()
    end)
end

local function treat(frame, key)
    if not frame then return end
    if hiding and not hooked[key] then
        hooked[key] = true
        frame:HookScript("OnShow", function() if hiding then ns:Try("quests.others", treat, frame, key) end end)
    end
    if not hooked[key] then return end
    if key == "game" then
        local more = hiding and hasMore(frame)
        for _, name in ipairs(OURS) do fade(_G[name], more and 0 or 1) end
        if more then return back(frame, key) end
    end
    if hiding then return hide(frame, key) end
    -- Questie hides the list of the game itself.
    if key == "game" and data:Questie() and Questie.db and Questie.db.profile and Questie.db.profile.trackerEnabled then
        gone[key] = nil
        return
    end
    back(frame, key)
end

function tracker:Others()
    hiding = enabled and theme ~= nil and not controller()
    treat(ObjectiveTrackerFrame, "game")
    treat(Questie_BaseFrame, "questie")
end

---------------------------------------------------------------------------
-- An example, for everybody without a quest
---------------------------------------------------------------------------

local function sample()
    return {
        { kind = "quest", id = 1, title = "The Legend of Stalvan", level = 24, zone = "Duskwood", done = true, number = 1, distance = 240, objectives = {}, spot = { name = "Clerk Daltry" } },
        { kind = "quest", id = 2, title = "Worgen in the Woods", level = 26, zone = "Duskwood", number = 2, distance = 385,
            objectives = { { text = "Nightbane Worgen", have = 7, need = 10 } }, with = db.party and L.questsParty:format("|cffc69b6dToren|r 4/10, |cfffff468Mira|r " .. L.questsPartyDone) or nil },
        { kind = "quest", id = 3, title = "Digging Through the Ooze", level = 25, zone = "Wetlands", number = 3, distance = 2100, objectives = { { text = "Sida's Bag" } } },
        { kind = "quest", id = 4, title = "Ormer's Revenge", level = 27, zone = "Wetlands", distance = 2350,
            objectives = { { text = "Mottled Raptor", have = 6, need = 10 }, { text = "Mottled Screecher", have = 10, need = 10, finished = true } } },
    }
end

function tracker:Example()
    if not enabled then return ns:Report(L.questsOff) end
    if example then example = nil else example, db.minimized = sample(), false end
    self:Draw()
end

tracker.actions = {
    { title = tracker.title, label = L.questsExample, run = function() tracker:Example() end },
    { title = tracker.title, label = L.reset, run = function() tracker:Reset() end },
}

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local party
local function partyNews(_, event, unit)
    if event == "UNIT_QUEST_LOG_CHANGED" and (not ns:Readable(unit) or unit == "player") then return end
    data:Soon() -- it may be a lot of news at once
end

local PARTY_EVENTS = { "UNIT_QUEST_LOG_CHANGED", "GROUP_ROSTER_UPDATE" }
local function listen()
    local on = enabled and db.party
    if not party then
        if not on then return end
        party = CreateFrame("Frame")
        party:SetScript("OnEvent", partyNews)
    end
    for _, event in ipairs(PARTY_EVENTS) do
        if on then pcall(party.RegisterEvent, party, event) else party:UnregisterEvent(event) end
    end
end

local function changed(new)
    if new then
        known = {}
        return tracker:Draw()
    end
    tracker:Others()
    if tracker.root and tracker:Wanted() and not db.minimized then tracker:Ways() end
end

function tracker:OnInitialize(saved)
    db = saved
    self.scale = db.scale
end

function tracker:SetScale(scale)
    self.scale = scale
    if not self.root then return end
    self.root:SetScale(scale)
    self:Draw()
end

function tracker:SetEnabled(on)
    enabled = on and true or false
    if not enabled then example = nil end
    data:SetOrder(db.order, db.sorting, enabled)
    data:Watch("tracker", enabled and changed or nil)
    listen()
    self:Draw()
end

function tracker:ApplyTheme(now)
    theme = now
    known = {}
    listen()
    data:SetOrder(db.order, db.sorting, enabled)
    if self.root then self:Paint() end
    self:Draw()
end

ns.Components:Register(tracker)
