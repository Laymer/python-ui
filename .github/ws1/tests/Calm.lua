-- The art around the action bars gets calm in a fight and comes back afterwards, however short the fight was.
local c = ...
local function noop() end
local kept = {CreateFrame=CreateFrame, EventRegistry=EventRegistry}
local frames = {}
CreateFrame = function()
    local f = {scripts={}, events={}}
    function f:RegisterEvent(event) self.events[event] = true end
    function f:SetScript(name, fn) self.scripts[name] = fn end
    frames[#frames + 1] = f
    return f
end
EventRegistry = {RegisterCallback=noop}

local part, light
local ns = {Components={Register=function(_, it) part = it end}, Aura={},
    BarWrap={SetCalm=function(value) light = value end, Paint=noop, Stack=function() return {} end},
    ButtonSkin={SetCalm=noop, Configure=noop, Attach=noop, DetachAll=noop, ThemeAll=noop},
    GamepadSkin={SetCalm=noop, Layout=noop, Paint=noop, Restore=noop}}
function ns:RunOutOfCombat(_, fn) fn() end
for _, file in ipairs({"Util", "ActionBars"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
ns.Skin.FindConflict = noop
local db = {}
for key, value in pairs(part.defaults) do db[key] = value end
part:OnInitialize(db)
part:SetEnabled(true)
part:ApplyTheme({textures={buttonBorder="b"}, colors={}})

local function event(name)
    for _, f in ipairs(frames) do if f.events[name] then f.scripts.OnEvent(f, name) end end
end
local function run(seconds)
    for _ = 1, seconds * 10 do
        for _, f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f, .1) end end
    end
    for _, f in ipairs(frames) do assert(not f.scripts.OnUpdate, "it never stops") end
    return light
end
local function near(a, b) return math.abs(a - b) < .001 end

event("PLAYER_REGEN_DISABLED") assert(near(run(1), .5))
event("PLAYER_REGEN_ENABLED") assert(near(run(1), 1))
-- Over before the first picture: the art must not stay dark.
event("PLAYER_REGEN_DISABLED") event("PLAYER_REGEN_ENABLED")
assert(near(run(1), 1), "dark after the fight")
-- The next fight begins at once: it must not get bright in the middle of it.
event("PLAYER_REGEN_DISABLED") run(1)
event("PLAYER_REGEN_ENABLED") event("PLAYER_REGEN_DISABLED")
assert(near(run(1), .5), "bright in a fight")
-- Turned off in a fight
db.calm = false
part:ApplyTheme({textures={buttonBorder="b"}, colors={}})
assert(near(run(1), 1))
for name, value in pairs({CreateFrame=kept.CreateFrame}) do _G[name] = value end
EventRegistry = kept.EventRegistry
