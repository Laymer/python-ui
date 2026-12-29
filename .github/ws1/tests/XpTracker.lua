-- Experience per hour: starts by itself, level-ups, pauses, idle time, kills, rested experience, broken data.
local c, ns = ...
local clock, xp, max, rest = 1000, 500, 10000, nil
local keep = {GetTime=GetTime, UnitXP=UnitXP, UnitXPMax=UnitXPMax, GetXPExhaustion=GetXPExhaustion, COMBATLOG_XPGAIN_FIRSTPERSON=COMBATLOG_XPGAIN_FIRSTPERSON}
GetTime = function() return clock end
UnitXP, UnitXPMax, GetXPExhaustion = function() return xp end, function() return max end, function() return rest end
COMBATLOG_XPGAIN_FIRSTPERSON = "%s dies, you gain %d experience."
c.level = 34
-- The frame with the events of the tracker was made while the addon loaded.
local fire
local made = CreateFrame
CreateFrame = function(...)
    local frame = made(...)
    local set = frame.SetScript
    frame.SetScript = function(self, name, fn) if name == "OnEvent" then fire = fn end set(self, name, fn) end
    return frame
end
local modules = ns.SpecWindow.modules
for i = #modules, 1, -1 do if modules[i].module.id == "xpTracker" then table.remove(modules, i) end end
assert(loadfile("PythonUI/Modules/XpTracker.lua"))("PythonUI", ns)
CreateFrame = made
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local tracker, page, w = ns.XpTracker, ns.XpPage, ns.SpecWindow
local function on(event, ...) fire(nil, event, ...) end
local function gain(amount)
    xp = xp + amount
    if xp >= max then xp, max = xp - max, max + 2000 end
    on("PLAYER_XP_UPDATE", "player")
end
local function near(a, b) return math.abs(a - b) < .001 end
local function session() return tracker:Session() end
on("PLAYER_ENTERING_WORLD", true, false)
w:Open("xpTracker")
local panel = assert(tracker.panel)
assert(w.db.page == "xpTracker" and panel.unit.text == ns.L.xpReady and panel.rate.text == "--" and not tracker:HasSession())

-- The first gain starts it.
gain(200)
assert(session().running and session().gained == 200 and tracker.dirty and tracker:Rate() == nil)
on("CHAT_MSG_COMBAT_XP_GAIN", "Dire Condor dies, you gain 200 experience. (+100 exp Rested bonus)")
on("CHAT_MSG_COMBAT_XP_GAIN", "Dire Wolf dies, you gain 100 experience.")
on("CHAT_MSG_COMBAT_XP_GAIN", "You gain 900 experience.") -- a quest
on("CHAT_MSG_COMBAT_XP_GAIN", c.secret)
assert(#session().kills == 2 and tracker:Kill() == 150)
clock = clock + 600
gain(1000)
tracker:Redraw()
assert(near(tracker:Rate(), 7200) and panel.rate.text == "7,200" and panel.values[1].text == "10:00" and panel.values[2].text == "1,200")
assert(panel.values[3].text == "1:09:10", panel.values[3].text) -- 8300 left
assert(panel.unit.text == ns.L.xpHour and panel.buttons[1].text == "Pause" and not tracker.dirty)
local function says(text) for i = 1, page.n do if page.lines[i].text:find(text, 1, true) then return true end end end
assert(says("Level 34: 1,700 of 10.0k XP (17%)") and says("About 56 more kills") and says("150 XP on average") and not says("rested"))
rest = 4000 on("UPDATE_EXHAUSTION") tracker:Redraw()
assert(says("4,000 XP rested") and tracker.bar.rest.w > tracker.bar.fill.w and tracker.bar.rest.w < tracker.bar.ground.w)
rest = 90000 tracker:Redraw() assert(tracker.bar.rest.w == tracker.bar.ground.w)
rest = c.secret tracker:Redraw() assert(not says("rested"))
rest = nil

-- A level-up, also one that ends with more experience than before
gain(8400) assert(xp == 100 and max == 12000 and session().gained == 9600)
xp, max = 200, 14000 on("PLAYER_XP_UPDATE", "player")
assert(session().gained == 9600 + 12000 - 100 + 200)
local gained = session().gained
xp = c.secret on("PLAYER_XP_UPDATE", "player") xp = 300 on("PLAYER_XP_UPDATE", "player")
assert(session().gained == gained)

-- Paused by hand it stays so. Without experience it waits, and the idle time does not count.
panel.buttons[1].scripts.OnClick()
clock = clock + 50 gain(100)
on("CHAT_MSG_COMBAT_XP_GAIN", "Dire Wolf dies, you gain 100 experience.")
assert(not session().running and session().gained == gained and #session().kills == 2 and panel.unit.text == ns.L.xpPaused)
panel.buttons[1].scripts.OnClick()
local time = session().time
clock = clock + 100 gain(100)
clock = clock + 899 tracker:Settle() assert(session().running)
clock = clock + 1 tracker:Update()
assert(not session().running and near(session().time, time + 100) and panel.unit.text == ns.L.xpWaits and panel.buttons[1].text == "Continue")
clock = clock + 5000 gain(100)
assert(session().running and near(session().time, time + 100))

-- A reload goes on, a new login waits for the next gain.
clock = clock + 10 on("PLAYER_LOGOUT")
tracker.mark, tracker.last, clock = nil, nil, 20
on("PLAYER_ENTERING_WORLD", false, true)
clock = clock + 5
assert(session().running and near(tracker:Settle().time, time + 115))
on("PLAYER_ENTERING_WORLD", true, false)
clock = clock + 500 tracker:Settle()
assert(not session().running and near(session().time, time + 115))
gain(100) assert(session().running)

-- The line of the minimized window: only on request, below the gold line
w.toggle.scripts.OnClick()
assert(not tracker.mini and w.root.h == 35)
ns.Components:Set("specWindow", "miniXp", true)
c:flush() w:Layout()
assert(tracker.mini.shown and tracker.mini.text.text:find("to level 35", 1, true) and w.root.h == 57)
ns.GoldTracker:Start() w:Layout()
assert(w.root.h == 79 and tracker.mini.y == ns.GoldTracker.mini.y - 22)
tracker.mini.scripts.OnClick()
assert(not w.db.minimized and w.db.page == "xpTracker" and not tracker.mini.shown)

-- Reset, broken saved data, level 60
panel.buttons[2].scripts.OnClick()
assert(not tracker:HasSession() and session().gained == 0 and #session().kills == 0)
ns.character.xp = {time="x"} tracker:Update() assert(session().time == 0)
ns.character.xp = {time=500, gained=100, kills={"a", -5}} tracker:Redraw() assert(tracker:Kill() == nil and tracker:Rate() == 720)
for i = 1, 40 do on("CHAT_MSG_COMBAT_XP_GAIN", "Wolf dies, you gain " .. i .. " experience.") end
assert(#session().kills == 10 and tracker:Kill() == 35.5)
c.level = 60 tracker:Redraw()
assert(not panel.shown and not tracker.bar.fill.shown and says("level 60"))
c.level = c.secret page:Refresh(page.class, page.key) assert(says("does not tell"))
c.level = 34 tracker:Redraw() assert(panel.shown and tracker.bar.fill.shown)
-- Another language, with its own order
tracker.kill, COMBATLOG_XPGAIN_FIRSTPERSON = nil, "Ihr bekommt %2$d Erfahrung: %1$s stirbt."
on("CHAT_MSG_COMBAT_XP_GAIN", "Ihr bekommt 77 Erfahrung: Wolf stirbt.")
assert(session().kills[10] == 77)
for _, name in ipairs({"GetTime", "UnitXP", "UnitXPMax", "GetXPExhaustion", "COMBATLOG_XPGAIN_FIRSTPERSON"}) do _G[name] = keep[name] end
c.level = 60
