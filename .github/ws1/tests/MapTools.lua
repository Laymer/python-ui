-- The info plate, the drawer for addon buttons and the zoom of the minimap that goes back.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local made = {}
local NAMES = [[CreateFrame UIParent C_Timer Minimap MinimapCluster GetInventoryItemDurability GetInventoryItemLink C_Container NUM_BAG_SLOTS C_Map UnitPosition GameTooltip LibStub hooksecurefunc]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] end
for name in ([[SetClampedToScreen SetWordWrap SetJustifyH SetMouseClickEnabled ClearTextureSlice RegisterForClicks]]):gmatch("%S+") do object[name] = function() end end
function object:SetText(t) self.text = t end
function object:CreateFontString() return new(self, "text") end
function object:SetWidth(w) self.w = w end
function object:GetCenter() return self.x or 500, self.y or 300 end
function object:SetScale(s) self.scale = s end
function object:GetScript(name) return self.scripts[name] end
function object:SetParent(p) self.parent = p end
function object:GetFrameStrata() return self.strata or "MEDIUM" end
function object:SetFrameStrata(s) self.strata = s end
-- As in the game: children go along with the level of their parent, unless theirs is fixed.
function object:SetFrameLevel(v)
    local by = v - self.level
    self.level = v
    for _, f in ipairs(made) do if f.parent == self and not f.fixed then f:SetFrameLevel(f.level + by) end end
end
function object:IsMouseOver() return self.over or false end
function object:IsProtected() return self.guarded or false end
function object:UnregisterAllEvents() self.events = {} end
local timers, lines = {}, {}
CreateFrame = function(kind, _, parent) local f = new(parent, kind) made[#made + 1] = f return f end
hooksecurefunc = function(of, name, fn) local old = of[name] of[name] = function(...) old(...) fn(...) end end
UIParent = new(nil, "Frame")
Minimap = new(UIParent, "Frame") Minimap:SetSize(198, 198) Minimap.x = 900
local gameCoords = new(Minimap, "Frame")
MinimapCluster = {MinimapContainer={PlayerCoords=gameCoords}}
GameTooltip = {SetOwner=function() end, SetText=function() lines = {} end, AddLine=function(_, t) lines[#lines + 1] = t end, Show=function() end, Hide=function() end}
C_Timer = {After=function(_, fn) timers[#timers + 1] = fn end}
local function flush() local n = #timers for _ = 1, n do table.remove(timers, 1)() end end
local gear, bags, place = {[1]={60, 60}, [5]={20, 100}}, {[0]={3, 0}, [1]={5, 0}, [2]={9, 4}}, {x=.4211, y=.2794}
GetInventoryItemDurability = function(i) if gear[i] then return gear[i][1], gear[i][2] end end
GetInventoryItemLink = function(_, i) return "[" .. i .. "]" end
C_Container = {GetContainerNumFreeSlots=function(bag) if bags[bag] then return bags[bag][1], bags[bag][2] end return 0, 0 end}
NUM_BAG_SLOTS = 4
C_Map = {GetBestMapForUnit=function() return 7 end, GetPlayerMapPosition=function() return place end}
UnitPosition = function() end
local parts = {}
local ring = true
local ns = {L=(function() local l = {} assert(loadfile("PythonUI/Core/Locale.lua"))("PythonUI", l) return l.L end)(), Neutral={textures={}, colors={primary={1, 1, 1}, secondary={0, 0, 0}, accent={1, 1, 1}}},
    Components={Register=function(_, it) parts[it.id] = it end}, RunOutOfCombat=function(_, _, fn) fn() end, Try=function(_, _, fn, ...) fn(...) end,
    Readable=function(_, v) return not rawequal(v, c.secret) end, QuestData={Point=function() end}, MinimapRing={IsActive=function() return ring end}}
local L = ns.L
for _, file in ipairs({"Util", "MinimapButtons", "InfoPlate", "Drawer"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
local theme = {textures={windowHeader="header", windowPanel="panel", windowCrest="crest"}, colors={glow={.1, .2, .3, 1}}}
local function start(id)
    local part, db = parts[id], {}
    for _, option in ipairs(part.options) do assert(part.defaults[option.key] ~= nil, option.key) end
    for k, v in pairs(part.defaults) do db[k] = v end
    part:OnInitialize(db) part:SetScale(1) part:SetEnabled(true) part:ApplyTheme(theme)
    return part, db
end

-- The info plate
local info, db = start("infoPlate")
local root, watch
for _, f in ipairs(made) do
    if f.strip then root = f end
    if f.events.BAG_UPDATE_DELAYED then watch = f end
end
local function on(event) watch.scripts.OnEvent(watch, event) end
assert(root.shown and root.parent == Minimap and root.coords.text == "42.1, 27.9" and root.gear.text == "50%" and root.bags.text == 8) -- the quiver does not count
assert(gameCoords.alpha == 0 and root.points.TOP[1] == Minimap and root.points.TOP[3] < -40)
assert(root.shield.color[1] > .4 and root.strip[1].path == "header" and root.strip[1].w * 2 + root.strip[2].w == root.w)
gear[5][1] = 0 on("UPDATE_INVENTORY_DURABILITY") assert(root.gear.text == "38%" and root.shield.color[2] < .4) -- a broken piece
root.scripts.OnEnter() assert(#lines == 3 and lines[2] == L.infoWorst:format("[5]", 0))
bags[0][1], bags[1][1] = 0, 2 on("BAG_UPDATE_DELAYED") assert(root.bags.text == 2 and root.sack.color[2] < .4)
place = {x=.5, y=.25} root.scripts.OnUpdate(root, .1) assert(root.coords.text == "42.1, 27.9") root.scripts.OnUpdate(root, .11) assert(root.coords.text == "50.0, 25.0")
place = nil root.scripts.OnUpdate(root, 1) assert(root.coords.text == L.infoNoPlace)
place = {x=c.secret, y=.1} root.scripts.OnUpdate(root, 1) assert(root.coords.text == L.infoNoPlace)
gear, bags = {}, {[0]={c.secret, 0}} on("PLAYER_ENTERING_WORLD") assert(root.gear.text == "-" and root.bags.text == 0)
local wide = root.w
-- In a dungeon: the next quest goal instead of the place, as wide as it needs, and back outside
object.GetText, object.GetStringWidth = function(self) return self.text end, function(self) return 6 * #tostring(self.text or "") end
object.SetTextColor = object.SetTextColor or function() end
local plain, goal = root.w, { text = "Red Wool Bandana", have = 7, need = 10 }
ns.Dungeon = { run = { id = 34, name = "The Stockade", bosses = { { name = "Hamhock" } } } } ns.QuestData = ns.QuestData or {}
local asked = 0
ns.DungeonQuests = { stamp = 1, Next = function() asked = asked + 1 return goal end, List = function() return { { title = "The Color of Blood" } } end, Lines = function() return { { text = "Red Wool Bandana", value = "7/10" } } end }
root.scripts.OnUpdate(root, 1) assert(root.coords.text == "Red Wool Bandana" and root.count.text == "7/10" and root.count.shown and root.w > plain)
root.scripts.OnEnter() assert(table.concat(lines, "|"):find("The Color of Blood|  Red Wool Bandana  7/10", 1, true))
local once = asked for _ = 1, 5 do root.scripts.OnUpdate(root, 1) end assert(asked == once and once > 0) ns.Dungeon.run.bosses[1].killed = 5 root.scripts.OnUpdate(root, 1) assert(asked == once + 1)
ns.DungeonQuests.stamp = 2 goal = { text = ("Very long name "):rep(5) } root.scripts.OnUpdate(root, 1) assert(root.w <= plain - 74 + 146 and not root.count.shown)
ns.DungeonQuests.stamp = 3 goal = nil root.scripts.OnUpdate(root, 1) assert(root.coords.text == L.infoNoPlace and root.w == plain and not root.count.shown)
ns.Dungeon, ns.DungeonQuests = nil, nil
db.coords = false info:ApplyTheme(theme) assert(root.w < wide and not root.coords.shown and gameCoords.alpha == 1 and not root.scripts.OnUpdate)
db.gear, db.bags = false, false info:ApplyTheme(theme) assert(not root.shown and not next(watch.events))
db.coords = true info:ApplyTheme(ns.Neutral) assert(root.shown and gameCoords.alpha == 0)
ring = false info:Follow() assert(root.points.TOP[3] > -10) ring = true
info:SetEnabled(false) assert(not root.shown and gameCoords.alpha == 1)

-- The drawer
local buttons, order = {}, {}
local library = {radius=5, callbacks={}}
function library:GetButtonList() return order end
function library:GetMinimapButton(name) return buttons[name] end
function library:SetButtonRadius(r) self.radius = r for _, b in pairs(buttons) do b:SetPoint("CENTER", Minimap, "CENTER", r, 0) end end
function library:ShowOnEnter(name, v) buttons[name].showOnMouseover = v end
function library.RegisterCallback(who, _, fn) library.callbacks[who] = fn end
local function add(name)
    local b = new(Minimap, "Button") b:SetSize(31, 31) b:SetScript("OnDragStart", print) b:SetPoint("CENTER", Minimap, "CENTER", 80, 0)
    b.fixed, b.level = true, 8 made[#made + 1] = b -- the library does that
    buttons[name], order[#order + 1] = b, name
    for _, fn in pairs(library.callbacks) do fn(library, b, name) end
    return b
end
local drawer, drawerDB = start("drawer") -- without the library there is nothing to open
local opener for _, f in ipairs(made) do if f.crest then opener = f end end
assert(not opener.shown)
LibStub = function(name, silent) assert(name == "LibDBIcon-1.0" and silent) return library end
for _, name in ipairs({"Questie", "auctionator", "Baganator", "Hidden", "Guarded"}) do add(name) end
buttons.Hidden:Hide() buttons.Guarded.guarded = true buttons.Baganator.showOnMouseover = true
local events for _, f in ipairs(made) do if f.events.ADDON_LOADED and f.scripts.OnEvent then events = f end end
events.scripts.OnEvent(events) flush()
local panel = buttons.Questie.parent
assert(panel ~= Minimap and opener.shown and not panel.shown and drawer.count == 3 and buttons.Guarded.parent == Minimap)
assert(buttons.auctionator.points.CENTER[1] == panel and buttons.auctionator.points.CENTER[2] < buttons.Baganator.points.CENTER[2] and buttons.Baganator.points.CENTER[2] < buttons.Questie.points.CENTER[2])
assert(not buttons.Questie.scripts.OnDragStart and not buttons.Baganator.showOnMouseover and opener.points.CENTER[2] < -90 and panel.points.RIGHT)
opener.scripts.OnClick() assert(panel.shown)
-- Every button lies in front of the window, also after the map was raised: otherwise the window takes the clicks.
local function front() for _, f in ipairs(made) do if f.parent == panel and f ~= panel then
    if f.scripts.OnDragStart == nil and f.fixed then assert(f.strata == "HIGH" and f.level > panel.level + 2, f.level .. " " .. panel.level) end end end end
front()
Minimap:SetFrameLevel(60) panel.scripts.OnUpdate(panel, .1) front() panel:Hide() Minimap:SetFrameLevel(90) panel:Show() front()
Minimap:SetFrameLevel(3) drawer:Follow() flush() front()
opener.scripts.OnEnter() assert(lines[1] == L.drawerClose) opener.scripts.OnLeave()
-- The library puts a button back on the ring: it stays in the drawer
buttons.Questie:SetScript("OnDragStart", print) buttons.Questie:SetPoint("CENTER", Minimap, "CENTER", 80, 0)
assert(buttons.Questie.points.CENTER[1] == panel and not buttons.Questie.scripts.OnDragStart)
buttons.Hidden:Show() flush() assert(drawer.count == 4)
add("Zygor") flush() assert(drawer.count == 5 and buttons.Zygor.parent == panel)
for i = 1, 9 do add("More" .. i) end flush() assert(drawer.count == 14 and panel.w == 22 + 4 * 34 and panel.h == 22 + 4 * 34)
opener.over = true panel.scripts.OnUpdate(panel, 9) assert(panel.shown) opener.over = false panel.scripts.OnUpdate(panel, 3) panel.scripts.OnUpdate(panel, 3) assert(not panel.shown)
Minimap.x = 100 drawer:Follow() flush() assert(opener.points.CENTER[2] > 90 and panel.points.LEFT) -- a map at the left side of the screen
drawer:ApplyTheme(ns.Neutral) assert(opener.crest.path == ns.Skin.SIGNS)
-- Off: everything is as it was
drawer:SetEnabled(false)
for name, b in pairs(buttons) do assert(b.parent == Minimap and b.points.CENTER[1] == Minimap and b.scripts.OnDragStart == print, name) end
assert(buttons.Baganator.showOnMouseover and not opener.shown and not panel.shown and not next(events.events))
buttons.Questie:SetPoint("CENTER", Minimap, "CENTER", 12, 0) assert(buttons.Questie.points.CENTER[2] == 12)
drawer:SetEnabled(true) assert(buttons.Questie.parent == panel and opener.shown)
-- The list of the game moves in as the last one and goes back to where it was.
do
    function object:GetNumPoints() local n = 0 for _ in pairs(self.points) do n = n + 1 end return n end
    function object:GetPoint() for p, v in pairs(self.points) do return p, v[1], "BOTTOM", v[2], v[3] end end
    local cluster = new(UIParent, "Frame") local list = new(cluster, "Button") list:SetSize(18, 18) list:SetPoint("TOP", cluster, "BOTTOM", 0, -3)
    local menu = false list.IsMenuOpen = function() return menu end
    AddonCompartmentFrame = list
    local n = drawer.count drawer:Follow() flush() for _, b in pairs(buttons) do if b.parent == panel and b.shown then local p, q = b.points.CENTER, list.points.CENTER assert(p[3] > q[3] or p[3] == q[3] and p[2] < q[2]) end end assert(list.parent == panel and drawer.count == n + 1 and list.points.CENTER[1] == panel)
    list:SetPoint("TOP", cluster, "BOTTOM", 0, -3) assert(list.points.CENTER[1] == panel and not list.points.TOP) -- the game lays out its header again
    panel:Show() menu = true panel.scripts.OnUpdate(panel, 9) assert(panel.shown) menu = false panel.scripts.OnUpdate(panel, 9) assert(not panel.shown)
    drawerDB.list = false drawer:Follow() flush() assert(list.parent == cluster and list.points.TOP[1] == cluster and drawer.count == n)
    drawerDB.list = true drawer:Follow() flush() assert(list.parent == panel)
    drawer:SetEnabled(false) assert(list.parent == cluster and list.points.TOP[1] == cluster) AddonCompartmentFrame = nil
end
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end

---------------------------------------------------------------------------
-- The zoom of the minimap goes back by itself: the lines of Minimap.lua that do it, on a map of their own
---------------------------------------------------------------------------
do
    local file = assert(io.open("PythonUI/Skins/Minimap.lua")) local text = file:read("*a"):gsub("\r", "") file:close()
    local from, to = assert(text:find("local ZOOM_BACK", 1, true)), assert(text:find("-- What flows around the action bar", 1, true))
    local level, limit, timers, hooks, db = 2, 6, {}, {}, {zoomBack=true}
    local function button(step)
        local one = {HookScript=function(_, name, fn) hooks[step .. name] = fn end, SetEnabled=function(self, on) self.on = on end}
        one.press = function() hooks[step .. "PreClick"]() level = math.max(0, math.min(limit - 1, level + step)) hooks[step .. "PostClick"]() end
        return one
    end
    local map = {ZoomIn=button(1), ZoomOut=button(-1), GetZoom=function() return level end, SetZoom=function(_, v) level = v end, GetZoomLevels=function() return limit end}
    local watch = assert(loadstring("local Minimap, C_Timer, Skin, ns, db, enabled = ... " .. text:sub(from, to - 1) .. " return WatchZoom"))(map,
        {After=function(s, fn) assert(s == 15) timers[#timers + 1] = fn end}, {IsSecret=function() return false end}, {Try=function(_, _, fn) fn() end}, db, true)
    watch(map.ZoomIn) watch(map.ZoomOut) watch(nil)
    local function wait() local all = timers timers = {} for _, fn in ipairs(all) do fn() end end
    map.ZoomIn.press() map.ZoomIn.press() assert(level == 4) table.remove(timers, 1)() assert(level == 4) wait() assert(level == 2 and map.ZoomIn.on and map.ZoomOut.on)
    map.ZoomOut.press() map.ZoomOut.press() map.ZoomOut.press() assert(level == 0) wait() assert(level == 2)
    map.ZoomIn.press() level = 5 wait() assert(level == 5) -- the game went indoors meanwhile
    map.ZoomIn.press() assert(#timers == 0) -- already the closest
    db.zoomBack = false map.ZoomOut.press() assert(#timers == 0 and level == 4)
end
