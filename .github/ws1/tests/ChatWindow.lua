-- Tabs, ground and icons of the chat: the game's own windows and Chattynator. Off means as it was before.
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local NAMES = [[CreateFrame UIParent hooksecurefunc CHAT_FRAMES ChatFrame1 ChatFrame2 ChatFrame1Tab ChatFrame2Tab ChatFrame1TopTexture ChatFrameMenuButton QuickJoinToastButton
    ChatFrameChannelButton FCFTab_UpdateColors ChattynatorHyperlinkHandler]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] _G[name] = nil end
hooksecurefunc = function(where, name, fn)
    if type(where) == "string" then where, name, fn = _G, where, name end
    local old = where[name]
    where[name] = function(...) old(...) fn(...) end
end
function object:SetHeight(h) self.h = h end
function object:GetVertexColor() return unpack(self.color) end
function object:SetDesaturated(v) self.gray = v end
function object:IsDesaturated() return self.gray or false end
function object:IsObjectType(kind) return kind == "Texture" and self.kind == "texture" end
function object:GetObjectType() return self.kind end
function object:GetDrawLayer() return self.layer end
function object:GetNumRegions() return #self.textures end
function object:GetRegions() return unpack(self.textures) end
function object:GetChildren() return unpack(self.children or {}) end
function object:GetFontString() return self.label end
function object:GetNormalTexture() return self.normal end
local watcher
CreateFrame = function(_, _, parent) watcher = new(parent, "Frame") return watcher end
local function run() watcher.scripts.OnUpdate(watcher, 1) end

local queue = {}
local ns = { Neutral = {}, Skin = {
    IsSecret = function() return false end, Clamp = function(v, a, b) return math.max(a, math.min(b, v)) end,
    Texture = function(theme, key) return theme and theme[key] end,
    Color = function(_, key) if key == "primary" then return 0.5, 0, 0, 1 end return 0.8, 0.2, 0.2, 1 end,
    NewLedger = function() return {} end } }
function ns:RunOutOfCombat(_, fn) queue[#queue + 1] = fn end
function ns:Try(_, fn, ...) fn(...) return true end
local part
ns.Components = { Register = function(_, p) part = p end }
assert(loadfile("PythonUI/Core/Chat.lua"))("PythonUI", ns)
assert(loadfile("PythonUI/Skins/ChatWindow.lua"))("PythonUI", ns)
local db = {} for k, v in pairs(part.defaults) do db[k] = v end
for _, option in ipairs(part.options) do assert(part.defaults[option.key] ~= nil) end
local theme = { frameBorder = "x" }
part:OnInitialize(db)
local function flush() local due = queue queue = {} for _, fn in ipairs(due) do fn() end end
local function on(v) part:SetEnabled(v) flush() end
local function look(t) part:ApplyTheme(t or theme, "ROGUE", "3") flush() end

-- The game's own chat: two docked windows, one of them behind the other
local function tab(name)
    local t = new(nil, "Button") t.w = 80
    t.Left, t.ActiveLeft, t.HighlightLeft = t:CreateTexture(nil, "BACKGROUND"), t:CreateTexture(nil, "BORDER"), t:CreateTexture(nil, "HIGHLIGHT")
    t.glow = t:CreateTexture(nil, "BORDER")
    t.label = new(t, "text") t.label.ink = {1, 0.8, 0}
    _G[name .. "Tab"] = t
    return t
end
CHAT_FRAMES = { "ChatFrame1", "ChatFrame2" }
for i, name in ipairs(CHAT_FRAMES) do
    local w = new(nil, "window") w.name = name w.Background = w:CreateTexture() w.Background.alpha = 0.25
    if i == 2 then w.shown = false end
    _G[name] = w
end
ChatFrame1TopTexture = new(nil, "texture") ChatFrame1TopTexture.alpha = 0.3
local one, two = tab("ChatFrame1"), tab("ChatFrame2")
two.ActiveLeft.shown = false
FCFTab_UpdateColors = function(t, open) t.ActiveLeft.shown = open t.label.ink = {1, 0.8, 0} end
ChatFrameMenuButton = new(nil, "Button") ChatFrameMenuButton.normal = new(nil, "texture")
QuickJoinToastButton = new(nil, "Button") QuickJoinToastButton.FriendsButton = new(nil, "texture")
ChatFrameChannelButton = new(nil, "Button") ChatFrameChannelButton.Icon = new(nil, "texture")
look() on(true)
local function ours(t) return t.textures[5], t.textures[6] end
local function styled(t, open)
    local ground, fill = ours(t)
    assert(t.Left.alpha == 0 and t.HighlightLeft.alpha == 1 and t.glow.alpha == 1 and ground.shown and fill.shown == open)
    if open then assert(fill.path:find("Cast_ROGUE_3", 1, true)) end
end
styled(one, true) styled(two, false)
assert(ChatFrame1.Background.alpha == 0 and ChatFrame1TopTexture.alpha == 0 and ChatFrame1.textures[2].shown and ChatFrame1.textures[2].plain[4] == db.fill)
assert(ChatFrameMenuButton.normal.gray and QuickJoinToastButton.FriendsButton.color[1] > 0.9 and ChatFrameChannelButton.Icon.color[1] == 1 and not ChatFrameChannelButton.Icon.gray)
-- The game fades its background when the mouse comes: it stays hidden, and the last wish is kept.
ChatFrame1.Background:SetAlpha(0.6) assert(ChatFrame1.Background.alpha == 0)
-- Another tab is chosen
FCFTab_UpdateColors(one, false) FCFTab_UpdateColors(two, true)
styled(one, false) styled(two, true)
assert(one.label.ink[2] < 0.7 and two.label.ink[2] == 1)
-- A tab with a color of its own, such as a whisper, keeps it
two.selectedColorTable = {r=1, g=0.5, b=1} FCFTab_UpdateColors(two, true) assert(two.label.ink[2] == 0.8) two.selectedColorTable = nil
-- Off: everything as before
on(false)
assert(one.Left.alpha == 1 and ChatFrame1.Background.alpha == 0.6 and ChatFrame1TopTexture.alpha == 0.3 and not watcher.shown)
for _, t in ipairs({one, two}) do local a, b = ours(t) assert(not a.shown and not b.shown and t.label.ink[2] == 0.8) end
assert(not ChatFrame1.textures[2].shown and not ChatFrameMenuButton.normal.gray and ChatFrameMenuButton.normal.color[2] == 1)
-- Each switch by itself, and a theme without art changes nothing
on(true) db.tabs = false look() assert(one.Left.alpha == 1 and ChatFrame1.Background.alpha == 0)
db.tabs, db.ground, db.buttons = true, false, false look() assert(one.Left.alpha == 0 and ChatFrame1.Background.alpha == 0.6 and ChatFrameMenuButton.normal.color[2] == 1)
db.ground, db.buttons = true, true look({}) assert(one.Left.alpha == 1 and ChatFrame1.Background.alpha == 0.6)
local count = #one.textures look() look() run() assert(#one.textures == count and one.Left.alpha == 0)
on(false)

-- Chattynator
local host = new(nil, "Frame")
local w = new(host, "Frame") w.ScrollingMessages, w.background = new(w), w:CreateTexture() w.background.alpha = 0.8
host.children = { w, new(host, "Frame") }
local function chat(color)
    local t = new(w, "Button") t.w, t.color, t.flashing = 90, color, false
    t.Left = t:CreateTexture(nil, "BACKGROUND") t.LeftFlash = t:CreateTexture(nil, "BORDER")
    t.FlashAnimation = t:CreateAnimationGroup()
    t.label = new(t, "text") t.label.ink = {1, 1, 0}
    function t:SetFlashing(v) self.flashing = v self.FlashAnimation.playing = v end
    return t
end
local a, b = chat({r=0, g=1, b=1}), chat({r=0, g=1, b=0}) a.selected = true
local button = new(w, "Button") button.Icon = new(button, "texture")
w.TabsBar, w.ButtonsBar = { Tabs = {a, b} }, { buttons = {button} }
ChattynatorHyperlinkHandler = host
on(true)
assert(a.Left.alpha == 0 and a.LeftFlash.alpha == 0 and a.textures[4].shown and not b.textures[4].shown and w.background.alpha == 0)
assert(button.Icon.color[1] > 0.9 and not button.Icon.gray)
-- A new message: our calm pulse in place of its flash
b:SetFlashing(true) assert(not b.FlashAnimation.playing) run() assert(b.textures[5].shown and not a.textures[5].shown)
a.selected, b.selected = false, true b:SetFlashing(false) run()
assert(not b.textures[5].shown and b.textures[4].shown and not a.textures[4].shown)
db.tabColor = true look() assert(b.textures[4].plain[2] == 0.5 and b.textures[4].plain[1] == 0)
-- A new tab, and another look with its own box
w.TabsBar.Tabs[3] = chat({r=1, g=1, b=1}) run() assert(w.TabsBar.Tabs[3].Left.alpha == 0)
local old = w.background w.background = new(w, "Frame") run() assert(old.alpha == 0.8 and w.background.alpha == 0)
on(false) assert(a.Left.alpha == 1 and w.background.alpha == 1 and button.Icon.color[1] == 1)
b:SetFlashing(true) assert(b.FlashAnimation.playing)
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
