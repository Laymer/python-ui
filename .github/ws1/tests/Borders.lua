-- "Disable borders during PvP": when the borders go, what goes with them, and that they come back.
local c, main, start = ...
local _, new, frames = dofile(".github/ws1/fixtures/Objects.lua")
local names = {"CreateFrame", "CreateColor", "InCombatLockdown", "IsInInstance", "UnitPlayerControlled", "UnitCanAttack"}
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
CreateFrame = function(_, _, parent) local f = new(parent); frames[#frames+1] = f; return f end
CreateColor = function(...) return {...} end
local place, player, hostile = "none", false, false
IsInInstance = function() return place ~= "none", place end
UnitPlayerControlled = function(unit) assert(unit == "target"); return player end
UnitCanAttack = function() return hostile end
InCombatLockdown = function() return false end
local ns = {}
for _, file in ipairs({"Util", "Borders", "Smoke", "BarAir", "Outline", "Aura", "BarWrap", "UnitArt"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
local Borders = ns.Borders
local theme = {colors={}, textures={}}
for _, key in ipairs({"frameBorder", "barSmoke", "barBack", "barFront", "minimapFlanks", "portraitRing"}) do theme.textures[key] = key end

local function aura(style)
    local a = ns.Aura.New(new(), style)
    a.frame.w, a.frame.h = 300, 45
    a:Paint(theme, {motion=true, flanks=true, ground=true})
    a:SetShown(true)
    return a
end
local chat, bar, loot = aura({smoke=.5, border=.4, flanks=40}), aura({smoke=.5, edge=.9}), aura({smoke=.5, border=.4, keep=true})
-- Around a chat window no smoke lies inside of the box, where the messages are, and it is faint.
local box = aura({smoke=.5, border=.4, clear=.6})
assert(math.abs(box.smoke.opacity / loot.smoke.opacity - .6) < .001)
for _, pair in ipairs({{box, true}, {loot, false}}) do
    local none = true
    for _, piece in ipairs(pair[1].smoke.pieces) do
        if piece.used then
            local at, w, h = piece.texture.points.TOPLEFT, piece.texture:GetSize()
            local x, y = at[2], -at[3]
            none = none and (x >= 300 or y >= 45 or x + w <= 0 or y + h <= 0)
        end
    end
    assert(none == pair[2])
end
local unit = ns.UnitArt.New(new(), {x=0, y=0, bars={left=0, top=0, right=100, bottom=-40}})
unit:Paint(theme, {bars=true, ornament=true, smoke=true, motion=true, gray=true}, 1)
local count = #frames

-- Off, as for everybody at first: nothing is watched.
Borders:SetWanted(false)
assert(#frames == count and Borders.alpha == 1)
Borders:SetWanted(true)
local watcher = frames[count + 1]
local fader
local function event(name)
    if name then assert(watcher.events[name], name .. " is not watched"); watcher.scripts.OnEvent(watcher, name) end
    fader = frames[count + 2]
    local steps = 0
    while fader and fader.scripts.OnUpdate do
        steps = steps + 1
        assert(steps < 20, "the fade never ends")
        fader.scripts.OnUpdate(fader, .1)
    end
    return Borders.alpha
end
local function gone(value)
    assert(chat.border.holder.alpha == value and chat.flankHolder.alpha == value and chat.smoke.opacity == (value == 0 and 0 or chat.smoke.strength * chat.smoke.calm) and chat.smoke.calm < 0.5)
    local shown = 0
    for _, pool in pairs(bar.edge) do for _, texture in ipairs(pool) do shown = shown + 1; assert((texture.color[4] or 1) == value) end end
    assert(shown > 0 and math.abs(unit.frame.alpha - .7 * value) < .001)
    assert(loot.border.holder.alpha == 1 and loot.smoke.opacity > 0, "windows keep their border")
end
assert(event() == 1) gone(1)

-- A fight against a creature changes nothing, and neither does a look at an enemy player.
assert(event("PLAYER_REGEN_DISABLED") == 1)
assert(event("PLAYER_REGEN_ENABLED") == 1)
player, hostile = true, true
assert(event("PLAYER_TARGET_CHANGED") == 1)
-- A fight against a player: until it is over, also when the target is gone.
assert(event("PLAYER_REGEN_DISABLED") == 0) gone(0)
player, hostile = false, false
assert(event("PLAYER_TARGET_CHANGED") == 0)
-- What is painted or darkened meanwhile stays hidden.
unit:Paint(theme, {bars=true, ornament=true, smoke=true, motion=true, gray=true}, 1)
bar:SetCalm(.5, .4)
chat:Paint(theme, {motion=true, flanks=true})
bar.frame.w = 600; bar:Fit()
gone(0)
local late = aura({smoke=.5, border=.4})
assert(late.border.holder.alpha == 0 and late.smoke.opacity == 0)
bar:SetCalm(1, 1)
assert(event("PLAYER_REGEN_ENABLED") == 1) gone(1)
assert(late.border.holder.alpha == 1)
-- A friend as target, or one who cannot be read
player = true
assert(event("PLAYER_REGEN_DISABLED") == 1)
player, hostile = c.secret, true
assert(event("PLAYER_TARGET_CHANGED") == 1)
event("PLAYER_REGEN_ENABLED")
-- Battlegrounds and arenas: all the time. Dungeons: no.
player, hostile = false, false
for kind, value in pairs({pvp=0, arena=0, party=1, raid=1}) do
    place = kind
    assert(event("PLAYER_ENTERING_WORLD") == value, kind)
end
place = "pvp"
assert(event("ZONE_CHANGED_NEW_AREA") == 0)
Borders:SetWanted(false) -- switched off in the middle of it
assert(event() == 1 and not next(watcher.events)) gone(1)
for _, name in ipairs(names) do _G[name] = kept[name] end

-- The setting itself: on the main page, for each character, off at first.
PythonUIDB = nil
local asked = {}
main.Borders = {SetWanted=function(_, value) asked[#asked+1] = value end}
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
local control = c.controls.PythonUI_bordersOff
assert(#asked == 1 and asked[1] == false and control.get() == false)
control.set(true)
assert(asked[2] == true and control.get() and PythonUIDB.characters.player1.bordersOff)
control.set("yes")
assert(#asked == 2)
local saved = PythonUIDB
local client, again = start()
again.Borders = {SetWanted=function(_, value) asked[#asked+1] = value end}
PythonUIDB = saved
client:event("ADDON_LOADED", "PythonUI")
client:event("PLAYER_LOGIN")
assert(asked[3] == true)
