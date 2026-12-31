-- "Your way" beside the world map: what to do in the zone of the route, how to get to the next one, other zones and
-- dungeons for the level. It belongs to the component of WorldMap.lua and follows the map, but is a window of its own.
local _, ns = ...
local L, data, world = ns.L, ns.QuestData, ns.WorldMap

local card = {}
world.card = card

local GROUND = "Interface\\AddOns\\PythonUI\\Media\\Shared\\QuestGround.tga"
local BUTTONS = "Interface\\Buttons\\UI-"
local WIDE, RIM, TITLE, HEADER, SHADE = 250, 12, 31, 38, 1 -- solid: it may stand over the quest tracker
local GAP = 4                               -- between the map and the card
local OTHERS, MANY = 3, 6                   -- so many other zones and dungeons; dungeons at level 60
local NEAR, SCAN = 60, 0.5                  -- frames of others beside the map: so near to it; seconds between two looks
local GRAY, GOLD, GREEN, ORANGE = { 0.78, 0.78, 0.78 }, world.GOLD, { 0.45, 0.9, 0.5 }, { 1, 0.62, 0.35 }

local theme
local enabled = false
local pools, used = { head = {}, text = {}, row = {}, button = {} }, {}

local function db() return world.db end

---------------------------------------------------------------------------
-- Parts
---------------------------------------------------------------------------

local function label(frame, font, size, align)
    local text = frame:CreateFontString(nil, "OVERLAY", font)
    local file = text.GetFont and text:GetFont()
    if file then text:SetFont(file, size, "") end
    text:SetJustifyH(align or "LEFT")
    return text
end

local function take(kind, create, frameKind, template)
    used[kind] = used[kind] + 1
    local part = pools[kind][used[kind]]
    if not part then
        local frame = CreateFrame(frameKind or "Frame", nil, card.body, template)
        part = create(frame)
        part.frame = frame
        pools[kind][used[kind]] = part
    end
    part.frame:Show()
    return part
end

function card:Put(part, height, inset)
    part.frame:ClearAllPoints()
    part.frame:SetPoint("TOPLEFT", self.body, "TOPLEFT", inset or 0, -self.at)
    part.frame:SetSize(WIDE - 2 * RIM - 2 * (inset or 0), height)
    self.at = self.at + height
end

local function newHead(frame)
    local part = { text = label(frame, "GameFontNormal", 12.5) }
    part.text:SetPoint("TOPLEFT", 0, -1)
    part.line = frame:CreateTexture(nil, "ARTWORK")
    part.line:SetTexture("Interface\\Buttons\\WHITE8X8")
    part.line:SetPoint("BOTTOMLEFT", 0, 3)
    return part
end

function card:Head(title)
    if self.at > 0 then self.at = self.at + 5 end
    local part, r, g, b = take("head", newHead), world:Color()
    part.text:SetText(title)
    part.text:SetTextColor(r, g, b)
    part.line:SetSize((WIDE - 2 * RIM) * 0.8, 1.6)
    part.line:SetGradient("HORIZONTAL", CreateColor(r, g, b, 0.75), CreateColor(r, g, b, 0))
    self:Put(part, 21)
end

local function newText(frame)
    local text = label(frame, "GameFontHighlightSmall", 10.5)
    text:SetPoint("TOPLEFT", 0, 0)
    text:SetWidth(WIDE - 2 * RIM)
    text:SetWordWrap(true)
    return { text = text }
end

function card:Text(line, color)
    if not line then return end
    local part = take("text", newText)
    part.text:SetText(line)
    part.text:SetTextColor(unpack(color or GRAY))
    self:Put(part, (world.Number(part.text:GetStringHeight()) or 12) + 4)
end

local function newRow(frame)
    local part = { text = label(frame, "GameFontNormal", 11), side = label(frame, "GameFontHighlightSmall", 10.5, "RIGHT") }
    part.text:SetPoint("LEFT", 0, 0)
    part.text:SetWidth(WIDE - 2 * RIM - 72)
    part.text:SetWordWrap(false)
    part.side:SetPoint("RIGHT", 0, 0)
    frame:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    frame:SetScript("OnClick", function()
        if part.spot then world:Lead(part.place, part.spot) end
        card:RowTip(part)
    end)
    frame:SetScript("OnEnter", function() card:RowTip(part) end)
    frame:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return part
end

-- A zone or a dungeon. place, spot: where a click leads
function card:Row(name, first, final, place, spot, note)
    local part = take("row", newRow, "Button")
    part.name, part.place, part.spot, part.note = name, place, spot, note
    part.text:SetText(name)
    part.text:SetTextColor(unpack(world:Leads(place) and GREEN or GOLD))
    part.side:SetText(L.mapLevel:format(first .. "-" .. final))
    part.side:SetTextColor(world:Tone(first, final))
    part.frame:EnableMouse(spot ~= nil or note ~= nil)
    self:Put(part, 17)
end

function card:RowTip(part)
    if not GameTooltip or not (part.note or part.spot) then return end
    GameTooltip:SetOwner(part.frame, "ANCHOR_LEFT")
    GameTooltip:SetText(part.name, unpack(GOLD))
    if part.note then GameTooltip:AddLine(part.note, 1, 1, 1, true) end
    if part.spot then
        local lead = world:Leads(part.place) and L.mapClickStop or L.mapClickLead
        GameTooltip:AddLine(part.place ~= part.name and lead .. ", " .. part.place or lead, unpack(GOLD))
    end
    GameTooltip:Show()
end

local function newButton(frame)
    frame:SetScript("OnClick", function(self) ns:Try("worldMap.button", self.run) end)
    return {}
end

function card:Button(text, run)
    self.at = self.at + 3
    local part = take("button", newButton, "Button", "UIPanelButtonTemplate")
    part.frame:SetText(text)
    part.frame.run = run
    self:Put(part, 22, 10)
    self.at = self.at + 3
end

---------------------------------------------------------------------------
-- What stands on it
---------------------------------------------------------------------------

local function here(zone)
    local map = world.Read(C_Map and C_Map.GetBestMapForUnit, "player")
    return world.Number(map) == ns.Places.maps[zone]
end

-- Where the player is led, with the button that ends it
function card:Goal(goal)
    self:Head(L.mapLeads)
    self:Text(goal.title, GREEN)
    local here = data.position
    if here and here.world ~= goal.spot.world then self:Text(L.mapFar:format(goal.title), ORANGE) end
    self:Button(L.mapLeading, function() world:Lead(goal.title) end)
end

function card:Now(stop)
    local place = ns.Quests.zones[stop.zone]
    self:Head(L.mapNow)
    self:Row(stop.zone, stop.from, stop.to, stop.town[1], stop.spot)
    if here(stop.zone) then self:Text(L.mapHere, GREEN) end
    self:Text(place.how)
    self:Text(place.careful and L.mapCareful:format(place.careful), ORANGE)
    if stop.spot and not world:Leads(stop.town[1]) then
        self:Button(L.mapLead:format(stop.town[1]), function() world:Lead(stop.town[1], stop.spot) end)
    end
end

function card:Next(from, stop)
    self:Head(L.mapNext:format(stop.from))
    self:Row(stop.zone, stop.from, stop.to, stop.town[1], stop.spot)
    self:Text(world:Way(from, stop))
    local learned = world:Learned(stop.town[1])
    if learned ~= nil then self:Text(learned and L.mapKnown or L.mapUnknown, learned and GREEN or GRAY) end
end

function card:Others(level, current)
    local list = ns:QuestOthers(world.faction, world.race, level, current)
    if #list == 0 then return end
    self:Head(L.mapOthers)
    for i = 1, math.min(OTHERS, #list) do
        local name = list[i].name
        local zone, town = ns.Quests.zones[name], world:Town(name, world.faction)
        self:Row(name, zone[1], zone[2], town[1], world.SpotOf(name, town), zone.how)
    end
end

function card:Dungeons(level)
    local list, spots, order = ns:QuestDungeons(world.faction, level), {}, {}
    for _, gate in ipairs(world:Gates()) do spots[gate.dungeon] = gate.spot end
    -- Those that need no journey to the other continent come first.
    local here = data.position
    for _, far in ipairs({ false, true }) do
        for _, one in ipairs(list) do
            local spot = spots[one.dungeon]
            if (here and spot and spot.world ~= here.world or false) == far then order[#order + 1] = one end
        end
    end
    self:Head(L.mapDungeons)
    for i = 1, math.min(level >= 60 and MANY or OTHERS, #order) do
        local dungeon = order[i].dungeon
        local note = type(dungeon.note) == "table" and dungeon.note[world.faction] or type(dungeon.note) == "string" and dungeon.note
        local spot = spots[dungeon]
        self:Row(dungeon[1], dungeon[2], dungeon[3], dungeon[1], spot, note and dungeon[4] .. ". " .. note or dungeon[4])
    end
    if #list > 0 then return end
    local first
    for _, dungeon in ipairs(ns.Quests.dungeons) do
        if dungeon[2] > level and (not dungeon.only or dungeon.only == world.faction) and (not first or dungeon[2] < first[2]) then first = dungeon end
    end
    self:Text(first and L.mapNoDungeon:format(first[1], first[2]) or L.mapNoDungeons)
end

function card:Draw()
    if not self.root then self:Create() end
    local level, open = world:Level(), not db().folded
    local stops = world.stops or world:Stops()
    for kind in pairs(pools) do used[kind] = 0 end
    self.at = 0
    local run = world:Inner()
    self.name:SetText(run and run.name or level > 0 and L.mapTitle:format(level) or L.mapTitlePlain)
    local sign = open and "MinusButton-" or "PlusButton-"
    self.fold:SetNormalTexture(BUTTONS .. sign .. "Up")
    self.fold:SetPushedTexture(BUTTONS .. sign .. "Down")
    self.panel:SetShown(open)
    self.body:SetShown(open)
    if self.aura then self.aura:SetShown(open and theme ~= ns.Neutral) end
    if open then
        if run then
            self:Indoors(run)
        elseif not world.faction or level < 1 then
            self:Text(L.questUnknown)
        else
            if data.goal then self:Goal(data.goal) end
            local now = stops[world.now]
            if now then
                self:Now(now)
                local after = stops[world.now + 1]
                if after then self:Next(now, after) end
            elseif level >= 60 then
                self:Head(L.questDone)
                self:Text(L.questDoneNote)
            end
            if level < 60 then self:Others(level, now and now.zone) end
            self:Dungeons(level)
            if db().route and level < 60 then
                self:Button(db().whole and L.mapLess or L.mapWhole, function() world:Switch("whole", not db().whole) end)
            end
        end
    end
    for kind, pool in pairs(pools) do for i = used[kind] + 1, #pool do pool[i].frame:Hide() end end
    self.height = open and HEADER + self.at + RIM or TITLE
    self.root:SetSize(WIDE, self.height)
    self.stale, self.placed = false, nil
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

-- The lower edge of the card, for Spoken Places: it puts its tab below what hangs at the side of the map, and its panel
-- beyond that. The card itself would count only while it is shorter than half of the map; this line always does. It is
-- made before the map opens for the first time, because Spoken Places has to know it when it appears.
function card:Foot()
    if self.foot or not WorldMapFrame then return end
    self.foot = CreateFrame("Frame", nil, WorldMapFrame)
    self.foot:Hide()
end

function card:Create()
    -- Lifted together with the map, but not directly its child: others take those at its side for tabs (see Foot).
    local holder = CreateFrame("Frame", nil, WorldMapFrame)
    holder:SetSize(1, 1)
    holder:SetPoint("CENTER")
    local root = CreateFrame("Frame", nil, holder)
    self.root = root
    root:Hide()
    root:SetClampedToScreen(true)
    root:EnableMouse(true) -- no clicks on the map through it
    if ns.Aura then
        self.aura = ns.Aura.New(root, { smoke = 0.5, keep = true })
        self.aura.frame:SetPoint("TOPLEFT", root, "TOPLEFT", RIM - 2, -10)
        self.aura.frame:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -RIM + 2, 6)
    end
    self.panel = CreateFrame("Frame", nil, root)
    self.panel:SetPoint("TOPLEFT", RIM - 20, -4)
    self.panel:SetPoint("BOTTOMRIGHT", -RIM + 20, -8) -- the soft edge lies outside of the text
    self.ground = self.panel:CreateTexture(nil, "BACKGROUND")
    self.ground:SetAllPoints()
    self.ground:SetTexture(GROUND)
    self.ground:SetTextureSliceMargins(24, 24, 24, 24)
    self.ground:SetVertexColor(0.02, 0.02, 0.025, SHADE)
    local header = CreateFrame("Frame", nil, root)
    self.header = header
    header:SetPoint("TOP", 0, 0)
    header:SetSize(WIDE - 2, TITLE)
    self.banner = {}
    for i = 1, 3 do
        local texture = header:CreateTexture(nil, "ARTWORK")
        texture:SetTexCoord(i == 1 and 0 or i == 2 and 0.25 or 0.75, i == 1 and 0.25 or i == 2 and 0.75 or 1, 0, 1)
        texture:SetSize(i == 2 and WIDE - 2 - 4 * TITLE or 2 * TITLE, TITLE)
        texture:SetPoint(i == 1 and "TOPLEFT" or i == 2 and "TOP" or "TOPRIGHT")
        self.banner[i] = texture
    end
    self.name = label(header, "GameFontNormal", 12.5, "CENTER")
    self.name:SetPoint("CENTER", 4, 0)
    self.fold = CreateFrame("Button", nil, header)
    self.fold:SetSize(16, 16)
    self.fold:SetPoint("LEFT", 1.2 * TITLE, 0)
    self.fold:SetHighlightTexture(BUTTONS .. "PlusButton-Hilight", "ADD")
    self.fold:SetScript("OnClick", function()
        db().folded = not db().folded
        self.stale = true
    end)
    self.body = CreateFrame("Frame", nil, root)
    self.body:SetPoint("TOPLEFT", RIM, -HEADER)
    self.body:SetSize(WIDE - 2 * RIM, 1)
    self:Paint()
end

function card:Paint()
    local neutral = theme == ns.Neutral
    self.name:SetTextColor(unpack(theme.colors.text))
    for _, texture in ipairs(self.banner) do
        texture:SetTexture(theme.textures.windowHeader)
        texture:SetVertexColor(unpack(neutral and theme.colors.primary or { 1, 1, 1, 1 }))
    end
    if self.aura and not neutral then self.aura:Paint(theme, { motion = db().motion, smoke = db().smoke }) end
end

-- Tabs of others at the right side of the map: the card stands beyond them. All that hangs anywhere at that side counts,
-- so that the card keeps its place when it grows or shrinks. Spoken Places makes room itself.
function card:Beyond(map, right, top, height)
    local now = GetTime()
    if self.looked and now - self.looked < SCAN and self.beyondOf == right then return self.beyond end
    self.looked, self.beyondOf = now, right
    local list = {}
    for _, parent in ipairs({ map, map.BorderFrame or false, QuestMapFrame or false }) do
        if parent then for _, child in ipairs(world.Children(parent)) do list[#list + 1] = child end end
    end
    local edge, low = right, top - height
    for _ = 1, 2 do -- a tab, and a panel behind it
        for _, frame in ipairs(list) do
            if frame ~= self.foot and frame ~= SpokenPlacesPanel and frame ~= SpokenPlacesPanelToggle and world.Read(frame.IsVisible, frame) then
                local x, y, wide, high = world.Box(frame)
                if x and x > edge - NEAR and x < edge + NEAR and x + wide / 2 > edge and x + wide > edge and y > low and y - high < top then edge = x + wide end
            end
        end
    end
    self.beyond = edge
    return edge
end

-- Beside the map where there is room, otherwise in its right upper corner
function card:Place(view)
    local size = db().cardSize
    local left, top, width, height = world.Box(view.map)
    if not left then return end
    local all, tall = UIParent:GetWidth(), UIParent:GetHeight()
    local edge = self:Beyond(view.map, left + width, top, height)
    local own = world.Number(world.Read(view.map.GetEffectiveScale, view.map)) or 1
    local level = world.Number(world.Read(view.map.GetFrameLevel, view.map)) or 1
    local key = table.concat({ left, top, width, height, size, all, tall, edge, own, level, view.left, view.top, view.width, view.level, view.strata }, ":")
    if key == self.placed then return end
    self.placed = key
    local wide = WIDE * size
    local x, y, inside, beside = edge + GAP, top, false, true
    if x + wide > all then
        x, beside = left - GAP - wide, false
        if x < 0 then inside, x, y = true, view.left + view.width - wide - 12, view.top - 44 end
    end
    y = math.max(math.min(y, tall), math.min(tall, self.height * size))
    world:Fit(self.root, view.map, size)
    self.root:SetFrameStrata(view.strata)
    self.root:SetFrameLevel(math.min(9500, inside and view.level + 60 or level + 20))
    self.root:ClearAllPoints()
    self.root:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / size, y / size)
    self:Foot()
    -- Not below the map: there it would not count.
    local lift = math.max(0, top - height - (y - self.height * size)) * (world.Number(world.Read(UIParent.GetEffectiveScale, UIParent)) or 1) / own
    self.foot:ClearAllPoints()
    self.foot:SetPoint("BOTTOMLEFT", self.root, "BOTTOMLEFT", 0, lift)
    self.foot:SetPoint("BOTTOMRIGHT", self.root, "BOTTOMRIGHT", 0, lift)
    self.foot:SetHeight(1)
    self.foot:SetShown(beside)
end

-- In a dungeon, unless the player looks at the world
function world:Inner()
    local run = self:Indoors()
    return run and (self.covered or not world.inside.Floors(run.id)) and run or nil
end

function card:Tells() return self.root ~= nil and self.root:IsVisible() and not db().folded end

-- view: where the map is, nil: it is closed
function card:Follow(view)
    if not (view and enabled and theme and db().card) then
        if self.root then self.root:Hide() end
        if self.foot then self.foot:Hide() end
        self.placed = nil
        return
    end
    -- The zone and what the player is led to change while the map is open.
    local goal = data.goal and data.goal.title
    local at = world.Number(world.Read(C_Map and C_Map.GetBestMapForUnit, "player"))
    local run = world:Inner()
    local inside = run and world.inside.State(run.id) or nil
    if self.stale ~= false or goal ~= self.goal or at ~= self.zone or inside ~= self.inside then
        self.goal, self.zone, self.inside = goal, at, inside
        self:Draw()
    end
    self:Place(view)
    self.root:Show()
end

function card:Refresh(now, on)
    theme, enabled, self.stale = now, on, true
    if on then self:Foot() end
    if self.root and theme then self:Paint() end
end
