-- Honor per hour, kills, the PvP rank, and the list of the last battlegrounds.
local c, ns = ...
local names = { "GetTime", "GetPVPSessionStats", "C_MajorFactions", "C_PvP", "GetServerTime", "GetBattlefieldArenaFaction", "RequestBattlefieldScoreData", "print" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
local clock, kills, rank, score, asked = 1000, 5, { renownLevel = 3, renownReputationEarned = 1000, renownLevelThreshold = 4000, maxLevel = 14 }, nil, 0
GetTime = function() return clock end
GetPVPSessionStats = function() return kills, 0 end
C_MajorFactions = { GetMajorFactionProgressionInfo = function(id) assert(id == 2800) return rank end }
GetServerTime = function() return 7 end
GetBattlefieldArenaFaction = function() return 0 end
local winner = 0
C_PvP = { GetActiveMatchWinner = function() return winner end, GetActiveMatchDuration = function() return 600 end, IsMatchComplete = function() return false end,
    GetScoreInfoByPlayerGuid = function(guid) assert(guid == c.guid) return score end }
RequestBattlefieldScoreData = function() asked = asked + 1 end
local fire
local made = CreateFrame
CreateFrame = function(...)
    local frame = made(...)
    local set = frame.SetScript
    frame.SetScript = function(self, name, fn) if name == "OnEvent" then fire = fn end set(self, name, fn) end
    return frame
end
assert(loadfile("PythonUI/Modules/HonorTracker.lua"))("PythonUI", ns)
CreateFrame = made
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local tracker, page, w = ns.HonorTracker, ns.PvpPage, ns.SpecWindow
local function on(event, ...) fire(nil, event, ...) end
local function session() return tracker:Session() end
local function says(text) for i = 1, page.n do if tostring(page.lines[i].text):find(text, 1, true) then return true end end end
on("PLAYER_ENTERING_WORLD", true, false)
w:Open("pvpStats")
local panel = assert(tracker.panel)
assert(panel ~= ns.XpTracker.panel and panel.unit.text == ns.L.honorReady and says("Rank 3: 1,000 of 4,000 points") and not tracker:HasSession())
assert(not says(ns.L.honorMatches) and says(ns.L.pickSpec))

-- Honor starts it. Spent honor, other currencies and secret numbers do not count.
on("CURRENCY_DISPLAY_UPDATE", 1792, 500, 100)
on("CURRENCY_DISPLAY_UPDATE", 1792, 100, -400) on("CURRENCY_DISPLAY_UPDATE", 3468, 1, 1)
on("CURRENCY_DISPLAY_UPDATE", c.secret, 1, 1) on("CURRENCY_DISPLAY_UPDATE", 1792, 1, c.secret) on("CURRENCY_DISPLAY_UPDATE")
assert(session().running and session().gained == 100)
clock = clock + 600
kills = 8 on("PLAYER_PVP_KILLS_CHANGED") kills = 1 on("PLAYER_PVP_KILLS_CHANGED") kills = 2 on("PLAYER_PVP_KILLS_CHANGED")
assert(session().kills == 4)
kills = c.secret on("PLAYER_PVP_KILLS_CHANGED") assert(session().kills == 4)
rank = { renownLevel = 3, renownReputationEarned = 1500, renownLevelThreshold = 4000, maxLevel = 14 } on("UPDATE_FACTION") on("UPDATE_FACTION")
tracker:Redraw()
assert(session().points == 500 and panel.rate.text == "600" and panel.values[1].text == "100" and panel.values[2].text == "4", panel.rate.text)
assert(panel.values[3].text == "50:00", panel.values[3].text) -- 2500 points at 3000 an hour
rank = { renownLevel = 4, renownReputationEarned = 100, renownLevelThreshold = 5000, maxLevel = 14 } on("MAJOR_FACTION_RENOWN_LEVEL_CHANGED")
assert(session().points == 500 + 2500 + 100)
rank = { renownLevel = 14, renownReputationEarned = 0, renownLevelThreshold = 0, maxLevel = 14 } on("UPDATE_FACTION") tracker:Redraw()
assert(says("Rank 14, the highest one") and panel.values[3].text == "--" and session().points == 3100)
rank = nil on("UPDATE_FACTION") tracker:Redraw() assert(not says("Rank") and not tracker.bar.fill.shown)
rank = { renownLevel = c.secret } tracker:Redraw()

-- It waits after 15 minutes, but not in a battleground, and never by itself once it is paused.
clock = clock + 899 tracker:Settle() assert(session().running)
clock = clock + 1 tracker:Settle() assert(not session().running)
ns.Battle.map = ns.Battle.MAPS[529] tracker:Enter(ns.Battle.map)
assert(session().running) local time = session().time
clock = clock + 2000 tracker:Settle() assert(session().running and math.abs(session().time - time - 2000) < .01)
panel.buttons[1].scripts.OnClick() on("CURRENCY_DISPLAY_UPDATE", 1792, 1, 50) tracker:Enter(ns.Battle.map)
assert(not session().running and session().gained == 100 and panel.unit.text == ns.L.honorPaused)

-- The end of a match. The numbers come a moment later, and one match is one line.
score = { honorableKills = c.secret } on("PVP_MATCH_COMPLETE")
table.remove(c.timers, 1)[2]() assert(#tracker:Matches() == 0 and asked == 1)
score = { honorableKills = 12, deaths = 3, honorGained = 450 }
c:flush() on("PVP_MATCH_COMPLETE") c:flush()
local match = tracker:Matches()[1]
assert(#tracker:Matches() == 1 and match.map == "ab" and match.result == "won" and match.honor == 450 and match.kills == 12 and match.deaths == 3)
tracker:Redraw() assert(says("Arathi Basin  10:00") and says("Won  ·  450 honor  ·  12 kills, 3 deaths"))
-- Lost, a draw, and numbers that stay secret
winner = 1 tracker:Enter(ns.Battle.map) on("PVP_MATCH_COMPLETE") c:flush() assert(tracker:Matches()[1].result == "lost")
winner, score = 255, nil tracker:Enter(ns.Battle.map) tracker:Note(8) assert(tracker:Matches()[1].result == "draw" and not tracker:Matches()[1].kills)
tracker:Redraw() assert(says("Draw"))
for _ = 1, 40 do tracker.noted = false tracker:Note(8) end
assert(#tracker:Matches() == 30)
C_PvP.IsMatchComplete = function() return true end tracker:Enter(ns.Battle.map) tracker:Note(8) assert(tracker:Matches()[1].at and tracker.noted)
ns.Battle.map = nil

-- The minimized line, reset and broken data
w.toggle.scripts.OnClick() assert(not tracker.mini)
ns.Components:Set("specWindow", "miniHonor", true) c:flush() w:Layout()
assert(tracker.mini.shown and tracker.mini.text.text:find("honor/h", 1, true))
tracker.mini.scripts.OnClick() assert(w.db.page == "pvpStats" and not w.db.minimized)
panel.buttons[2].scripts.OnClick() assert(not tracker:HasSession())
ns.character.honor, ns.character.matches = { time = 1, gained = 1, kills = "x" }, { 5, { map = "zz" }, { map = "av", result = "won", honor = "x" } }
tracker:Redraw() assert(session().kills == 0 and says("Alterac Valley"))
ns.character.honor = 4 tracker:Update()
for _, name in ipairs(names) do _G[name] = kept[name] end
