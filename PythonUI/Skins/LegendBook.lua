-- The book "Your Legend" (Legend.lua): two open pages on a leather cover. On the left a place with its picture and story, on
-- the right its cards. New cards lie face down until the player turns them over. It is open only while the player wants it.
--
--   ns.LegendBook:Open(card)    card: open the page with it, nil: the page of the place where the player is
local _, ns = ...
local L, Skin, Legend = ns.L, ns.Skin, ns.Legend
local Data, Cards = ns.LegendData, ns.LegendCard

local Book = { at = 1, pages = {} }
ns.LegendBook = Book

local NAME = "PythonUILegendFrame" -- the game closes frames of this list with Escape
local MEDIA, SHARED = Cards.MEDIA, "Interface\\AddOns\\PythonUI\\Media\\Shared\\"
local WIDTH, HEIGHT = 1000, 640
local PAGE, TALL, TOP = 436, 532, 62            -- a page, and how far below the top it begins
local PAD, INNER = 38, 360                      -- the empty edge of a page, and what is between
local GRID, SMALL = 6, 0.72                     -- cards on a page, and their size
local BIG = 1.75                                -- the card that is looked at
local TURN, FLIP = 0.5, 0.45                    -- seconds
local SECTIONS = { "path", "land", "dungeon", "battle", "treasure" }
local RIBBON = { path = { 0.72, 0.16, 0.14 }, land = { 0.24, 0.50, 0.22 }, dungeon = { 0.42, 0.28, 0.56 }, battle = { 0.20, 0.36, 0.62 }, treasure = { 0.74, 0.54, 0.16 } }
local INK, FADED, RED = { 0.17, 0.10, 0.05 }, { 0.36, 0.25, 0.15 }, { 0.48, 0.10, 0.06 }
local OPTIONS = { design = "ornate", ornaments = true, sigil = false, crest = true, dark = 0.97 }

local function smooth(t) t = math.max(0, math.min(1, t)) return t * t * (3 - 2 * t) end

local function Text(parent, font, width, align, color)
    local line = parent:CreateFontString(nil, "OVERLAY", font)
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
    return L.legendTime:format(math.floor(minutes / 60), minutes % 60)
end

function Book:Facts(page)
    local record, facts = Legend:Book(), {}
    local chapter = page.key and record.chapters[page.key]
    local function Add(line, ...) facts[#facts + 1] = line:format(...) end
    if chapter then
        if chapter.level then Add(L.legendCame, chapter.level) end
        if page.section == "land" then
            Add(L.legendQuests, chapter.quests)
        else
            local runs = 0
            for _, run in ipairs(ns.Runs:List()) do if run.id == chapter.id then runs = runs + 1 end end
            if runs > 0 then Add(L.legendRuns, runs) end
        end
        Add(L.legendFalls, chapter.deaths)
        if chapter.seconds >= 60 then Add(L.legendStay, Time(chapter.seconds)) end
    elseif page.section == "path" then
        Add(L.legendQuestsAll, record.quests)
        Add(L.legendLands, Legend:Visited())
        Add(L.legendFallsAll, record.deaths)
    end
    if page.section ~= "land" and page.section ~= "dungeon" or chapter then
        local own = 0
        for _, card in ipairs(page.cards) do if not card.goal then own = own + 1 end end
        if own > 0 then Add(L.legendCards, own) end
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
    self.plaque = ns.Plaque.New(root, { border = 0.36, smoke = 0.25, wrap = 0.2, sigil = 90, crest = 52, keep = true })
    self.plaque.frame:SetAllPoints(root)
    self.plaque.frame:SetFrameLevel(root:GetFrameLevel())

    local paper = CreateFrame("Frame", nil, root)
    self.paper = paper
    paper:SetAllPoints()
    paper:SetFrameLevel(root:GetFrameLevel() + 4)
    for side = -1, 1, 2 do
        local page = paper:CreateTexture(nil, "BACKGROUND")
        page:SetTexture(MEDIA .. "Paper.blp")
        page:SetSize(PAGE, TALL)
        page:SetPoint(side < 0 and "TOPRIGHT" or "TOPLEFT", root, "TOP", 0, -TOP)
        if side < 0 then page:SetTexCoord(1, 0, 0, 1) end -- its spine is on the left
    end
    local host = CreateFrame("Frame", nil, root)
    self.host = host
    host:SetAllPoints()
    host:SetFrameLevel(root:GetFrameLevel() + 6)

    -- The left page
    local left = CreateFrame("Frame", nil, host)
    self.left = left
    left:SetSize(INNER, TALL - 2 * PAD)
    left:SetPoint("TOPRIGHT", root, "TOP", -PAD, -TOP - 30)
    self.title = Text(left, "GameFontNormalHuge", INNER, "CENTER", RED)
    self.title:SetPoint("TOP", 0, 0)
    self.title:SetWordWrap(false)
    self.line = Text(left, "GameFontHighlight", INNER, "CENTER", FADED)
    self.line:SetPoint("TOP", 0, -28)
    local scene = CreateFrame("Frame", nil, left)
    self.scene = scene
    scene:SetSize(INNER + 20, (INNER + 20) / 2)
    scene:SetPoint("TOP", 0, -46)
    self.picture = scene:CreateTexture(nil, "ARTWORK")
    self.picture:SetAllPoints()
    self.mist = scene:CreateTexture(nil, "ARTWORK", nil, 1)
    self.mist:SetAllPoints()
    self.mist:SetTexture(SHARED .. "DriftFog.tga", "REPEAT", "REPEAT")
    self.mist:SetAlpha(0.22)
    local mask = scene:CreateMaskTexture()
    mask:SetAllPoints()
    mask:SetTexture(MEDIA .. "Patch.blp", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    self.picture:AddMaskTexture(mask)
    self.mist:AddMaskTexture(mask)
    self.story = Text(left, "GameFontHighlightLarge", INNER - 12, "LEFT", INK)
    self.story:SetPoint("TOP", 0, -246)
    self.story:SetJustifyV("TOP")
    self.facts = Text(left, "GameFontHighlight", INNER - 12, "LEFT", FADED)
    self.facts:SetPoint("BOTTOM", 0, 8)
    self.facts:SetJustifyV("BOTTOM")
    self.facts:SetSpacing(4)

    -- The right page
    local right = CreateFrame("Frame", nil, host)
    self.right = right
    right:SetSize(PAGE, TALL)
    right:SetPoint("TOPLEFT", root, "TOP", 0, -TOP)
    self.cards = {}
    local wide, high = Cards.WIDTH * SMALL, Cards.HEIGHT * SMALL
    local gapX, gapY = 12, 22
    for i = 1, GRID do
        local card = Cards.New(right)
        local column, row = (i - 1) % 3, math.floor((i - 1) / 3)
        card.frame:SetScale(SMALL)
        card.x = (8 + gapX + column * (wide + gapX) + wide / 2) / SMALL
        card.y = -(46 + row * (high + gapY) + high / 2) / SMALL
        card.frame:SetPoint("CENTER", right, "TOPLEFT", card.x, card.y)
        card.frame:SetScript("OnClick", function() self:Click(card) end)
        self.cards[i] = card
    end
    self.none = Text(right, "GameFontHighlight", INNER - 40, "CENTER", FADED)
    self.none:SetPoint("CENTER", 0, 0)
    self.none:SetText(L.legendNone)
    self.part = Text(right, "GameFontHighlight", 200, "CENTER", FADED)
    self.part:SetPoint("BOTTOM", 0, 20)

    -- On the cover: name, close, arrows
    self.heading = host:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    self.heading:SetPoint("TOP", root, "TOP", 0, -34)
    local close = CreateFrame("Button", nil, host, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", root, "TOPRIGHT", -20, -20)
    close:SetScript("OnClick", function() root:Hide() end)
    self.back = Button(host, L.legendBack, 110, function() self:Go(self.at - 1) end)
    self.back:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", 66, 20)
    self.next = Button(host, L.legendNext, 110, function() self:Go(self.at + 1) end)
    self.next:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -66, 20)
    self.all = Button(host, L.legendAll, 190, function() self:TurnAll() end)
    self.all:SetPoint("BOTTOM", root, "BOTTOM", 0, 20)

    -- Ribbons between the pages, one for each part of the book
    self.ribbons = {}
    for i, section in ipairs(SECTIONS) do
        local ribbon = CreateFrame("Button", nil, root)
        ribbon:SetFrameLevel(root:GetFrameLevel() + 3)
        ribbon:SetSize(150, 34)
        ribbon.y = -96 - (i - 1) * 46
        local cloth = ribbon:CreateTexture(nil, "ARTWORK")
        cloth:SetAllPoints()
        cloth:SetTexture(MEDIA .. "Ribbon.blp")
        ribbon.cloth = cloth
        ribbon.label = ribbon:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        ribbon.label:SetPoint("RIGHT", -22, 1)
        ribbon.label:SetWidth(96)
        ribbon.label:SetWordWrap(false)
        ribbon.label:SetJustifyH("RIGHT")
        ribbon.label:SetText(L.legendSections[section])
        ribbon:SetScript("OnClick", function() self:Go(self:Find(section, section == "land" and Legend.here or nil)) end)
        self.ribbons[section] = ribbon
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
    local large = CreateFrame("Button", nil, root)
    large:SetPoint("TOPLEFT", 10, -10)
    large:SetPoint("BOTTOMRIGHT", -10, 10)
    large:SetFrameLevel(root:GetFrameLevel() + 20)
    large:Hide()
    self.large = large
    local dark = large:CreateTexture(nil, "BACKGROUND")
    dark:SetAllPoints()
    dark:SetColorTexture(0, 0, 0, 0.72)
    self.big = Cards.New(large)
    self.big.frame:SetScale(BIG)
    self.big.frame:SetPoint("CENTER", large, "CENTER", 0, 0)
    for _, frame in ipairs({ large, self.big.frame }) do frame:SetScript("OnClick", function() large:Hide() end) end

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
end

function Book:Leaf(part)
    local turning = self.turning
    local way = math.cos(math.pi * smooth(part)) * turning.way -- 1: flat on the right page, -1: flat on the left one
    local page, wide = self.leaf.page, math.max(1, PAGE * math.abs(way))
    page:ClearAllPoints()
    page:SetPoint(way > 0 and "TOPLEFT" or "TOPRIGHT", self.root, "TOP", 0, -TOP)
    page:SetSize(wide, TALL)
    if way > 0 then page:SetTexCoord(0, 1, 0, 1) else page:SetTexCoord(1, 0, 0, 1) end
    self.leaf.shade:SetAlpha(0.32 * (1 - math.abs(way)))
end

function Book:Step(passed)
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
                if card.entry.r == 4 and not self.many then self:Enlarge(card.entry) end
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

function Book:Flip(card, delay)
    local entry = card.entry
    entry.seen = true
    if Legend.db.motion then
        card.flip = -(delay or 0)
    else
        card:Turn(1)
        if entry.r == 4 and not self.many then self:Enlarge(entry) end
    end
    self:Count()
end

function Book:Click(card)
    local entry = card.entry
    if not entry or entry.goal or card.flip or self.turning then return end
    self.many = false
    if entry.seen then return self:Enlarge(entry) end
    Sound("IG_ABILITY_PAGE_TURN")
    self:Flip(card)
end

-- All new cards of the book. Those on the open page turn one after the other.
function Book:TurnAll()
    if self.turning then return end
    self.many = true
    local wait = 0
    Sound("IG_ABILITY_PAGE_TURN")
    for _, card in ipairs(self.cards) do
        if card.frame:IsShown() and card.entry and not card.entry.goal and not card.entry.seen then
            self:Flip(card, wait)
            wait = wait + 0.12
        end
    end
    for _, card in ipairs(Legend:Book().cards) do card.seen = true end
    self:Count()
end

function Book:Enlarge(entry)
    self.big.turn = 1
    self.big:Set(entry, Legend.theme)
    self.large:Show()
end

---------------------------------------------------------------------------
-- Painting
---------------------------------------------------------------------------

function Book:Count()
    local new = Legend:Unseen()
    self.heading:SetText(new > 0 and ns.Say(Legend.title) .. "  ·  " .. L.legendNew:format(new) or ns.Say(Legend.title))
    self.all:SetShown(new > 1)
    if ns.LegendButton then ns.LegendButton:Count() end
end

function Book:Fill()
    self.at = math.max(1, math.min(#self.pages, self.at))
    local page = self.pages[self.at]
    local picture, title, line, text = self:Story(page)
    self.picture:SetTexture(MEDIA .. picture .. ".blp")
    self.title:SetText(title)
    self.line:SetText(line)
    self.story:SetText(text)
    self.facts:SetText(table.concat(self:Facts(page), "\n"))
    for i, card in ipairs(self.cards) do
        local entry = page.cards[(page.part - 1) * GRID + i]
        card.flip = nil
        card.frame:SetShown(entry ~= nil)
        if entry then
            card.turn = (entry.goal or entry.seen) and 1 or -1
            card:Set(entry, Legend.theme, true)
        end
    end
    self.none:SetShown(#page.cards == 0)
    self.part:SetText(page.parts > 1 and ("%d / %d"):format(page.part, page.parts) or "")
    self.back:SetEnabled(self.at > 1)
    self.next:SetEnabled(self.at < #self.pages)
    for section, ribbon in pairs(self.ribbons) do
        local on, color = section == page.section, RIBBON[section]
        local light = on and 1.15 or 0.72
        ribbon.cloth:SetVertexColor(math.min(1, color[1] * light), math.min(1, color[2] * light), math.min(1, color[3] * light))
        ribbon.label:SetAlpha(on and 1 or 0.8)
        ribbon:ClearAllPoints()
        ribbon:SetPoint("TOPLEFT", self.root, "TOPRIGHT", on and -46 or -60, ribbon.y)
    end
    self:Count()
end

function Book:Paint()
    if not self.root then return end
    local theme = Legend.theme or ns.Themes:GetActive()
    local r, g, b = Skin.Color(theme, "accent")
    self.root:SetScale(Skin.Clamp(Legend.scale, 0.5, 2, 1))
    self.ground:SetVertexColor(0.16 + 0.30 * r, 0.15 + 0.28 * g, 0.14 + 0.28 * b)
    local art = theme ~= ns.Neutral and Skin.Texture(theme, "frameBorder") ~= nil
    if art then self.plaque:Paint(theme, OPTIONS, 1) end
    self.plaque:SetShown(art)
    self.heading:SetTextColor(Skin.Color(theme, "glow"))
    self.mist:SetShown(Legend.db.motion and true or false)
    if self.root:IsShown() then self:Changed() end
end

-- Something new was written while the book is open: the page stays the same.
function Book:Changed()
    if not self.root or not self.root:IsShown() or self.turning then return end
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
    self.root:Show()
    Sound("IG_QUEST_LOG_OPEN")
end

function Book:Close() if self.root then self.root:Hide() end end

function Book:Toggle()
    if self.root and self.root:IsShown() then self:Close() else Legend:Open() end
end
