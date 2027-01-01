-- The cards of the book "Your Legend" (Legend.lua): one card at any size, and the new one that turns over while the player plays.
--
--   local card = ns.LegendCard.New(parent)
--   card:Set(entry, theme)     entry: a card of the record, or a goal that is still missing
--   card:Turn(k)               1: its face, 0: from the side, -1: its back
local _, ns = ...
local L, Skin = ns.L, ns.Skin
local Data = ns.LegendData

local MEDIA = "Interface\\AddOns\\PythonUI\\Media\\Legend\\"
local WIDTH, HEIGHT = 176, 256
local HOLE = { x = 72.6, top = 12, bottom = 121 }     -- the picture, from the middle and from the top
local PLATE, TEXT, FOOT = 147, 164, 14                -- middle of the plate with the name, top of the text, bottom line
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

local function Line(parent, font)
    local line = parent:CreateFontString(nil, "OVERLAY", font)
    line:SetJustifyH("CENTER")
    return line
end

function Cards.New(parent)
    local frame = CreateFrame("Button", nil, parent)
    local self = setmetatable({ frame = frame, turn = 1 }, Card)
    frame:SetSize(WIDTH, HEIGHT)
    local function Layer(layer, sub)
        local texture = frame:CreateTexture(nil, layer, nil, sub)
        return texture
    end
    self.picture, self.shade = Layer("BACKGROUND", 0), Layer("BACKGROUND", 1)
    self.shade:SetColorTexture(0, 0, 0, 0.28)
    self.sign = Layer("BORDER", 0)
    self.border = Layer("ARTWORK", 0)
    self.back, self.crest = Layer("ARTWORK", 1), Layer("ARTWORK", 2)
    self.back:SetTexture(MEDIA .. "CardBack.blp")
    self.mark = Line(frame, "GameFontNormalHuge")
    self.name, self.text, self.foot = Line(frame, "GameFontNormal"), Line(frame, "GameFontHighlight"), Line(frame, "GameFontHighlightSmall")
    self.name:SetWordWrap(false)
    return self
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

function Card:Set(entry, theme, small)
    self.entry, self.small = entry, small
    local rule, goal = Data.cards[entry.kind], entry.goal
    local title, line
    if goal then
        local want = ns.Say(rule.goal)
        title, line = "?", want:find("%%d") and want:format(entry.n) or want:gsub("%%%%", "%%")
    else
        title, line = ns.Legend:Words(entry)
    end
    local tone = TONES[entry.r]
    self.border:SetTexture(MEDIA .. "Card" .. (goal and 1 or entry.r) .. ".blp")
    self.border:SetDesaturated(goal and true or false)
    self.border:SetVertexColor(goal and 0.55 or 1, goal and 0.55 or 1, goal and 0.55 or 1)
    self.picture:SetTexture(Cards.Picture(entry))
    self.picture:SetDesaturated(goal and true or false)
    self.picture:SetVertexColor(goal and 0.30 or 1, goal and 0.28 or 1, goal and 0.25 or 1)
    self.from = 0.02 + 0.36 * Chance(entry.kind .. tostring(entry.n) .. tostring(entry.chapter))
    -- What stands in front of it: a sign, the item, or for a level a piece of the player's own art
    local sign, art = rule.sign, entry.kind == "level" and Skin.Texture(theme, Data.levelArt[entry.n]) or nil
    self.half = art and (Data.levelArt[entry.n] == "barCaps" or Data.levelArt[entry.n] == "minimapFlanks") or false
    self.signSize = art and 104 or entry.icon and 58 or 78
    self.signOn = not goal and (art or entry.icon or sign) and true or false
    if self.signOn then self.sign:SetTexture(art or entry.icon or MEDIA .. "Sign" .. sign .. ".blp") end
    self.shaded = self.signOn
    self.name:SetText(goal and "" or title)
    self.name:SetTextColor(tone[1], tone[2], tone[3])
    self.mark:SetText(goal and "?" or "")
    self.mark:SetTextColor(0.62, 0.56, 0.46)
    self.text:SetText(small and not goal and "" or line)
    self.text:SetTextColor(goal and 0.72 or 0.94, goal and 0.68 or 0.92, goal and 0.6 or 0.88)
    local foot = goal and "" or L.legendRare[entry.r]
    if not goal and entry.level then foot = L.legendLevel:format(entry.level) .. "  ·  " .. foot end
    self.foot:SetText(foot)
    self.foot:SetTextColor(tone[1] * 0.8, tone[2] * 0.8, tone[3] * 0.8)
    self.crest:SetTexture(Skin.Texture(theme, "windowCrest"))
    self.crested = Skin.Texture(theme, "windowCrest") ~= nil
    local r, g, b = Skin.Color(theme, "accent")
    self.back:SetVertexColor(0.45 + 0.5 * r, 0.45 + 0.5 * g, 0.45 + 0.5 * b)
    self:Turn(self.turn)
end

-- Everything keeps its height and gets narrower toward the middle, as a card that turns.
function Card:Turn(turn)
    self.turn = turn
    local frame, scale, wide = self.frame, self.scale or 1, math.max(0.02, math.abs(turn))
    local front = turn > 0
    frame:SetSize(WIDTH * scale, HEIGHT * scale)
    local function Fit(texture, left, right, top, bottom, shown)
        texture:ClearAllPoints()
        texture:SetPoint("TOPLEFT", frame, "TOP", left * wide * scale, -top * scale)
        texture:SetSize((right - left) * wide * scale, (bottom - top) * scale)
        texture:SetShown(shown)
    end
    Fit(self.border, -WIDTH / 2 * 1.07, WIDTH / 2 * 1.07, -HEIGHT * 0.051, HEIGHT * 1.051, front)
    Fit(self.back, -WIDTH / 2 * 1.07, WIDTH / 2 * 1.07, -HEIGHT * 0.051, HEIGHT * 1.051, not front)
    Fit(self.crest, -40, 40, HEIGHT / 2 - 40, HEIGHT / 2 + 40, not front and self.crested or false)
    Fit(self.picture, -HOLE.x, HOLE.x, HOLE.top, HOLE.bottom + 12, front)
    Fit(self.shade, -HOLE.x, HOLE.x, HOLE.top, HOLE.bottom + 12, front and self.shaded or false)
    self.picture:SetTexCoord(self.from or 0, (self.from or 0) + 0.6, 0.02, 0.98)
    local size, middle = (self.signSize or 78) / 2, (HOLE.top + HOLE.bottom) / 2 + 2
    Fit(self.sign, -size, size, middle - size, middle + size, front and self.signOn or false)
    if self.half then self.sign:SetTexCoord(0, 0.5, 0, 1) else self.sign:SetTexCoord(0, 1, 0, 1) end
    local words = turn > 0.96
    local goal = self.entry and self.entry.goal
    for _, line in ipairs({ self.name, self.text, self.foot, self.mark }) do
        line:SetShown(words)
        line:ClearAllPoints()
    end
    self.name:SetPoint("CENTER", frame, "TOP", 0, -PLATE * scale)
    self.name:SetWidth((WIDTH - 26) * scale)
    self.mark:SetPoint("CENTER", frame, "TOP", 0, -middle * scale)
    self.text:SetPoint(self.small and "CENTER" or "TOP", frame, "TOP", 0, -(self.small and 198 or TEXT + 4) * scale)
    self.text:SetWidth((WIDTH - 40) * scale)
    self.foot:SetPoint("BOTTOM", frame, "BOTTOM", 0, (self.small and goal and FOOT or self.small and 44 or FOOT + 4) * scale)
    self.foot:SetWidth((WIDTH - 36) * scale)
end

function Card:SetScale(scale, fonts)
    self.scale = scale
    if fonts then for key, font in pairs(fonts) do self[key]:SetFontObject(font) end end
    self:Turn(self.turn)
end

---------------------------------------------------------------------------
-- The new card
---------------------------------------------------------------------------

local COME, WAIT, FLIP, STAY, GO = 0.45, 0.35, 0.5, 4.2, 0.6
local PLACE = 0.66                -- its middle, as a part of the height of the screen
local PAUSE, OLD, LINE = 0.6, 300, 6

local queue, showing, clock = {}, nil, 0
local mover = Skin.NewMover({ key = "position", title = "Your Legend", width = WIDTH, height = HEIGHT, x = 0.5, y = PLACE,
    arrange = function(anchor)
        local root = Cards.root
        if not root then return false end
        root:ClearAllPoints()
        if anchor then root:SetPoint("CENTER", anchor, "CENTER", 0, 0) else root:SetPoint("CENTER", UIParent, "BOTTOM", 0, UIParent:GetHeight() * PLACE) end
        return false
    end })

local function smooth(t) t = math.max(0, math.min(1, t)) return t * t * (3 - 2 * t) end

local function Step(_, passed)
    clock = clock + passed
    local card, time = Cards.new, clock
    local out = COME + WAIT + FLIP + STAY
    if showing.over and time < out then time = out clock = out end
    if time < COME then
        Cards.root:SetAlpha(smooth(time / COME))
        card.frame:SetPoint("CENTER", Cards.root, "CENTER", 0, -36 * (1 - smooth(time / COME)))
    elseif time < COME + WAIT + FLIP then
        Cards.root:SetAlpha(1)
        card.frame:SetPoint("CENTER", Cards.root, "CENTER", 0, 0)
        card:Turn(math.max(-1, math.min(1, -math.cos(math.pi * smooth((time - COME - WAIT) / FLIP)))))
    elseif time < out then
        if card.turn ~= 1 then card:Turn(1) end
        if card.frame.IsMouseOver and card.frame:IsMouseOver() then clock = math.min(clock, out - 1) end -- it waits while it is read
    elseif time < out + GO then
        local gone = smooth((time - out) / GO)
        Cards.root:SetAlpha(1 - gone)
        card.frame:SetPoint("CENTER", Cards.root, "CENTER", 0, -50 * gone)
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
    root:SetSize(WIDTH, HEIGHT)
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
