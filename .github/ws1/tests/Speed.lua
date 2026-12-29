-- Pictures that are loaded ahead in battlegrounds, and the recording of slow moments.
local c, ns = ...
local kept = { CreateFrame = CreateFrame, IsInInstance = IsInInstance, C_AddOns = C_AddOns, C_AddOnProfiler = C_AddOnProfiler,
    print = print, metric = Enum.AddOnProfilerMetric }

---------------------------------------------------------------------------
-- Slow moments
---------------------------------------------------------------------------
local said = {}
print = function(_, text) said[#said + 1] = text end
local names, off, ms = { "Alpha", "Beta", "Gamma" }, { Gamma = true }, {}
local asked = 0
C_AddOns = { GetNumAddOns = function() return #names end, GetAddOnInfo = function(i) return names[i] end,
    IsAddOnLoaded = function(name) return not off[name] end }
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")

-- Without the game's own measurement there is only a message.
C_AddOnProfiler, Enum.AddOnProfilerMetric = nil, nil
SlashCmdList.PYTHONUI("speed")
assert(said[#said] == ns.L.speedNone)
Enum.AddOnProfilerMetric = { LastTime = 4 }
local on = false
C_AddOnProfiler = { IsEnabled = function() return on end, GetAddOnMetric = function(name, metric)
    asked = asked + 1
    assert(metric == 4 and not off[name])
    if ms[name] == "error" then error("refused") end
    return ms[name] or 0
end }
SlashCmdList.PYTHONUI("speed")
assert(said[#said] == ns.L.speedNone)

on = true
local count = #c.made
SlashCmdList.PYTHONUI(" Speed ")
local frame = c.made[#c.made]
assert(#c.made == count + 1 and said[#said] == ns.L.speedStart and frame.scripts.OnUpdate)
local function pictures(n, seconds) for _ = 1, n do frame.scripts.OnUpdate(frame, seconds) end end
pictures(1, 2.9) -- the beginning does not count, however slow
pictures(200, 0.01)
assert(asked == 0, "usual pictures must cost nothing")
ms = { Alpha = 40, Beta = 1 }
pictures(1, 0.05)
ms = { Alpha = "error", Beta = c.secret }
c.combat = true
pictures(1, 0.05)
c.combat = false
ms = {}
pictures(1, 0.019) -- longer than usual, but nobody sees that
SlashCmdList.PYTHONUI("speed")
assert(frame.scripts.OnUpdate == nil)
local saved = PythonUIDB.speed
assert(saved.slow == 2 and saved.game == 1 and saved.addons.Alpha.times == 1 and saved.addons.Alpha.most == 40 and not saved.addons.Beta)
assert(#saved.moments == 2 and saved.moments[1].first == "Alpha" and saved.moments[1].ms == 50 and saved.moments[1].addons == 41)
assert(saved.moments[2].first == nil and saved.moments[2].combat and not saved.moments[1].combat)
assert(said[#said] == ns.L.speedAddon:format("Alpha", 1, 40))
assert(said[#said - 1]:find("Slow moments: 2, of these without a busy addon: 1", 1, true))

-- A slow computer: a slow picture is slow for this computer. The new recording replaces the old one.
SlashCmdList.PYTHONUI("speed")
assert(c.made[#c.made] == frame)
pictures(1, 3)
pictures(100, 0.03)
pictures(100, 0.12)
-- Leaving the place ends it, once.
frame.scripts.OnEvent(frame, "PLAYER_LEAVING_WORLD")
local told = #said
frame.scripts.OnEvent(frame, "PLAYER_LOGOUT")
assert(#said == told and frame.scripts.OnUpdate == nil)
assert(PythonUIDB.speed ~= saved and PythonUIDB.speed.slow == 100 and #PythonUIDB.speed.moments == 60)
-- and it does not run forever
SlashCmdList.PYTHONUI("speed")
pictures(1, 3601)
assert(frame.scripts.OnUpdate == nil and PythonUIDB.speed.seconds >= 3600)

---------------------------------------------------------------------------
-- Pictures
---------------------------------------------------------------------------
print = kept.print
local textures, timers, place, frames = {}, {}, "none", {}
local meta = { __index = function() return function() end end }
CreateFrame = function()
    local f = setmetatable({ scripts = {} }, meta)
    f.SetScript = function(self, name, fn) self.scripts[name] = fn end
    f.CreateTexture = function()
        local t = setmetatable({}, meta)
        t.SetTexture = function(self, path, wrap) self.path, self.wrap = path, wrap end
        t.Hide = function(self) self.hidden = true end
        textures[#textures + 1] = t
        return t
    end
    frames[#frames + 1] = f
    return f
end
local after = C_Timer.After
C_Timer.After = function(seconds, fn) timers[#timers + 1] = fn assert(seconds > 0) end
IsInInstance = function() return place ~= "none", place end
local own = {}
for k, v in pairs({ L = ns.L, Classes = ns.Classes, Try = function(_, _, fn) fn() end }) do own[k] = v end
local entry = { db = { enabled = false } }
own.Components = { byID = { targetFrame = entry } }
local function look(name) return { textures = { portraitRing = name .. "Ring", barSmoke = name .. "Smoke", frameBorder = "same", windowCrest = "never" } } end
local looks = {}
own.Themes = { Get = function(_, class, spec) local k = class .. spec looks[k] = looks[k] or look(k) return looks[k] end }
own.MonsterThemes = { BEAST = look("beast") }
own.Skin = {}
assert(loadfile("PythonUI/Skins/Util.lua"))("PythonUI", own)
assert(loadfile("PythonUI/Skins/Preload.lua"))("PythonUI", own)
local events = frames[#frames]
local function enter(where) place = where events.scripts.OnEvent(events, "PLAYER_ENTERING_WORLD") local due = timers timers = {} for _, fn in ipairs(due) do fn() end end
enter("none") enter("party") enter("raid") enter(c.secret)
assert(#textures == 0, "only in battlegrounds and arenas")
enter("pvp")
assert(#textures == 0, "not for frames that are switched off")
entry.db.enabled = true
enter("pvp")
assert(#textures == 1, "one at a time")
local rounds = 0
while #timers > 0 do
    local due = timers timers = {}
    assert(#due == 1)
    due[1]()
    rounds = rounds + 1
    assert(rounds < 500 and #textures <= rounds + 1)
end
local seen = {}
for _, t in ipairs(textures) do
    assert(t.path and t.path ~= "never" and not seen[t.path] and t.hidden)
    assert((t.wrap == "REPEAT") == (t.path:find("Smoke") ~= nil))
    seen[t.path] = true
end
assert(seen.beastRing and seen.WARRIORDEFAULTRing and seen.ROGUESUBTLETYSmoke and seen.same)
local n = #textures
enter("pvp")
assert(#textures == n and #timers == 0, "once is enough")

C_Timer.After = after
CreateFrame, IsInInstance, C_AddOns, C_AddOnProfiler = kept.CreateFrame, kept.IsInInstance, kept.C_AddOns, kept.C_AddOnProfiler
Enum.AddOnProfilerMetric = kept.metric
