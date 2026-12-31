-- Quests in dungeons: which ones belong there, what each boss is needed for, the dungeon window, the plate below the
-- minimap, the map of the dungeon with its marks, the way to the world map and back, and the marks on OpenMap's page.
local c, ns = ...
local before = {}
for name, value in pairs(_G) do before[name] = value end
local L, W, Q, D, data = ns.L, ns.WorldMap, ns.DungeonQuests, ns.Dungeon, ns.QuestData
local said, now = {}, 100
print = function(_, text) said[#said + 1] = text end
GetTime = function() return now end

local made, base = {}, getmetatable(CreateFrame()).__index
local function child(parent)
    local f = CreateFrame()
    f.parent, made[#made + 1] = parent, f
    f.CreateTexture, f.CreateFontString = child, child
    f.IsShown = function(self) return self.shown ~= false end
    f.SetTexture = function(self, t) self.path = t if t == made.gone then return false end end
    f.SetTextColor = function(self, r, g, b) self.color = { r, g, b } end
    f.SetFrameLevel, f.GetFrameLevel = function(self, l) self.level = l end, function(self) return self.level or 1 end
    f.SetPoint = function(self, p, a, b, x, y) self.point = { p, a, b, x, y } return base.SetPoint(self, p, a, b, x, y) end
    f.IsVisible = function(self) while self do if self.shown == false then return false end self = self.parent end return true end
    f.GetChildren = function() end
    f.SetClipsChildren, f.SetGradient, f.Raise = function() end, function() end, function() end
    return f
end
local source = CreateFrame
CreateFrame = function(...) if select("#", ...) == 0 then return source() end return child((select(3, ...))) end
CreateColor = function(...) return { ... } end
UIParent.GetWidth, UIParent.GetHeight, UIParent.GetSize = function() return 1600 end, function() return 900 end, function() return 1600, 900 end
local lines = {}
GameTooltip = { SetOwner = function() lines = {} end, SetText = function(_, t) lines[1] = t end, AddLine = function(_, t) assert(type(t) == "string") lines[#lines + 1] = t end,
    Show = function() end, Hide = function() end }
local function tells(text) return table.concat(lines, "\n"):find(text, 1, true) ~= nil end

---------------------------------------------------------------------------
-- The quest log: the zone says little, the number or the boss says it
---------------------------------------------------------------------------
local function part(text, have, need, finished) return { text = text, numFulfilled = have, numRequired = need, finished = finished or have == need, type = "monster" } end
local log = {
    { title = "Stormwind City", isHeader = true },
    { title = "The Stockade Riots", questID = 391, parts = { part("Head of Bazil Thredd: 0/1", 0, 1) } },
    { title = "The Color of Blood", questID = 388, parts = { part("Red Wool Bandana: 7/10", 7, 10) } },
    { title = "Bring Me Hamhock", questID = 990001, parts = { part("Hamhock slain: 0/1", 0, 1) } },
    { title = "Elsewhere", questID = 990002, parts = { part("Boars: 1/8", 1, 8) } },
    { title = "The Stockade", isHeader = true },
    { title = "Quell the Uprising", questID = 387, ready = true, parts = { part("Defias Prisoner slain: 10/10", 10, 10) } },
    { title = "Wetlands", isHeader = true },
    { title = "Crocolisks", questID = 990003, parts = { part("Crocolisk: 1/8", 1, 8) } },
}
local function byID(id) for _, one in ipairs(log) do if one.questID == id then return one end end end
C_QuestLog = { GetNumQuestLogEntries = function() return #log end, GetInfo = function(i) return log[i] end, GetMaxNumQuestsCanAccept = function() return 25 end,
    GetQuestObjectives = function(id) return byID(id).parts end, IsComplete = function(id) return byID(id).ready or false end, ReadyForTurnIn = function() return false end,
    IsFailed = function() return false end, GetQuestWatchType = function() end, GetQuestsOnMap = function() return {} end, GetNextWaypoint = function() end }
local place, locks = nil, { { "Targorr the Dread" }, { "Kam Deepfury" }, { "Hamhock" }, { "Bazil Thredd" }, { "Dextren Ward" }, { "Somebody New" } }
GetInstanceInfo = function() if place then return place[1], "party", 1, "Normal", 5, 0, false, place[2], 5 end return "Outside", "none", 0, "", 0, 0, false, 0, 0 end
GetInstanceLockTimeRemaining = function() return 0, false, place and #locks or 0, 0 end
GetInstanceLockTimeRemainingEncounter = function(i) return locks[i][1], "", locks[i][2] or false, false end
GetServerTime = function() return 10000 end
UnitPosition, UnitFactionGroup = function() end, function() return "Alliance" end
c.level = 28

local map = child(UIParent)
WorldMapFrame = map
map.shown, map.id = false, 1453
map.GetFrameStrata, map.GetMapID, map.IsMaximized, map.GetPoint = function() return "HIGH" end, function() return map.id end, function() return false end, function() return "CENTER", UIParent, "CENTER", 0, 0 end
map.GetNumActivePinsByTemplate = function() return 0 end
local scroll, canvas = child(map), child(map)
map.ScrollContainer, map.GetCanvas = scroll, function() return canvas end
for f, b in pairs({ [map] = { 100, 800, 1000, 700 }, [scroll] = { 110, 750, 1002, 696 }, [canvas] = { 110, 750, 1002, 696 } }) do
    f.GetLeft, f.GetTop, f.GetWidth, f.GetHeight = function() return b[1] end, function() return b[2] end, function() return b[3] end, function() return b[4] end
end
C_Map = { GetBestMapForUnit = function() end, GetMapInfoAtPosition = function() end }

if not ns.Skin then ns.Skin = {} end
assert(loadfile("PythonUI/Skins/Util.lua"))("PythonUI", ns)
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI") c:event("PLAYER_LOGIN") c:flush()
local function go(name, id) place = name and { name, id } or nil D:Check(true) c:flush() end
local try = ns.Try ns.Try = function(self, what, fn, ...) local ok, e = pcall(fn, ...) if not ok then error(what .. ": " .. tostring(e), 0) end return true, e end
local function look() now = now + 1 for _ = 1, 3 do W.driver.scripts.OnUpdate(W.driver, 1) end c:flush() assert(#said == 0, said[1]) end
local function shown(path) local t = {} for _, f in ipairs(made) do if f.path == path and f.parent and f:IsVisible() then t[#t + 1] = f end end return t end
local function says(text, below)
    for _, f in ipairs(made) do
        if type(f.text) == "string" and f.text:find(text, 1, true) and f:IsVisible() then
            local up = f while up and up ~= below do up = up.parent end
            if not below or up then return f end
        end
    end
end
local function news() Q:Forget() end

assert(not Q:Next() and #Q:List(nil) == 0)
go("The Stockade", 34)
local list = Q:List(34, "The Stockade")
assert(#list == 4 and list[1].id == 391 and list[2].id == 388 and list[3].id == 990001 and list[4].id == 387 and list[4].done)
assert(list[1].bosses[1] == "Bazil Thredd" and list[3].bosses[1] == "Hamhock" and #list[2].bosses == 0)
assert(#Q:Needs(34, "The Stockade", "Bazil Thredd") == 1 and #Q:Needs(34, "The Stockade", "Kam Deepfury") == 0)
assert(#Q:Missing(34) == 1 and Q:Missing(34)[1].name == "Somebody New")
assert(#Q:List(2998, "Excavation Site: Wetlands") == 0) -- not the quests of the zone
assert(#Q:List(109, "Sunken Temple") == 0) log[8].title = "The Temple of Atal'Hakkar" news() assert(#Q:List(109, "Sunken Temple") == 1) log[8].title = "Wetlands" news()
-- The next goal: one after the other, what the player chose first, and nothing of a dead boss
local goal = Q:Next() assert(goal.text == "Head of Bazil Thredd" and not goal.need)
data.focus = 388 goal = Q:Next() assert(goal.text == "Red Wool Bandana" and goal.have == 7 and goal.need == 10) data.focus = nil
D:Pull(1, "Bazil Thredd") D:Fought(1, "Bazil Thredd", 1) assert(Q:Boss(34, "Bazil Thredd") == "killed" and Q:Next().text == "Red Wool Bandana")
log[2].parts[1].finished = true log[3].parts[1] = part("Red Wool Bandana: 10/10", 10, 10) news() assert(Q:Next().text:find("Hamhock") and #Q:Needs(34, "The Stockade", "Bazil Thredd") == 0)
log[2].parts[1].finished, log[3].parts[1] = false, part("Red Wool Bandana: 7/10", 7, 10) news()

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local window = ns.DungeonWindow
window:Draw()
assert(says(L.dungeonQuests, window.root) and says("The Color of Blood", window.root) and says("7/10", window.root) and says(L.dungeonQuestReady, window.root) and not says("Crocolisks") and not says("Elsewhere", window.root))
local function marked() local n = 0 for _, f in ipairs(shown("Interface\\GossipFrame\\AvailableQuestIcon")) do local up = f while up and up ~= window.root do up = up.parent end if up then n = n + 1 end end return n end
assert(marked() == 1) -- Hamhock; Bazil Thredd is dead
ns.Components:Set("dungeon", "quests", false) c:flush() window:Draw() assert(not says(L.dungeonQuests, window.root) and marked() == 0) ns.Components:Set("dungeon", "quests", true) c:flush()

---------------------------------------------------------------------------
-- The map
---------------------------------------------------------------------------
local DISC = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapStop.tga"
look() assert(not W.inside.root)
map.shown = true look()
local root = W.inside.root
assert(root.shown and W.covered and not (W.layer and W.layer.shown) and root.tiles[1].path == 455959 and root.page.w == 1002 and math.abs(root.page.h - 668) < .01)
assert(#shown(DISC) == 10 and not root.arrows[1].shown) -- three bosses with one place, two with several
-- The bandanas drop all over the dungeon: a dot for each group, one "!" with the name, nothing once they are complete.
local POINT, dots = "Interface\\AddOns\\PythonUI\\Media\\Shared\\MapDot.tga", 0
dots = #shown(POINT) assert(dots > 5)
local function pin(name) for _, p in ipairs(root.page.pins) do if p.shown ~= false and p.info.name == name then return p end end end
assert(math.abs(pin("Hamhock").point[4] - .782 * 1002) < .01 and math.abs(pin("Hamhock").point[5] + .457 * 668) < .01)
assert(pin("Hamhock").need.shown and not pin("Kam Deepfury").need.shown and pin("Bazil Thredd").check.shown and not pin("Bazil Thredd").need.shown)
pin("Hamhock").scripts.OnEnter() assert(tells("Bring Me Hamhock") and tells(L.dungeonNeeded))
assert(pin("Red Wool Bandana").need.shown and pin("Red Wool Bandana").label.shown) pin("Red Wool Bandana").scripts.OnEnter() assert(tells("7/10"))
log[3].ready = true news() look() assert(#shown(POINT) == 0 and not pin("Red Wool Bandana")) log[3].ready = nil news() look() assert(#shown(POINT) == dots)
-- A use place, who takes a quest back inside, and a quest whose place nobody knows
local own = ns.DungeonMaps[34] own.quests[990010], own.quests[990011], own.quests[990012], own.ends = { { "Place to use", 1, .3, .8 } }, {}, {}, { [990011] = { { "The Warden", 1, .7, .8 } } }
local size = #log
log[size + 1] = { title = "Use It", questID = 990010, parts = { part("Banner planted: 0/1", 0, 1) } }
log[size + 2] = { title = "Bring It Back", questID = 990011, ready = true, parts = { part("Letter: 1/1", 1, 1) } }
log[size + 3] = { title = "Nobody Knows", questID = 990012, parts = { part("Riddle solved: 0/1", 0, 1) } }
news() look()
assert(pin(L.dungeonUse).need.shown and pin("The Warden").need.path == "Interface\\GossipFrame\\ActiveQuestIcon") pin("The Warden").scripts.OnEnter() assert(tells(L.dungeonHandIn))
for _, quest in ipairs(Q:List(34, "The Stockade")) do assert((quest.nowhere == true) == (quest.id == 990012)) end
assert(says(L.dungeonNoSpot, W.card.root))
for i = 1, 3 do log[size + i], own.quests[990009 + i] = nil, nil end own.ends = nil news() look()
pin("Targorr the Dread").scripts.OnEnter() assert(tells(L.dungeonOneOf:format(4)))
pin("Bazil Thredd").scripts.OnEnter() assert(tells(L.dungeonKilledBoss))
assert(says("The Color of Blood", W.card.root) and says("Somebody New", W.card.root) and says(L.dungeonNoYou, W.card.root) and not says("Your way", W.card.root))
-- Nothing is made anew while nothing changes, news are shown at once.
local count = #made for _ = 1, 10 do look() end assert(#made == count)
log[4].parts[1].finished = true news() look() assert(not pin("Hamhock").need.shown) log[4].parts[1].finished = false news() look() assert(pin("Hamhock").need.shown)
-- To the world and back; another map of the game is the world, too; closed and opened again: the dungeon
root.world.scripts.OnClick() look() assert(not root.shown and root.back.shown and W.layer.shown and says("Your way", W.card.root))
root.back.scripts.OnClick() look() assert(root.shown and not root.back.shown and not W.layer.shown)
map.id = 1415 look() assert(not root.shown) map.shown = false look() map.shown, map.id = true, 1453 look() assert(root.shown)
-- The game has no map there at all: ours is shown, without a way to the world.
map.shown = false look() map.shown, map.id = true, nil look() assert(root.shown and not root.world.shown) map.shown = false look() map.shown, map.id = true, 1453 look()
ns.Components:Set("worldMap", "inside", false) c:flush() look() assert(not root.shown and W.layer.shown) ns.Components:Set("worldMap", "inside", true) c:flush() look() assert(root.shown)
c.combat = true look() assert(root.shown) c.combat = nil
-- Several floors
go("The Deadmines", 36) look() assert(root.shown and root.arrows[1].shown and root.tiles[1].path == 449591 and says("1 of 2"))
root.arrows[2].scripts.OnClick() look() assert(root.tiles[1].path == 449603 and pin("Edwin VanCleef") and not pin("Rhahk'Zor")) root.arrows[2].scripts.OnClick() look() assert(root.tiles[1].path == 449591)
-- A dungeon without a map in the game, and one whose picture is missing: the card alone tells it.
go("The Hall of Thanes", 3065) look() assert(not root.shown and says(L.dungeonBossList, W.card.root) and says("Hamhock", W.card.root))
made.gone = 449736 go("Ragefire Chasm", 389) look() assert(not root.shown and says(L.dungeonBossList, W.card.root)) made.gone = nil
go(nil) look() assert(not root.shown and not root.back.shown and W.layer.shown and says("Your way", W.card.root))
map.shown = false look()

---------------------------------------------------------------------------
-- OpenMap: our marks on its page, none twice, and the quests in its card
---------------------------------------------------------------------------
go("The Stockade", 34)
local ask
OpenMapAPI = { major = 1, version = 7, IsStitched = function() return true end, CanvasFromWorldPos = function() return .5, .5 end, RegisterMenuToggle = function() end, RefreshMenuToggles = function() end,
    RegisterDungeonSection = function(owner, fn) if owner == "PythonUIQuests" then ask = fn end end, RegisterCallback = function() end }
W:Connect()
local theirs = child(map) theirs.page = child(theirs) theirs.tiles = { child(theirs.page) }
OpenMapDungeonView = theirs
local wide = 1500
theirs.page.GetWidth, theirs.page.GetHeight, theirs.page.GetLeft, theirs.page.GetTop = function() return wide end, function() return wide * 2 / 3 end, function() return 50 end, function() return 1000 end
theirs.tiles[1].GetTexture = function() return 455959 end
local boss = child(theirs.page) boss.GetCenter = function() return 50 + .782 * wide + 3, 1000 - .457 * wide * 2 / 3 end theirs.bossPins = { boss }
map.shown = true look()
local host = W.inside.sources[2].host
assert(not root.shown and host.shown and host.parent == theirs.page)
local function on(name) for _, p in ipairs(host.pins) do if p.shown ~= false and p.info.name == name then return p end end end
assert(on("Hamhock").need.shown and not on("Hamhock").disc.shown and on("Kam Deepfury").disc.shown and math.abs(on("Kam Deepfury").point[4] - .692 * wide) < .01)
wide = 3000 look() assert(math.abs(on("Kam Deepfury").point[4] - .692 * 3000) < .01)
local title, rows = ask({ instances = { { name = "The Stockade" } } })
assert(title == L.dungeonQuests and table.concat(rows, "\n"):find("Red Wool Bandana  7/10", 1, true)) assert(ask({ instances = { { name = "Nowhere" } } }) == nil and ask(nil) == nil)
theirs.tiles[1].GetTexture = function() return 12 end look() assert(not host.shown) theirs.tiles[1].GetTexture = function() return c.secret end look() assert(not host.shown)
theirs.page, theirs.bossPins = nil, 5 look() OpenMapDungeonView = nil look()

-- Dungeon Journal lays its map over the world map: the same marks there, the "!" on its own icons, and our card beside it.
local dj = child(map) ForeverDungeonJournalFrame = dj
local art = child(dj) dj.dungeonMapArtHolder, dj.dungeonMapArtTiles = art, { child(art) }
art.GetWidth, art.GetHeight, art.GetLeft, art.GetTop = function() return 900 end, function() return 600 end, function() return 200 end, function() return 700 end
dj.dungeonMapArtTiles[1].GetTextureFileID = function() return 455959 end
local function icon(name, x, y) local f = child(art) f.bossName, f.GetCenter = name, function() return 200 + x * 900, 700 - y * 600 end return f end
local ham, ward = icon("Hamhock", .74, .5), icon("Dextren Ward", .21, .26) dj.dungeonMapBossMarkers = { ham, ward }
look() host = W.inside.sources[1].host
assert(host.shown and host.parent == art and not root.shown and not root.back.shown and says("The Color of Blood", W.card.root) and not says("Your way", W.card.root))
assert(on("Hamhock").need.shown and not on("Hamhock").disc.shown and on("Hamhock").point[4] == math.floor(.74 * 900 + .5) and on("Red Wool Bandana").need.shown)
for _, p in ipairs(host.pins) do assert(p.shown == false or p.info.name ~= "Dextren Ward" or not p.disc.shown) end
-- The check mark of a dead boss lies above its icon, too. The name of an icon decides, not what stands near it.
D:Pull(1, "Bazil Thredd") D:Fought(1, "Bazil Thredd", 1) look()
local bazil = own.bosses["Bazil Thredd"][1] local dead = icon("Bazil Thredd", bazil[2], bazil[3]) dj.dungeonMapBossMarkers = { ham, ward, dead } look()
assert(on("Bazil Thredd").check.shown and not on("Bazil Thredd").disc.shown and on("Bazil Thredd").level > host.level + 10)
local kam = icon("Kam Deepfury", .782, .457) dj.dungeonMapBossMarkers = { kam } look() -- another boss on the place of Hamhock
assert(on("Hamhock").need.shown and on("Hamhock").disc.shown and on("Kam Deepfury").point[4] == math.floor(.782 * 900 + .5) and not on("Kam Deepfury").disc.shown)
local odd = icon("Hamhock the Ogre", .782, .457) dj.dungeonMapBossMarkers = {} look() dj.dungeonMapBossMarkers = { odd } look() assert(on("Hamhock").need.shown and not on("Hamhock").disc.shown) -- a name that we do not know
dj.dungeonMapBossMarkers = { ham, ward } look()
ham.questBadge = child(ham) look() assert(not on("Hamhock").need.shown) -- it has a sign of its own
-- Its own copy of the picture: known by a boss that stands where we know it; a redrawn map stays without our marks.
local real = dj.dungeonMapArtTiles[1].GetTextureFileID
dj.dungeonMapArtTiles[1].GetTextureFileID = function() return 77 end look() assert(not host.shown) -- Hamhock stands elsewhere there
local stood = ham.GetCenter ham.GetCenter = function() return 200 + .782 * 900, 700 - .457 * 600 end look() assert(host.shown and on("Hamhock"))
ham.GetCenter, dj.dungeonMapArtTiles[1].GetTextureFileID = stood, real look() assert(host.shown)
OpenMapAPI = nil look() assert(host.shown and not root.shown)
dj.shown = false look() assert(root.shown) dj.dungeonMapArtHolder, dj.dungeonMapArtTiles, dj.dungeonMapBossMarkers = 5, 5, 5 look() ForeverDungeonJournalFrame = nil look()

for name in pairs(_G) do if before[name] == nil then _G[name] = nil end end
for name, value in pairs(before) do _G[name] = value end
