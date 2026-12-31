-- The map of a dungeon with its bosses and what the quests of the player need there (component of WorldMap.lua).
-- Without OpenMap the picture of the game is laid over the map as long as the player is inside, with a button to the
-- world map and back. OpenMap has such pictures itself: there only the marks are added, on its page, and a list in its
-- card. The marks: Data/DungeonMaps.lua, what is needed: DungeonQuests.lua. Where the player stands inside is not told
-- by the game, and a boss whose place is not known is only listed, never guessed.
local _, ns = ...
local L, world = ns.L, ns.WorldMap
local read, number = world.Read, world.Number

local inside = { floors = {} }
world.inside = inside

local DISC = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapStop.tga"
local POINT = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapDot.tga"
local PLATE = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapPlate.tga"
local NEEDED = "Interface\\GossipFrame\\AvailableQuestIcon"
local BACK = "Interface\\GossipFrame\\ActiveQuestIcon"
local CHECK = "Interface\\Buttons\\UI-CheckBox-Check"
local ARROWS = "Interface\\Buttons\\UI-SpellbookIcon-"
local PIC_W, PIC_H, TILE = 1002, 668, 256   -- the picture and one of its 4 x 3 pieces
local BAR = 28
local BOSS, SPOT, DOT = 30, 20, 13                   -- sizes of the marks
local MOST = 10                             -- quests in the card
local TAKEN = 24                            -- so near stands a boss of OpenMap: it is the same one
local SETTLE = 0.6                          -- seconds after opening in which the game itself may still change the map
local GOLD, GREEN, RED, GRAY, WHITE = world.GOLD, { 0.45, 0.9, 0.5 }, { 1, 0.5, 0.45 }, { 0.72, 0.72, 0.72 }, { 1, 1, 1 }

local root                                  -- our own map
local away, opened, mapAt                   -- the player looks at the world; when and with which map it was opened

---------------------------------------------------------------------------
-- What there is
---------------------------------------------------------------------------

-- The dungeon where the player is, if this part is switched on
function world:Indoors()
    local run = ns.Dungeon.run
    return self:IsOn("inside") and run or nil
end

local broken = {}                           -- pictures that this installation of the game does not have
local function floors(id) return not broken[id] and ns.DungeonQuests:Info(id).floors or nil end
inside.Floors = floors

-- All marks of one floor
local function marks(id, name, floor)
    local list, quests = {}, ns.DungeonQuests
    for boss, places in pairs(quests:Info(id).bosses or {}) do
        for _, at in ipairs(places) do
            if at[1] == floor then
                list[#list + 1] = { kind = "boss", name = boss, x = at[2], y = at[3], many = #places, state = quests:Boss(id, boss), needs = quests:Needs(id, name, boss) }
            end
        end
    end
    for _, quest in ipairs(quests:List(id, name)) do
        for _, spot in ipairs(quest.spots) do
            if spot.floor == floor then list[#list + 1] = { kind = "spot", back = spot.back, name = spot.name, x = spot.x, y = spot.y, needs = { quest } } end
        end
    end
    -- Enemies all over the dungeon: a dot for each group, and the "!" with the name at the largest one of this floor
    for _, quest in ipairs(quests:List(id, name)) do
        for _, area in ipairs(quest.areas) do
            local main = true
            for i = 2, #area, 3 do
                if area[i] == floor then
                    list[#list + 1] = { kind = main and "spot" or "dot", name = area[1], x = area[i + 1], y = area[i + 2], needs = { quest } }
                    main = false
                end
            end
        end
    end
    -- What is needed lies on top and gets its name first.
    local function weight(one) return one.kind == "dot" and -1 or one.state == "killed" and 0 or #one.needs == 0 and 1 or one.kind == "spot" and 2 or 3 end
    table.sort(list, function(a, b)
        local x, y = weight(a), weight(b)
        if x ~= y then return x > y end
        if a.name ~= b.name then return a.name < b.name end
        return a.x < b.x
    end)
    return list
end

---------------------------------------------------------------------------
-- Marks
---------------------------------------------------------------------------

local function tip(pin)
    if not GameTooltip then return end
    local info = pin.info
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    GameTooltip:SetText(info.name, unpack(GOLD))
    if info.state == "killed" then GameTooltip:AddLine(L.dungeonKilledBoss, unpack(GREEN)) end
    if info.many and info.many > 1 and info.state ~= "killed" then GameTooltip:AddLine(L.dungeonOneOf:format(info.many), unpack(GRAY)) end
    if #info.needs > 0 then
        GameTooltip:AddLine(info.kind == "boss" and L.dungeonNeeded or info.back and L.dungeonHandIn or L.dungeonTarget, world:Color())
        for _, quest in ipairs(info.needs) do
            GameTooltip:AddLine(quest.title, unpack(GOLD))
            for _, line in ipairs(ns.DungeonQuests:Lines(quest)) do
                GameTooltip:AddLine("  " .. line.text .. (line.value and "  " .. line.value or ""), unpack(line.done and GREEN or line.group and GRAY or WHITE))
            end
        end
    end
    GameTooltip:Show()
end

local function newPin(parent)
    local pin = CreateFrame("Frame", nil, parent)
    pin:EnableMouse(true)
    if pin.SetMouseClickEnabled then pin:SetMouseClickEnabled(false) end -- clicks still belong to the map
    pin.disc = pin:CreateTexture(nil, "BACKGROUND")
    pin.disc:SetAllPoints()
    pin.disc:SetTexture(DISC)
    pin.skull = ns.Skin.Sign(pin:CreateTexture(nil, "ARTWORK"), "skull")
    pin.skull:SetPoint("CENTER", 0, 0)
    pin.check = pin:CreateTexture(nil, "OVERLAY")
    pin.check:SetTexture(CHECK)
    pin.check:SetPoint("CENTER", 1, 0)
    pin.need = pin:CreateTexture(nil, "OVERLAY")
    pin.need:SetTexture(NEEDED)
    pin.plate = pin:CreateTexture(nil, "BACKGROUND")
    pin.plate:SetTexture(PLATE)
    pin.plate:SetTextureSliceMargins(12, 12, 12, 12)
    pin.plate:SetVertexColor(0.04, 0.04, 0.05, 0.8)
    pin.label = pin:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    pin.plate:SetPoint("TOPLEFT", pin.label, "TOPLEFT", -5, 3)
    pin.plate:SetPoint("BOTTOMRIGHT", pin.label, "BOTTOMRIGHT", 5, -3)
    pin:SetScript("OnEnter", function() tip(pin) end)
    pin:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return pin
end

-- The first place for a name that covers nothing: below, above, right, left. nil: none, then the mouse tells it.
local function room(boxes, x, y, half, wide, width, height)
    local high, gap = 12, 5
    for _, side in ipairs({ { 0, half + gap + high / 2, "TOP", "BOTTOM", 0, -gap }, { 0, -half - gap - high / 2, "BOTTOM", "TOP", 0, gap },
        { half + gap + wide / 2, 0, "LEFT", "RIGHT", gap + 3, 0 }, { -half - gap - wide / 2, 0, "RIGHT", "LEFT", -gap - 3, 0 } }) do
        local left, top = x + side[1] - wide / 2 - 5, y + side[2] - high / 2 - 3
        local right, bottom = left + wide + 10, top + high + 6
        local free = left > 0 and top > 0 and right < width and bottom < height
        for _, box in ipairs(boxes) do
            free = free and not (left < box[3] and right > box[1] and top < box[4] and bottom > box[2])
        end
        if free then
            boxes[#boxes + 1] = { left, top, right, bottom }
            return side
        end
    end
end

-- place: the frame of the marks with .pins, as large as the picture. others: { x, y } of bosses that somebody else shows
local function put(place, list, width, height, others)
    local boxes, given, bosses = {}, {}, {}
    local r, g, b = world:Color()
    for _, one in ipairs(list) do if one.kind == "boss" then bosses[one.name:lower()] = true end end
    for _, one in ipairs(list) do
        local size = one.kind == "dot" and DOT or one.kind == "spot" and SPOT or one.many > 1 and BOSS * 0.8 or BOSS
        one.size, one.px, one.py = size, one.x * width, one.y * height
        one.doubled, one.again = nil, nil
        if others and one.kind == "boss" then
            local nearest, best, sure
            for _, other in ipairs(others) do
                local x, y = math.abs(other[1] - one.px), math.abs(other[2] - one.py)
                -- The name decides. The place only counts if the mark does not belong to another boss of ours.
                local same = other.name == one.name:lower()
                if same and not sure then best, sure = nil, true end
                if (same or not sure and not bosses[other.name or ""] and x < TAKEN and y < TAKEN) and (not best or x + y < best) then nearest, best = other, x + y end
            end
            if nearest then -- our sign goes to its mark, once
                one.px, one.py, one.doubled, one.again = nearest[1], nearest[2], true, given[nearest] or nearest.badge
                given[nearest] = true
            end
        end
        if one.kind ~= "dot" then boxes[#boxes + 1] = { one.px - size / 2, one.py - size / 2, one.px + size / 2, one.py + size / 2 } end
    end
    local named = {}
    for i, one in ipairs(list) do
        local pin = place.pins[i]
        if not pin then
            pin = newPin(place)
            place.pins[i] = pin
        end
        local boss, dot, killed, needed = one.kind == "boss", one.kind == "dot", one.state == "killed", #one.needs > 0 and one.state ~= "killed"
        local doubled = one.doubled
        pin.info = one
        pin:ClearAllPoints()
        pin:SetPoint("CENTER", place, "TOPLEFT", one.px, -one.py)
        pin:SetSize(one.size, one.size)
        pin:SetFrameLevel(place:GetFrameLevel() + (dot and 1 or needed and 24 or doubled and 23 or killed and 2 or 4))
        pin:EnableMouse(not doubled)
        pin.disc:SetTexture(dot and POINT or DISC)
        pin.disc:SetShown(dot or boss and not doubled)
        pin.skull:SetShown(boss and not doubled)
        pin.skull:SetSize(one.size * 0.56, one.size * 0.56)
        if killed then
            pin.disc:SetVertexColor(0.5, 0.5, 0.5)
            pin.skull:SetVertexColor(0.5, 0.5, 0.5)
        elseif one.state == "fight" then
            pin.disc:SetVertexColor(unpack(RED))
            pin.skull:SetVertexColor(1, 1, 1)
        else
            pin.disc:SetVertexColor(r, g, b)
            pin.skull:SetVertexColor(1, 1, 1)
        end
        pin.check:SetShown(killed and not one.again)
        pin.check:SetSize(one.size * 0.9, one.size * 0.9)
        pin.need:SetShown(needed and not dot and not one.again)
        pin.need:SetTexture(one.back and BACK or NEEDED)
        pin.need:ClearAllPoints()
        pin.need:SetPoint("CENTER", boss and one.size * 0.42 or 0, boss and one.size * 0.42 or 0)
        pin.need:SetSize(boss and one.size * 0.62 or one.size, boss and one.size * 0.62 or one.size)
        pin.label:SetText(one.name)
        pin.label:SetTextColor(unpack(killed and GRAY or needed and GOLD or WHITE))
        -- One name for several places of the same
        local side = not dot and not doubled and not named[one.name] and room(boxes, one.px, one.py, one.size / 2, number(read(pin.label.GetStringWidth, pin.label)) or 60, width, height)
        pin.label:SetShown(side and true or false)
        pin.plate:SetShown(side and true or false)
        if side then
            named[one.name] = true
            pin.label:ClearAllPoints()
            pin.label:SetPoint(side[3], pin, side[4], side[5], side[6])
        end
        pin:Show()
    end
    for i = #list + 1, #place.pins do place.pins[i]:Hide() end
end

-- What the marks depend on besides the size
local function state(id)
    local killed, fights, run = 0, 0, ns.Dungeon.run
    for _, boss in ipairs(run and run.id == id and run.bosses or {}) do
        if boss.killed then killed = killed + 1 end
        if boss.fight then fights = fights + 1 end
    end
    return table.concat({ id, ns.DungeonQuests.stamp, killed, fights, run and #run.bosses or 0 }, ":")
end
inside.State = state

---------------------------------------------------------------------------
-- Our own map
---------------------------------------------------------------------------

local function button(parent, width)
    local frame = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    frame:SetSize(width, 22)
    return frame
end

local function create(view)
    root = CreateFrame("Frame", nil, view.scroll)
    inside.root = root
    root:Hide()
    root:EnableMouse(true) -- no clicks on the world below
    root:EnableMouseWheel(true)
    root:SetScript("OnMouseWheel", function(_, turn) inside:Turn(-turn) end)
    root:SetClipsChildren(true)
    root.ground = root:CreateTexture(nil, "BACKGROUND")
    root.ground:SetAllPoints()
    root.ground:SetColorTexture(0.05, 0.045, 0.04, 1)
    root.page = CreateFrame("Frame", nil, root)
    root.page.pins = {}
    root.tiles = {}
    for i = 1, 12 do root.tiles[i] = root.page:CreateTexture(nil, "BACKGROUND") end
    root.bar = CreateFrame("Frame", nil, root)
    root.bar:SetPoint("TOPLEFT")
    root.bar:SetPoint("TOPRIGHT")
    root.bar:SetHeight(BAR)
    root.name = root.bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    root.name:SetPoint("CENTER", 0, 0)
    root.world = button(root.bar, 110)
    root.world:SetPoint("RIGHT", -4, 0)
    root.world:SetText(L.dungeonWorld)
    root.world:SetScript("OnClick", function() inside:Away(true) end)
    root.arrows = {}
    for i, name in ipairs({ "PrevPage", "NextPage" }) do
        local arrow = CreateFrame("Button", nil, root.bar)
        arrow:SetSize(24, 24)
        arrow:SetPoint(i == 1 and "RIGHT" or "LEFT", root.name, i == 1 and "LEFT" or "RIGHT", i == 1 and -6 or 6, 0)
        arrow:SetNormalTexture(ARROWS .. name .. "-Up")
        arrow:SetPushedTexture(ARROWS .. name .. "-Down")
        arrow:SetScript("OnClick", function() inside:Turn(i == 1 and -1 or 1) end)
        root.arrows[i] = arrow
    end
    -- The way back stands on the world map.
    root.back = button(view.scroll, 120)
    root.back:SetText(L.dungeonBack)
    root.back:SetScript("OnClick", function() inside:Away(false) end)
    root.back:Hide()
end

function inside:Away(on)
    away, self.key = on, nil
    opened, mapAt = GetTime(), nil
    if world.card then world.card.stale = true end
end

function inside:Turn(step)
    local run = ns.Dungeon.run
    local all = run and floors(run.id)
    if not all then return end
    self.floors[run.id] = ((self.floors[run.id] or 1) + step - 1) % #all + 1
    self.key = nil
end

-- At first the floor where the next quest has something, or the first one
local function first(run, count)
    for _, quest in ipairs(ns.DungeonQuests:List(run.id, run.name)) do
        for _, boss in ipairs(quest.bosses) do
            local places = (ns.DungeonQuests:Info(run.id).bosses or {})[boss]
            if places and ns.DungeonQuests:Boss(run.id, boss) ~= "killed" then return math.min(count, places[1][1]) end
        end
        local some = quest.spots[1] and quest.spots[1].floor or quest.areas[1] and quest.areas[1][2]
        if some then return math.min(count, some) end
    end
    return 1
end

local function lay(view, run)
    local all = floors(run.id)
    inside.floors[run.id] = inside.floors[run.id] or first(run, #all)
    local at = inside.floors[run.id]
    local floor = all[at]
    local key = table.concat({ state(run.id), at, view.left, view.top, view.width, view.height, view.strata, view.level, view.id or 0, world:Color() }, ":")
    if key == inside.key then return end
    inside.key = key
    world:Fit(root, view.scroll)
    root:ClearAllPoints()
    root:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", view.left, view.top)
    root:SetSize(view.width, view.height)
    root:SetFrameStrata(view.strata)
    root:SetFrameLevel(view.level)
    root.page:SetFrameLevel(view.level + 1)
    root.bar:SetFrameLevel(view.level + 20)
    root.world:SetShown(view.id ~= nil)
    root.name:SetText(#all > 1 and L.dungeonFloor:format(floor.name or run.name, at, #all) or run.name)
    root.name:SetTextColor(unpack(GOLD))
    for _, arrow in ipairs(root.arrows) do arrow:SetShown(#all > 1) end
    local k = math.min(view.width / PIC_W, (view.height - BAR) / PIC_H)
    local width, height = PIC_W * k, PIC_H * k
    root.page:ClearAllPoints()
    root.page:SetPoint("TOP", root, "TOP", 0, -BAR - (view.height - BAR - height) / 2)
    root.page:SetSize(width, height)
    for i, tile in ipairs(root.tiles) do
        local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
        local w, h = math.min(TILE, PIC_W - col * TILE), math.min(TILE, PIC_H - row * TILE)
        if tile:SetTexture(floor[i]) == false then broken[run.id] = true end
        tile:SetTexCoord(0, w / TILE, 0, h / TILE)
        tile:SetSize(w * k, h * k)
        tile:ClearAllPoints()
        tile:SetPoint("TOPLEFT", root.page, "TOPLEFT", col * TILE * k, -row * TILE * k)
    end
    put(root.page, marks(run.id, run.name, at), width, height)
end

---------------------------------------------------------------------------
-- OpenMap
---------------------------------------------------------------------------

local pictures                              -- the first piece of a picture -> { dungeon, floor }
local function known(piece)
    if not pictures then
        pictures = {}
        for id, one in pairs(ns.DungeonMaps) do
            for i, floor in ipairs(one.floors or {}) do pictures[floor[1]] = { id, i } end
        end
    end
    return pictures[piece]
end

-- A picture that is not one of the game (an addon draws its own copy): the bosses on it tell which one it is, if one of
-- them stands where we know it. taken: { x, y, name = } in the units of the page.
local function guess(taken, width, height)
    local best, most
    for id, one in pairs(ns.DungeonMaps) do
        for at in ipairs(one.floors or {}) do
            local count, fits = 0, false
            for name, places in pairs(one.bosses or {}) do
                for _, place in ipairs(places) do
                    for _, other in ipairs(place[1] == at and taken or {}) do
                        if other.name == name:lower() then
                            count = count + 1
                            fits = fits or math.abs(other[1] / width - place[2]) < 0.04 and math.abs(other[2] / height - place[3]) < 0.04
                        end
                    end
                end
            end
            if fits and count > (most or 0) then best, most = { id, at }, count end
        end
    end
    return best
end

-- The page of an addon with its first piece and the marks of bosses that it shows itself. OpenMap; and Dungeon Journal,
-- which lays its map over the world map as well, also over the one of OpenMap.
local function openMap()
    local theirs = OpenMapDungeonView
    if type(theirs) ~= "table" then return end
    return theirs.page, type(theirs.tiles) == "table" and theirs.tiles[1], theirs.bossPins, "name"
end

local function journal()
    local theirs = ForeverDungeonJournalFrame
    if type(theirs) ~= "table" then return end
    return theirs.dungeonMapArtHolder, type(theirs.dungeonMapArtTiles) == "table" and theirs.dungeonMapArtTiles[1], theirs.dungeonMapBossMarkers, "bossName"
end

local SOURCES = { { find = journal }, { find = openMap } }
inside.sources = SOURCES

-- Its page shows a dungeon that we know: our marks lie on it and move with it. Returns the number of the dungeon.
local function overlay(source)
    local page, tile, theirs, label = source.find()
    local host = source.host
    local open = type(page) == "table" and type(tile) == "table" and world:IsOn("inside") and read(page.IsVisible, page) and read(tile.IsShown, tile)
    local width, height = open and number(read(page.GetWidth, page)), open and number(read(page.GetHeight, page))
    local function away()
        if host then
            host:Hide()
            host.key = nil
        end
    end
    if not (open and width and height and width > 0 and height > 0) then return away() end
    local taken, sum = {}, 0
    local own, left, top = number(read(page.GetEffectiveScale, page)) or 1, number(read(page.GetLeft, page)), number(read(page.GetTop, page))
    for _, pin in ipairs(type(theirs) == "table" and theirs or {}) do
        if read(pin.IsShown, pin) and left and top then
            local x, y = read(pin.GetCenter, pin)
            local k = (number(read(pin.GetEffectiveScale, pin)) or own) / own
            if number(x) and number(y) then
                local one = { math.floor(x * k - left + 0.5), math.floor(top - y * k + 0.5), badge = pin.questBadge and read(pin.questBadge.IsShown, pin.questBadge) or false }
                one.name = ns:Readable(pin[label]) and type(pin[label]) == "string" and pin[label]:lower() or nil
                taken[#taken + 1] = one
                sum = sum + one[1] + one[2] * 7 + (one.badge and 100000 or 0)
            end
        end
    end
    local piece = number(read(tile.GetTextureFileID, tile)) or number(read(tile.GetTexture, tile))
    local found = piece and known(piece)
    if not found then
        local seen = table.concat({ tostring(piece), #taken, sum, math.floor(width + 0.5) }, ":")
        if source.seen ~= seen then source.seen, source.guess = seen, guess(taken, width, height) end
        found = source.guess
    end
    if not found then return away() end
    if not host then
        host = CreateFrame("Frame", nil, page)
        source.host = host
        host.pins = {}
        host:EnableMouse(false)
        host:SetAllPoints(page)
    end
    local id, at = found[1], found[2]
    local key = table.concat({ state(id), at, math.floor(width + 0.5), math.floor(height + 0.5), #taken, sum, world:Color() }, ":")
    if key ~= host.key then
        if host.stamp ~= ns.DungeonQuests.stamp then
            host.stamp = ns.DungeonQuests.stamp
            if world.Relist then world:Relist() end
        end
        host.key = key
        host:SetFrameLevel((number(read(page.GetFrameLevel, page)) or 1) + 3)
        local run = ns.Dungeon.run
        put(host, marks(id, run and run.id == id and run.name or nil, at), width, height, taken)
    end
    host:Show()
    return id
end

-- For its card: the quests of a dungeon with what is left
function world:QuestSection(info)
    local lines, seen = {}, {}
    local run = ns.Dungeon.run
    for _, instance in ipairs(type(info) == "table" and type(info.instances) == "table" and info.instances or {}) do
        local name = type(instance.name) == "string" and instance.name
        local id = name and (run and run.name == name and run.id or ns.DungeonLoot:Map(name))
        for _, quest in ipairs(id and ns.DungeonQuests:List(id, name) or {}) do
            if not seen[quest.id] then
                seen[quest.id], lines[#lines + 1] = true, "|cffffd13d" .. quest.title .. "|r"
                for _, line in ipairs(ns.DungeonQuests:Lines(quest)) do
                    lines[#lines + 1] = "  " .. (line.done and "|cff73e680" or "|cffffffff") .. line.text .. (line.value and "  " .. line.value or "") .. "|r"
                end
            end
        end
    end
    if #lines > 0 then return L.dungeonQuests, lines end
end

---------------------------------------------------------------------------
-- Called by world:Look while the map may be open. true: our map covers the world
---------------------------------------------------------------------------

function world:DungeonLook(view)
    local on
    for i, source in ipairs(SOURCES) do
        local id = overlay(source)
        if i == 1 then on = id end
    end
    -- The map of Dungeon Journal lies over the world: ours stays away, and the card tells about the quests.
    if view and on then
        if root then
            root:Hide()
            root.back:Hide()
        end
        self.covered = self:Indoors() ~= nil and self:Indoors().id == on
        return true
    end
    local run = view and not view.other and self:Indoors()
    local all = run and floors(run.id)
    if not (WorldMapFrame and WorldMapFrame:IsShown()) then away, opened, mapAt = nil, nil, nil end
    if not all then
        if root then
            root:Hide()
            root.back:Hide()
        end
        self.covered = false
        return false
    end
    if not root then create(view) end
    -- Whoever goes to another map of the game wants to see it.
    local now = GetTime()
    opened = opened or now
    if not away and mapAt and mapAt ~= view.id and now - opened > SETTLE then inside:Away(true) end
    mapAt = view.id
    if away and view.id then
        root:Hide()
        self:Fit(root.back, view.scroll)
        root.back:SetFrameStrata(view.strata)
        root.back:SetFrameLevel(view.level + 30)
        root.back:ClearAllPoints()
        root.back:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", view.left + view.width - 8, view.top - 40)
        root.back:Show()
        self.covered = false
        return false
    end
    lay(view, run)
    if broken[run.id] then return self:DungeonLook(view) end -- then the card alone tells it
    root.back:Hide()
    root:Show()
    self.covered = true
    return true
end

---------------------------------------------------------------------------
-- The card beside the map: the quests instead of the way to level 60
---------------------------------------------------------------------------

function world.card:Indoors(run)
    local list = ns.DungeonQuests:List(run.id, run.name)
    self:Head(L.dungeonQuests)
    if #list == 0 then self:Text(L.dungeonNoQuests) end
    for i, quest in ipairs(list) do
        if i > MOST then
            self:Text(L.dungeonMore:format(#list - MOST))
            break
        end
        if i > 1 then self.at = self.at + 3 end
        self:Text(quest.title, GOLD)
        for _, line in ipairs(ns.DungeonQuests:Lines(quest)) do
            self:Text("  " .. line.text .. (line.value and "  " .. line.value or ""), line.done and GREEN or line.group and GRAY or WHITE)
        end
    end
    local missing = ns.DungeonQuests:Missing(run.id)
    if #missing > 0 then
        self:Head(floors(run.id) and L.dungeonNoSpot or L.dungeonBossList)
        for _, boss in ipairs(missing) do
            local needed = not boss.killed and #ns.DungeonQuests:Needs(run.id, run.name, boss.name) > 0
            self:Text((needed and "|TInterface\\GossipFrame\\AvailableQuestIcon:12|t " or "") .. boss.name, boss.killed and GREEN or needed and GOLD or nil)
        end
    end
    if floors(run.id) then
        self.at = self.at + 6
        self:Text(L.dungeonNoYou)
    end
end
