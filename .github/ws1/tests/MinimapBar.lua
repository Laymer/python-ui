-- The bar above the minimap: one plate behind the buttons of the game, the day on the calendar, and all of it goes back.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local NAMES = [[wipe CreateFrame UIParent C_Timer MinimapCluster GameTimeFrame GameTimeCalendarInvitesTexture MiniMapMailIcon AddonCompartmentFrame MinimapZoneText C_DateAndTime hooksecurefunc]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] end
for name in ([[SetDrawLayer SetShadowOffset SetWordWrap SetBlendMode]]):gmatch("%S+") do object[name] = function() end end
local signs = {}
function object:CreateTexture(_, layer) local t = new(self, "texture") t.layer = layer signs[#signs + 1] = t return t end
function object:CreateFontString() return new(self, "text") end
function object:SetText(t) self.text = t end
function object:SetFont(file, size, flags) self.font = { file, size, flags } end
function object:GetFont() local f = self.font or { "font", 12, "" } return f[1], f[2], f[3] end
function object:SetHeight(h) self.h = h end
function object:SetTextColor(...) self.ink = { ... } end
function object:SetFrameLevel(v) self.level = v end
function object:GetAlpha() return self.alpha or 1 end
CreateFrame = function(kind, _, parent) return new(parent, kind) end
hooksecurefunc = function(of, name, fn) local old = of[name] of[name] = function(...) old(...) fn(...) end end
local timers = {}
C_Timer = { After = function(wait, fn) timers[#timers + 1] = { wait, fn } end }
UIParent = new(nil, "Frame")
wipe = function(t) for k in pairs(t) do t[k] = nil end end

local function button(parent, level)
    local b = new(parent, "Button")
    b.level, b.shown = level, true
    b.StateTexture, b.AddTexture = new(b, "texture"), new(b, "texture")
    b.StateTexture.alpha, b.AddTexture.alpha = 1, 0
    b.OnButtonStateChanged = function(self) self.AddTexture:SetAlpha(0.1) end
    return b
end
local cluster = new(UIParent, "Frame")
local header = button(cluster, 10) header:SetSize(152, 23)
local tracking = new(cluster, "Frame") tracking.level, tracking.shown = 2, true
tracking.Button, tracking.Background = button(tracking, 3), new(tracking, "texture") tracking.Background.alpha = 1
cluster.ZoneTextButton, cluster.Tracking = header, tracking
MinimapCluster, GameTimeFrame = cluster, button(cluster, 4)
GameTimeCalendarInvitesTexture = new(GameTimeFrame, "texture") GameTimeCalendarInvitesTexture.shown = false
MiniMapMailIcon = new(new(cluster, "Frame"), "texture") MiniMapMailIcon.shown = false
AddonCompartmentFrame = button(cluster, 3)
MinimapZoneText = new(header, "text")
local today = { monthDay = 31, hour = 23, minute = 58 }
C_DateAndTime = { GetCurrentCalendarTime = function() return today end }

local ns = { Neutral = { textures = {}, colors = { primary = { 1, 1, 1 }, accent = { 1, 1, 1 } } }, Aura = { MEDIA = "M/" },
    Try = function(_, _, fn, ...) fn(...) end, Readable = function(_, v) return not rawequal(v, c.secret) end }
for _, file in ipairs({ "Util", "MinimapBar" }) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
local bar = ns.MinimapBar
local theme = { textures = { windowHeader = "header" }, colors = { glow = { .1, .2, .3, 1 }, primary = { 1, 0, 0 }, accent = { 0, 1, 0 } } }
bar.Restore() bar.Layout() bar.Paint(theme) -- before it was ever on

bar.Apply() bar.Paint(theme) bar.Layout()
local host, day, ground
local function find()
    host = nil
    for _, t in ipairs(signs) do if t.path == "header" and t.parent ~= header then host = t.parent end end
end
find()
assert(host and host.parent == header and host.shown and host.w > 200 and host.h == 25)
assert(host.level < tracking.level and host.level < GameTimeFrame.level) -- behind every button
assert(host.strip[1].w * 2 + host.strip[2].w == host.w and host.points.LEFT[2] < -20)
for _, b in ipairs({ header, tracking.Button, GameTimeFrame }) do
    assert(b.StateTexture.alpha == 0 and b.AddTexture.alpha == 0)
    b:OnButtonStateChanged() assert(b.AddTexture.alpha == 0) -- also under the mouse
end
assert(tracking.Background.alpha == 0 and MinimapZoneText.font[3] == "OUTLINE")
-- The day, and the next one after midnight
local function said(text) local found for _, t in ipairs(timers) do found = t end return found end
local calendar
for _, t in ipairs(signs) do if t.parent == GameTimeFrame and t.path == "M/MapBar.tga" then calendar = t break end end
assert(calendar.shown)
local wait = said()[1] assert(wait > 60 and wait <= 125)
today = { monthDay = 1, hour = 0, minute = 0 } local n = #timers timers[n][2]() assert(#timers == n + 1)
timers[1][2]() if n > 1 then assert(#timers == n + 1) end -- an older one does nothing
-- An invitation has its own sign
GameTimeCalendarInvitesTexture:Show() assert(not calendar.shown) GameTimeCalendarInvitesTexture:Hide() assert(calendar.shown)
-- The mail
for _, t in ipairs(signs) do if t.path == "M/MapPlate.tga" and t.parent == MiniMapMailIcon.parent then ground = t end end
assert(not ground.shown) MiniMapMailIcon:Show() assert(ground.shown) MiniMapMailIcon:Hide() assert(not ground.shown)
-- Without a button at a side the plate is shorter
local whole = host.w tracking.shown = false bar.Layout() assert(host.w < whole) tracking.shown = true bar.Layout() assert(host.w == whole)
-- What the game keeps secret costs nothing
today = { monthDay = c.secret } bar.Apply() today = nil bar.Apply() today = { monthDay = 2, hour = 1, minute = 1 }
-- Off: all of the game is back, and it stays away
bar.Restore()
assert(not host.shown and not calendar.shown and not ground.shown and tracking.Background.alpha == 1 and MinimapZoneText.font[3] ~= "OUTLINE")
for _, b in ipairs({ header, tracking.Button, GameTimeFrame }) do
    assert(b.StateTexture.alpha == 1 and b.AddTexture.alpha == 0.1) b:OnButtonStateChanged() assert(b.AddTexture.alpha == 0.1)
end
GameTimeCalendarInvitesTexture:Hide() MiniMapMailIcon:Show() assert(not calendar.shown and not ground.shown)
local made = #signs bar.Apply() assert(#signs == made and host.shown and calendar.shown and ground.shown) -- nothing is made twice
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
