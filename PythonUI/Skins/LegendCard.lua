-- The cards of the book "Your Legend" (Legend.lua): one card at any size, and the new one that turns over while the player plays.
--
--   local card = ns.LegendCard.New(parent)
--   card:Set(entry, theme)     entry: a card of the record, or a goal that is still missing
--   card:Turn(k)               1: its face, 0: from the side, -1: its back
--   ns.LegendCard.Edge, .Font  the frame and the letters, for the book, too
local _, ns = ...
local L, Skin = ns.L, ns.Skin
local Data = ns.LegendData

local MEDIA = "Interface\\AddOns\\PythonUI\\Media\\Legend\\"
local WIDTH, HEIGHT = 150, 210
local RIM = 0.24                                      -- size of the player's frame around a card
local IN, SPLIT = 9, 126                              -- where the picture begins, and where the parchment follows
local MIDDLE, PLATE, TEXT, FOOT, ROOM = 65, 127.5, 143, 13, 40 -- of the sign and the name; top of the text, bottom line, height for the text
local INK, PALE = { 0.17, 0.09, 0.03 }, { 1, 0.91, 0.74 }
local TONES = { { 0.82, 0.84, 0.88 }, { 0.42, 0.70, 1 }, { 0.82, 0.56, 1 }, { 1, 0.72, 0.28 } }

local Card = {}
Card.__index = Card
local Cards = { WIDTH = WIDTH, HEIGHT = HEIGHT, TONES = TONES, MEDIA = MEDIA }
ns.LegendCard = Cards

-- Always the same number from 0 to 1 for the same card: which part of the picture it shows
local function Chance(id)
    local value = 7
    for i = 1, #id do value = (value * 31 + id:byte(i)) % 9973 end
    return value / 9973
end

-- The font of the game for this, so that every language has its letters, in a size of our own
function Cards.Font(line, name, size)
    local object = _G[name]
    local file = object and object.GetFont and object:GetFont() or line.GetFont and line:GetFont()
    if file then line:SetFont(file, size, "") end
end

---------------------------------------------------------------------------
-- The frame of the player's specialization around anything: the one of the windows, in any size. Its corners keep their
-- shape, its sides are laid out in whole repeats of the pattern.
--   local edge = Cards.Edge(parent, 0.3)   edge:Paint(path or nil)   edge:Fit(width, height, size, wide)
---------------------------------------------------------------------------

local WHOLE, OUTSIDE, CORNER, BEAT, MOST = 512, 42, 128, 32, 8 -- of the picture: free edge, corner, one repeat, repeats in it
local Edge = {}
Edge.__index = Edge

function Cards.Edge(parent, scale, layer, sub)
    return setmetatable({ parent = parent, scale = scale, layer = layer or "ARTWORK", sub = sub or 0, parts = {} }, Edge)
end

function Edge:Paint(path)
    self.path = path
    for i, part in ipairs(self.parts) do
        part:SetTexture(path)
        part:SetShown(path ~= nil and i <= (self.used or 0))
    end
end

-- From one end to the other: { where, how long, from, to in the picture }
local function Cuts(length, scale)
    local corner = CORNER * scale
    local rest = length - 2 * corner
    local beats = math.max(1, math.floor(rest / (BEAT * scale) + 0.5))
    local cuts, at = { { 0, corner, 0, CORNER / WHOLE } }, corner
    local pieces = math.ceil(beats / MOST)
    for i = 1, pieces do
        local own = math.floor(beats * i / pieces) - math.floor(beats * (i - 1) / pieces)
        cuts[#cuts + 1] = { at, rest * own / beats, CORNER / WHOLE, (CORNER + own * BEAT) / WHOLE }
        at = at + rest * own / beats
    end
    cuts[#cuts + 1] = { at, corner, 1 - CORNER / WHOLE, 1 }
    return cuts
end

-- size: of everything; wide: 1, or less for a card that is seen from the side
function Edge:Fit(width, height, size, wide)
    local scale, used = self.scale * (size or 1), 0
    size, wide = size or 1, wide or 1
    local out = OUTSIDE * scale
    local across, down = width * size + 2 * out, height * size + 2 * out
    local function Put(x, y)
        used = used + 1
        local part = self.parts[used]
        if not part then
            part = self.parent:CreateTexture(nil, self.layer, nil, self.sub)
            part:SetTexture(self.path)
            self.parts[used] = part
        end
        part:ClearAllPoints()
        part:SetPoint("TOPLEFT", self.parent, "TOP", (x[1] - across / 2) * wide, out - y[1])
        part:SetSize(x[2] * wide, y[2])
        part:SetTexCoord(x[3], x[4], y[3], y[4])
        part:SetShown(self.path ~= nil)
    end
    local columns, rows = Cuts(across, scale), Cuts(down, scale)
    for _, column in ipairs(columns) do
        Put(column, rows[1])
        Put(column, rows[#rows])
    end
    for i = 2, #rows - 1 do
        Put(columns[1], rows[i])
        Put(columns[#columns], rows[i])
    end
    self.used = used
    for i = used + 1, #self.parts do self.parts[i]:Hide() end
end

---------------------------------------------------------------------------
-- One card
---------------------------------------------------------------------------

local function Line(parent, font, size, align)
    local line = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    Cards.Font(line, font, size)
    line:SetJustifyH(align or "CENTER")
    return line
end

function Cards.New(parent)
    local frame = CreateFrame("Button", nil, parent)
    local self = setmetatable({ frame = frame, turn = 1 }, Card)
    frame:SetSize(WIDTH, HEIGHT)
    local function Layer(layer, sub) return frame:CreateTexture(nil, layer, nil, sub) end
    self.picture, self.shade, self.sign = Layer("BACKGROUND", 0), Layer("BACKGROUND", 1), Layer("BACKGROUND", 2)
    self.shade:SetColorTexture(0, 0, 0, 0.2)
    self.paper, self.back, self.crest = Layer("BACKGROUND", 3), Layer("BACKGROUND", 4), Layer("BACKGROUND", 5)
    self.paper:SetTexture(MEDIA .. "Paper.blp")
    self.back:SetTexture(MEDIA .. "Leather.blp")
    self.edge = Cards.Edge(frame, RIM, "ARTWORK", 0)
    self.border = Layer("ARTWORK", 1)
    self.mark, self.name = Line(frame, "QuestTitleFont", 58), Line(frame, "GameFontNormal", 12)
    self.text, self.foot = Line(frame, "QuestFont", 11), Line(frame, "QuestFont", 9)
    for _, line in ipairs({ self.name, self.text, self.foot }) do line:SetShadowColor(0, 0, 0, 0) end
    self.name:SetWordWrap(false)
    return self
end

-- As large as there is room for it
local function Shrink(line, font, most, least, fits)
    for size = most, least, -1 do
        Cards.Font(line, font, size)
        if size == least or fits(line) then return end
    end
end

-- The picture of a place or a path
function Cards.Picture(entry)
    local chapter = entry.chapter and ns.Legend:Book().chapters[entry.chapter]
    local section = ns.Legend.SECTION[entry.kind]
    local own = section == "battle" and Data.others.battle or section == "treasure" and not chapter and Data.others.treasure
        or chapter and (chapter.kind == "land" and Data.zones[entry.chapter] or chapter.kind == "dungeon" and (Data.dungeons[chapter.id] or Data.dungeons[0]))
    return MEDIA .. (own or Cards.Path()).picture .. ".blp"
end

function Cards.Path()
    local _, class, key = ns.Themes:GetActive()
    return Data.paths[tostring(class) .. "_" .. tostring(key)] or Data.paths.DEFAULT
end

function Card:Set(entry, theme)
    self.entry = entry
    local rule, goal = Data.cards[entry.kind], entry.goal
    local title, line
    if goal then
        local want = ns.Say(rule.goal)
        title, line = "?", want:find("%%d") and want:format(entry.n) or want:gsub("%%%%", "%%")
    else
        title, line = ns.Legend:Words(entry)
    end
    self.border:SetTexture(MEDIA .. "Card" .. entry.r .. ".blp")
    self.picture:SetTexture(Cards.Picture(entry))
    self.from = 0.02 + 0.36 * Chance(entry.kind .. tostring(entry.n) .. tostring(entry.chapter))
    -- What stands in front of it: a sign, the item, or for a level a piece of the player's own art
    local sign, art = rule.sign, entry.kind == "level" and Skin.Texture(theme, Data.levelArt[entry.n]) or nil
    self.half = art and (Data.levelArt[entry.n] == "barCaps" or Data.levelArt[entry.n] == "minimapFlanks") or false
    self.signSize = art and 112 or entry.icon and 62 or 92
    self.signOn = not goal and (art or entry.icon or sign) and true or false
    if self.signOn then self.sign:SetTexture(art or entry.icon or MEDIA .. "Sign" .. sign .. ".blp") end
    self.name:SetText(goal and "" or title)
    self.name:SetTextColor(PALE[1], PALE[2], PALE[3])
    Shrink(self.name, "GameFontNormal", 12, 8, function(text) return text:GetStringWidth() <= WIDTH - 20 end)
    self.mark:SetText(goal and "?" or "")
    self.mark:SetTextColor(0.72, 0.58, 0.40)
    local ink = goal and { 0.84, 0.72, 0.54 } or INK
    self.text:SetTextColor(ink[1], ink[2], ink[3])
    self.text:SetWidth(WIDTH - 32)
    self.text:SetText(line)
    Shrink(self.text, "QuestFont", 12, 8, function(text) return text:GetStringHeight() <= (goal and ROOM * 1.6 or ROOM) end)
    local foot = goal and "" or L.legendRare[entry.r]
    if not goal and entry.level then foot = L.legendLevel:format(entry.level) .. "  ·  " .. foot end
    self.foot:SetText(foot)
    self.foot:SetTextColor(0.42, 0.24, 0.10)
    self.crest:SetTexture(Skin.Texture(theme, "windowCrest"))
    self.crested = Skin.Texture(theme, "windowCrest") ~= nil
    self.edge:Paint(Skin.Texture(theme, "windowWrap"))
    local r, g, b = Skin.Color(theme, "accent")
    local light = goal and 0.55 or 1
    self.back:SetVertexColor((0.34 + 0.40 * r) * light, (0.32 + 0.38 * g) * light, (0.30 + 0.38 * b) * light)
    self:Turn(self.turn)
end

-- Everything keeps its height and gets narrower toward the middle, as a card that turns.
function Card:Turn(turn)
    self.turn = turn
    local frame, wide = self.frame, math.max(0.02, math.abs(turn))
    local goal = self.entry and self.entry.goal
    local front = turn > 0 and not goal
    local function Fit(texture, half, top, bottom, shown)
        texture:ClearAllPoints()
        texture:SetPoint("TOPLEFT", frame, "TOP", -half * wide, -top)
        texture:SetSize(2 * half * wide, bottom - top)
        texture:SetShown(shown and true or false)
    end
    local half = WIDTH / 2 - IN
    Fit(self.picture, half, IN, SPLIT, front)
    Fit(self.shade, half, IN, SPLIT, front and self.signOn)
    Fit(self.paper, half, SPLIT, HEIGHT - IN, front)
    Fit(self.back, half, IN, HEIGHT - IN, not front)
    Fit(self.crest, 42, HEIGHT / 2 - 42, HEIGHT / 2 + 42, turn <= 0 and self.crested)
    Fit(self.border, WIDTH / 2 + 5, -15, HEIGHT + 15, front) -- its picture shows a little more than the card
    self.edge:Fit(WIDTH, HEIGHT, 1, wide)
    self.picture:SetTexCoord(self.from or 0, (self.from or 0) + 0.6, 0.02, 0.98)
    self.paper:SetTexCoord(0.16, 0.84, 0.3, 0.68)
    self.back:SetTexCoord(0, 0.66, 0, 0.96)
    local size = (self.signSize or 92) / 2
    Fit(self.sign, size, MIDDLE - size, MIDDLE + size, front and self.signOn)
    if self.half then self.sign:SetTexCoord(0, 0.5, 0, 1) else self.sign:SetTexCoord(0, 1, 0, 1) end
    local words = turn > 0.96
    for _, line in ipairs({ self.name, self.text, self.foot, self.mark }) do
        line:SetShown(words)
        line:ClearAllPoints()
    end
    self.name:SetPoint("CENTER", frame, "TOP", 0, -PLATE)
    self.name:SetWidth(WIDTH - 16)
    self.mark:SetPoint("CENTER", frame, "TOP", 0, -72)
    self.text:SetPoint("TOP", frame, "TOP", 0, goal and -114 or -TEXT)
    self.foot:SetPoint("BOTTOM", frame, "BOTTOM", 0, FOOT)
    self.foot:SetWidth(WIDTH - 24)
end

---------------------------------------------------------------------------
-- The new card
---------------------------------------------------------------------------

local COME, WAIT, FLIP, STAY, GO = 0.5, 0.35, 0.5, 4.2, 0.6
local SIZE, FROM = 1.25, 240      -- its size while the player plays, and how far from the right it comes
local PLACE = 0.66                -- its middle, as a part of the height of the screen
local PAUSE, OLD, LINE = 0.6, 300, 6

local queue, showing, clock = {}, nil, 0
local mover = Skin.NewMover({ key = "position", title = "Your Legend", width = WIDTH * SIZE, height = HEIGHT * SIZE, x = 0.5, y = PLACE,
    arrange = function(anchor)
        local root = Cards.root
        if not root then return false end
        root:ClearAllPoints()
        if anchor then root:SetPoint("CENTER", anchor, "CENTER", 0, 0) else root:SetPoint("CENTER", UIParent, "BOTTOM", 0, UIParent:GetHeight() * PLACE) end
        return false
    end })

local function smooth(t) t = math.max(0, math.min(1, t)) return t * t * (3 - 2 * t) end

local function Move(card, x, y, size)
    card.frame:SetScale(size)
    card.frame:ClearAllPoints()
    card.frame:SetPoint("CENTER", Cards.root, "CENTER", x / size, y / size)
end

-- From the card to the book beside the menu, or a little down when its button is switched off
local function Way()
    local root, button = Cards.root, ns.LegendButton and ns.LegendButton.root
    if button and button:IsShown() and button.GetCenter and root.GetCenter then
        local x, y = button:GetCenter()
        local a, b = root:GetCenter()
        local own, its = root:GetEffectiveScale(), button:GetEffectiveScale()
        if type(x) == "number" and type(y) == "number" and type(a) == "number" and type(b) == "number" and type(own) == "number" and type(its) == "number" then
            return x * its / own - a, y * its / own - b, 0.12
        end
    end
    return 0, -60, 0.8
end

local function Step(_, passed)
    clock = clock + passed
    local card, time = Cards.new, clock
    local out = COME + WAIT + FLIP + STAY
    if showing.over and time < out then time = out clock = out end
    if time < COME then
        Cards.root:SetAlpha(smooth(time / COME))
        Move(card, FROM * (1 - smooth(time / COME)), 0, SIZE)
    elseif time < COME + WAIT + FLIP then
        Cards.root:SetAlpha(1)
        Move(card, 0, 0, SIZE)
        card:Turn(math.max(-1, math.min(1, -math.cos(math.pi * smooth((time - COME - WAIT) / FLIP)))))
    elseif time < out then
        if card.turn ~= 1 then card:Turn(1) end
        if card.frame.IsMouseOver and card.frame:IsMouseOver() then clock = math.min(clock, out - 1) end -- it waits while it is read
    elseif time < out + GO then
        local gone = smooth((time - out) / GO)
        if not showing.way then showing.way = { Way() } end
        local x, y, small = showing.way[1], showing.way[2], showing.way[3]
        Cards.root:SetAlpha(1 - smooth(gone * 2 - 1))
        Move(card, x * gone, y * gone, SIZE * (1 - (1 - small) * gone))
    else
        Cards.root:Hide()
        showing = nil
        C_Timer.After(PAUSE, function() ns:Try("legend.card", Cards.Next, Cards) end)
    end
end

local function Fighting() return InCombatLockdown() or Skin.Read(UnitAffectingCombat, "player") == true end

function Cards:Create()
    local root = CreateFrame("Frame", nil, UIParent)
    self.root = root
    root:Hide()
    root:SetSize(WIDTH * SIZE, HEIGHT * SIZE)
    root:SetFrameStrata("HIGH")
    self.new = Cards.New(root)
    self.new.frame:SetPoint("CENTER", root, "CENTER", 0, 0)
    self.new.frame:SetScript("OnClick", function()
        local entry = showing and showing.card
        if not entry then return end
        showing.over = true
        ns.Legend:Open(entry)
    end)
    root:SetScript("OnUpdate", function(frame, passed) if not ns:Try("legend.card", Step, frame, passed) then root:Hide() end end)
end

function Cards:Next()
    if showing or #queue == 0 or not ns.Legend.on or Fighting() then return end
    local item
    repeat item = table.remove(queue, 1) until not item or GetTime() - item.at < OLD
    if not item then return end
    if not self.root then self:Create() end
    showing, clock = item, 0
    self.root:SetScale(ns.Legend.scale or 1)
    mover:Arrange()
    if not mover:Placed() then mover.arrange() end
    self.new.turn = ns.Legend.db.motion and -1 or 1
    if not ns.Legend.db.motion then clock = COME + WAIT + FLIP end
    self.new:Set(item.card, ns.Legend.theme)
    Move(self.new, 0, 0, SIZE)
    self.root:SetAlpha(ns.Legend.db.motion and 0 or 1)
    self.root:Show()
end

function Cards:Show(card)
    for i = #queue, 1, -1 do if queue[i].card == card then table.remove(queue, i) end end
    if #queue >= LINE then table.remove(queue, 1) end
    queue[#queue + 1] = { card = card, at = GetTime() }
    self:Next()
end

function Cards:Showing() return showing and showing.card end

function Cards:Paint()
    if showing and self.new then self.new:Set(showing.card, ns.Legend.theme) end
    if ns.Legend.db then ns:RunOutOfCombat("legend.mover", function() mover:Update(ns.Legend.db, ns.Legend.on) end) end
end

function Cards:Update(db, on)
    if not on then
        queue, showing = {}, nil
        if self.root then self.root:Hide() end
    end
    ns:RunOutOfCombat("legend.mover", function() mover:Update(db, on) end)
end

function Cards:Example()
    if not ns.Legend.on then return ns:Report(L.legendOff) end
    local rare = (self.example or 0) % 4 + 1
    self.example = rare
    queue, showing = {}, nil
    local level = ({ 10, 20, 40, 60 })[rare]
    self:Show({ id = "example", kind = "level", n = level, level = level, r = rare })
end

local watch = CreateFrame("Frame")
watch:RegisterEvent("PLAYER_REGEN_ENABLED")
watch:SetScript("OnEvent", function() if #queue > 0 then C_Timer.After(PAUSE, function() ns:Try("legend.card", Cards.Next, Cards) end) end end)

table.insert(ns.Legend.actions, { title = "Your Legend", label = L.legendExample, run = function() Cards:Example() end })
mover:Actions(ns.Legend.actions)
