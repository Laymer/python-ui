-- The pages of the character, the professions and the open bags: all of it appears, survives reuse and goes again.
local c, ns = ...
local kept = {}
local function global(name, value) kept[#kept + 1] = {name, _G[name]}; _G[name] = value end

local object, all = {}, {}
object.__index = function(_, k)
    return object[k] or type(k) == "string" and (k:match("^Set%u") or k:match("^ClearAll")) and function() end or nil
end
local function new(kind, parent, more)
    local f = setmetatable({kind=kind, parent=parent, shown=true, alpha=1, level=(parent and parent.level or 0) + 1,
        hooks={}, events={}, regions={}, children={}}, object)
    for k, v in pairs(more or {}) do f[k] = v end
    if parent then local list = kind == "Frame" and parent.children or parent.regions; list[#list + 1] = f end
    all[#all + 1] = f
    return f
end
function object:CreateTexture(_, layer, _, level)
    assert(not level or level >= -8 and level <= 7, "sublevel")
    return new("Texture", self, {layer=layer, ours=true})
end
function object:CreateMaskTexture() return new("Mask", self) end
function object:AddMaskTexture() end
function object:EnableMouse(on) assert(on == false) end
function object:RegisterEvent(event) self.events[event] = true end
function object:SetScript(name, fn) self[name] = fn end
function object:HookScript(name, fn) self.hooks[name] = fn end
function object:SetShown(v) assert(type(v) == "boolean"); self.shown = v end
function object:Show() self.shown = true end
function object:Hide() self.shown = false end
function object:IsShown() return self.shown end
function object:SetAlpha(v) self.alpha = v end
function object:GetAlpha() return self.alpha end
function object:SetTexture(v) assert(v); self.path, self.atlas = v, nil end
function object:GetTexture() return self.path end
function object:SetAtlas(v) assert(v); self.path, self.atlas = nil, v end
function object:SetTexCoord(...) self.coords = {...} end
function object:GetTexCoord() return unpack(self.coords or {0, 0, 0, 1, 1, 0, 1, 1}) end
function object:SetVertexColor(...) self.color = {...} end
function object:GetVertexColor() return unpack(self.color or {1, 1, 1, 1}) end
function object:SetDesaturated(v) self.gray = v end
function object:IsDesaturated() return self.gray or false end
function object:SetFrameLevel(v) assert(v >= 0); self.level = v end
function object:GetFrameLevel() return self.level end
function object:GetObjectType() return self.kind end
function object:GetAtlas() return self.atlas end
function object:GetDrawLayer() return self.layer or "ARTWORK", 0 end
function object:GetRegions() return unpack(self.regions) end
function object:GetChildren() return unpack(self.children) end
function object:GetWidth() return self.width or 37 end
function object:GetSize() return self.width or 400, self.height or 400 end
function object:SetSize(w, h) assert(w > 0 and h > 0); self.width, self.height = w, h end
function object:SetPoint(point, x, y, ...)
    if type(x) == "number" then self.x, self.y = x, y end
    self.point = {point, x, y, ...}
end
function object:GetNumPoints() return self.point and 1 or 0 end
function object:GetPoint() return unpack(self.point) end
function object:SetTextColor(...) self.text = {...} end
function object:GetTextColor() return unpack(self.text) end
function object:GetNormalTexture() return self.normal end
function object:GetCheckedTexture() return self.checked end
function object:GetFontString() return self.label end
function object:ForEachFrame(fn) for _, row in ipairs(self.lines) do fn(row) end end
function object:EnumerateActive() local i = 0; return function() i = i + 1; return self.active[i] end end

global("UIParent", new("Frame"))
global("CreateFrame", function(_, _, parent) return new("Frame", parent or UIParent) end)
global("CreateColor", function(...) return {...} end)
global("ITEM_QUALITY_COLORS", {})
global("PaperDollItemSlotButton_Update", nil)
global("GetInventoryItemQuality", function() end)
global("hooksecurefunc", function(frame, method, late)
    local old = frame[method]
    frame[method] = function(...) old(...); late(...) end
end)
local fill = {}
global("ScrollUtil", {AddAcquiredFrameCallback=function() end,
    AddInitializedFrameCallback=function(box, fn, owner) assert(owner and not fill[box]); fill[box] = fn end})

local GOLD, WHITE, RED = {1, .82, 0}, {1, 1, 1}, {1, .1, .1}
local function text(parent, color) return new("Text", parent, {text={unpack(color or GOLD)}, point={"LEFT", 10, 0}}) end
local function picture(parent, layer) return new("Texture", parent, {layer=layer or "BACKGROUND"}) end
local function find(frame, path) -- visible textures of ours in this frame alone
    local n = 0
    for _, t in ipairs(frame.regions) do if t.shown and t.path == path then n = n + 1 end end
    return n
end
local function deep(frame, path)
    local n = frame.shown and find(frame, path) or 0
    if frame.shown then for _, child in ipairs(frame.children) do n = n + deep(child, path) end end
    return n
end
local PIECES = {"TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge"}
local function window(w, h)
    local f = new("Frame", UIParent, {width=w, height=h})
    f.NineSlice, f.PortraitContainer = new("Frame", f, {level=500}), new("Frame", f, {level=400})
    for _, name in ipairs(PIECES) do f.NineSlice[name] = new("Texture", f.NineSlice) end
    f.Bg, f.TopTileStreaks = picture(f), picture(f)
    return f
end

-- The character: a list for each page, with a title, a line with a bar and the thin lines above and below
local function bar(parent)
    local b = new("Frame", parent)
    b.trough, b.Fill = picture(b), new("Texture", b, {layer="BORDER"})
    b.Fill:SetTexture("game's blue")
    function b:UpdateBarColor(r, g, bl) self.Fill:SetVertexColor(r, g, bl) end
    return b
end
local function title(box)
    local row = new("Frame", box)
    row.ground, row.StateIcon, row.Name = picture(row), picture(row, "BORDER"), text(row)
    return row
end
local function entry(box, key)
    local row = new("Frame", box)
    row.Content = new("Frame", row)
    row.Content[key] = bar(row.Content)
    row.Content.Name = text(row.Content, WHITE)
    return row
end
local function list(key)
    local page = new("Frame", UIParent)
    page.ScrollBox = new("Frame", page)
    local edge = new("Frame", page.ScrollBox, {width=1})
    page.line = picture(edge, "OVERLAY")
    page.ScrollBox.lines = {title(page.ScrollBox), entry(page.ScrollBox, key)}
    return page
end
global("CharacterFrame", window(631, 484))
global("PaperDollFrame", new("Frame", CharacterFrame))
local character, doll = CharacterFrame, PaperDollFrame
character.LeftPaneHost, character.RightPaneHost = new("Frame", character), new("Frame", character)
local left, right = character.LeftPaneHost, character.RightPaneHost
local grounds = {picture(left), picture(right)}
right.StoneBg = picture(right, "ARTWORK")
global("ReputationFrame", list("ReputationBar"))
global("SkillsFrame", list("SkillsBar"))
global("TokenFrame", nil) -- arrives later
global("StatisticsFrame", nil)
global("PVPRankFrame", {MainInfoFrame={CurrentSeasonField=text(UIParent)}})
local side = new("Frame", UIParent)
side.Title, side.RankBar, side.LayoutRows = text(side), bar(side), function() end
local function sideRow(color, more)
    local row = new("Frame", side)
    row.Label = text(row, color)
    for k, v in pairs(more or {}) do row[k] = v(row) end
    return row
end
local plain, warning = sideRow(GOLD), sideRow(RED)
local group = sideRow(GOLD, {Background=picture})
local icon = sideRow(GOLD, {Icon=picture, IconSlot=picture})
side.rowPools = {EnumerateActive=function() return object.EnumerateActive({active={plain, warning, group, icon}}) end}
character.SidePanes = {side}
for _, key in ipairs({"TitleManagerPane", "EquipmentManagerPane"}) do
    local sheet = new("Frame", UIParent)
    sheet.Border, sheet.ScrollBox = picture(sheet, "BORDER"), new("Frame", sheet)
    local row = new("Frame", sheet.ScrollBox)
    if key == "TitleManagerPane" then row.Stripe = picture(row) else row.card = picture(row); row.icon = picture(row, "ARTWORK") end
    sheet.ScrollBox.lines = {row}
    doll[key] = sheet
end
local button = new("Frame", UIParent)
button.Icon, button.line, button.checked = picture(button), picture(button, "BORDER"), picture(button, "OVERLAY")
global("PaperDollSidebarTab1", button)
for i = 2, 4 do global("PaperDollSidebarTab" .. i, nil) end

-- The bags of the game: buttons come from a pool while a bag opens
for i = 1, 7 do global("ContainerFrame" .. i, nil) end
local function item(parent) return new("Frame", parent) end
global("ContainerFrame1", window(178, 200))
global("ContainerFrameCombinedBags", window(400, 420))
local bag, whole = ContainerFrame1, ContainerFrameCombinedBags
bag.Items, whole.Items = {}, {item(whole)}
function bag:UpdateItemLayout() if #self.Items == 0 then self.Items = {item(self), item(self)} end end
function whole:UpdateItemLayout() end
global("BankFrame", window(700, 500))
BankFrame.Background = picture(BankFrame)
global("BankPanel", new("Frame", BankFrame, {itemButtonPool=new("Pool", nil, {active={}})}))
function BankPanel:GenerateItemSlotsForSelectedTab() self.itemButtonPool.active = {item(self)} end

-- Baganator tells about its frames
local skin, listener = "blizzard", nil
local early = item(UIParent)
local known = {{regionType="ItemButton", region=early}, {regionType="SearchBox", region=new("Frame", UIParent)}}
global("Baganator", {API={Skins={GetCurrentSkin=function() return skin end, GetAllFrames=function() return known end,
    RegisterListener=function(fn) assert(not listener); listener = fn end}}})

for _, name in ipairs({"QuestFrame", "GossipFrame", "QuestLogPopupDetailFrame", "WorldMapFrame", "PlayerSpellsFrame", "ProfessionsFrame", "ProfessionsBookFrame", "LegacySystemFrame", "CollectionsJournal", "CharacterStatsPaneScrollBox", "CharacterStatsPanePetScrollBox", "QuestMapFrame"}) do global(name, nil) end

local part, waiting
local fighting = false
local world = setmetatable({Components={Register=function(_, it) part = it end}, Aura={MEDIA="m/"}}, {__index=ns})
function world:RunOutOfCombat(_, fn) if fighting then waiting = fn else fn() end end
for _, file in ipairs({"Util", "Windows", "Pages", "Bags"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", world) end
local textures = {frameBorder="f", windowPanel="p", portraitRing="r", padButton="o", windowCrest="c", buttonBorder="b", windowWrap="w", minimapFlanks="m", slotFrame="s", buttonHover="h", windowHeader="t", barPlate="l"}
local theme = {colors={accent={1, 0, 0, 1}, glow={0, .5, 1, 1}}, textures=textures, style={}}
local db = {}
for k, v in pairs(part.defaults) do db[k] = v end
part:OnInitialize(db)
part:SetScale(1)
part:SetEnabled(true)
part:ApplyTheme(theme)

local function ours(t, white) return math.abs(t.text[1] - white) < .01 and t.text[3] == 1 end
local function same(t, color) return t.text[1] == color[1] and t.text[2] == color[2] and t.text[3] == color[3] end

-- The gear page keeps its grounds, the others get ours. That changes with the page, also during a fight.
local function halves(on)
    for i, half in ipairs({left, right}) do
        assert(grounds[i].alpha == (on and 0 or 1) and find(half, "p") == (on and 1 or 0) and find(half, "f") == (on and 8 or 0) and find(half, "c") == (on and 1 or 0))
        for _, t in ipairs(half.regions) do if t.ours then assert(t.layer == "BACKGROUND") end end -- below the page's own parts
    end
    assert(right.StoneBg.alpha == 1)
end
halves(false)
fighting = true
doll:Hide()
doll.hooks.OnHide()
halves(true)
doll:Show()
doll.hooks.OnShow()
halves(false)
doll:Hide()
doll.hooks.OnHide()
fighting = false

local function listed(page, key, on)
    local head, line = unpack(page.ScrollBox.lines)
    local b = line.Content[key]
    assert(find(head, "t") == (on and 3 or 0) and head.ground.alpha == (on and 0 or 1) and head.StateIcon.alpha == 1)
    assert(on and ours(head.Name, .35) or same(head.Name, GOLD))
    assert((head.Name.point[2] > 10) == on)
    assert(find(b, "l") == (on and 9 or 0) and b.trough.alpha == (on and 0 or 1) and b.Fill.alpha == 1)
    if key == "SkillsBar" then -- the dark picture of the game comes back with the page
        assert((b.Fill.path == "game's blue") == not on and (b.Fill.color[1] == 1) == not on)
    end
    assert(same(line.Content.Name, WHITE) and page.line.alpha == (on and 0 or 1))
    assert(find(line, "Interface\\Buttons\\WHITE8X8") == (on and 1 or 0))
end
listed(ReputationFrame, "ReputationBar", true)
listed(SkillsFrame, "SkillsBar", true)
assert(SkillsFrame.ScrollBox.lines[2].Content.SkillsBar.Fill.color[2] == .5 and not ReputationFrame.ScrollBox.lines[2].Content.ReputationBar.Fill.color)
-- A line is used again: the game sets its colors first.
local again = entry(SkillsFrame.ScrollBox, "SkillsBar")
fill[SkillsFrame.ScrollBox]({}, again, {})
again.Content.SkillsBar:UpdateBarColor(1, 1, 1)
fill[SkillsFrame.ScrollBox]({}, again, {})
assert(again.Content.SkillsBar.Fill.color[1] == 0 and find(again.Content.SkillsBar, "l") == 9)
fill[SkillsFrame.ScrollBox]({}, new("Frame", UIParent), {}) -- a line without parts

local function sided(on)
    assert(on and ours(side.Title, .35) or same(side.Title, GOLD))
    assert(on and ours(plain.Label, 0) or same(plain.Label, GOLD))
    assert(same(warning.Label, RED)) -- a color with a meaning
    assert(find(group, "t") == (on and 3 or 0) and group.Background.alpha == (on and 0 or 1) and (on and ours(group.Label, .35) or same(group.Label, GOLD)))
    assert(find(icon, "s") == (on and 1 or 0) and icon.IconSlot.alpha == (on and 0 or 1) and icon.Icon.alpha == 1)
    assert(find(side.RankBar, "l") == (on and 9 or 0))
    assert(on and ours(PVPRankFrame.MainInfoFrame.CurrentSeasonField, .35) or same(PVPRankFrame.MainInfoFrame.CurrentSeasonField, GOLD))
end
sided(true)
-- The next faction: the same lines, new colors
plain.Label:SetTextColor(unpack(RED))
warning.Label:SetTextColor(unpack(GOLD))
side:LayoutRows()
assert(same(plain.Label, RED) and ours(warning.Label, 0))
plain.Label:SetTextColor(unpack(GOLD))
warning.Label:SetTextColor(unpack(RED))
side:LayoutRows()
sided(true)

local titles, sets = doll.TitleManagerPane, doll.EquipmentManagerPane
local function sheets(on)
    for _, sheet in ipairs({titles, sets}) do assert(sheet.Border.alpha == (on and 0 or 1) and find(sheet, "f") == (on and 8 or 0) and find(sheet, "p") == (on and 1 or 0)) end
    assert((titles.ScrollBox.lines[1].Stripe.gray or false) == on and (sets.ScrollBox.lines[1].card.gray or false) == on)
    assert(find(sets.ScrollBox.lines[1], "s") == (on and 1 or 0))
    assert(find(button, "b") == (on and 1 or 0) and button.line.alpha == (on and 0 or 1) and (button.checked.gray or false) == on and button.Icon.alpha == 1)
end
sheets(true)

-- Two pages come with their own part of the game.
local events
for _, f in ipairs(all) do if f.events.ADDON_LOADED then assert(not events); events = f end end
_G.TokenFrame = list("None")
fighting = true
events:OnEvent()
assert(find(TokenFrame.ScrollBox.lines[1], "t") == 0)
fighting = false
waiting()
assert(find(TokenFrame.ScrollBox.lines[1], "t") == 3)

-- Bags: a slim window for each of the small ones, the large art for the big ones, a frame on each item.
local function open(f, on, large)
    assert(f.NineSlice.TopEdge.alpha == (on and 0 or 1) and f.Bg.alpha == (on and 0 or 1) and f.TopTileStreaks.alpha == (on and 0 or 1))
    assert(find(f, "p") == (on and 1 or 0) and (deep(f, "w") > 0) == (on and large or false))
    assert((deep(f, "f") > 5) == (on and not large or false))
end
open(bag, true, false)
open(whole, true, true)
open(BankFrame, true, true)
assert(BankFrame.Background.alpha == 0 and find(whole.Items[1], "b") == 1)
bag:UpdateItemLayout()
BankPanel:GenerateItemSlotsForSelectedTab()
assert(find(bag.Items[1], "b") == 1 and find(bag.Items[2], "b") == 1 and find(BankPanel.itemButtonPool.active[1], "b") == 1)
bag:UpdateItemLayout()
assert(#bag.Items[1].regions == 1) -- not a second frame

-- Baganator: windows, buttons and headings that arrive one after the other
assert(listener and find(early, "b") == 1)
local pack, panel, heading = window(520, 600), window(200, 200), new("Frame", UIParent)
heading.label = text(heading)
listener({regionType="CategoryLabel", region=heading})
listener({regionType="ButtonFrame", region=panel}) -- a small panel of its own
fighting, waiting = true, nil
listener({regionType="ButtonFrame", region=pack, tags={"backpack"}})
assert(pack.NineSlice.TopEdge.alpha == 1)
fighting = false
waiting()
open(pack, true, true)
assert(panel.NineSlice.TopEdge.alpha == 1 and ours(heading.label, .2))
assert(deep(pack, "r") == 0 and deep(pack, "o") == 0 and deep(pack, "c") == 2) -- no picture, no ring
-- Its player hides the borders, or makes the window transparent.
pack.NineSlice:SetAlpha(.4)
pack.hooks.OnShow()
for _, t in ipairs(pack.regions) do if t.path == "p" then assert(t.alpha == .4) end end
pack.NineSlice:SetShown(false)
pack.hooks.OnShow()
open(pack, false)
pack.NineSlice:SetShown(true)
pack.NineSlice:SetAlpha(1)
pack.hooks.OnShow()
open(pack, true, true)
-- Another look of Baganator is not ours to change.
skin = "dark"
local dark, darkItem = window(520, 600), item(UIParent)
listener({regionType="ButtonFrame", region=dark, tags={"backpack"}})
listener({regionType="ItemButton", region=darkItem})
part:ApplyTheme(theme)
open(dark, false)
assert(#darkItem.regions == 0)
skin = "blizzard"

-- The professions arrive when they are first opened: list, recipe and book.
local function rank(parent)
    local b = new("Frame", parent)
    b.Background, b.Fill, b.Border = picture(b, "ARTWORK"), picture(b, "ARTWORK"), picture(b, "ARTWORK")
    return b
end
_G.ProfessionsFrame = window(942, 658)
local crafting = new("Frame", ProfessionsFrame)
ProfessionsFrame.CraftingPage = crafting
crafting.RankBar, crafting.RecipeList, crafting.SchematicForm = rank(crafting), new("Frame", crafting), new("Frame", crafting)
local recipes, form = crafting.RecipeList, crafting.SchematicForm
recipes.Background, recipes.BackgroundNineSlice, recipes.ScrollBox = picture(recipes), new("Frame", recipes), new("Frame", recipes)
local branch, recipe = new("Frame", recipes.ScrollBox), new("Frame", recipes.ScrollBox)
branch.CollapseButton, branch.normal, branch.label = new("Frame", branch), picture(branch, "ARTWORK"), text(branch)
recipe.SelectedOverlay, recipe.HighlightOverlay, recipe.Label = picture(recipe, "OVERLAY"), picture(recipe, "HIGHLIGHT"), text(recipe, RED)
recipes.ScrollBox.lines = {branch, recipe}
form.NineSlice, form.Background, form.OutputIcon = new("Frame", form), picture(form), new("Frame", form)
local reagent = {Button=new("Frame", form, {width=39})}
form.reagentSlotPool = new("Pool", nil, {active={}})
function form:Init() self.reagentSlotPool.active = {reagent} end
local book = new("Frame", ProfessionsFrame)
ProfessionsFrame.BookPage = book
book.ProfessionsContentFrame = {}
for _, name in ipairs({"PrimaryProfession1", "SecondaryProfession2"}) do
    local card = new("Frame", book)
    card.Background, card.ProfessionName, card.missingHeader, card.StatusBar = picture(card), text(card), text(card), rank(card)
    book.ProfessionsContentFrame[name] = card
end
events:OnEvent()
form:Init()
local function professions(on)
    assert(recipes.Background.alpha == (on and 0 or 1) and recipes.BackgroundNineSlice.alpha == (on and 0 or 1) and find(recipes, "f") == (on and 8 or 0) and find(recipes, "p") == (on and 1 or 0))
    assert(find(branch, "t") == (on and 3 or 0) and branch.normal.alpha == (on and 0 or 1) and (branch.label.point[2] > 10) == on)
    assert((recipe.SelectedOverlay.gray or false) == on and same(recipe.Label, RED))
    assert(form.Background.alpha == 1 and form.NineSlice.alpha == (on and 0 or 1) and find(form, "f") == (on and 8 or 0) and find(form, "p") == 0)
    assert(find(form.OutputIcon, "o") == (on and 1 or 0) and find(reagent.Button, "b") == (on and 1 or 0))
    local function ranked(b) return find(b, "l") == (on and 9 or 0) and b.Background.alpha == (on and 0 or 1) and b.Border.alpha == (on and 0 or 1) and b.Fill.alpha == 1 end
    assert(ranked(crafting.RankBar))
    for _, card in pairs(book.ProfessionsContentFrame) do
        assert(find(card, "f") == (on and 8 or 0) and card.Background.alpha == 1 and find(card, "p") == 0 and ranked(card.StatusBar))
        assert(on and ours(card.ProfessionName, .35) or same(card.ProfessionName, GOLD))
    end
end
professions(true)
form.NineSlice:SetShown(false) -- the small form
form:Init()
assert(find(form, "f") == 0)
form.NineSlice:SetShown(true)
form:Init()
professions(true)

-- Each switch, a theme without our textures and the switch of the whole part bring everything back.
local function check(pages, craft, bags, items)
    halves(pages)
    listed(ReputationFrame, "ReputationBar", pages)
    listed(SkillsFrame, "SkillsBar", pages)
    assert((find(again.Content.SkillsBar, "l") == 9) == pages) -- not in the list at the moment
    sided(pages)
    sheets(pages)
    professions(craft)
    open(bag, bags, false)
    open(whole, bags, true)
    open(BankFrame, bags, true)
    open(pack, bags, true)
    assert(bags and ours(heading.label, .2) or same(heading.label, GOLD))
    for _, b in ipairs({bag.Items[1], whole.Items[1], BankPanel.itemButtonPool.active[1], early}) do assert(find(b, "b") == (items and 1 or 0)) end
end
check(true, true, true, true)
for i, key in ipairs({"pages", "crafting", "bags", "bagSlots"}) do
    db[key] = false
    part:ApplyTheme(theme)
    check(i ~= 1, i ~= 2, i ~= 3, i < 3)
    db[key] = true
    part:ApplyTheme(theme)
    check(true, true, true, true)
end
for _, off in ipairs({function() part:ApplyTheme({textures={}}) end, function() part:SetEnabled(false) end}) do
    off()
    check(false, false, false, false)
    side:LayoutRows()
    form:Init()
    bag:UpdateItemLayout()
    check(false, false, false, false)
    part:SetEnabled(true)
    part:ApplyTheme(theme)
    check(true, true, true, true)
end
-- Without Baganator and without these windows nothing happens.
for i = #kept, 1, -1 do _G[kept[i][1]] = kept[i][2] end
