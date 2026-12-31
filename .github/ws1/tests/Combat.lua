-- The signals for combat, the message at the top of the screen, and the window with old ranks.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local NAMES = [[CreateFrame UIParent UISpecialFrames Enum CreateColor C_Timer InCombatLockdown C_CurveUtil C_ActionBar HasAction LowHealthFrame LossOfControlFrame GetActionTexture hooksecurefunc]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] end
local made, combat, timers = {}, false, {}
function object:SetFrameStrata(v) self.strata = v end
for name in ([[SetOrder SetScaleFrom SetScaleTo SetToFinalAlpha SetDrawSwipe SetDrawEdge SetDrawBling SetHideCountdownNumbers SetWordWrap SetJustifyH]]):gmatch("%S+") do object[name] = function() end end
function object:SetToAlpha(v) self.to = v end
function object:SetScale(v) assert(v > 0) self.scale = v end
for name in ("SetMovable SetClampedToScreen"):gmatch("%S+") do object[name] = object[name] or function() end end
hooksecurefunc = function(target, name, fn) local own = target[name] target[name] = function(...) own(...) fn(...) end end
GetActionTexture = function(action) return "picture" .. action end
function object:SetIgnoreParentAlpha(v) self.ownAlpha = v end
function object:SetWidth(w) self.w = w end
function object:SetHeight(h) self.h = h end
function object:SetText(t) self.text = t end
function object:SetEnabled(v) assert(type(v) == "boolean") self.on = v end
function object:GetStringHeight() return 14 end
function object:CreateFontString() return new(self, "text") end
function object:Clear() self.span = nil end
function object:SetCooldownFromDurationObject(duration, clear) assert(clear == true) self.span = duration end
CreateFrame = function(kind, _, parent) assert(not combat, "a frame made in combat") local f = new(parent, kind) made[#made + 1] = f return f end
UIParent, UISpecialFrames = new(nil, "Frame"), {}
Enum = {UITextureSliceMode={Stretched=0}, LuaCurveType={Step=1}}
CreateColor = function(...) return {...} end
C_Timer = {After=function(seconds, fn) timers[#timers + 1] = {seconds, fn} end}
InCombatLockdown = function() return combat end
local function flush() local due = timers timers = {} for _, t in ipairs(due) do t[2]() end end

local part, said, waiting = nil, {}, {}
local textures = {frameBorder="f", windowPanel="p", windowCrest="c", windowWrap="w", buttonBorder="b", buttonGlow="g", barSmoke="s", minimapFlanks="m"}
local theme = {textures=textures, colors={glow={.9, .1, .2, 1}, primary={.2, .2, .2, 1}}, style={smoke=.8, speed=1, sway=1, low=.3, high=.6, seconds=3}}
local ns = {Say=function(text) return text end, L=(function() local l = {} assert(loadfile("PythonUI/Core/Locale.lua"))("PythonUI", l) return l.L end)(),
    Components={Register=function(_, it) part = it end}, Themes={GetActive=function() return theme end},
    RunOutOfCombat=function(_, key, fn) if combat then waiting[key] = fn else fn() end end,
    Try=function(_, _, fn, ...) fn(...) end,
    Report=function(_, a, b) said[#said + 1] = a .. (b and " " .. b or "") end}
for _, file in ipairs({"Util", "Smoke", "Outline", "Aura", "Plaque", "Notice", "Movers", "BigSignal", "Combat"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end

-- The game: a cooldown is an object that nobody may look into.
local buttons, cooldowns = {}, {}
local function button(action) local b = new(UIParent, "Button") b.action = action buttons[#buttons + 1] = b return b end
ns.ButtonSkin = {Each=function(visit) for _, b in ipairs(buttons) do visit(b, 50) end end}
HasAction = function(action) return cooldowns[action] ~= nil end
C_CurveUtil = {CreateCurve=function() local points = {} return {points=points, SetType=function(_, v) assert(v == 1) end, AddPoint=function(_, x, y) points[#points + 1] = {x, y} end} end}
C_ActionBar = {GetActionCooldownDuration=function(action, ignore)
    assert(ignore == true)
    local length, hidden = cooldowns[action][1], cooldowns[action][2]
    return {IsZero=function() if hidden then return c.secret end return length == 0 end, EvaluateTotalDuration=function(_, curve)
        if hidden then return c.secret end
        local value = 0
        for _, p in ipairs(curve.points) do if length >= p[1] then value = p[2] end end
        return value
    end}
end}
local long, short, empty, hidden, away, odd = button(1), button(2), button(3), button(4), button(1), button(c.secret)
cooldowns = {[1]={60}, [2]={8}, [4]={60, true}}
away:Hide()

LowHealthFrame = new(nil, "Frame") LowHealthFrame:SetSize(1600, 900) LowHealthFrame:Hide()
local redLight = new(LowHealthFrame, "texture") redLight.alpha = 1
function LowHealthFrame:GetRegions() return redLight end
LossOfControlFrame = new(UIParent, "Frame") LossOfControlFrame:SetSize(256, 58)
for _, name in ipairs({"blackBg", "RedLineTop", "RedLineBottom", "Icon"}) do LossOfControlFrame[name] = new(LossOfControlFrame, "texture") end
LossOfControlFrame.blackBg.alpha = 0.6
do -- As the game does it: moved in the Edit Mode, and shown at 120%
    local own, at = LossOfControlFrame, { "CENTER", UIParent, "CENTER", 60, -120 }
    own.scale = 1.2
    function own:GetScale() return self.scale end
    function own:GetNumPoints() return 1 end
    function own:GetPoint() return unpack(at) end
    function own:SetPointBase(...) at = {...} end
    function own:SetPoint() error("the Edit Mode must not hear of it") end
    function own:SetScaleBase(v) assert(v > 0) self.scale = v end
    function own:SetScale() error("the Edit Mode must not hear of it") end
    own.AbilityName, own.TimeLeft = new(own, "text"), { numberWidth = 30, secondsWidth = 66 }
    own.AbilityName.w = 90
    function own:SetUpDisplay(width) self.AbilityName.w = width end
    function own:UpdateSystemSettingSize(size) self.scale = size end
end

local db = {}
for k, v in pairs(part.defaults) do db[k] = v end
part:OnInitialize(db) part:SetScale(1) part:SetEnabled(true)
assert(#timers == 0) -- without a theme nothing begins
part:ApplyTheme(theme)

---------------------------------------------------------------------------
-- Ability ready
---------------------------------------------------------------------------
local function fire(event) for _, f in ipairs(made) do if f.events[event] then f.scripts.OnEvent(f, event) end end end
for _ = 1, 9 do fire("ACTIONBAR_UPDATE_COOLDOWN") end
assert(#timers == 1) flush()
local function parts(b)
    for _, f in ipairs(made) do
        if f.parent == b then
            for _, clock in ipairs(made) do if clock.parent == f and clock.kind == "Cooldown" then return f, clock, f.textures[1] end end
        end
    end
end
local holder, clock, glow = parts(long)
assert(holder and clock.span and glow.path == "g" and glow.alpha == 0 and not parts(away) and not parts(odd))
clock.scripts.OnCooldownDone() assert(holder.alpha == 1)
local h2, k2 = parts(short) k2.scripts.OnCooldownDone() assert(h2.alpha == 0, "a short cooldown stays dark")
local h4, k4 = parts(hidden) k4.scripts.OnCooldownDone() assert(rawequal(h4.alpha, c.secret)) -- passed on, never read
local h3, k3 = parts(empty) assert(h3 and k3.span == nil) k3.scripts.OnCooldownDone() assert(h3.alpha == 1) -- untouched
-- The cooldown is over and the game reports it before our clock does: the flash keeps its strength.
cooldowns[1] = {0} fire("ACTIONBAR_UPDATE_COOLDOWN") flush()
holder.alpha = 0 clock.scripts.OnCooldownDone() assert(holder.alpha == 1)
-- The limit of the player
db.seconds = 5 cooldowns[2] = {8} part:ApplyTheme(theme) flush()
k2.scripts.OnCooldownDone() assert(h2.alpha == 1)
-- In a fight no frame is made, the known ones go on.
combat = true
local fresh = button(1) fire("ACTIONBAR_UPDATE_COOLDOWN") flush() assert(not parts(fresh))
combat = false fire("PLAYER_REGEN_ENABLED") flush() assert(parts(fresh))
db.ready = false holder.alpha = 0 clock.scripts.OnCooldownDone() assert(holder.alpha == 0)
fire("ACTIONBAR_UPDATE_COOLDOWN") assert(#timers == 0) db.ready = true
-- Many buttons: a few for each picture, all of them in the end, and news on the way is not lost.
do
    local normal, looked = C_ActionBar.GetActionCooldownDuration, 0
    C_ActionBar.GetActionCooldownDuration = function(...) looked = looked + 1 return normal(...) end
    local before = #buttons
    for _ = 1, 60 do button(1) end
    fire("ACTIONBAR_UPDATE_COOLDOWN")
    local most, all, pictures = 0, 0, 0
    while #timers > 0 do
        looked = 0 flush()
        most, all, pictures = math.max(most, looked), all + looked, pictures + 1
        if pictures == 2 then for _ = 1, 3 do fire("ACTIONBAR_UPDATE_COOLDOWN") end end
        assert(pictures < 30 and #timers <= 1)
    end
    assert(most <= 12 and all >= 120 and pictures > 10, most .. " " .. all)
    for i = #buttons, before + 1, -1 do buttons[i] = nil end
    C_ActionBar.GetActionCooldownDuration = normal
end
-- The game refuses: one message, then quiet.
local allowed = C_ActionBar.GetActionCooldownDuration
C_ActionBar.GetActionCooldownDuration = function() error("no") end
fire("ACTIONBAR_UPDATE_COOLDOWN") flush() fire("ACTIONBAR_UPDATE_COOLDOWN") flush()
assert(#said == 1 and #timers == 0)
C_ActionBar.GetActionCooldownDuration = allowed

---------------------------------------------------------------------------
-- The big icon
---------------------------------------------------------------------------
do
    local big = ns.BigSignal
    assert(not big.root) said = {} part:Example() assert(said[1] == ns.L.bigOff and not big.root) said = {}
end
---------------------------------------------------------------------------
-- Low health
---------------------------------------------------------------------------
local smoke
for _, f in ipairs(made) do if f.parent == LowHealthFrame then smoke = f end end
assert(smoke and smoke.ownAlpha and smoke.strata == "BACKGROUND" and #smoke.textures == 8 and not LowHealthFrame.scripts.OnShow)
smoke:SetSize(1600, 900) smoke.scripts.OnSizeChanged() LowHealthFrame:Show() smoke.scripts.OnShow(smoke)
for i, t in ipairs(smoke.textures) do
    assert(t.path == "s" and #t.coords == 8, i)
    for n = 2, 8, 2 do assert(t.coords[n] >= 0 and t.coords[n] <= 1) end
end
-- A thin rim that is never strong, also with the strongest style, and behind all other art
assert(smoke.level == 0 and math.abs(smoke.textures[1].h - 58.5) < 1 and math.abs(smoke.textures[3].w - 58.5) < 1)
theme.style.smoke = 1.26 part:SetScale(1)
for _, t in ipairs(smoke.textures) do assert(t.alpha > 0.1 and t.alpha <= 0.51, t.alpha) end
theme.style.smoke = .8 part:SetScale(1)
-- The red of the game: half as strong, as the player wants it, and back again
assert(redLight.alpha == 0.5) db.red = 80 part:SetScale(1) assert(redLight.alpha == 0.8)
db.red = 100 part:SetScale(1) assert(redLight.alpha == 1) db.red = 50 part:SetScale(1) assert(redLight.alpha == 0.5)
assert(smoke.textures[1].points.BOTTOMLEFT[3] < 0 and smoke.textures[2].points.TOPLEFT[3] > 0 and smoke.textures[3].points.TOPLEFT[2] < 0 and smoke.textures[4].points.TOPRIGHT[2] > 0)
-- The roots lie at the edge of the screen: lower row of the picture below, above, left and right.
local function v(i, corner) return smoke.textures[i].coords[corner * 2] end -- upper left, lower left, upper right, lower right
assert(v(1, 2) > v(1, 1) and v(1, 4) > v(1, 3)) assert(v(2, 1) > v(2, 2) and v(2, 3) > v(2, 4))
assert(v(3, 1) > v(3, 3) and v(3, 2) > v(3, 4)) assert(v(4, 3) > v(4, 1) and v(4, 4) > v(4, 2))
local at = smoke.textures[1].coords[1]
smoke.scripts.OnUpdate(smoke, 1) assert(smoke.textures[1].coords[1] ~= at)
-- It leans to and fro and never runs along the screen, and only the soft half of the picture is used.
local least, most = {}, {}
for _ = 1, 1200 do
    smoke.scripts.OnUpdate(smoke, 0.05)
    for i, t in ipairs(smoke.textures) do
        least[i], most[i] = math.min(least[i] or 99, t.coords[1]), math.max(most[i] or -99, t.coords[1])
        for n = 2, 8, 2 do assert(t.coords[n] >= 0 and t.coords[n] <= 0.5) end
    end
end
for i = 1, 8 do assert(most[i] - least[i] > 0 and most[i] - least[i] < 0.07, most[i] - least[i]) end
smoke:SetSize(1, 1) smoke.w = c.secret smoke.scripts.OnSizeChanged() smoke.w = 1600 smoke.h = 900
db.motion = false part:SetScale(1) assert(smoke.scripts.OnUpdate == nil and smoke.shown)
db.health = false part:SetScale(1) assert(not smoke.shown)
db.motion, db.health = true, true part:SetScale(1) assert(smoke.shown)

---------------------------------------------------------------------------
-- Stun alert
---------------------------------------------------------------------------
local alert = LossOfControlFrame
assert(alert.blackBg.alpha == 0 and alert.RedLineTop.alpha == 0 and alert.RedLineBottom.alpha == 0 and alert.Icon.alpha == 1)
local art
for _, f in ipairs(made) do if f.parent == alert and f.level < alert.level then art = f end end
assert(art and art.shown)
db.stun = false part:SetScale(1)
assert(not art.shown and alert.blackBg.alpha == 0.6 and alert.RedLineTop.alpha == 1)
db.stun = true part:SetScale(1) assert(art.shown)
local function near(a, b) return math.abs(a - b) < 0.01 end
-- Smaller than the game shows it, on the same place, and only as wide as the words
local _, _, _, px, py = alert:GetPoint()
assert(near(alert.scale, 1.2 * 0.7) and near(px * alert.scale, 72) and near(py * alert.scale, -144), alert.scale)
assert(art.w == 96 + 54 + 24 and art.h == 60)
alert:SetUpDisplay(200) assert(art.w == 278) alert:SetUpDisplay(900) assert(art.w == 340) alert:SetUpDisplay(c.secret) assert(art.w == 188)
db.stunSize = 100 part:SetScale(1) assert(near(alert.scale, 1.2)) db.stunSize = 40 part:SetScale(1) assert(near(alert.scale, 0.48))
alert:UpdateSystemSettingSize(1) assert(near(alert.scale, 0.4)) -- the player changes it in the Edit Mode
db.stunSize = 70 part:SetEnabled(false) assert(near(alert.scale, 1)) part:SetEnabled(true) assert(near(alert.scale, 0.7))
part:ApplyTheme({textures={}, colors={}}) assert(not art.shown and not smoke.shown and alert.blackBg.alpha == 0.6)
part:ApplyTheme(theme) part:SetEnabled(false) assert(not art.shown and not smoke.shown and redLight.alpha == 1)

---------------------------------------------------------------------------
-- The message
---------------------------------------------------------------------------
timers = {}
local notice = ns.Notice
notice:SetScale(1.2)
notice:Show("Title", "Text", {1, 2, 3})
local root = notice.root
assert(root.shown and root.scale == 1.2 and notice.title.text == "Title" and notice.icons[3].icon.shown and not notice.icons[4].icon.shown)
local tall = root.h
notice:Show("Other", "Text", {}) assert(root.h < tall)
timers[1][2]() assert(not notice.go.playing) -- the end of the first one does not touch the second
timers[2][2]() assert(notice.go.playing) notice.go.scripts.OnFinished() assert(not root.shown)
notice:Show("A", "B") root.scripts.OnClick() assert(not root.shown)
timers[3][2]() assert(not notice.go.playing)
-- With its own place, size and time, and a ticket to take it away: only while it is this one
local first = notice:Show("A", "B", {}, { top = 210, scale = 0.75, hold = 9 })
assert(root.scale == 0.75 and timers[4][1] == 9)
local second = notice:Show("C", "D") assert(root.scale == 1.2 and timers[5][1] ~= 9)
notice:Hide(first) assert(root.shown) notice:Hide(second) assert(not root.shown)

---------------------------------------------------------------------------
-- Old ranks
---------------------------------------------------------------------------
assert(loadfile("PythonUI/Modules/OldRanks.lua"))("PythonUI", ns)
local old, replaced, held = {}, {}, false
ns.SpellRanks = {Old=function() return old end, Replace=function(_, list)
    if held then return end
    replaced = list
    local names = {} for i, item in ipairs(list) do names[i] = item.to end return names
end}
local ranks = ns.OldRanks
ranks:Open()
assert(ranks.root.shown and ranks.note.text == ns.L.ranksNone and not ranks.action.shown and UISpecialFrames[1])
local function item(i) return {from="Spell " .. i .. " (Rank 1)", to="Spell " .. i .. " (Rank 2)", icon=i} end
old = {item(1), item(2)} ranks:Open()
assert(ranks.rows[2].shown and not ranks.rows[3].shown and ranks.rows[1].name.text == "Spell 1 (Rank 1)  >  Spell 1 (Rank 2)")
ranks.rows[1].scripts.OnClick() assert(not ranks.rows[1].check.shown and ranks.action.on)
ranks.rows[2].scripts.OnClick() assert(not ranks.action.on) ranks.rows[2].scripts.OnClick()
assert(#replaced == 0) said = {}
local both = old old = {both[1]}
ranks.action.scripts.OnClick()
assert(#replaced == 1 and replaced[1] == both[2] and said[1] == ns.L.newRanks .. " Spell 2 (Rank 2)" and not ranks.root.shown)
old = {item(3)} ranks:Open()
-- In a fight: afterwards. With something on the cursor: nothing.
said, replaced, combat = {}, {}, true
ranks.action.scripts.OnClick() assert(#replaced == 0 and said[1] == ns.L.ranksLater and not ranks.root.shown)
combat = false waiting["oldRanks.update"]() assert(#replaced == 1)
held = true ranks:Open() said = {} ranks.action.scripts.OnClick() assert(said[1] == ns.L.ranksHold)
for i = 1, 14 do old[i] = item(i) end
ranks:Open() assert(ranks.note.text:find("10 of 14", 1, true) and #ranks.rows == 10)
held = false ranks.action.scripts.OnClick() assert(#replaced == 10 and ranks.root.shown)
ranks.close.scripts.OnClick() assert(not ranks.root.shown)
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
