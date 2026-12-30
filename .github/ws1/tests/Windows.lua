-- Art on the game's own windows: every piece of metal goes and comes back, the map, late windows and gear slots.
local c, ns = ...
local kept = {CreateFrame=CreateFrame, UIParent=UIParent, hooksecurefunc=hooksecurefunc}
local object, all = {}, {}
object.__index = function(_, k)
    return object[k] or type(k) == "string" and (k:match("^Set%u") or k:match("^ClearAll")) and function() end or nil
end
local function new(kind, parent, more)
    local f = setmetatable({kind=kind, parent=parent, shown=true, alpha=1, level=(parent and parent.level or 0) + 1,
        hooks={}, scripts={}, events={}, regions={}, children={}}, object)
    for k, v in pairs(more or {}) do f[k] = v end
    if parent then local list = kind == "Frame" and parent.children or parent.regions; list[#list + 1] = f end
    all[#all + 1] = f
    return f
end
function object:CreateTexture() return new("Texture", self) end
function object:CreateMaskTexture() return new("Mask", self) end
function object:AddMaskTexture(mask) self.mask = mask end
function object:EnableMouse(on) assert(on == false) end -- our art never catches a click
function object:RegisterEvent(event) self.events[event] = true end
function object:SetScript(name, fn) self.scripts[name] = fn end
function object:HookScript(name, fn) self.hooks[name] = fn end
function object:SetShown(v) assert(type(v) == "boolean"); self.shown = v end
function object:SetAlpha(v) self.alpha = v end
function object:GetAlpha() return self.alpha end
function object:SetTexture(v) self.path = v end
function object:SetVertexColor(...) self.color = {...} end
function object:SetFrameLevel(v) assert(v >= 0); self.level = v end
function object:GetFrameLevel() return self.level end
function object:GetObjectType() return self.kind end
function object:GetAtlas() return self.atlas end
function object:GetRegions() return unpack(self.regions) end
function object:GetChildren() return unpack(self.children) end
function object:GetWidth() return 37 end
function object:GetSize() return self.width or 338, self.height or 496 end
function object:SetSize(w, h) assert(w > 0 and h > 0); self.width, self.height = w, h end
function object:Show() self.shown = true end
function object:Hide() self.shown = false end
function object:SetTexCoord(...) self.coords = {...} end
function object:GetID() return self.id end
function object:GetNormalTexture() end
function object:IsShown() return self.shown end
function object:SetPoint(point, x, y, ...)
    if type(x) == "number" then self.x, self.y = x, y end
    self.point = {point, x, y, ...}
end
function object:GetNumPoints() return self.point and 1 or 0 end
function object:GetPoint() return unpack(self.point) end
function object:SetTextColor(...) self.text = {...} end
function object:GetTextColor() return unpack(self.text) end
function object:SetDesaturated(v) self.gray = v end
function object:IsDesaturated() return self.gray or false end
function object:GetVertexColor() return unpack(self.color or {1, 1, 1, 1}) end
function object:ForEachFrame(fn) for _, row in ipairs(self.children) do fn(row) end end
function object:SetChecked(on) self.SelectedTexture:SetShown(on) end
kept.CreateColor, kept.ScrollUtil = CreateColor, ScrollUtil
CreateColor = function(...) return {...} end
local acquired = {}
ScrollUtil = {AddAcquiredFrameCallback=function(box, fn, owner) assert(owner and not acquired[box]); acquired[box] = fn end}
UIParent = new("Frame")
CreateFrame = function(_, _, parent) return new("Frame", parent or UIParent) end
ITEM_QUALITY_COLORS = {[1]={r=1, g=1, b=1}, [4]={r=0.6, g=0.2, b=0.9}}

local PIECES = {"TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge"}
local function template(host)
    host.NineSlice = new("Frame", host, {level=host.level + 500})
    host.PortraitContainer = new("Frame", host, {level=host.level + 400})
    for _, name in ipairs(PIECES) do host.NineSlice[name] = new("Texture", host.NineSlice) end
    return host
end
local function metal(host) -- how many pieces of the game's border can be seen
    local n = 0
    for _, name in ipairs(PIECES) do n = n + host.NineSlice[name].alpha end
    return n
end
local function find(host, path) -- visible textures of ours inside a window
    local n = 0
    local function look(frame)
        if not frame.shown then return end
        for _, t in ipairs(frame.regions) do if t.shown and t.path == path then n = n + 1 end end
        for _, child in ipairs(frame.children) do look(child) end
    end
    look(host)
    return n
end

CharacterFrame, QuestFrame, GossipFrame = template(new("Frame", UIParent)), template(new("Frame", UIParent)), template(new("Frame", UIParent))
CharacterFrame.RightPaneHost = new("Frame", CharacterFrame)
local divider = new("Texture", new("Frame", CharacterFrame.RightPaneHost), {atlas="common-framedivider"})
WorldMapFrame = new("Frame", UIParent)
WorldMapFrame.BorderFrame = template(new("Frame", WorldMapFrame))
local full = false
function WorldMapFrame:IsMaximized() return full end
local function slot(id)
    local b = new("Frame", CharacterFrame, {id=id})
    b.IconBorder, b.BorderFrame = new("Texture", b), new("Frame", b)
    new("Texture", b.BorderFrame)
    return b
end
CharacterHeadSlot, CharacterNeckSlot, CharacterMainHandSlot = slot(1), slot(2), slot(3)
-- The ammunition has no frame of its own for its socket.
CharacterAmmoSlot = new("Frame", CharacterFrame, {id=0})
CharacterAmmoSlot.socket = new("Texture", CharacterAmmoSlot, {GetDrawLayer=function() return "BACKGROUND" end})
CharacterAmmoSlot.icon = new("Texture", CharacterAmmoSlot, {GetDrawLayer=function() return "BORDER" end})
local quality = {4, 1}
GetInventoryItemQuality = function(unit, id) assert(unit == "player"); return quality[id] end
PaperDollItemSlotButton_Update = function() end
local update
hooksecurefunc = function(name, fn, late)
    if type(name) == "table" then
        local old = name[fn]
        name[fn] = function(...) old(...); late(...) end
        return
    end
    assert(name == "PaperDollItemSlotButton_Update" and not update)
    update = fn
end

-- Side tabs, the book of professions and the stats
local function tab(parent)
    local t = new("Frame", parent)
    t.Icon, t.Background, t.SelectedTexture = new("Texture", t), new("Texture", t), new("Texture", t, {shown=false})
    return t
end
local function pane(name)
    local p = new("Frame", UIParent) -- apart, so that its art is counted on its own
    p.Border, p.ClassBackground, p.ScrollBox = new("Texture", p), new("Texture", p), new("Frame", p)
    _G[name] = p
    return p
end
local function line(box, key)
    local row = new("Frame", box)
    row.Background, row[key] = new("Texture", row), new("Text", row, {text={1, .82, 0}})
    return row
end
CharacterFrame.ModeTabs = new("Frame", CharacterFrame)
CharacterFrame.ModeTabs.Tabs = {tab(CharacterFrame.ModeTabs), tab(CharacterFrame.ModeTabs)}
CharacterFrame.ModeTabs.Tabs[1]:SetChecked(true)
QuestMapFrame = new("Frame", WorldMapFrame)
QuestMapFrame.TabButtons = {tab(QuestMapFrame)}
local stats, pet = pane("CharacterStatsPaneScrollBox"), pane("CharacterStatsPanePetScrollBox")
local head, value = line(stats.ScrollBox, "Title"), line(stats.ScrollBox, "Label")

local part
local waiting
local world = setmetatable({Components={Register=function(_, it) part = it end}, Aura={MEDIA="m/"}}, {__index=ns})
local fighting = false
function world:RunOutOfCombat(_, fn) if fighting then waiting = fn else fn() end end
for _, file in ipairs({"Util", "Windows"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", world) end
local textures = {frameBorder="f", windowPanel="p", portraitRing="r", padButton="o", windowCrest="c", buttonBorder="b", windowWrap="w", minimapFlanks="m", slotFrame="s", buttonHover="h", windowHeader="t"}
local theme = {name="x", colors={accent={1, 0, 0, 1}, glow={0, .5, 1, 1}}, textures=textures, style={}}
local db = {}
for k, v in pairs(part.defaults) do db[k] = v end
part:OnInitialize(db)
part:SetScale(1)
part:SetEnabled(true)
part:ApplyTheme(theme)

local border = WorldMapFrame.BorderFrame
for _, host in ipairs({CharacterFrame, QuestFrame, GossipFrame, border}) do
    assert(metal(host) == 0 and find(host, "p") == 1 and find(host, "r") == 4 and find(host, "c") == 1 and find(host, "o") == 0)
    assert(host.NineSlice.alpha == 1) -- other addons copy the pieces, not the frame
end
assert(divider.alpha == 0)
-- The title's ground is behind the picture, the art above the metal and below title and close button.
local base = CharacterFrame.level
for _, f in ipairs(CharacterFrame.children) do
    if find(f, "p") == 1 then assert(f.level < base + 400) end
    if find(f, "c") == 1 then assert(f.level > base + 500 and f.level < base + 510) end
end
CharacterFrame.NineSlice.level, CharacterFrame.PortraitContainer.level = 900, 800 -- the game lifts the window
CharacterFrame.hooks.OnShow()
for _, f in ipairs(CharacterFrame.children) do if find(f, "c") == 1 then assert(f.level > 900 and f.level < 910) end end

-- The large art: once behind the window and once as a band on its edge, without gaps, also after a resize.
local function wraps(window, host)
    local back, front
    for _, frame in ipairs(all) do
        if frame.kind == "Frame" and frame.parent then
            for _, t in ipairs(frame.regions) do
                if t.path == "w" then
                    if frame.parent == window and frame.level < window.level + 100 then back = frame elseif frame.parent.parent == host then front = frame end
                end
            end
        end
    end
    return back, front
end
local function covers(frame, width, x0, band) -- the top side from x0 to the right end
    local list = {}
    for _, t in ipairs(frame.regions) do
        if t.path == "w" and t.shown and t.y == band then list[#list + 1] = t end
    end
    table.sort(list, function(a, b) return a.x < b.x end)
    assert(math.abs(list[1].x - x0) < .01)
    local x = x0
    for _, t in ipairs(list) do
        assert(math.abs(t.x - x) < .01, "gap") -- each piece starts where the last one ends
        for _, c in ipairs(t.coords) do assert(c >= 0 and c <= 1) end
        x = x + t.width
    end
    assert(math.abs(x - (width + band)) < .01)
    return #list
end
local back, front = wraps(QuestFrame, QuestFrame)
assert(back.level < QuestFrame.level and front.level > QuestFrame.NineSlice.level)
assert(find(back, "m") == 2 and covers(back, 338, -40, 40) == 4 and covers(front, 338, 49, 3) == 3)
QuestFrame.width = 1154
QuestFrame.hooks.OnSizeChanged()
local wide = covers(back, 1154, -40, 40)
covers(front, 1154, 49, 3)
QuestFrame.width = 338
QuestFrame.hooks.OnSizeChanged()
assert(wide > 9 and covers(back, 338, -40, 40) == 4)
back, front = wraps(WorldMapFrame, border)
assert(back.level < WorldMapFrame.level and back.shown) -- behind the map's own tabs, not above them
db.wrap = false
part:ApplyTheme(theme)
assert(not back.shown and find(border, "f") == 8 and find(border, "w") == 0) -- the slim border and the title's line
db.wrap = true
part:ApplyTheme(theme)
assert(back.shown and find(border, "f") == 1 and find(border, "w") > 0)

-- The map in full size keeps the look of the game.
full = true
WorldMapFrame.hooks.OnSizeChanged()
assert(metal(border) == 8 and find(border, "c") == 0 and not back.shown and metal(QuestFrame) == 0)
full = false
WorldMapFrame.hooks.OnSizeChanged()
assert(metal(border) == 0 and find(border, "c") == 1)

-- Gear slots: the slim frame on each, a line in the color of the quality only for uncommon and better items.
for _, b in ipairs({CharacterHeadSlot, CharacterNeckSlot, CharacterMainHandSlot, CharacterAmmoSlot}) do
    assert(find(b, "b") == 1 and find(b, "s") == 0)
    for _, t in ipairs(b.regions) do
        if t.path == "b" then assert(t.width > 37 and t.width < 43) end -- the next slot begins after 43 units
        if t.path == "h" then assert(t.width < 43) end
    end
end
assert(CharacterAmmoSlot.socket.alpha == 0 and CharacterAmmoSlot.icon.alpha == 1)
assert(find(CharacterHeadSlot, "h") == 1 and find(CharacterNeckSlot, "h") == 0 and find(CharacterMainHandSlot, "h") == 0)
assert(CharacterHeadSlot.IconBorder.alpha == 0 and CharacterHeadSlot.BorderFrame.regions[1].alpha == 0)
quality[1], quality[3] = nil, 4
CharacterHeadSlot.IconBorder.alpha = 1 -- as after SetVertexColor
update(CharacterHeadSlot)
update(CharacterMainHandSlot)
update(new("Frame", UIParent)) -- not one of ours
assert(find(CharacterHeadSlot, "b") == 1 and find(CharacterHeadSlot, "h") == 0 and CharacterHeadSlot.IconBorder.alpha == 0 and find(CharacterMainHandSlot, "h") == 1)

-- Side tabs: a frame on each, light on the chosen one, which changes with the game's.
local first, second = unpack(CharacterFrame.ModeTabs.Tabs)
local function framed(t, chosen)
    return find(t, "s") == 1 and find(t, "h") == (chosen and 1 or 0) and t.Background.alpha == 0 and t.SelectedTexture.alpha == 0 and t.Icon.alpha == 1
end
local function plain(t) return find(t, "s") + find(t, "h") == 0 and t.Background.alpha == 1 and t.SelectedTexture.alpha == 1 end
assert(framed(first, true) and framed(second) and framed(QuestMapFrame.TabButtons[1]))
first:SetChecked(false)
second:SetChecked(true)
assert(framed(first) and framed(second, true))
for _, t in ipairs(first.regions) do -- nothing of the frame lies far inside the window
    if t.path == "s" then assert(27.5 + t.x - t.width / 2 > -5 and 27.5 + t.x + t.width / 2 < 75 and t.height / 2 < 55 - 45 / 2 + 8) end
end

-- Stats: titles and lines in the colors of the theme, also lines that the list takes up later.
local function themed(row)
    if row.Title then return find(row, "t") == 3 and row.Background.alpha == 0 and row.Title.text[3] > .9 end
    return row.Background.gray and row.Background.color[2] == .5 and row.Label.text[1] == 0 and row.Background.alpha == 1
end
local function original(row)
    local text = row.Title or row.Label
    return find(row, "t") == 0 and row.Background.alpha == 1 and not row.Background.gray and text.text[2] == .82
end
assert(themed(head) and themed(value) and stats.Border.alpha == 0 and stats.ClassBackground.alpha == 0 and pet.Border.alpha == 0)
assert(find(stats, "f") == 8 and find(stats, "c") == 1 and find(stats, "p") == 1)
local more = line(new("Frame", nil), "Label") -- made while the list scrolls
acquired[stats.ScrollBox]({}, more, {}, true)
acquired[pet.ScrollBox]({}, value, {}, false)
acquired[stats.ScrollBox]({}, new("Frame", nil), {}, true) -- another addon's line
assert(themed(more) and themed(value))

-- The spellbook arrives when it is first opened, and never changes during a fight.
local events
for _, f in ipairs(all) do if f.events.ADDON_LOADED then assert(not events); events = f end end
PlayerSpellsFrame = template(new("Frame", UIParent))
function PlayerSpellsFrame:IsMaximized() return true end -- wide, but not over the whole screen
fighting = true
events.scripts.OnEvent()
assert(metal(PlayerSpellsFrame) == 8)
fighting = false
waiting()
assert(metal(PlayerSpellsFrame) == 0 and find(PlayerSpellsFrame, "r") == 4)

-- So do talents (the same window), professions, legacy and collections: each in its own size, tabs outside stay on top.
PlayerSpellsFrame.width, PlayerSpellsFrame.height = 1218, 708
PlayerSpellsFrame.hooks.OnSizeChanged()
back, front = wraps(PlayerSpellsFrame, PlayerSpellsFrame)
assert(back.shown and find(PlayerSpellsFrame, "c") == 1 and covers(back, 1218, -40, 40) > 9 and covers(front, 1218, 49, 3) > 8)
local late = {ProfessionsFrame={750, 594, "professions"}, LegacySystemFrame={920, 575, "legacy"}, CollectionsJournal={703, 606, "collections"}}
for name, it in pairs(late) do
    local window = template(new("Frame", UIParent, {width=it[1], height=it[2]}))
    local chosen, other = tab(window), tab(window)
    chosen:SetChecked(true)
    if name == "ProfessionsFrame" then
        window.ProfessionsOverviewTab, window.rightProfessionTabs = chosen, {other}
        window.BookPage = new("Frame", window)
        window.BookPage.ProfessionsContentFrame = {}
        for _, key in ipairs({"PrimaryProfession1", "PrimaryProfession2", "SecondaryProfession1"}) do
            local b = new("Frame", window.BookPage)
            b.IconBorder, b.IconTextureOverlay, b.IconTexture, b.spellString = new("Texture", b), new("Texture", b), new("Texture", b), new("Text", b)
            b.spellString.point = {"LEFT", b, "RIGHT", 5, 7}
            window.BookPage.ProfessionsContentFrame[key] = {spellButtons={b}}
        end
    elseif name == "LegacySystemFrame" then window.Tabs = {chosen, other}
    else window.TabContainer = {Tabs={chosen, other}} end
    _G[name] = window
    events.scripts.OnEvent()
    back, front = wraps(window, window)
    assert(metal(window) == 0 and find(window, "p") == 1 and find(window, "r") == 4 and find(window, "c") == 1 and find(window, "m") == 2, name)
    assert(back.level < window.level and front.level > window.NineSlice.level)
    covers(back, it[1], -40, 40)
    covers(front, it[1], 49, 3)
    assert(framed(chosen, true) and framed(other), name)
    local spell = window.BookPage and window.BookPage.ProfessionsContentFrame.PrimaryProfession2.spellButtons[1]
    local function book(on)
        if not spell then return true end
        return find(spell, "s") == (on and 1 or 0) and find(spell, "h") == 0 and spell.IconTexture.alpha == 1 and spell.IconBorder.alpha == (on and 0 or 1)
            and spell.IconTextureOverlay.alpha == (on and 0 or 1) and (spell.spellString.point[4] > 5) == on
    end
    assert(book(true))
    db[it[3]] = false
    part:ApplyTheme(theme)
    assert(plain(chosen) and plain(other) and book(false), name)
    assert(metal(window) == 8 and find(window, "p") + find(window, "w") + find(window, "c") == 0 and metal(PlayerSpellsFrame) == 0, name)
    db[it[3]] = true
    part:ApplyTheme(theme)
    assert(metal(window) == 0 and framed(chosen, true) and book(true), name)
end

-- Switches
db.quest, db.ring, db.crest, db.slots, db.tabs, db.stats = false, false, false, false, false, false
part:ApplyTheme(theme)
assert(metal(QuestFrame) == 8 and metal(GossipFrame) == 8 and find(QuestFrame, "p") == 0 and metal(CharacterFrame) == 0)
assert(find(CharacterFrame, "r") == 0 and find(CharacterFrame, "o") == 1 and find(CharacterFrame, "c") == 0)
assert(find(CharacterHeadSlot, "b") == 0 and CharacterAmmoSlot.socket.alpha == 1 and CharacterHeadSlot.IconBorder.alpha == 1 and CharacterHeadSlot.BorderFrame.regions[1].alpha == 1)
assert(plain(first) and plain(second) and original(head) and original(value) and original(more) and stats.Border.alpha == 1)
second:SetChecked(true)
acquired[stats.ScrollBox]({}, more, {}, false)
assert(plain(second) and original(more))
db.quest, db.ring, db.crest, db.slots, db.tabs, db.stats = true, true, true, true, true, true
-- A theme without our textures, and the switch of the whole part, bring everything back.
for _, off in ipairs({function() part:ApplyTheme({textures={}}) end, function() part:SetEnabled(false) end}) do
    part:SetEnabled(true)
    part:ApplyTheme(theme)
    assert(metal(CharacterFrame) == 0 and find(CharacterHeadSlot, "b") > 0 and themed(head) and framed(second, true))
    off()
    for _, host in ipairs({CharacterFrame, QuestFrame, GossipFrame, border, PlayerSpellsFrame, ProfessionsFrame, LegacySystemFrame, CollectionsJournal}) do
        assert(metal(host) == 8 and find(host, "p") + find(host, "f") + find(host, "r") + find(host, "c") + find(host, "w") + find(host, "m") == 0)
    end
    assert(divider.alpha == 1 and CharacterHeadSlot.IconBorder.alpha == 1 and find(CharacterHeadSlot, "b") == 0)
    assert(plain(first) and plain(second) and original(head) and original(value) and original(more) and stats.ClassBackground.alpha == 1 and pet.Border.alpha == 1)
end

-- Friends list and other menus: a component of its own that also works while the windows are off.
local windows = part
function object:GetDrawLayer() return self.layer end
local function dialog(host, header) -- its metal belongs to the border itself
    for _, name in ipairs(PIECES) do host[name] = new("Texture", host) end
    host.Bg = new("Texture", host)
    host.level = host.parent.level -- useParentLevel in the template
    return host
end
local function edges(host, names)
    local n = 0
    for _, name in ipairs(names or PIECES) do n = n + host[name].alpha end
    return n
end
local made = {}
local function named(name, more) local f = new("Frame", UIParent, more); _G[name] = f; made[#made + 1] = name; return f end

local social = template(named("SocialUIFrame"))
local pool = {tab(social), tab(social)}
local free = tab(social) -- waits in the pool
social.socialTabPool = {EnumerateActive=function() local i = 0; return function() i = i + 1; return pool[i] end end}
social.RefreshTabs = function() pool[3] = free end
social.IgnoreListFrame = template(new("Frame", social))
social.BattleNetBroadcastFrame = new("Frame", social, {width=300, height=120})
social.BattleNetBroadcastFrame.Border = dialog(new("Frame", social.BattleNetBroadcastFrame))
pool[1]:SetChecked(true)

local menu = named("GameMenuFrame", {width=260, height=420})
menu.Border, menu.Header = dialog(new("Frame", menu)), new("Frame", menu)
for _, key in ipairs({"LeftBG", "CenterBG", "RightBG"}) do menu.Header[key] = new("Texture", menu.Header) end
local popup = named("StaticPopup1", {width=320, height=90})
popup.BG = new("Frame", popup, {level=popup.level})
popup.BG.Top, popup.BG.Bottom = new("Texture", popup.BG), new("Texture", popup.BG)
local BASIC = {"TopLeftCorner", "TopRightCorner", "BotLeftCorner", "BotRightCorner", "TopBorder", "BottomBorder", "LeftBorder", "RightBorder", "TitleBg"}
local taxi = named("TaxiFrame", {width=590, height=608})
for _, key in ipairs(BASIC) do taxi[key] = new("Texture", taxi) end
local guild = template(named("CommunitiesFrame", {width=814, height=426}))
local function bookmark(parent)
    local b = new("Frame", parent)
    b.Icon, b.strip = new("Texture", b, {layer="ARTWORK"}), new("Texture", b, {layer="BORDER"})
    return b
end
guild.ChatTab, guild.GuildFinderFrame = bookmark(guild), new("Frame", guild)
guild.GuildFinderFrame.ClubFinderSearchTab = bookmark(guild.GuildFinderFrame)
local party = named("LFGParentFrame")
party.ListingTab, party.BrowsingTab, party.WhoListingTab = tab(party), tab(party), tab(party)
template(named("LFGBrowseFrame"))

assert(loadfile("PythonUI/Skins/Menus.lua"))("PythonUI", world)
assert(loadfile("PythonUI/Skins/SettingsLook.lua"))("PythonUI", world) -- without its window it does nothing
local menus, settings = part, {}
assert(menus ~= windows and menus.id == "menus")
for k, v in pairs(menus.defaults) do settings[k] = v end
local keys, count = {}, 2 -- the switch of the whole part and its size
for _, option in ipairs(menus.options) do assert(settings[option.key] == true); keys[option.key] = true; count = count + 1 end
assert(count <= 14)
for _, item in ipairs(world.WindowArt.windows) do
    if item.owner then assert(keys[item.key], item.name .. " has no switch") else assert(windows.defaults[item.key]) end
end
menus:OnInitialize(settings)
menus:SetScale(1)
menus:SetEnabled(true)
menus:ApplyTheme(theme)

local function ours(host) return find(host, "p") + find(host, "f") + find(host, "r") + find(host, "c") + find(host, "w") + find(host, "m") + find(host, "s") + find(host, "h") + find(host, "t") end
local function blizzards() -- everything of the game is back and nothing of ours is left
    for _, host in ipairs({social, social.IgnoreListFrame, guild, LFGBrowseFrame}) do assert(metal(host) == 8) end
    assert(edges(menu.Border) == 8 and edges(social.BattleNetBroadcastFrame.Border) == 8 and edges(taxi, BASIC) == 9)
    assert(popup.BG.Top.alpha == 1 and popup.BG.Bottom.alpha == 1 and menu.Border.Bg.alpha == 1 and menu.Header.CenterBG.alpha == 1)
    assert(guild.ChatTab.strip.alpha == 1 and plain(pool[1]) and plain(party.ListingTab))
    for _, host in ipairs({social, menu, popup, taxi, guild, party, LFGBrowseFrame}) do assert(ours(host) == 0) end
end
local function dressed()
    assert(metal(social) == 0 and find(social, "r") == 4 and framed(pool[1], true) and framed(pool[2]))
    assert(metal(social.IgnoreListFrame) == 0 and find(social.IgnoreListFrame, "r") == 0) -- it has no picture
    assert(edges(social.BattleNetBroadcastFrame.Border) == 0 and find(social.BattleNetBroadcastFrame, "w") == 0)
    -- The game menu: large art, a plate behind its title instead of a crest, our ground.
    assert(edges(menu.Border) == 0 and find(menu, "w") > 0 and find(menu.Header, "t") == 3 and menu.Header.LeftBG.alpha == 0 and menu.Border.Bg.alpha == 0)
    assert(find(menu.Header, "p") == 1) -- and the border stays below that title
    for _, f in ipairs(all) do if f.parent == menu.Border and f.kind == "Frame" then assert(f.level < menu.Header.level) end end
    assert(edges(taxi, BASIC) == 0 and find(taxi, "w") > 0 and find(taxi, "r") + find(taxi, "o") == 0)
    assert(popup.BG.Top.alpha == 0 and popup.BG.Bottom.alpha == 0 and find(popup, "f") == 8 and find(popup, "w") == 0)
    for _, b in ipairs({guild.ChatTab, guild.GuildFinderFrame.ClubFinderSearchTab}) do
        assert(find(b, "s") == 1 and find(b, "h") == 0 and b.strip.alpha == 0 and b.Icon.alpha == 1)
    end
    assert(metal(LFGBrowseFrame) == 0 and framed(party.ListingTab) and framed(party.WhoListingTab))
end
dressed()
assert(metal(CharacterFrame) == 8 and ours(CharacterFrame) == 0) -- the other windows are still off
assert(plain(free))
social:RefreshTabs() -- a tab that comes later, as for a raid
assert(framed(free))
-- The game measures these by their children and textures: ours must belong to the border.
for _, f in ipairs(all) do
    if f.parent == popup then assert(f == popup.BG) end
    if f.parent == menu then assert(f == menu.Border or f == menu.Header) end
end
-- A dialog is as large as the text in it.
popup.height = 140
popup.hooks.OnSizeChanged()
popup.hooks.OnShow()
assert(find(popup, "f") == 8)
-- Each switch alone, the part, and a theme without our textures
settings.system, settings.popups = false, false
menus:SetEnabled(true)
assert(edges(menu.Border) == 8 and ours(menu) == 0 and ours(popup) == 0 and metal(social) == 0)
settings.system, settings.popups = true, true
menus:SetEnabled(true)
dressed()
menus:SetEnabled(false)
blizzards()
menus:SetEnabled(true)
dressed()
windows:ApplyTheme({textures={}})
blizzards()
windows:ApplyTheme(theme)
windows:SetEnabled(true)
dressed()
assert(metal(CharacterFrame) == 0)

-- The inside of the settings: our plates follow the rows with a title, and nothing of ours is on a row.
do
    local panel = template(named("SettingsPanel"))
    function object:IsVisible() return self.shown end
    panel.Bg, panel.Container = new("Frame", panel), new("Frame", panel)
    local inner = new("Texture", panel)
    local list = new("Frame", panel.Container) panel.Container.SettingsList = list
    list.Header, list.ScrollBox = new("Frame", list), new("Frame", list)
    local divider = new("Texture", list.Header)
    list.Header.Title = new("FontString", list.Header)
    local frames = {}
    function list.ScrollBox:GetFrames() return frames end
    local function row(title)
        local r = new("Frame", list.ScrollBox) if title then r.Title = new("FontString", r) end
        local kept = {} for k, v in pairs(r) do kept[k] = v end
        return setmetatable({}, { __index=r, __newindex=function() error("a field on a row of the game") end }), r, kept
    end
    local rows, real, before = {}, {}, {}
    for i = 1, 5 do rows[i], real[i], before[i] = row(i ~= 2) end
    frames = { rows[1], rows[2], rows[3] }
    menus:SetEnabled(true)
    local ground for _, f in ipairs(panel.children) do if f.scripts.OnUpdate then ground = f end end
    assert(ground and ground.shown and ground.level == panel.level and panel.Bg.alpha + inner.alpha + divider.alpha == 0)
    assert(find(ground, "f") == 8 and find(ground, "p") == 1)
    local function plates()
        local n = 0
        for _, f in ipairs(panel.children) do
            if f ~= ground then for _, t in ipairs(f.regions) do if f.shown and t.shown and t.path == "t" then n = n + 1 end end end
        end
        return n
    end
    local function step() ground.scripts.OnUpdate(ground, .02) end
    step() assert(plates() == 6) -- the page and two headings, two pieces each
    frames = { rows[3], rows[4], rows[5], rows[1] } step() assert(plates() == 10)
    real[4].shown = false step() assert(plates() == 8)
    frames = {} step() assert(plates() == 2)
    list.shown = false step() assert(plates() == 0) -- a page that is no list
    list.shown = true frames = { rows[1] } step() assert(plates() == 4)
    for i, r in ipairs(real) do
        assert(#r.children == 0 and next(r.hooks) == nil and next(r.scripts) == nil)
        for k in pairs(r) do assert(before[i][k] ~= nil or k == "shown", k) end
    end
    panel.level = 40 panel.hooks.OnShow() assert(ground.level == 40)
    settings.system = false menus:SetEnabled(true)
    assert(not ground.shown and plates() == 0 and panel.Bg.alpha == 1 and inner.alpha == 1 and divider.alpha == 1)
    settings.system = true menus:SetEnabled(true) step() assert(ground.shown and plates() == 4 and inner.alpha == 0)
    windows:ApplyTheme({textures={}}) assert(not ground.shown and inner.alpha == 1 and plates() == 0)
    windows:ApplyTheme(theme) step() assert(plates() == 4)
    -- A window that is built in another way: no plates, no error
    frames = nil step() step() assert(plates() == 0 and ground.shown)
    menus:SetEnabled(true) assert(plates() == 0)
    menus:SetEnabled(false) assert(not ground.shown and inner.alpha == 1)
    menus:SetEnabled(true)
end
menus:SetEnabled(false)
blizzards()
assert(metal(CharacterFrame) == 0)
windows:SetEnabled(false)

-- The scoreboard and the end screen, and the panel behind the score: they work while the windows are off.
local function board(name, content, strip)
    local w = template(named(name, {width=1024, height=420}))
    w[content] = new("Frame", w)
    w[content][strip] = new("Frame", w[content])
    w.stone = new("Texture", w[content][strip])
    return w
end
local live, final = board("PVPMatchScoreboard", "Content", "ScrollCategories"), board("PVPMatchResults", "content", "scrollCategories")
local score = named("UIWidgetTopCenterContainerFrame", {width=10, height=10})
function score:IsVisible() return self.shown end
local place, watched, plate, painted = "none", {}, nil, nil
kept.IsInInstance, kept.GetInstanceInfo = IsInInstance, GetInstanceInfo
local map = 529
GetInstanceInfo = function() return "", place, 0, "", 0, 0, false, map end
IsInInstance = function() return place ~= "none", place end
world.Borders = {Watch=function(_, owner) watched[#watched + 1] = owner end}
world.Plaque = {New=function(parent, style)
    assert(parent == UIParent and style.keep, "the game must not find our panel in its container")
    plate = {frame=new("Frame", parent), shown=false}
    function plate:Paint(_, options, scale) painted = options; self.scale = scale end
    function plate:SetShown(v) assert(type(v) == "boolean"); self.shown = v end
    return plate
end}
local children = #score.children
assert(loadfile("PythonUI/Skins/Scoreboard.lua"))("PythonUI", world)
local pvp = part
assert(pvp.id == "scoreboard" and #pvp.options <= 12)
local own = {}
for k, v in pairs(pvp.defaults) do own[k] = v end
for _, option in ipairs(pvp.options) do assert(own[option.key] == true) end
pvp:OnInitialize(own)
pvp:SetScale(1)
pvp:SetEnabled(true)
pvp:ApplyTheme(theme)
local function board_on(w) return metal(w) == 0 and find(w, "w") > 0 and find(w, "r") == 0 end
assert(board_on(live) and board_on(final) and live.stone.gray and find(live.Content, "p") == 1 and find(final.content, "p") == 1)
assert(metal(CharacterFrame) == 8 and plate and not plate.shown)
-- The score: only in a battleground and only while there is something in it
local events
for _, f in ipairs(all) do if f.events.ZONE_CHANGED_NEW_AREA then events = f end end
place = "party" events.scripts.OnEvent() assert(not events.scripts.OnUpdate and not plate.shown)
place = "pvp" events.scripts.OnEvent() assert(events.scripts.OnUpdate and not plate.shown, "an empty container")
score.width, score.height = 232, 90
events.scripts.OnUpdate(events, 0.2) assert(not plate.shown)
events.scripts.OnUpdate(events, 0.4) assert(plate.shown and painted.emblem and painted.smoke)
score.shown = false events.scripts.OnUpdate(events, 1) assert(not plate.shown)
score.shown, score.width = true, c.secret events.scripts.OnUpdate(events, 1) assert(plate.shown, "a secret size")
assert(#score.children == children and next(score.hooks) == nil and next(score.scripts) == nil)
watched[1]:SetBorderAlpha(0) assert(plate.frame.alpha == 0) watched[1]:SetBorderAlpha(1)
place = "none" events.scripts.OnEvent() assert(not plate.shown and not events.scripts.OnUpdate)
place = "pvp" events.scripts.OnEvent()
local usual = plate.frame.point[4]
map = 489 events.scripts.OnEvent() assert(plate.frame.point[4] > usual + 14, "room for the flag")
map = c.secret events.scripts.OnEvent() assert(plate.frame.point[4] == usual)
-- Switches
own.panel, own.score = false, false
pvp:SetEnabled(true)
assert(board_on(live) and not live.stone.gray and find(live.Content, "p") == 0 and not plate.shown and not events.scripts.OnUpdate)
own.panel, own.score, own.boards = true, true, false
pvp:SetEnabled(true)
assert(metal(live) == 8 and metal(final) == 8 and find(live.Content, "p") == 0 and plate.shown)
own.boards = true
pvp:SetScale(1.25)
assert(board_on(live) and plate.scale == 1.25)
pvp:SetEnabled(false)
assert(metal(live) == 8 and metal(final) == 8 and find(live, "p") == 0 and not live.stone.gray and not plate.shown)
pvp:SetEnabled(true)
windows:ApplyTheme({textures={}}) pvp:ApplyTheme({textures={}})
assert(metal(live) == 8 and not live.stone.gray and not plate.shown)
IsInInstance, GetInstanceInfo = kept.IsInInstance, kept.GetInstanceInfo
kept.IsInInstance, kept.GetInstanceInfo = nil, nil
for _, name in ipairs(made) do _G[name] = nil end
CreateColor, ScrollUtil = kept.CreateColor, kept.ScrollUtil
for k, v in pairs(kept) do _G[k] = v end
hooksecurefunc = kept.hooksecurefunc
for _, name in ipairs({"CharacterFrame", "QuestFrame", "GossipFrame", "WorldMapFrame", "PlayerSpellsFrame", "ProfessionsFrame", "LegacySystemFrame", "CollectionsJournal", "CharacterHeadSlot", "CharacterNeckSlot", "CharacterMainHandSlot", "CharacterAmmoSlot", "QuestMapFrame", "CharacterStatsPaneScrollBox", "CharacterStatsPanePetScrollBox"}) do _G[name] = nil end
