-- The book "Your Legend" (Legend.lua): two open pages on a leather cover. On the left a place with its picture and story, on
-- the right its cards. New cards lie face down until the player turns them over, one by one or five at a time. It is open only while the player wants it.
--
--   ns.LegendBook:Open(card)    card: open the page with it, nil: the page of the place where the player is
local _, ns = ...
local L, Skin, Legend = ns.L, ns.Skin, ns.Legend
local Data, Cards = ns.LegendData, ns.LegendCard

local Book = { at = 1, pages = {} }
ns.LegendBook = Book

local NAME = "PythonUILegendFrame" -- the game closes frames of this list with Escape
local MEDIA, SHARED = Cards.MEDIA, "Interface\\AddOns\\PythonUI\\Media\\Shared\\"
local WIDTH, HEIGHT, COVER = 1152, 668, 0.6     -- the cover, and the size of the player's frame around it
local PAGE, TALL, TOP, SPINE = 530, 596, 36, 2  -- a page, how far below the top it begins, and from the middle
local PAD, INNER = 28, 474                      -- the empty edge of a page, and what is between
local SCENE, STORY = 246, 20                    -- height of the picture, space below it
local TAB, LONG, NEAR = 42, 112, 6              -- the tabs at the right edge
local GRID, GAP_X, GAP_Y, DOWN = 6, 12, 14, 84  -- cards on a page, between them, and where they begin
local BIG = 2.5                                 -- the card that is looked at
local HAND, DEALT = 5, 1.3                      -- new cards that are turned over at once, and their size
local TURN, FLIP, GROW, APPEAR, DEAL, PUT = 0.75, 0.45, 0.32, 0.22, 0.5, 0.42 -- seconds
local SECTIONS = { "path", "land", "dungeon", "battle", "treasure" }
local INK, FADED, RED, DEEP = { 0.16, 0.09, 0.03 }, { 0.42, 0.27, 0.13 }, { 0.36, 0.11, 0.03 }, { 0.55, 0.17, 0.05 }
local ARROW = "Interface\\Buttons\\UI-SpellbookIcon-"

local function smooth(t) t = math.max(0, math.min(1, t)) return t * t * (3 - 2 * t) end

local function Text(parent, font, size, width, align, color)
    local line = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    Cards.Font(line, font, size)
    line:SetWidth(width)
    line:SetJustifyH(align)
    line:SetTextColor(color[1], color[2], color[3])
    line:SetShadowColor(0, 0, 0, 0)
    return line
end

local function Button(parent, label, width, run)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 22)
    button:SetText(label)
    button:SetScript("OnClick", run)
    return button
end

local function Sound(name)
    if Legend.db.sound and SOUNDKIT and SOUNDKIT[name] then pcall(PlaySound, SOUNDKIT[name]) end
end

---------------------------------------------------------------------------
-- What is in the book
---------------------------------------------------------------------------

-- Every pair of pages: { section, key, part, parts, cards }. A place with more than six cards goes on over the page.
function Book:List()
    local record, pages = Legend:Book(), {}
    local function Add(section, key)
        local cards = Legend:Cards(section, key)
        for _, goal in ipairs(Legend:Goals(section, key)) do cards[#cards + 1] = goal end
        local parts = math.max(1, math.ceil(#cards / GRID))
        for part = 1, parts do pages[#pages + 1] = { section = section, key = key, part = part, parts = parts, cards = cards } end
    end
    for _, section in ipairs(SECTIONS) do
        if section == "land" or section == "dungeon" then
            local any = false
            for _, key in ipairs(record.order) do
                if record.chapters[key].kind == section then
                    any = true
                    Add(section, key)
                end
            end
            if not any then pages[#pages + 1] = { section = section, part = 1, parts = 1, cards = {} } end
        else
            Add(section)
        end
    end
    return pages
end

function Book:Find(section, key, part)
    local first
    for i, page in ipairs(self.pages) do
        if page.section == section then
            first = first or i
            if page.key == key and (not part or page.part == math.min(part, page.parts)) then return i end
        end
    end
    return first or 1
end

-- The page with this card
function Book:Holds(card)
    for i, page in ipairs(self.pages) do
        for n = (page.part - 1) * GRID + 1, page.part * GRID do if page.cards[n] == card then return i end end
    end
end

-- picture, title, line, text
function Book:Story(page)
    local chapter = page.key and Legend:Book().chapters[page.key]
    if page.section == "path" then
        local path = Cards.Path()
        local theme = Legend.theme or ns.Themes:GetActive()
        return path.picture, ns.Say(theme.name or ""), ns.Say(path.line), ns.Say(path.text)
    elseif page.section == "land" and chapter then
        local zone = Data.zones[page.key]
        return zone and zone.picture or "Start", chapter.name, zone and ns.Say(zone.line) or "", zone and ns.Say(zone.text) or ""
    elseif page.section == "dungeon" and chapter then
        local dungeon = Data.dungeons[chapter.id] or Data.dungeons[0]
        return dungeon.picture, chapter.name, "", ns.Say(dungeon.text)
    elseif page.section == "land" or page.section == "dungeon" then
        return page.section == "land" and "Start" or "Deep", L.legendSections[page.section], "", L.legendEmpty[page.section]
    end
    local other = Data.others[page.section]
    return other.picture, L.legendSections[page.section], ns.Say(other.line), ns.Say(other.text)
end

local function Time(seconds)
    local minutes = math.floor(seconds / 60)
    return minutes >= 60 and L.legendHours:format(math.floor(minutes / 60)) or L.legendMinutes:format(minutes)
end

-- At most four: { number, what it is }
function Book:Facts(page)
    local record, facts, names = Legend:Book(), {}, L.legendFacts
    local chapter = page.key and record.chapters[page.key]
    local function Add(value, name) if value and #facts < 4 then facts[#facts + 1] = { tostring(value), names[name] } end end
    if chapter then
        Add(chapter.level, "came")
        if page.section == "land" then
            Add(chapter.quests, "quests")
        else
            local runs = 0
            for _, run in ipairs(ns.Runs:List()) do if run.id == chapter.id then runs = runs + 1 end end
            Add(runs, "runs")
        end
        Add(chapter.deaths, "deaths")
        Add(Time(chapter.seconds), "time")
    elseif page.section == "path" then
        Add(Skin.Read(UnitLevel, "player"), "level")
        Add(record.quests, "quests")
        Add(Legend:Visited(), "lands")
        Add(record.deaths, "deaths")
    elseif page.section ~= "land" and page.section ~= "dungeon" then
        local own = 0
        for _, card in ipairs(page.cards) do if not card.goal then own = own + 1 end end
        Add(own, "cards")
    end
    return facts
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

function Book:Create()
    local root = CreateFrame("Frame", NAME, UIParent)
    self.root = root
    root:Hide()
    root:SetSize(WIDTH, HEIGHT)
    root:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
    root:SetFrameStrata("FULLSCREEN_DIALOG") -- in front of the settings, where its button is
    root:EnableMouse(true)
    root:EnableMouseWheel(true)
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    root:RegisterForDrag("LeftButton")
    root:SetScript("OnDragStart", function() root:StartMoving() end)
    root:SetScript("OnDragStop", function() root:StopMovingOrSizing() end)
    root:SetScript("OnMouseWheel", function(_, way) self:Go(self.at - way) end)
    if UISpecialFrames then table.insert(UISpecialFrames, NAME) end
    self.ground = root:CreateTexture(nil, "BACKGROUND")
    self.ground:SetPoint("TOPLEFT", 10, -10)
    self.ground:SetPoint("BOTTOMRIGHT", -10, 10)
    self.ground:SetTexture(MEDIA .. "Leather.blp", "REPEAT", "REPEAT")
    self.ground:SetTexCoord(0, WIDTH / 220, 0, HEIGHT / 220)
    self.edge = Cards.Edge(root, COVER)

    local paper = CreateFrame("Frame", nil, root)
    self.paper = paper
    paper:SetAllPoints()
    paper:SetFrameLevel(root:GetFrameLevel() + 4)
    for side = -1, 1, 2 do
        for deep = 2, 0, -1 do -- the pages below look out a little
            local page = paper:CreateTexture(nil, "BACKGROUND", nil, -deep)
            page:SetTexture(MEDIA .. "Paper.blp")
            page:SetSize(PAGE, TALL)
            page:SetPoint(side < 0 and "TOPRIGHT" or "TOPLEFT", root, "TOP", side * (SPINE + deep * 3), -TOP - deep * 2)
            page:SetVertexColor(1 - 0.24 * deep, 1 - 0.26 * deep, 1 - 0.28 * deep)
            if side < 0 then page:SetTexCoord(1, 0, 0, 1) end -- its spine is on the left
        end
    end
    local host = CreateFrame("Frame", nil, root)
    self.host = host
    host:SetAllPoints()
    host:SetFrameLevel(root:GetFrameLevel() + 6)

    -- The left page
    local left = CreateFrame("Frame", nil, host)
    self.left = left
    left:SetSize(INNER, TALL)
    left:SetPoint("TOPRIGHT", root, "TOP", -PAD - SPINE, -TOP)
    self.title = Text(left, "QuestTitleFont", 30, INNER, "CENTER", RED)
    self.title:SetPoint("TOP", 0, -16)
    self.title:SetWordWrap(false)
    self.line = Text(left, "QuestFont", 14, INNER, "CENTER", FADED)
    self.line:SetPoint("TOP", 0, -52)
    local scene = CreateFrame("Frame", nil, left)
    self.scene = scene
    scene:SetSize(INNER, SCENE)
    scene:SetPoint("TOP", 0, -DOWN + 8)
    self.picture = scene:CreateTexture(nil, "BACKGROUND")
    self.picture:SetPoint("TOPLEFT", 9, -9)
    self.picture:SetPoint("BOTTOMRIGHT", -9, 9)
    self.picture:SetTexCoord(0, 1, 0.02, 0.98)
    self.mist = scene:CreateTexture(nil, "BACKGROUND", nil, 1)
    self.mist:SetAllPoints(self.picture)
    self.mist:SetTexture(SHARED .. "DriftFog.tga", "REPEAT", "REPEAT")
    self.mist:SetAlpha(0.16)
    self.rim = Cards.Edge(scene, 0.3)
    local below = DOWN - 8 + SCENE + STORY
    self.letter = Text(left, "QuestTitleFont", 46, 80, "LEFT", DEEP)
    self.letter:SetPoint("TOPLEFT", 2, -below + 5)
    self.lead = Text(left, "QuestFont", 15, INNER, "LEFT", INK)
    self.story = Text(left, "QuestFont", 15, INNER, "LEFT", INK)
    self.below = below
    for _, line in ipairs({ self.lead, self.story }) do
        line:SetJustifyV("TOP")
        line:SetSpacing(4)
    end
    self.gauge = Text(left, "QuestFont", 15, 0, "LEFT", INK) -- only to measure words
    self.gauge:SetPoint("TOPLEFT")
    self.gauge:Hide()
    local rule = left:CreateTexture(nil, "ARTWORK")
    rule:SetColorTexture(0.42, 0.26, 0.12, 0.5)
    rule:SetSize(INNER, 1)
    rule:SetPoint("BOTTOM", 0, 84)
    self.rule = rule
    self.facts = {}
    for i = 1, 4 do
        self.facts[i] = { value = Text(left, "QuestTitleFont", 22, INNER / 4, "CENTER", RED), name = Text(left, "QuestFont", 12, INNER / 4 - 6, "CENTER", FADED) }
        self.facts[i].name:SetWordWrap(false)
    end

    -- The right page
    local right = CreateFrame("Frame", nil, host)
    self.right = right
    right:SetSize(INNER, TALL)
    right:SetPoint("TOPLEFT", root, "TOP", PAD + SPINE, -TOP)
    local moments = Text(right, "QuestTitleFont", 30, INNER, "CENTER", RED)
    moments:SetPoint("TOP", 0, -16)
    moments:SetText(L.legendMoments)
    self.hint = Text(right, "QuestFont", 14, INNER, "CENTER", FADED)
    self.hint:SetPoint("TOP", 0, -52)
    self.cards = {}
    for i = 1, GRID do
        local card = Cards.New(right)
        local column, row = (i - 1) % 3, math.floor((i - 1) / 3)
        card.x = column * (Cards.WIDTH + GAP_X) + Cards.WIDTH / 2
        card.y = -(DOWN + row * (Cards.HEIGHT + GAP_Y) + Cards.HEIGHT / 2)
        card.frame:SetPoint("CENTER", right, "TOPLEFT", card.x, card.y)
        card.frame:SetScript("OnClick", function() self:Click(card) end)
        self.cards[i] = card
    end
    self.none = Text(right, "QuestFont", 15, INNER - 60, "CENTER", FADED)
    self.none:SetPoint("CENTER", 0, 0)
    self.none:SetText(L.legendNone)
    self.part = Text(right, "QuestFont", 13, 200, "CENTER", FADED)
    self.part:SetPoint("BOTTOM", 0, 14)
    self.all = Button(right, L.legendDeal, 210, function() self:Deal() end)
    self.all:SetPoint("BOTTOM", 0, 32)

    local close = CreateFrame("Button", nil, host, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", root, "TOPRIGHT", -14, -12)
    close:SetScript("OnClick", function() root:Hide() end)
    -- The corners of the pages turn them
    local function Arrow(name, corner, x, way)
        local button = CreateFrame("Button", nil, host)
        button:SetSize(32, 32)
        button:SetPoint(corner, root, corner, x, HEIGHT - TOP - TALL + 6)
        button:SetNormalTexture(ARROW .. name .. "Page-Up")
        button:SetPushedTexture(ARROW .. name .. "Page-Down")
        button:SetDisabledTexture(ARROW .. name .. "Page-Disabled")
        button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
        button:SetScript("OnClick", function() self:Go(self.at + way) end)
        return button
    end
    self.back = Arrow("Prev", "BOTTOMLEFT", WIDTH / 2 - SPINE - PAGE + 8, -1)
    self.next = Arrow("Next", "BOTTOMRIGHT", -(WIDTH / 2 - SPINE - PAGE + 8), 1)

    -- Tabs at the right edge, one for each part of the book
    self.tabs = {}
    for i, section in ipairs(SECTIONS) do
        local tab = CreateFrame("Button", nil, root)
        tab:SetFrameLevel(math.max(0, root:GetFrameLevel() - 1)) -- it looks out from below the cover
        tab.y = -50 - (i - 1) * (LONG + NEAR)
        tab.cloth = tab:CreateTexture(nil, "BACKGROUND")
        tab.cloth:SetPoint("TOPLEFT", 3, -3)
        tab.cloth:SetPoint("BOTTOMRIGHT", -3, 3)
        tab.cloth:SetTexture(MEDIA .. "Leather.blp")
        tab.cloth:SetTexCoord(0, 0.3, 0, 0.8)
        tab.edge = Cards.Edge(tab, 0.16)
        tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        tab.label:SetText(L.legendSections[section])
        local upright = tab.label.SetRotation ~= nil
        for size = 14, 8, -1 do
            Cards.Font(tab.label, "GameFontNormal", size)
            if tab.label:GetStringWidth() <= LONG - 20 then break end
        end
        tab.wide = upright and TAB or LONG
        tab:SetSize(tab.wide + 20, upright and LONG or TAB)
        if upright then tab.label:SetRotation(-math.pi / 2) else tab.y = -60 - (i - 1) * (TAB + NEAR) end
        tab.label:SetPoint("CENTER", 10, 0)
        tab.edge:Fit(tab.wide + 20, upright and LONG or TAB)
        tab:SetScript("OnClick", function() self:Go(self:Find(section, section == "land" and Legend.here or nil)) end)
        self.tabs[section] = tab
    end

    -- The leaf that turns, in front of both pages
    local leaf = CreateFrame("Frame", nil, root)
    leaf:SetAllPoints()
    leaf:SetFrameLevel(root:GetFrameLevel() + 12)
    leaf:Hide()
    self.leaf = leaf
    leaf.page = leaf:CreateTexture(nil, "ARTWORK")
    leaf.page:SetTexture(MEDIA .. "Paper.blp")
    leaf.shade = leaf:CreateTexture(nil, "ARTWORK", nil, 1)
    leaf.shade:SetColorTexture(0, 0, 0, 1)
    leaf.shade:SetAllPoints(leaf.page)

    -- One card, large
    local function Cover()
        local cover = CreateFrame("Button", nil, root)
        cover:SetPoint("TOPLEFT", 10, -10)
        cover:SetPoint("BOTTOMRIGHT", -10, 10)
        cover:SetFrameLevel(root:GetFrameLevel() + 20)
        cover:Hide()
        local dark = cover:CreateTexture(nil, "BACKGROUND")
        dark:SetAllPoints()
        dark:SetColorTexture(0, 0, 0, 0.78)
        return cover
    end
    local large = Cover()
    self.large = large
    self.big = Cards.New(large)
    for _, frame in ipairs({ large, self.big.frame }) do frame:SetScript("OnClick", function() large:Hide() end) end

    -- New cards: five at a time, face down, for the player to turn over
    local table_ = Cover()
    self.table = table_
    table_.title = Text(table_, "QuestTitleFont", 34, WIDTH - 100, "CENTER", { 1, 0.85, 0.56 })
    table_.title:SetPoint("TOP", 0, -56)
    table_.title:SetText(L.legendDeal)
    table_.hand = {}
    for i = 1, HAND do
        local card = Cards.New(table_)
        card.frame:SetScript("OnClick", function() self:Uncover(card) end)
        table_.hand[i] = card
    end
    table_.put = Button(table_, L.legendPut, 210, function() self:Put() end)
    table_.put:SetPoint("BOTTOM", 0, 74)

    root:SetScript("OnUpdate", function(_, passed) if not ns:Try("legend.book", self.Step, self, passed) then root:Hide() end end)
    root:SetScript("OnHide", function() self:Still() end)
end

---------------------------------------------------------------------------
-- Turning pages and cards
---------------------------------------------------------------------------

-- Everything that moves is at its end.
function Book:Still()
    if self.turning then
        self.turning = nil
        self.leaf:Hide()
        self:Fill()
    end
    for _, card in ipairs(self.cards) do
        if card.flip then
            card.flip = nil
            card:Turn(1)
        end
    end
    self.left:SetAlpha(1)
    self.right:SetAlpha(1)
    self.large:Hide()
    self.table:Hide()
    self.zoom, self.dealing, self.putting = nil, nil, nil
end

function Book:Leaf(part)
    local turning = self.turning
    local way = math.cos(math.pi * smooth(part)) * turning.way -- 1: flat on the right page, -1: flat on the left one
    local page, wide = self.leaf.page, math.max(1, PAGE * math.abs(way))
    page:ClearAllPoints()
    page:SetPoint(way > 0 and "TOPLEFT" or "TOPRIGHT", self.root, "TOP", way > 0 and SPINE or -SPINE, -TOP)
    page:SetSize(wide, TALL)
    if way > 0 then page:SetTexCoord(0, 1, 0, 1) else page:SetTexCoord(1, 0, 0, 1) end
    self.leaf.shade:SetAlpha(0.32 * (1 - math.abs(way)))
end

-- A card on the way from one place to another. Places are measured from the middle of the book.
local function Place(card, x, y, size)
    card.frame:SetScale(size)
    card.frame:ClearAllPoints()
    card.frame:SetPoint("CENTER", Book.root, "CENTER", x / size, y / size)
end

local function Between(card, from, to, part)
    local k = smooth(part)
    Place(card, from[1] + (to[1] - from[1]) * k, from[2] + (to[2] - from[2]) * k, from[3] + (to[3] - from[3]) * k)
end

-- Where a new card lies: side by side in a slight bow
local function Seat(i, count)
    local off = i - (count + 1) / 2
    return { off * (Cards.WIDTH * DEALT + 20), -10 - math.abs(off) * 11, DEALT }
end

function Book:Table(passed)
    local hand, count = self.table.hand, self.table.count
    if self.dealing then
        self.dealing = self.dealing + passed
        local over = true
        for i = 1, count do
            local part = (self.dealing - (i - 1) * 0.1) / DEAL
            over = over and part >= 1
            Between(hand[i], { 0, -HEIGHT * 0.62, DEALT }, Seat(i, count), part)
            hand[i].frame:SetAlpha(smooth(part * 3))
        end
        if over then self.dealing = nil end
    elseif self.putting then
        self.putting = self.putting + passed
        local over = true
        for i = 1, count do
            local part = (self.putting - (i - 1) * 0.07) / PUT
            over = over and part >= 1
            Between(hand[i], Seat(i, count), { 0, -20, 0.1 }, part)
            hand[i].frame:SetAlpha(1 - smooth(part * 2 - 1))
        end
        if over then
            self.putting = nil
            self:Dealt()
        end
    end
    for i = 1, count or 0 do
        local card = hand[i]
        if card.flip then
            card.flip = card.flip + passed
            local part = card.flip / FLIP
            card:Turn(part >= 1 and 1 or -math.cos(math.pi * smooth(part)))
            -- A legendary one comes closer and settles again.
            if card.entry.r == 4 then
                local seat = Seat(i, count)
                Place(card, seat[1], seat[2], DEALT * (1 + 0.22 * math.sin(math.pi * math.min(1, part / 1.8))))
            end
            if part >= (card.entry.r == 4 and 1.8 or 1) then
                card.flip = nil
                self:Turned()
            end
        end
    end
end

function Book:Step(passed)
    if self.appear then
        self.appear = self.appear + passed
        self.root:SetAlpha(smooth(self.appear / APPEAR))
        if self.appear >= APPEAR then self.appear = nil end
    end
    if self.zoom then
        self.zoom.time = self.zoom.time + passed
        Between(self.big, self.zoom.from, { 0, 0, BIG }, self.zoom.time / GROW)
        if self.zoom.time >= GROW then self.zoom = nil end
    end
    if self.table:IsShown() then self:Table(passed) end
    local turning = self.turning
    if turning then
        turning.time = turning.time + passed
        local part = turning.time / TURN
        if part >= 0.5 and not turning.filled then
            turning.filled = true
            self:Fill()
        end
        if part >= 1 then
            self.turning = nil
            self.leaf:Hide()
            self.left:SetAlpha(1)
            self.right:SetAlpha(1)
        else
            self:Leaf(part)
            -- the page that is turned away, and the one that comes
            local old, new = self.right, self.left
            if turning.way < 0 then old, new = new, old end
            old:SetAlpha(part < 0.5 and 1 - smooth(part * 4) or smooth(part * 2 - 1))
            new:SetAlpha(part < 0.5 and 1 or smooth((part - 0.75) * 4))
        end
    end
    for _, card in ipairs(self.cards) do
        if card.flip then
            card.flip = card.flip + passed
            local part = card.flip / FLIP
            if part >= 1 then
                card.flip = nil
                card:Turn(1)
                if card.entry.r == 4 then self:Enlarge(card.entry, card) end
            elseif part >= 0 then
                card:Turn(-math.cos(math.pi * smooth(part)))
            end
        end
    end
    if Legend.db.motion then
        self.drift = (self.drift or 0) + passed
        local x = self.drift * 0.012 % 1
        self.mist:SetTexCoord(x, x + 0.8, 0.1, 0.5)
    end
end

function Book:Go(index)
    index = math.max(1, math.min(#self.pages, index))
    self.large:Hide()
    if self.table:IsShown() then return end
    if index == self.at then return end
    self:Still()
    local way = index > self.at and 1 or -1
    self.at = index
    Sound("IG_ABILITY_PAGE_TURN")
    if not Legend.db.motion then return self:Fill() end
    self.turning = { way = way, time = 0 }
    self:Leaf(0)
    self.leaf:Show()
end

function Book:Flip(card)
    local entry = card.entry
    entry.seen = true
    if Legend.db.motion then
        card.flip = 0
    else
        card:Turn(1)
        if entry.r == 4 then self:Enlarge(entry, card) end
    end
    self:Count()
end

function Book:Click(card)
    local entry = card.entry
    if not entry or entry.goal or card.flip or self.turning then return end
    if entry.seen then return self:Enlarge(entry, card) end
    Sound("IG_ABILITY_PAGE_TURN")
    self:Flip(card)
end

-- New cards come to the table, at most five at once
function Book:Deal()
    if self.turning then return end
    self:Still()
    local new = {}
    for _, card in ipairs(Legend:Book().cards) do
        if not card.seen and #new < HAND then new[#new + 1] = card end
    end
    if #new == 0 then return self.table:Hide() end
    local stage = self.table
    stage.count = #new
    for i, card in ipairs(stage.hand) do
        card.flip = nil
        card.frame:SetShown(new[i] ~= nil)
        if new[i] then
            card.turn = -1
            card:Set(new[i], Legend.theme)
            local seat = Seat(i, #new)
            Place(card, seat[1], seat[2], DEALT)
            card.frame:SetAlpha(Legend.db.motion and 0 or 1)
        end
    end
    self.dealing = Legend.db.motion and 0 or nil
    stage.put:Hide()
    stage:Show()
    Sound("IG_ABILITY_PAGE_TURN")
end

function Book:Uncover(card)
    if self.dealing or self.putting or not card.entry or card.entry.seen then return end
    card.entry.seen = true
    Sound("IG_ABILITY_PAGE_TURN")
    if Legend.db.motion then
        card.flip = 0
    else
        card:Turn(1)
        self:Turned()
    end
    self:Count()
end

function Book:Turned()
    for i = 1, self.table.count do
        local card = self.table.hand[i]
        if card.flip or not card.entry.seen then return end
    end
    self.table.put:Show()
end

function Book:Put()
    self.table.put:Hide()
    if Legend.db.motion then self.putting = 0 else self:Dealt() end
end

-- They are in the book. The next five, if there are more.
function Book:Dealt()
    self.table:Hide()
    self:Changed()
    self:Deal()
end

-- from: the card on the page that comes closer
function Book:Enlarge(entry, from)
    self.big.turn = 1
    self.big:Set(entry, Legend.theme)
    self.zoom = nil
    if Legend.db.motion and from and from.x then
        self.zoom = { time = 0, from = { SPINE + PAD + from.x, HEIGHT / 2 - TOP + from.y, 1 } }
        Place(self.big, self.zoom.from[1], self.zoom.from[2], 1)
    else
        Place(self.big, 0, 0, BIG)
    end
    self.large:Show()
end

---------------------------------------------------------------------------
-- Painting
---------------------------------------------------------------------------

function Book:Count()
    local new = Legend:Unseen()
    self.hint:SetText(new > 0 and L.legendNew:format(new) or L.legendLook)
    self.all:SetShown(new > 0)
    if ns.LegendButton then ns.LegendButton:Count() end
end

-- The story with a large first letter. Languages without letters, and texts that begin with a sign, go without it.
local function First(text)
    local byte = text:byte(1) or 0
    if byte >= 65 and byte <= 90 then return text:sub(1, 1) end
    if byte >= 0xC3 and byte <= 0xD1 then return text:sub(1, 2) end -- two bytes: accents and Cyrillic
end

function Book:Tell(text)
    local first = First(text)
    self.letter:SetText(first or "")
    self.letter:SetShown(first ~= nil)
    self.lead:SetShown(first ~= nil)
    self.story:ClearAllPoints()
    for size = 18, 11, -1 do
        for _, line in ipairs({ self.lead, self.story, self.gauge }) do Cards.Font(line, "QuestFont", size) end
        local high = 0
        if first then
            Cards.Font(self.letter, "QuestTitleFont", size * 3)
            local indent = self.letter:GetStringWidth() + 6
            local room, lines, line, rest = INNER - indent, {}, nil, nil
            for from, word in text:sub(#first + 1):gmatch("()(%S+)") do
                local more = line and line .. " " .. word or word
                self.gauge:SetText(more)
                if line and self.gauge:GetStringWidth() > room then
                    lines[#lines + 1] = line
                    if #lines == 2 then
                        line, rest = nil, text:sub(#first + from)
                        break
                    end
                    line = word
                else
                    line = more
                end
            end
            if line then lines[#lines + 1] = line end
            self.lead:SetWidth(room + 8)
            self.lead:SetText(table.concat(lines, "\n"))
            self.lead:ClearAllPoints()
            self.lead:SetPoint("TOPLEFT", self.left, "TOPLEFT", indent, -self.below)
            high = self.lead:GetStringHeight() + 4
            self.story:SetText(rest or "")
        else
            self.story:SetText(text)
        end
        self.story:SetPoint("TOPLEFT", self.left, "TOPLEFT", 0, -self.below - high)
        if high + self.story:GetStringHeight() <= TALL - self.below - 90 then break end
    end
end

function Book:Fill()
    self.at = math.max(1, math.min(#self.pages, self.at))
    local page = self.pages[self.at]
    local picture, title, line, text = self:Story(page)
    self.picture:SetTexture(MEDIA .. picture .. ".blp")
    self.title:SetText(title)
    self.line:SetText(line)
    self:Tell(text)
    local facts = self:Facts(page)
    self.rule:SetShown(#facts > 0)
    for i, part in ipairs(self.facts) do
        local fact, x = facts[i], (i - (#facts + 1) / 2) * INNER / 4
        part.value:SetText(fact and fact[1] or "")
        part.name:SetText(fact and fact[2] or "")
        part.value:ClearAllPoints()
        part.value:SetPoint("BOTTOM", self.left, "BOTTOM", x, 55)
        part.name:ClearAllPoints()
        part.name:SetPoint("BOTTOM", self.left, "BOTTOM", x, 39)
    end
    for i, card in ipairs(self.cards) do
        local entry = page.cards[(page.part - 1) * GRID + i]
        card.flip = nil
        card.frame:SetShown(entry ~= nil)
        if entry then
            card.turn = (entry.goal or entry.seen) and 1 or -1
            card:Set(entry, Legend.theme)
        end
    end
    self.none:SetShown(#page.cards == 0)
    self.part:SetText(page.parts > 1 and ("%d / %d"):format(page.part, page.parts) or "")
    self.back:SetEnabled(self.at > 1)
    self.next:SetEnabled(self.at < #self.pages)
    local theme = Legend.theme or ns.Themes:GetActive()
    local r, g, b = Skin.Color(theme, "accent")
    for section, tab in pairs(self.tabs) do
        local on = section == page.section
        local light = on and 1.25 or 0.62
        tab.cloth:SetVertexColor((0.30 + 0.50 * r) * light, (0.28 + 0.48 * g) * light, (0.27 + 0.48 * b) * light)
        if on then tab.label:SetTextColor(1, 0.92, 0.74) else tab.label:SetTextColor(0.72, 0.64, 0.52) end
        tab:ClearAllPoints()
        tab:SetPoint("TOPLEFT", self.root, "TOPRIGHT", on and -20 or -26, tab.y)
    end
    self:Count()
end

function Book:Paint()
    if not self.root then return end
    local theme = Legend.theme or ns.Themes:GetActive()
    local r, g, b = Skin.Color(theme, "accent")
    -- On a small screen it gets smaller: all of it has to be seen.
    local room = math.min(1, (UIParent:GetWidth() or WIDTH) / (WIDTH + 2 * TAB), (UIParent:GetHeight() or HEIGHT) / (HEIGHT + 20))
    self.root:SetScale(Skin.Clamp(Legend.scale, 0.5, 2, 1) * math.max(0.4, room))
    self.ground:SetVertexColor(0.20 + 0.30 * r, 0.18 + 0.28 * g, 0.17 + 0.28 * b)
    local wrap = theme ~= ns.Neutral and Skin.Texture(theme, "windowWrap") or nil
    for _, edge in ipairs({ self.edge, self.rim }) do edge:Paint(wrap) end
    self.edge:Fit(WIDTH, HEIGHT)
    self.rim:Fit(INNER, SCENE)
    for _, tab in pairs(self.tabs) do tab.edge:Paint(wrap) end
    self.mist:SetShown(Legend.db.motion and true or false)
    if self.root:IsShown() then self:Changed() end
end

-- Something new was written while the book is open: the page stays the same.
function Book:Changed()
    if not self.root or not self.root:IsShown() or self.turning or self.table:IsShown() then return end
    for _, card in ipairs(self.cards) do if card.flip then return end end
    local page = self.pages[self.at]
    self.pages = self:List()
    if page then self.at = self:Find(page.section, page.key, page.part) end
    self:Fill()
end

function Book:Open(card)
    if not self.root then self:Create() end
    local chapter = Legend:Chapter()
    Legend:Clock()
    self:Still()
    self.pages = self:List()
    self.at = card and self:Holds(card) or chapter and self:Find(chapter.kind, Legend.here) or 1
    if card and card.id ~= "example" then card.seen = true end
    self:Fill()
    self:Paint()
    self.appear = Legend.db.motion and 0 or nil
    self.root:SetAlpha(self.appear and 0 or 1)
    self.root:Show()
    Sound("IG_QUEST_LOG_OPEN")
end

function Book:Close() if self.root then self.root:Hide() end end

function Book:Toggle()
    if self.root and self.root:IsShown() then self:Close() else Legend:Open() end
end
