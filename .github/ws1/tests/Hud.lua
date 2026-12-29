-- Quest tracker, buffs, timers and pop-ups: our art comes with the theme, and all of the game's comes back without it.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local names = { "CreateFrame", "hooksecurefunc", "UIParent", "Enum", "CreateColor", "C_Timer", "ObjectiveTrackerFrame", "BuffFrame", "DebuffFrame",
    "ExternalDefensivesFrame", "MirrorTimerContainer", "AlertFrame", "EventToastManagerFrame", "LootAlertSystem", "AchievementAlertSystem", "InCombatLockdown" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
function object:SetScale(v) assert(v > 0) self.scale = v end
function object:GetScale() return self.scale or 1 end
function object:SetDesaturated(v) assert(type(v) == "boolean") self.grey = v end
function object:SetDrawLayer(layer, sub) self.layer, self.sub = layer, sub end
function object:SetAtlas(v) self.atlas = v end
function object:GetAtlas() return self.atlas end
function object:GetNumPoints() local n = 0 for _ in pairs(self.points) do n = n + 1 end return n end
function object:GetPoint() local point, p = next(self.points) return point, p[1], point, p[2], p[3] end
function object:SetStatusBarColor(...) self.fill.color = { ... } end
function object:GetStatusBarTexture() return self.fill end
UIParent = new(nil, "Frame")
CreateFrame = function(kind, _, parent) return new(parent, kind) end
hooksecurefunc = function(target, method, hook)
    local original = assert(target[method])
    target[method] = function(...) original(...) hook(...) end
end
CreateColor = function(...) return { ... } end
Enum, InCombatLockdown = { UITextureSliceMode = { Stretched = 0 } }, function() return false end

local part
local ns = { Components = { Register = function(_, it) part = it end }, WindowArt = nil, RunOutOfCombat = function(_, _, fn) fn() end }
for _, file in ipairs({ "Util", "Smoke", "Outline", "Aura" }) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
local windows = assert(loadfile("PythonUI/Skins/Windows.lua"))
windows("PythonUI", ns)
assert(loadfile("PythonUI/Skins/Hud.lua"))("PythonUI", ns)
assert(part.id == "hud")

-- The quest tracker
local function header(parent)
    local h = new(parent, "Frame")
    h.Background, h.Text = new(h, "texture"), new(h, "text")
    h.Text:SetPoint("LEFT", h, "LEFT", 7, 0)
    return h
end
local tracker = new(UIParent, "Frame")
ObjectiveTrackerFrame = tracker
tracker.Header = header(tracker)
tracker.modules = { { Header = header(tracker) }, { Header = header(tracker) } }
function tracker:AddModule(module) table.insert(self.modules, module) end

-- Buffs
local function icon(kind, atlas)
    local b = new(UIParent, "Button")
    b.Icon, b.DebuffBorder, b.TempEnchantBorder = new(b, "texture"), new(b, "texture"), new(b, "texture")
    b.Icon:SetSize(30, 30)
    b.Duration = new(b, "text")
    b.Duration:SetPoint("TOP", b.Icon, "BOTTOM", 0, 0)
    function b:UpdateAuraType(value) self.auraType = value end
    function b:Update(info) self:UpdateAuraType(info[1]) self.DebuffBorder:SetAtlas(info[2]) end
    b:Update({ kind, atlas })
    return b
end
local buff, enchant = icon("Buff"), icon("TempEnchant")
local magic, plain, hidden = icon("Debuff", "ui-debuff-border-magic-icon"), icon("Debuff", "ui-debuff-border-default-noicon"), icon("Debuff", c.secret)
local anchor = new(UIParent, "Frame")
anchor.isAuraAnchor, anchor.Icon = true, new(anchor, "Frame")
BuffFrame, DebuffFrame, ExternalDefensivesFrame = { auraFrames = { buff, enchant } }, { auraFrames = { magic, plain, hidden, anchor } }, nil
-- The game places the times again with every new layout.
local grid = new(UIParent, "Frame")
grid.isHorizontal, BuffFrame.AuraContainer = true, grid
function grid:GetParent() return BuffFrame end
function grid:UpdateGridLayout()
    for _, b in ipairs(BuffFrame.auraFrames) do b.Duration:ClearAllPoints() b.Duration:SetPoint("TOP", b.Icon, "BOTTOM", 0, 0) end
end

-- Timers
local timer = new(UIParent, "Frame")
timer.StatusBar, timer.Border, timer.TextBorder = new(timer, "StatusBar"), new(timer, "texture"), new(timer, "texture")
timer.StatusBar.fill = new(timer.StatusBar, "texture")
function timer:Setup() self.StatusBar.fill.grey, self.StatusBar.fill.color = false, { 1, 1, 1, 1 } end
MirrorTimerContainer = { mirrorTimers = { timer } }

-- Pop-ups
LootAlertSystem, AchievementAlertSystem = {}, {}
AlertFrame = { AddAlertFrame = function(_, alert) alert.placed = true end }
local function alert(queue, ...)
    local a = new(UIParent, "Button")
    a.queue = queue
    for _, name in ipairs({ ... }) do a[name] = new(a, "texture") end
    return a
end
local toast = new(UIParent, "Frame")
EventToastManagerFrame = toast
toast.GLine, toast.GLine2, toast.shouldAnim = new(toast, "texture"), new(toast, "texture"), true
function toast:SetColorTint(tint) for _, line in ipairs({ self.GLine, self.GLine2 }) do line:SetVertexColor(tint and .1 or 1, 1, 1) end end
function toast:Reset() end
function toast:PlayAnim() end

local textures = { frameBorder = "f", windowPanel = "p", windowCrest = "c", windowHeader = "t", buttonBorder = "b", buttonGlow = "g", barSmoke = "s", minimapFlanks = "m" }
local theme = { textures = textures, colors = { glow = { .9, .1, .2, 1 }, primary = { .2, .2, .2, 1 } } }
local bare = { textures = {}, colors = theme.colors }
local function find(root, path)
    local list = {}
    local function look(node)
        for _, t in ipairs(node.textures) do if t.shown and t.path == path then list[#list + 1] = t end end
    end
    look(root)
    return list
end

local db = {}
for key, value in pairs(part.defaults) do db[key] = value end
for _, option in ipairs(part.options) do assert(db[option.key] ~= nil, option.key .. " has no default") end
part:OnInitialize(db)
part:SetScale(1)
part:SetEnabled(true)
part:ApplyTheme(bare)
assert(#tracker.Header.textures == 0 and #buff.textures == 0, "nothing is made without a theme of ours")
part:ApplyTheme(theme)

local function dressed(h) return #find(h, "t") == 3 and #find(h, "p") == 1 and h.Background.scale < .01 and h.Text.points.LEFT[2] > 20 end
assert(dressed(tracker.Header) and dressed(tracker.modules[1].Header) and dressed(tracker.modules[2].Header))
local late = { Header = header(tracker) }
tracker:AddModule(late)
assert(dressed(late.Header))

assert(#find(buff, "b") == 1 and #find(buff, "g") == 0)
assert(#find(enchant, "b") == 1 and #find(enchant, "g") == 1 and enchant.TempEnchantBorder.alpha == 0)
assert(#find(magic, "b") == 1 and find(magic, "g")[1].color[3] == 1 and magic.DebuffBorder.alpha == 0)
assert(magic.textures[3].shown and magic.textures[3].atlas == "RaidFrame-Icon-DebuffMagic" and not plain.textures[3].shown)
assert(find(plain, "g")[1].color[1] == 1 and find(plain, "g")[1].color[3] < .2)
assert(#find(hidden, "b") == 0 and hidden.DebuffBorder.alpha == 1, "a secret kind keeps the game's frame")
assert(#anchor.textures == 0)
local function time(point) local p = buff.Duration.points[point] return p and p[2], p and p[3] end
assert(select(2, time("TOP")) == -2 and buff.Duration.layer == "OVERLAY")
grid:UpdateGridLayout() assert(select(2, time("TOP")) == -2)
grid.addIconsToTop = true grid:UpdateGridLayout() assert(select(2, time("BOTTOM")) == 2)
grid.isHorizontal = false grid:UpdateGridLayout() assert(time("RIGHT") == -4)
grid.addIconsToRight = true grid:UpdateGridLayout() assert(time("LEFT") == 4)
grid.isHorizontal, grid.addIconsToTop, grid.addIconsToRight = true, nil, nil
grid:UpdateGridLayout()
magic:Update({ "Debuff", "ui-debuff-border-poison-noicon" })
assert(find(magic, "g")[1].color[2] > .8 and not magic.textures[3].shown)
magic:Update({ "Debuff", c.secret })
assert(#find(magic, "b") == 0 and magic.DebuffBorder.alpha == 1)
magic:Update({ "Buff" })
assert(#find(magic, "b") == 1 and #find(magic, "g") == 0)

assert(timer.Border.alpha == 0 and timer.TextBorder.alpha == 0 and timer.StatusBar.fill.grey and timer.StatusBar.fill.color[1] == .9)
timer:Setup()
assert(timer.StatusBar.fill.grey and timer.StatusBar.fill.color[1] == .9)

local loot = alert(LootAlertSystem, "Background", "BGAtlas", "glow", "shine")
local feat = alert(AchievementAlertSystem, "Background", "GuildBorder", "glow", "shine")
feat.Unlocked = new(feat, "text")
feat.Unlocked:SetTextColor(0, 0, 0)
feat.GuildBorder:Hide()
local other = alert({}, "Background")
for _, a in ipairs({ loot, feat, other }) do AlertFrame:AddAlertFrame(a) assert(a.placed) end
assert(loot.Background.alpha == 0 and loot.BGAtlas.alpha == 0 and loot.glow.scale < .01)
assert(feat.Background.alpha == 0 and feat.Unlocked.ink[1] > .5)
assert(other.Background.alpha == 1, "others stay as they are")
feat.GuildBorder:Show() -- the same frame again, for the guild
AlertFrame:AddAlertFrame(feat)
assert(feat.Background.alpha == 1 and feat.Unlocked.ink[1] == 0 and feat.glow.scale == 1)
feat.GuildBorder:Hide()
AlertFrame:AddAlertFrame(feat)

toast:SetColorTint()
assert(toast.GLine.grey and toast.GLine.color[1] == .9 and toast.GLine2.color[1] == .9)
toast:SetColorTint({})
assert(not toast.GLine.grey and toast.GLine.color[1] == .1, "a color with a meaning stays")

-- Every switch gives its part back.
for _, key in ipairs({ "tracker", "buffs", "timers", "alerts" }) do db[key] = false end
part:ApplyTheme(theme)
local function bareAgain()
    assert(#find(late.Header, "t") == 0 and #find(late.Header, "p") == 0 and late.Header.Background.scale == 1 and late.Header.Text.points.LEFT[2] == 7)
    assert(#find(buff, "b") == 0 and enchant.TempEnchantBorder.alpha == 1 and select(2, time("TOP")) == 0 and buff.Duration.layer == "BACKGROUND" and plain.DebuffBorder.alpha == 1 and #find(plain, "g") == 0)
    assert(timer.Border.alpha == 1 and not timer.StatusBar.fill.grey and timer.StatusBar.fill.color[1] == 1)
    assert(loot.Background.alpha == 1 and loot.glow.scale == 1 and feat.Unlocked.ink[1] == 0)
    assert(not toast.GLine.grey and toast.GLine.color[1] == 1)
end
bareAgain()
timer:Setup() toast:SetColorTint() toast:PlayAnim() plain:Update({ "Debuff", "ui-debuff-border-curse-icon" })
bareAgain()
for _, key in ipairs({ "tracker", "buffs", "timers", "alerts" }) do db[key] = true end
part:ApplyTheme(theme)
assert(dressed(late.Header) and #find(buff, "b") == 1 and loot.Background.alpha == 0)
part:SetEnabled(false)
bareAgain()
part:SetEnabled(true)
part:ApplyTheme(bare)
bareAgain()
for _, name in ipairs(names) do _G[name] = kept[name] end
