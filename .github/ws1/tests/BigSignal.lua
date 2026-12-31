-- The big icon for long cooldowns: only for long ones, never covered by a short one, movable, off at first.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local NAMES = [[CreateFrame UIParent Enum C_Timer InCombatLockdown C_CurveUtil C_ActionBar HasAction LowHealthFrame LossOfControlFrame GetActionTexture]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] end
for name in ([[SetOrder SetScaleFrom SetScaleTo SetDrawSwipe SetDrawEdge SetDrawBling SetHideCountdownNumbers SetMovable SetClampedToScreen SetFrameStrata StartMoving StopMovingOrSizing RegisterForDrag]]):gmatch("%S+") do object[name] = function() end end
function object:SetToAlpha(v) self.to = v end
function object:SetText(t) self.text = t end
function object:CreateFontString() return new(self, "text") end
function object:Clear() end
function object:GetHeight() return self.h end
function object:SetCooldownFromDurationObject() end
local made, combat, timers, said = {}, false, {}, {}
CreateFrame = function(kind, _, parent) assert(not combat, "a frame made in combat") local f = new(parent, kind) made[#made + 1] = f return f end
UIParent = new(nil, "Frame") UIParent:SetSize(1000, 600)
Enum = {LuaCurveType={Step=1}}
C_Timer = {After=function(_, fn) timers[#timers + 1] = fn end}
InCombatLockdown = function() return combat end
LowHealthFrame, LossOfControlFrame = nil, nil
GetActionTexture = function(action) return "picture" .. action end
local function flush() while #timers > 0 do table.remove(timers, 1)() end end
local part
local theme = {textures={buttonBorder="b", buttonGlow="g"}, colors={}}
local ns = {Say=function(text) return text end, L=(function() local l = {} assert(loadfile("PythonUI/Core/Locale.lua"))("PythonUI", l) return l.L end)(),
    Components={Register=function(_, it) part = it end}, RunOutOfCombat=function(_, _, fn) fn() end, Try=function(_, _, fn, ...) fn(...) end,
    Report=function(_, a, b) said[#said + 1] = b or a end}
for _, file in ipairs({"Util", "Smoke", "Outline", "Aura", "Movers", "BigSignal", "Combat"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
local length, hidden, buttons = {[1]=180, [2]=30, [3]=300}, false, {}
for i = 1, 3 do buttons[i] = new(UIParent, "Button") buttons[i].action = i end
ns.ButtonSkin = {Each=function(visit) for _, b in ipairs(buttons) do visit(b, 50) end end}
HasAction = function(action) return length[action] ~= nil end
C_CurveUtil = {CreateCurve=function() local points = {} return {points=points, SetType=function() end, AddPoint=function(_, x, y) points[#points + 1] = {x, y} end} end}
C_ActionBar = {GetActionCooldownDuration=function(action) return {IsZero=function() if hidden then return c.secret end return false end, EvaluateTotalDuration=function(_, curve)
    if hidden then return c.secret end
    local value = 0
    for _, p in ipairs(curve.points) do if length[action] >= p[1] then value = p[2] end end
    return value
end} end}
local db = {}
for _, option in ipairs(part.options) do assert(part.defaults[option.key] ~= nil, option.key) end
for k, v in pairs(part.defaults) do db[k] = v end
local big = ns.BigSignal
part:OnInitialize(db) part:SetEnabled(true) part:ApplyTheme(theme) flush()
assert(not big.root and not db.big) -- off at first: not even a frame
part:Example() assert(said[1] == ns.L.bigOff)
local function clockOf(b) for _, f in ipairs(made) do if f.kind == "Cooldown" and f.parent.parent == b then return f end end end
local function done(i) clockOf(buttons[i]).scripts.OnCooldownDone() end
done(1)

db.big, db.ready = true, false part:ApplyTheme(theme) flush() -- without the flash on the button, too
assert(big.root.shown and big.root.w == 56 and #big.icons == 6)
local function last() return big.icons[(big.nextOne - 2) % 6 + 1] end
done(1) assert(last().icon.path == "picture1" and last().holder.alpha == 1 and last().group.playing)
local first = last()
done(2) assert(last() ~= first and last().holder.alpha == 0 and first.holder.alpha == 1) -- a short one does not take its place
db.bigSeconds = 240 part:ApplyTheme(theme) flush() done(1) assert(last().holder.alpha == 0) done(3) assert(last().holder.alpha == 1)
hidden, combat = true, true timers = {} for _, f in ipairs(made) do if f.events.ACTIONBAR_UPDATE_COOLDOWN then f.scripts.OnEvent(f) end end flush()
done(3) assert(rawequal(last().holder.alpha, c.secret)) hidden, combat = false, false
for _ = 1, 9 do done(3) end
-- Another form has other abilities on the button: the icon is the one of the cooldown
GetActionTexture = function() return "other" end done(1) assert(last().icon.path == "picture1")
part:Example() assert(#said == 1 and last().holder.alpha == 1)

-- Size and place
db.bigSize = 80 db.bigPosition = {x=0.25, y=0.75} part:ApplyTheme(theme) flush()
assert(big.root.w == 80 and big.root.points.CENTER[1] == big.mover.anchor)
big.mover:Reset() assert(not db.bigPosition and big.root.points.CENTER[1] == UIParent)
assert(#part.actions == 3)
db.big = false part:ApplyTheme(theme) flush() assert(not big.root.shown)
local before = big.nextOne done(3) assert(big.nextOne == before)
db.big = true part:SetEnabled(false) flush() assert(not big.root.shown)
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
