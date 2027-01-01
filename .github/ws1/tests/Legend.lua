-- The book "Your Legend": what is written down, each card once, never in a fight, and every page of it can be opened.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local NAMES = [[CreateFrame UIParent C_Timer InCombatLockdown UnitAffectingCombat GetTime GetServerTime C_QuestLog C_Map UnitLevel UnitOnTaxi GetRealZoneText IsInInstance
    GetInstanceInfo UnitHealth UnitHealthMax UnitIsDeadOrGhost GetMoney SOUNDKIT PlaySound UISpecialFrames]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] end
for name in ([[SetMovable SetClampedToScreen StartMoving StopMovingOrSizing RegisterForDrag SetWordWrap SetJustifyH SetJustifyV SetShadowColor SetSpacing EnableMouseWheel]]):gmatch("%S+") do object[name] = function() end end
function object:SetText(t) assert(type(t) == "string" and not t:find("%%[sd%%]"), tostring(t)) self.text = t end
function object:CreateFontString() return new(self, "text") end
function object:GetHeight() return self.h end
function object:GetWidth() return self.w end
function object:GetFont() return "font", 12 end
function object:SetFont(file, size) assert(file == "font" and size >= 8) self.size = size end
function object:SetRotation(r) self.turned = r end
function object:GetStringWidth() return #(self.text or "") * (self.size or 12) * .5 end
function object:GetStringHeight() return math.max(1, math.ceil(self:GetStringWidth() / math.max(1, self.w or 1e9))) * (self.size or 12) * 1.2 end
function object:GetCenter() return 800, 300 end
function object:GetEffectiveScale() return 1 end
for _, name in ipairs({ "SetNormalTexture", "SetPushedTexture", "SetDisabledTexture", "SetHighlightTexture" }) do object[name] = function() end end
function object:SetWidth(w) self.w = w end
function object:SetEnabled(v) self.enabled = v end
function object:IsMouseOver() return false end
function object:SetScale(v) assert(v > 0) self.scale = v end
function object:SetColorTexture() end
function object:SetTexture(path) if type(path) == "string" and path:find("Media\\Legend") then self.path = path assert(io.open(path:gsub("Interface\\AddOns\\", ""):gsub("\\", "/"), "rb"), path):close() else self.path = path end end
local combat, now, timers, made, said = false, 100, {}, {}, 0
CreateFrame = function(kind, name, parent) local f = new(parent, kind) f.name = name made[#made + 1] = f return f end
UIParent = new(nil, "Frame") UIParent:SetSize(1600, 900)
UISpecialFrames = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end, NewTicker = function() return { Cancel = function() end } end }
local function flush() for _ = 1, 5 do local n = #timers for _ = 1, n do table.remove(timers, 1)() end end end
InCombatLockdown = function() return combat end
UnitAffectingCombat = function() return combat end
GetTime = function() return now end
GetServerTime = function() return 5000 + now end
local level, map, zone, inside, health, money, dead, taxi = 24, 1, "Dämmerwald", nil, 100, 125000, false, false
UnitLevel = function() return level end
UnitOnTaxi = function() return taxi end
GetRealZoneText = function() return zone end
IsInInstance = function() return inside ~= nil, inside and inside[2] or "none" end
GetInstanceInfo = function() return inside[1], inside[2], 1, "", 5, 0, false, inside[3] end
UnitHealth = function() return health end
UnitHealthMax = function() return 100 end
UnitIsDeadOrGhost = function() return dead end
GetMoney = function() return money end
C_Map = { GetBestMapForUnit = function() return map end }
local done = {}
for i = 1, 60 do done[i] = i end
C_QuestLog = { GetAllCompletedQuestIDs = function() return done end }
SOUNDKIT, PlaySound = { IG_ABILITY_PAGE_TURN = 1, IG_QUEST_LOG_OPEN = 2 }, function() end

local part
local theme = { name = "Raven", colors = { primary = {.1, .1, .1}, secondary = {.2, .2, .2}, accent = {.5, .1, .1}, glow = {.6, .2, .2}, text = {1, 1, 1} }, textures = { frameBorder = "f", windowCrest = "c", windowWrap = "w", barCaps = "b" } }
local runs = { { id = 36, name = "Todesminen", last = "VanCleef", killed = 6, all = 6, own = 0, group = 0, began = 50 }, { id = 36, name = "Todesminen", last = "x", killed = 2, all = 6, own = 1, group = 0, began = 60 } }
local ns = { character = {}, Neutral = {}, Say = function(text) return text end, Components = { Register = function(_, it) part = it end }, RunOutOfCombat = function(_, _, fn) fn() end,
    Try = function(_, _, fn, ...) fn(...) return true end, Report = function() said = said + 1 end, Readable = function(_, v) return not rawequal(v, c.secret) end,
    Themes = { GetActive = function() return theme, "ROGUE", "SUBTLETY" end }, Plaque = { New = function(root) return { frame = new(root), Paint = function() end, SetShown = function() end } end },
    WorldMap = { Name = function(_, id) return ({ "Duskwood", "Westfall", "Nowhere", "Elwynn Forest" })[id] end }, Runs = { List = function() return runs end },
    Battle = { MAPS = { { title = "Arathi Basin" }, { title = "Warsong Gulch" } } } }
assert(loadfile("PythonUI/Core/Locale.lua"))("PythonUI", ns)
for _, file in ipairs({ "Skins/Util", "Skins/Movers", "Skins/LegendData", "Skins/Legend", "Skins/LegendCard", "Skins/LegendBook", "Skins/LegendButton" }) do assert(loadfile("PythonUI/" .. file .. ".lua"))("PythonUI", ns) end
local db, Legend, Card, Book = {}, ns.Legend, ns.LegendCard, ns.LegendBook
for _, option in ipairs(part.options) do assert(part.defaults[option.key] ~= nil, option.key) end
for k, v in pairs(part.defaults) do db[k] = v end
part:OnInitialize(db) part:SetScale(1) part:SetEnabled(true) part:ApplyTheme(theme)
local watch
for _, f in ipairs(made) do if f.events.QUEST_TURNED_IN then watch = f end end
local function on(event, ...) watch.scripts.OnEvent(watch, event, ...) end
local function has(id) return Legend:Card(id) end
local function play(seconds) for _ = 1, seconds * 20 do if Card.root and Card.root.shown then Card.root.scripts.OnUpdate(Card.root, .05) end flush() end end
local function read(seconds) for _ = 1, seconds * 20 do Book.root.scripts.OnUpdate(Book.root, .05) end end

-- A character who has come a long way finds the way so far in the book, and nothing pops up for it.
on("PLAYER_ENTERING_WORLD") flush()
local book = ns.character.legend
assert(book.quests == 60 and has("level:10") and has("level:20") and not has("level:30") and has("quests:50") and not has("quests:100") and has("gold:10") and not has("gold:100"))
assert(has("enter:D36") and has("boss:D36") and has("clear:D36") and has("flawless:D36") and #book.order == 2)
assert(book.chapters.Duskwood.name == zone and book.chapters.Duskwood.level == 24 and has("arrive:Duskwood") and not Card.root)
local count = #book.cards
on("ZONE_CHANGED_NEW_AREA") assert(#book.cards == count)

-- Quests, time, and the card for them
for _ = 1, 5 do on("QUEST_TURNED_IN", 1) end
assert(has("friend:Duskwood") and book.chapters.Duskwood.quests == 5 and Card:Showing() == has("friend:Duskwood") and Card.root.shown)
play(2) assert(Card.new.turn == 1 and Card.new.text.text ~= "")
play(8) assert(not Card.root.shown)
now = now + 60 Legend:Clock() now = now + 500 Legend:Clock() -- a loading screen does not count
assert(book.chapters.Duskwood.seconds == 60)

-- Never in a fight; afterwards one after the other
combat = true on("PLAYER_LEVEL_UP", 30) on("PLAYER_LEVEL_UP", 31) on("PLAYER_LEVEL_UP", c.secret)
assert(has("level:30") and not Card.root.shown and Legend:Takes("level", 30) and not Legend:Takes("level", 31))
combat, health = false, 4
on("PLAYER_REGEN_ENABLED") Card:Next()
assert(has("close:").name == 4 and has("close:").r == 3 and Card:Showing() == has("level:30"))
play(7) assert(Card:Showing() == has("close:")) play(8)
health = 9 on("PLAYER_REGEN_ENABLED") assert(has("close:").name == 4)
health = 1 on("PLAYER_REGEN_ENABLED") assert(has("close:").name == 1 and has("close:").r == 4) play(8)
health, dead = c.secret, c.secret on("PLAYER_REGEN_ENABLED") health, dead = 100, false
on("PLAYER_DEAD") map = 2 on("ZONE_CHANGED_NEW_AREA") on("PLAYER_DEAD") assert(book.deaths == 2 and has("fall:").chapter == "Duskwood") play(8)
map = 3 on("ZONE_CHANGED_NEW_AREA") assert(Legend.here == nil) on("QUEST_TURNED_IN", 1)
taxi, map = true, 4 on("ZONE_CHANGED_NEW_AREA") assert(not book.chapters["Elwynn Forest"]) taxi = false

-- A dungeon, a battleground, a new one without a story
inside = { "Gnomeregan", "party", 90 } on("ZONE_CHANGED_NEW_AREA")
assert(Legend.here == "D90" and Legend:Takes("boss"))
on("ENCOUNTER_END", 1, "Grubbis", 1, 5, 0) assert(not has("boss:D90"))
on("ENCOUNTER_END", 1, c.secret, 1, 5, 1) on("ENCOUNTER_END", 1, "Grubbis", 1, 5, 1) assert(has("boss:D90").name == "Grubbis")
now = now + 60 assert(not Legend:Takes("boss")) -- the second boss has the banner
Legend:Cleared({ id = 90, own = 0, group = 2 }) assert(has("clear:D90") and not has("flawless:D90"))
inside = { "Secret Cellar", "party", 9999 } on("ZONE_CHANGED_NEW_AREA") assert(Legend.here == "D9999")
inside = { "Arathi Basin", "pvp", 529 } on("ZONE_CHANGED_NEW_AREA") assert(Legend.here == nil)
assert(Legend:Victory("Arathi Basin") and not Legend:Victory("Arathi Basin") and Legend:Rank(6))
inside = nil
assert(Legend:Item(7, "Krol Blade", 4, "icon") and not Legend:Item(7, "Krol Blade", 4, "icon"))
for id = 100, 200 do Legend:Item(id, "Thing", 4, "icon") end
local items = 0 for _, card in ipairs(book.cards) do if card.kind == "item" then items = items + 1 end end
assert(items == 90)
money = 20000000 on("PLAYER_MONEY") assert(has("gold:1000").r == 4)
play(90)

-- The book: every page, every card, forward and back, with and without movement
for _, motion in ipairs({ true, false }) do
    db.motion = motion part:ApplyTheme(theme)
    Legend:Open()
    assert(Book.root.shown and Book.pages[Book.at].section == "path" and #Book.pages > 20)
    for i = 1, #Book.pages + 1 do
        Book:Go(i) read(.9)
        local page = Book.pages[Book.at]
        assert(Book.title.text ~= "" and (Book.story.text ~= "" or Book.lead.text ~= "") and #Book.cards == 6 and Book.at == math.min(i, #Book.pages) and not Book.leaf.shown, page.section)
        for _, card in ipairs(Book.cards) do if card.frame.shown then assert(card.entry.goal or card.entry.seen or card.turn == -1) end end
    end
    for _, card in pairs(Book.tabs) do card.scripts.OnClick() read(.2) end -- faster than a page turns
    Book.root:Hide() assert(not Book.turning)
end
db.motion = true
Legend:Open(has("gold:1000")) assert(has("gold:1000").seen and Book.at == Book:Holds(has("gold:1000"))) read(1)
local fresh
for _, card in ipairs(Book.cards) do if card.frame.shown and card.entry and not card.entry.goal and not card.entry.seen then fresh = card end end
Book.root.scripts.OnMouseWheel(nil, 1) read(1)
for _, card in ipairs(Book.cards) do if card.frame.shown and card.turn == -1 then fresh = card end end
assert(fresh) fresh.frame.scripts.OnClick() read(1) assert(fresh.turn == 1 and fresh.entry.seen)
Book.large:Hide() fresh.frame.scripts.OnClick() assert(Book.large.shown) Book.large.scripts.OnClick() assert(not Book.large.shown)
-- New cards: five at a time, each turned over by the player, then into the book and the next five
local unseen, rounds = Legend:Unseen(), 0
assert(unseen > 5 and Book.all.shown)
Book:Deal()
while Book.table.shown do
    rounds = rounds + 1
    local stage = Book.table
    Book:Uncover(stage.hand[1]) assert(stage.hand[1].turn == -1) -- still on the way
    read(1.2) assert(stage.count == math.min(5, unseen) and not stage.put.shown)
    for i = 1, stage.count do stage.hand[i].frame.scripts.OnClick() read(.2) end
    read(1.2) unseen = unseen - stage.count
    assert(stage.put.shown and Legend:Unseen() == unseen and stage.hand[1].turn == 1)
    stage.put:Hide() Book:Put() read(1)
end
assert(rounds > 1 and Legend:Unseen() == 0 and not Book.all.shown)
local at = Book.at on("PLAYER_LEVEL_UP", 40) assert(Book.at == at and Legend:Unseen() == 1)
Book:Toggle() assert(not Book.root.shown) play(8)

-- The button beside the menu of the game: a click opens and closes the book, the number tells of new cards
local knob = ns.LegendButton.root
assert(knob.shown and knob.count.text == "1" and knob.book.path:find("SignQuests"))
knob.scripts.OnClick() assert(Book.root.shown) knob.scripts.OnClick() assert(not Book.root.shown)
db.motion = false Legend:Open() Book:Deal() Book:Uncover(Book.table.hand[1]) assert(Book.table.put.shown) Book:Put() db.motion = true assert(not Book.table.shown and knob.count.text == "") Book.root:Hide()
db.button = false part:SetEnabled(true) assert(not knob.shown) db.button = true part:SetEnabled(true) assert(knob.shown)

-- Every kind of card has its words, and every step is rare to its own degree
for kind, rule in pairs(ns.LegendData.cards) do
    for n in pairs(rule.at or { [1] = 1 }) do
        Card.new:Set({ id = kind, kind = kind, n = n, chapter = "Duskwood", name = kind == "close" and 3 or "A name", level = 9, r = rule.at and rule.at[n] or rule.r }, theme)
        if rule.goal then Card.new:Set({ kind = kind, n = n, goal = true, r = 1 }, theme, true) end
    end
end
for _ = 1, 5 do Card:Example() play(1) end

-- Broken data is thrown away, switched off is silent
ns.character.legend = { cards = { 5, { id = "x", kind = "nothing", r = 1 }, { id = "level:10", kind = "level", n = 10, r = 1 } }, order = { "Duskwood", "Gone" }, chapters = { Duskwood = { kind = "land", name = "Duskwood", quests = "many" } }, quests = false }
local clean = Legend:Book() assert(#clean.cards == 1 and #clean.order == 1 and clean.quests == 0 and clean.chapters.Duskwood.quests == 0)
Legend:Open() Book.root:Hide()
db.cards = false assert(not Legend:Takes("level", 50) and not Legend:Item(900, "x", 5, "i") and has("item:900").r == 4)
part:SetEnabled(false) local quiet = #clean.cards Legend:Item(901, "x", 5, "i") Legend:Victory("y") assert(#clean.cards == quiet and not Legend:Takes("boss"))
assert(not knob.shown) Legend:Open() Card:Example() assert(said == 2 and not Book.root.shown and next(watch.events) == nil)
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
