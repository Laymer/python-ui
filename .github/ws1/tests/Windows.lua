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
function object:SetPoint(point, x, y) if type(x) == "number" then self.x, self.y = x, y end end
function object:SetTexCoord(...) self.coords = {...} end
function object:GetID() return self.id end
function object:GetNormalTexture() end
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
local quality = {4, 1}
GetInventoryItemQuality = function(unit, id) assert(unit == "player"); return quality[id] end
PaperDollItemSlotButton_Update = function() end
local update
hooksecurefunc = function(name, fn) assert(name == "PaperDollItemSlotButton_Update" and not update); update = fn end

local part
local waiting
local world = setmetatable({Components={Register=function(_, it) part = it end}, Aura={MEDIA="m/"}}, {__index=ns})
local fighting = false
function world:RunOutOfCombat(_, fn) if fighting then waiting = fn else fn() end end
for _, file in ipairs({"Util", "Windows"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", world) end
local textures = {frameBorder="f", windowPanel="p", portraitRing="r", padButton="o", windowCrest="c", buttonBorder="b", windowWrap="w", minimapFlanks="m"}
local theme = {name="x", colors={accent={1, 0, 0, 1}}, textures=textures, style={}}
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

-- Gear slots: a frame on each, light only for uncommon and better items.
assert(find(CharacterHeadSlot, "b") == 2 and find(CharacterNeckSlot, "b") == 1 and find(CharacterMainHandSlot, "b") == 1)
assert(find(CharacterHeadSlot, "m/ButtonDepth.tga") == 1 and find(CharacterNeckSlot, "m/ButtonDepth.tga") == 0)
assert(CharacterHeadSlot.IconBorder.alpha == 0 and CharacterHeadSlot.BorderFrame.regions[1].alpha == 0)
quality[1], quality[3] = nil, 4
CharacterHeadSlot.IconBorder.alpha = 1 -- as after SetVertexColor
update(CharacterHeadSlot)
update(CharacterMainHandSlot)
update(new("Frame", UIParent)) -- not one of ours
assert(find(CharacterHeadSlot, "b") == 1 and CharacterHeadSlot.IconBorder.alpha == 0 and find(CharacterMainHandSlot, "b") == 2)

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
    _G[name] = window
    events.scripts.OnEvent()
    back, front = wraps(window, window)
    assert(metal(window) == 0 and find(window, "p") == 1 and find(window, "r") == 4 and find(window, "c") == 1 and find(window, "m") == 2, name)
    assert(back.level < window.level and front.level > window.NineSlice.level)
    covers(back, it[1], -40, 40)
    covers(front, it[1], 49, 3)
    db[it[3]] = false
    part:ApplyTheme(theme)
    assert(metal(window) == 8 and find(window, "p") + find(window, "w") + find(window, "c") == 0 and metal(PlayerSpellsFrame) == 0, name)
    db[it[3]] = true
    part:ApplyTheme(theme)
    assert(metal(window) == 0, name)
end

-- Switches
db.quest, db.ring, db.crest, db.slots = false, false, false, false
part:ApplyTheme(theme)
assert(metal(QuestFrame) == 8 and metal(GossipFrame) == 8 and find(QuestFrame, "p") == 0 and metal(CharacterFrame) == 0)
assert(find(CharacterFrame, "r") == 0 and find(CharacterFrame, "o") == 1 and find(CharacterFrame, "c") == 0)
assert(find(CharacterHeadSlot, "b") == 0 and CharacterHeadSlot.IconBorder.alpha == 1 and CharacterHeadSlot.BorderFrame.regions[1].alpha == 1)
db.quest, db.ring, db.crest, db.slots = true, true, true, true
-- A theme without our textures, and the switch of the whole part, bring everything back.
for _, off in ipairs({function() part:ApplyTheme({textures={}}) end, function() part:SetEnabled(false) end}) do
    part:SetEnabled(true)
    part:ApplyTheme(theme)
    assert(metal(CharacterFrame) == 0 and find(CharacterHeadSlot, "b") > 0)
    off()
    for _, host in ipairs({CharacterFrame, QuestFrame, GossipFrame, border, PlayerSpellsFrame, ProfessionsFrame, LegacySystemFrame, CollectionsJournal}) do
        assert(metal(host) == 8 and find(host, "p") + find(host, "f") + find(host, "r") + find(host, "c") + find(host, "w") + find(host, "m") == 0)
    end
    assert(divider.alpha == 1 and CharacterHeadSlot.IconBorder.alpha == 1 and find(CharacterHeadSlot, "b") == 0)
end
for k, v in pairs(kept) do _G[k] = v end
hooksecurefunc = kept.hooksecurefunc
for _, name in ipairs({"CharacterFrame", "QuestFrame", "GossipFrame", "WorldMapFrame", "PlayerSpellsFrame", "ProfessionsFrame", "LegacySystemFrame", "CollectionsJournal", "CharacterHeadSlot", "CharacterNeckSlot", "CharacterMainHandSlot"}) do _G[name] = nil end
