-- The last runs and the run summary: with and without a list of bosses, a ghost on the way back, a way out and in again,
-- best times, experience and gold, level 60, broken saved data, the panel and the page.
local c, ns = ...
local names = { "CreateFrame", "UIParent", "print", "GetInstanceInfo", "GetServerTime", "GetTime", "GetInstanceLockTimeRemaining",
    "GetInstanceLockTimeRemainingEncounter", "UnitExists", "UnitIsConnected", "UnitIsDeadOrGhost", "UnitGUID", "UnitCanAttack",
    "GetNumGroupMembers", "IsInRaid", "UnitXP", "UnitXPMax", "GetMoney" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
local time, place, locks, ghost, xp, money = 10000, nil, nil, false, 100, 5000
GetServerTime, GetTime = function() return time end, function() return time end
GetInstanceInfo = function() if place then return place[1], "party", 1, "Normal", 5, 0, false, place[2], 5 end return "Outside", "none", 0, "", 0, 0, false, 0, 0 end
GetInstanceLockTimeRemaining = function() return 0, false, locks and #locks or 0, 0 end
GetInstanceLockTimeRemainingEncounter = function(i) return locks[i][1], "", locks[i][2] or false, false end
UnitExists, UnitIsConnected = function(unit) return unit == "player" end, function() return true end
UnitIsDeadOrGhost = function() return ghost end
UnitGUID, UnitCanAttack = function() return c.guid end, function() return false end
GetNumGroupMembers, IsInRaid = function() return 1 end, function() return false end
UnitXP, UnitXPMax, GetMoney = function() return xp end, function() return 100000 end, function() return money end
local said
print = function(_, text, more) said = tostring(text) .. " " .. tostring(more) end
local make, rect = CreateFrame, nil
local function child(parent)
    local f = make()
    f.parent = parent
    f.CreateFontString, f.CreateTexture = child, child
    f.GetRect = function() return unpack(rect or { 0, 0, 1, 1 }) end
    return f
end
CreateFrame = function(_, _, parent) return child(parent) end
UIParent = child()
UIParent.GetSize, UIParent.GetHeight = function() return 1000, 800 end, function() return 800 end
PythonUIDB = nil
c.level = 20
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local D, R, S, L = ns.Dungeon, ns.Runs, ns.RunSummary, ns.L
local entry = ns.Components.byID.runSummary
for _, option in ipairs(S.options) do assert(S.defaults[option.key] ~= nil, option.key) end

-- Timers of a minute wait for their own turn
local timers, after = {}, C_Timer.After
C_Timer.After = function(seconds, fn) if seconds >= 3 then timers[#timers + 1] = fn else after(seconds, fn) end end
local function late() local all = timers timers = {} for _, fn in ipairs(all) do fn() end end
local gate, news, gains, money_, spirit = {}, nil, nil, nil, nil
for _, f in ipairs(c.made) do
    local w = f.watched or {}
    if w.ZONE_CHANGED_NEW_AREA and w.PLAYER_LOGOUT and not w.PLAYER_MONEY then gate[#gate + 1] = f end
    if w.PLAYER_XP_UPDATE and w.CHAT_MSG_COMBAT_XP_GAIN then gains = f end
    if w.PLAYER_MONEY and w.LOOT_OPENED then money_ = f end
    if w.PLAYER_UNGHOST and w.PLAYER_ALIVE and not w.UNIT_AURA then spirit = f end
end
assert(gains and money_ and spirit)
local function world(event) for _, f in ipairs(gate) do f.scripts.OnEvent(f, event) end end
local function go(where)
    place = where
    world("PLAYER_ENTERING_WORLD")
    c:flush()
    for _, f in ipairs(c.made) do if f.watched and f.watched.ENCOUNTER_START then news = f end end
    assert(not (said and said:find("dungeon", 1, true)), said)
end
local function pass(seconds) time = time + seconds news.scripts.OnUpdate(news, 1.1) end
local function kill(name, seconds)
    pass(seconds)
    news.scripts.OnEvent(news, "ENCOUNTER_START", nil, name)
    news.scripts.OnEvent(news, "ENCOUNTER_END", nil, name, 1, 5, 1)
end
local function earn(points, coins)
    xp, money = xp + points, money + coins
    gains.scripts.OnEvent(gains, "PLAYER_XP_UPDATE")
    money_.scripts.OnEvent(money_, "PLAYER_MONEY")
end
gains.scripts.OnEvent(gains, "PLAYER_ENTERING_WORLD") money_.scripts.OnEvent(money_, "PLAYER_ENTERING_WORLD")
local function open() return S.root ~= nil and S.root.shown ~= false end
local function value(key) return S.cells[key].value.text end
local function note(key) return S.cells[key].note.text end
local MINES, KEEP, ABBEY = { "The Deadmines", 36 }, { "Shadowfang Keep", 33 }, { "Scarlet Monastery", 189 }

-- No boss, no entry
go(MINES) pass(300) go(nil)
assert(not open() and #R:List() == 0)
time = time + 3600

-- Without a list: it opens on the way out
go(MINES)
earn(1000, 250)
kill("Rhahk'Zor", 600) kill("Sneed", 600)
assert(not open())
earn(200, 50) -- after the last boss
pass(300) go(nil)
assert(open() and S.heading.text == "The Deadmines  ·  " .. L.runOver, S.heading.text)
assert(value("time") == "20:00" and value("bosses") == "2" and value("deaths") == "0" and value("xp") == "1,200" and value("gold") == "3s", value("gold"))
assert(note("xp") == "3,600 an hour" and note("gold") == "9s an hour" and note("deaths") == "", note("gold"))
assert(S.foot.text == L.runFirst:format("Sneed") and #R:List() == 1)
late() assert(not open()) -- it leaves by itself

-- Back in and out: one entry, and nothing new to tell
time = time + 100 go(MINES) pass(10) go(nil)
assert(not open() and #R:List() == 1)
-- Back in for one more boss: the same entry, told again
go(MINES) assert(D.run.xp == 1200)
kill("Gilnid", 60) go(nil)
assert(open() and value("bosses") == "3" and #R:List() == 1 and R:List()[1].last == "Gilnid")
go(MINES) assert(not open()) -- it is over when the run goes on
go(nil) assert(not open())
time = time + 3600

-- With a list: it opens with the last boss, and the coins that follow are on it
locks = { { "Sneed" }, { "Edwin VanCleef" } }
go(MINES)
kill("Sneed", 1000)
assert(not open())
ghost = true pass(1) ghost = false pass(1)
kill("Edwin VanCleef", 500)
assert(open() and D.run.done and S.heading.text:find(L.runDone, 1, true) and value("bosses") == "2 of 2", value("bosses"))
earn(500, 12345) pass(1)
assert(value("xp") == "500" and value("gold") == "1g 23s" and value("deaths") == "1" and note("deaths") == "1 yours", value("gold"))
assert(R:List()[1].coins == 12345 and #R:List() == 2)
pass(1) go(nil)
assert(open()) late() assert(not open())
time = time + 3600
-- Faster and slower than before
go(MINES) kill("Sneed", 100) kill("Edwin VanCleef", 100)
assert(S.foot.text == L.runNew:format("Edwin VanCleef", "25:02"), S.foot.text)
S.close.scripts.OnClick() assert(not open()) pass(5) assert(not open())
go(nil) assert(not open()) -- the player has closed it
time = time + 3600
go(MINES) kill("Sneed", 900) kill("Edwin VanCleef", 100)
assert(S.foot.text == L.runBest:format("Edwin VanCleef", "3:20") and not R:IsBest(R:List()[1]) and R:IsBest(R:List()[2]))
go(KEEP) assert(not open()) -- the next dungeon at once
locks = nil go(nil) time = time + 3600

-- A boss that was dead before: listed, but no best time. An end of a fight that was missed: the list tells it.
locks = { { "Baron", true }, { "Fenrus" }, { "Arugal" } }
go(KEEP) assert(not open())
kill("Arugal", 10) assert(not open())
locks[2][2], locks[3][2] = true, true
for _ = 1, 10 do pass(1) end
assert(open() and value("bosses") == "3 of 3" and value("time") == "0:18" and S.foot.text == "" and S.root.h == 92, value("time"))
assert(R:List()[1].late and not R:Best(R:List()[1]))
locks = nil go(nil) late() time = time + 3600
-- A dungeon that is empty when the player comes
locks = { { "Baron", true } } go(KEEP) pass(1) go(nil) assert(not open()) locks = nil
time = time + 3600

-- Out as a ghost: nothing opens. Back inside: the run goes on. Alive at the graveyard: now it is over.
go(ABBEY) kill("Herod", 200)
ghost = true pass(1) go(nil) assert(not open())
spirit.scripts.OnEvent(spirit, "PLAYER_ALIVE") late() assert(not open())
ghost = false spirit.scripts.OnEvent(spirit, "PLAYER_UNGHOST") go(ABBEY) late() assert(not open() and D.run)
ghost = true pass(1) go(nil) ghost = false
spirit.scripts.OnEvent(spirit, "PLAYER_UNGHOST") late() assert(open() and value("deaths") == "2")
S:Close() late()
-- Straight into another dungeon: only the list knows
time = time + 3600
go(ABBEY) kill("Doan", 100) local number = #R:List() go(KEEP) assert(not open() and #R:List() == number + 1 and R:List()[1].last == "Doan")
go(nil)
-- Wings share a name, not a time
local herod, doan
for _, run in ipairs(R:List()) do if run.last == "Herod" then herod = run elseif run.last == "Doan" then doan = run end end
assert(R:IsBest(herod) and R:IsBest(doan))

-- At the logout, and never more than ten
time = time + 3600 go(ABBEY) kill("Loksey", 50) number = #R:List()
D.run.bosses[1].killed = 49 world("PLAYER_LOGOUT") assert(R:List()[1].seconds == 49)
go(nil) late()
for i = 1, 12 do time = time + 3600 go(MINES) kill("Boss " .. i, 60) go(nil) late() end
assert(#R:List() == 10 and R:List()[1].last == "Boss 12")

-- The page
local page = ns.XpPage
local function says(text)
    for _, f in ipairs(c.made) do if type(f.text) == "string" and f.shown ~= false and f.text:find(text, 1, true) then return true end end
    return false
end
ns.XpTracker:Redraw() assert(says(L.runList) and says("The Deadmines  1:00") and says("1 boss killed"))
c.level = 60 ns.XpTracker:Redraw() assert(says(L.runList))
time = time + 3600 go(KEEP) kill("Nandos", 61) go(nil)
assert(value("xp") == "--" and note("xp") == "" and says("Shadowfang Keep  1:01"))
c.level = 20 S:Close() late()

-- Broken saved data
for _, bad in ipairs({ 5, { 1, {}, { id = 1, name = "x" }, { id = 1, name = "x", last = "y", began = 1, seconds = "a", killed = 1, own = 0, group = 0 } } }) do
    ns.character.runs, ns.character.best = bad, 7
    assert(#R:List() == 0) ns.XpTracker:Redraw()
    time = time + 3600 go(MINES) D.run.xp, D.run.coins = "x", nil kill("Sneed", 60) go(nil)
    assert(open() and #R:List() == 1 and value("xp") == "--" and value("gold") == "--") late()
end
ns.character.best = { ["36:Sneed"] = { seconds = "x" } }
time = time + 3600 go(MINES) kill("Sneed", 60) go(nil) assert(S.foot.text == L.runFirst:format("Sneed")) late()

-- Neither is ever in a profile
local function holds(t, key) for k, v in pairs(t) do if k == key or type(v) == "table" and holds(v, key) then return true end end return false end
assert(not holds(ns.Profiles:Capture(), "runs") and not holds(ns.Profiles:Capture(), "coins"))

-- Settings, the example, moving it
for _, action in ipairs(S.actions) do assert(action.label and action.title == S.title) end
S.actions[1].run() assert(open() and value("bosses") == "7 of 7" and value("gold") == "63s 50c" and S.root.h == 106, value("gold"))
ns.Components:Set("runSummary", "best", false) c:flush() assert(S.root.h == 92 and S.foot.shown == false)
ns.Components:Set("runSummary", "hourly", false) c:flush() assert(note("xp") == "" and S.cells.deaths.note.shown ~= false)
ns.Components:Set("runSummary", "best", true) ns.Components:Set("runSummary", "hourly", true) c:flush()
S.root.StartMoving, S.root.StopMovingOrSizing = function() end, function() end
rect = { 100, 500, 520, 100 }
S.root.scripts.OnDragStart() S.root.scripts.OnDragStop()
local db = entry.db
assert(math.abs(db.place.x - .36) < .001 and math.abs(db.place.y - .25) < .001)
rect = { c.secret, c.secret, 1, 1 } S.root.scripts.OnDragStart() S:FinishDrag() assert(math.abs(db.place.x - .36) < .001)
S.actions[2].run() assert(db.place == nil)
db.place = { x = "a" } S:Draw() db.place = 5 S:Draw() db.place = nil
ns.Components:Set("runSummary", "locked", true) S.root.scripts.OnDragStart() assert(not S.dragging)
S:SetScale(1.5) S:SetScale(1)
go(MINES) assert(not open()) go(nil) -- a real dungeon ends the example
ns.Components:Set("runSummary", "enabled", false) c:flush()
time = time + 3600 go(MINES) kill("Sneed", 60) go(nil) assert(not open() and R:List()[1].began == time - 60)
said = nil S:Example() assert(not open() and said:find("Run Summary", 1, true)) said = nil

-- With the art of a specialization, by the real panel
ns.Components:Set("runSummary", "enabled", true)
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
C_Timer.After, c.level = after, 60
for _, name in ipairs(names) do _G[name] = kept[name] end
