-- The match summary: numbers, places in the team, secret values, when it opens and closes, its place on the screen.
local c, ns = ...
local names = { "CreateFrame", "C_PvP", "GetNumBattlefieldScores", "GetBattlefieldArenaFaction", "GetServerTime", "GetTime", "UIParent", "print" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
local list, winner = {}, 1
GetNumBattlefieldScores = function() return #list end
GetBattlefieldArenaFaction = function() return 1 end
GetServerTime = function() return 7 end
GetTime = function() return 1000 end
C_PvP = { GetActiveMatchWinner = function() return winner end, GetActiveMatchDuration = function() return 1104 end, IsMatchComplete = function() return false end,
    GetScoreInfo = function(i) return list[i] end,
    GetScoreInfoByPlayerGuid = function(guid) for _, info in ipairs(list) do if info.guid == guid then return info end end end }
local said
print = function(_, text) said = text end
local make = CreateFrame
local rect
local function child(parent)
    local f = make()
    f.parent = parent
    f.CreateFontString, f.CreateTexture = child, child
    f.GetRect = function() return unpack(rect or { 0, 0, 1, 1 }) end
    return f
end
CreateFrame = function(_, _, parent) return child(parent) end
UIParent = child()
UIParent.GetSize = function() return 1000, 800 end
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local S, H, L = ns.MatchSummary, ns.HonorTracker, ns.L
local entry = ns.Components.byID.matchSummary
for _, option in ipairs(S.options) do assert(S.defaults[option.key] ~= nil, option.key) end

local function player(guid, faction, kills, damage, healing, more)
    local info = { guid = guid, faction = faction, honorableKills = kills, deaths = 4, honorGained = 486, damageDone = damage, healingDone = healing }
    for key, value in pairs(more or {}) do info[key] = value end
    return info
end
local function finish()
    ns.Battle.map = ns.Battle.MAPS[529]
    H:Enter(ns.Battle.map)
    H:Note(8)
end
local function value(key) return S.cells[key].value.text end
local function place(key) return S.cells[key].place.text end

-- The other side does not count. Equal numbers share a place, and nobody has a place for nothing.
list = { player("a", 1, 40, 60000, 0), player("b", 0, 99, 999999, 999999), player(c.guid, 1, 31, 48300, 0), player("d", 1, 31, 1000, 5) }
finish()
assert(S.root.shown and S.heading.text == "Victory  ·  Arathi Basin  ·  18:24", S.heading.text)
assert(value("honor") == "486" and value("kills") == "31" and value("deaths") == "4" and value("damage") == "48.3k" and value("healing") == "0", value("damage"))
assert(place("kills") == "#2 of 3" and place("damage") == "#2 of 3" and place("healing") == "" and place("honor") == "" and place("deaths") == "")
assert(#H:Matches() == 1)

-- It closes by its button, stays closed for this match, and goes when the player leaves.
S.close.scripts.OnClick() assert(not S.root.shown)
H:Note(8) assert(not S.root.shown and #H:Matches() == 1)
winner = 0 finish() assert(S.root.shown and S.heading.text:find("Defeat", 1, true))
ns.Battle.map = nil H:Enter(nil) assert(not S.root.shown)
winner = 255 finish() assert(S.heading.text:find("Draw", 1, true))

-- Secret or missing numbers: dashes instead of values, no place that could be wrong, no panel without numbers at all
list[3].damageDone, list[1].honorableKills = c.secret, c.secret
finish() assert(value("damage") == "--" and place("damage") == "" and place("kills") == "" and value("kills") == "31")
list = { player(c.guid, 1, 1, 1234567, 999960) } finish()
assert(value("damage") == "1.2M" and value("healing") == "1.0M" and place("damage") == "#1 of 1")
list = { player(c.guid, 1, 1, 9999, 10000), player("x", 1, c.secret, c.secret, c.secret, { guid = c.secret, faction = c.secret }) } finish()
assert(value("damage") == "9,999" and value("healing") == "10.0k" and place("damage") == "#1 of 1")
-- The player looks at the other side only: no own line on the list
local mine = list[1]
C_PvP.GetScoreInfoByPlayerGuid = function() return mine end
list = { player("b", 0, 1, 1, 1) } finish() assert(S.root.shown and place("damage") == "" and S.root.h == 80)
S:Close()
mine = nil finish() assert(not S.root.shown)
mine = { honorableKills = c.secret } finish() assert(not S.root.shown)
C_PvP.GetScoreInfo, GetNumBattlefieldScores = nil, nil
mine = player(c.guid, 1, 3, 4, 5) finish() assert(S.root.shown and place("kills") == "")

-- Settings, the example, moving it
ns.Battle.map = nil H:Enter(nil)
for _, action in ipairs(S.actions) do assert(action.label and action.title == S.title) end
S.actions[1].run() assert(S.root.shown and place("damage") == "#2 of 15" and S.cells.damage.place.shown ~= false)
ns.Components:Set("matchSummary", "places", false) c:flush() S:Draw() assert(S.cells.damage.place.shown == false)
ns.Components:Set("matchSummary", "places", true) c:flush() S:Draw()
S.root.StartMoving, S.root.StopMovingOrSizing = function() end, function() end
rect = { 100, 500, 520, 100 }
S.root.scripts.OnDragStart() S.root.scripts.OnDragStop()
local db = entry.db
assert(math.abs(db.place.x - .36) < .001 and math.abs(db.place.y - .25) < .001)
rect = { c.secret, c.secret, 1, 1 } S.root.scripts.OnDragStart() S:FinishDrag() assert(math.abs(db.place.x - .36) < .001)
S.actions[2].run() assert(db.place == nil)
db.place = { x = "a" } S:Draw() db.place = 5 S:Draw() db.place = nil
ns.Components:Set("matchSummary", "locked", true) S.root.scripts.OnDragStart() assert(not S.dragging)
S:SetScale(1.5) S:SetScale(1)
ns.Components:Set("matchSummary", "enabled", false) c:flush() assert(not S.root.shown)
finish() assert(not S.root.shown)
said = nil S:Example() assert(not S.root.shown and said and said:find("Match Summary", 1, true))
ns.Battle.map = nil

-- With the art of a specialization, by the real panel
ns.Components:Set("matchSummary", "enabled", true)
local painted, art
ns.Plaque = { New = function(parent, style)
    assert(parent and style.keep)
    return { frame = child(parent), Paint = function(_, theme, options) painted = options assert(theme.textures.frameBorder) end, SetShown = function(_, on) art = on end }
end }
S.root = nil
S:ApplyTheme({ colors = { glow = { 1, 0, 0, 1 }, accent = { 1, 1, 1, 1 } }, textures = { frameBorder = "x" } })
S:Example() assert(painted and painted.smoke and painted.motion and painted.emblem and art and S.ground.shown == false)
S:ApplyTheme(ns.Neutral) assert(art == false and S.ground.shown)
S:Close()
for _, name in ipairs(names) do _G[name] = kept[name] end
