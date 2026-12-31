-- The banner for big moments: what counts, never in a fight, one after the other, and old news is dropped.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local NAMES = [[CreateFrame UIParent C_Timer InCombatLockdown UnitAffectingCombat GetTime C_Item ITEM_QUALITY_COLORS LOOT_ITEM_SELF LOOT_ITEM_SELF_MULTIPLE LOOT_ITEM_PUSHED_SELF LOOT_ITEM_CREATED_SELF
    C_QuestLog C_Map UnitLevel UnitOnTaxi GetRealZoneText ZoneTextFrame]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] end
for name in ([[SetOrder SetToFinalAlpha SetMovable SetClampedToScreen StartMoving StopMovingOrSizing RegisterForDrag SetWordWrap SetJustifyH]]):gmatch("%S+") do object[name] = function() end end
function object:SetText(t) self.text = t end
function object:CreateFontString() return new(self, "text") end
function object:GetHeight() return self.h end
function object:GetStringWidth() return #(self.text or "") * 8 end
function object:SetWidth(w) self.w = w end
local combat, now, timers, made, said = false, 0, {}, {}, {}
CreateFrame = function(kind, _, parent) local f = new(parent, kind) made[#made + 1] = f return f end
UIParent = new(nil, "Frame") UIParent:SetSize(1000, 600)
C_Timer = {After=function(_, fn) timers[#timers + 1] = fn end}
InCombatLockdown = function() return combat end
UnitAffectingCombat = function() return combat end
GetTime = function() return now end
ITEM_QUALITY_COLORS = {[4]={r=.6, g=.2, b=.9}, [5]={r=1, g=.5, b=0}}
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %s.", "You receive loot: %sx%d."
LOOT_ITEM_PUSHED_SELF, LOOT_ITEM_CREATED_SELF = "You receive item: %s.", "You create: %s."
local items = {[1]={"Krol Blade", 4, 2}, [2]={"Linen Cloth", 1, 7}, [3]={"Nexus Crystal", 4, 7}, [4]={"Sulfuras", 5, 2}, [6]={c.secret, 4, 2}}
C_Item = {GetItemInfo=function(link)
    local item = items[tonumber(link:match("item:(%d+)"))]
    if item then return item[1], link, item[2], 1, 1, "", "", 1, "", "icon", 5, item[3] end
end}
local function flush() local n = #timers for _ = 1, n do table.remove(timers, 1)() end end
local part, grows = nil, false
local theme = {textures={buttonBorder="b"}, colors={glow={.1, .2, .3, 1}}}
local ns = {Say=function(text) return text end, L=(function() local l = {} assert(loadfile("PythonUI/Core/Locale.lua"))("PythonUI", l) return l.L end)(), Themes={STEPS={[20]={}, [40]={}, [60]={}}},
    Growing=function() return grows end, Components={Register=function(_, it) part = it end}, RunOutOfCombat=function(_, _, fn) fn() end, Try=function(_, _, fn, ...) fn(...) end,
    Report=function(_, a, b) said[#said + 1] = b or a end, Readable=function(_, v) return not rawequal(v, c.secret) end,
    Plaque={New=function(root) return {frame=new(root), Paint=function() end, SetShown=function() end} end},
    Aura={New=function(root) return {frame=new(root), Paint=function() end, SetShown=function() end} end}, Quests={zones={Duskwood={18, 30}, Elwynn={1, 10}, Stranglethorn={30, 45}}},
    WorldMap={Name=function(_, map) return ({[1]="Duskwood", [2]="Elwynn", [3]="Stranglethorn"})[map] end}, QuestData={list={}, Yards=function(_, d) return d .. " yd" end},
    LootPattern=function(text) return "^" .. text:gsub("%.", "%%."):gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)") .. "$" end}
for _, file in ipairs({"Util", "Movers", "Moments"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
local db, L = {}, ns.L
for _, option in ipairs(part.options) do assert(part.defaults[option.key] ~= nil, option.key) end
for k, v in pairs(part.defaults) do db[k] = v end
part:OnInitialize(db) part:SetScale(1) part:SetEnabled(true) part:ApplyTheme(theme)
assert(not part.root) -- nothing is made before the first moment
local watch
for _, f in ipairs(made) do if f.events.ENCOUNTER_END then watch = f end end
local function on(event, ...) watch.scripts.OnEvent(watch, event, ...) end
local function shown() return part.root and part.root.shown and part.heading.text or nil end
local function over() part.fade.scripts.OnFinished() flush() end
local function link(id) return "|cffa335ee|Hitem:" .. id .. "::::|h[Thing]|h|r" end

on("PLAYER_LEVEL_UP", 20)
assert(shown() == "Level 20" and part.text.text == L.momentLevelText and part.fade.playing and not part.icon.shown and part.heading.ink[3] == .3)
assert(part.root.points.CENTER[3] == 420 and part.root.points.CENTER[1] == UIParent)
on("ENCOUNTER_END", 5, "Edwin VanCleef", 1, 5, 1) assert(shown() == "Level 20") -- waits for the first one
over() assert(shown() == L.momentBoss and part.text.text == "Edwin VanCleef")
over() assert(not shown())
on("ENCOUNTER_END", 5, "Edwin VanCleef", 1, 5, 0) on("ENCOUNTER_END", 5, c.secret, 1, 5, 1) on("ENCOUNTER_END", 5, "x", 1, 5, c.secret) on("PLAYER_LEVEL_UP", c.secret)
assert(not shown() and #part.queue == 0)

-- Only the player's own loot, epic or better, no materials, each item once
on("CHAT_MSG_LOOT", "Mira receives loot: " .. link(1) .. ".") on("CHAT_MSG_LOOT", "You receive loot: " .. link(2) .. ".") on("CHAT_MSG_LOOT", "You receive loot: " .. link(3) .. ".")
on("CHAT_MSG_LOOT", c.secret) on("CHAT_MSG_LOOT", "You receive loot: " .. link(6) .. ".") assert(not shown())
on("CHAT_MSG_LOOT", "You receive loot: " .. link(1) .. ".")
assert(shown() == L.momentEpic and part.text.text == "Krol Blade" and part.icon.path == "icon" and part.border.shown and part.text.ink[1] == .6)
over() on("CHAT_MSG_LOOT", "You receive item: " .. link(1) .. ".") assert(not shown())
on("CHAT_MSG_LOOT", "You create: " .. link(4) .. ".") assert(shown() == L.momentLegend) over()
on("CHAT_MSG_LOOT", "You receive loot: " .. link(5) .. "x2.") assert(not shown() and #timers == 1) -- not known yet
items[5] = {"Late", 4, 4} flush() assert(shown() == L.momentEpic and part.text.text == "Late") over()

-- In a fight everything waits, two levels become one, and old news is dropped.
combat = true
on("PLAYER_LEVEL_UP", 21) on("PLAYER_LEVEL_UP", 22) part:Add("battle", L.momentWon, "Arathi Basin")
assert(not shown() and #part.queue == 2)
combat = false on("PLAYER_REGEN_ENABLED") combat = true flush() assert(not shown()) -- the next fight has begun already
combat = false on("PLAYER_REGEN_ENABLED") flush() assert(shown() == "Level 22" and part.text.ink[1] == 1)
now = 400 over() assert(not shown() and #part.queue == 0)
grows = true on("PLAYER_LEVEL_UP", 40) assert(part.text.text == L.momentGrown[40]) over() grows = false

-- Switches, the example, moving it, off
db.level = false on("PLAYER_LEVEL_UP", 41) assert(not shown()) db.level = true
local titles = {}
for _ = 1, 6 do part.actions[1].run() titles[part.slim.shown and part.slim.heading.text or shown()] = true end
assert(titles["Level 40"] and titles[L.momentEpic] and titles[L.momentBoss] and titles[L.momentWon] and titles["Duskwood"] and titles["The Legend of Stalvan"])
over()
db.position = {x=.25, y=.5} part:ApplyTheme(theme) assert(part.root.points.CENTER[1] ~= UIParent)
part:SetEnabled(false) assert(not shown() and not next(watch.events)) flush()
on("PLAYER_LEVEL_UP", 42) part.actions[1].run() assert(not shown() and said[1] == L.momentsOff)
part:SetEnabled(true) on("PLAYER_LEVEL_UP", 43) assert(shown() == "Level 43")
over() flush()

-- A quest gets ready: only news, with the way to go, and not when it is already turned in
local slim = part.slim
local function small() return part.root.shown and slim.shown and not part.heading.shown and slim.heading.text or nil end
local quests = {{isHeader=true, title="Duskwood"}, {questID=5, title="Raven Hill", isHidden=false, isHeader=false}, {questID=6, title="Done before", isHidden=false, isHeader=false}, {questID=7, title="Gone", isHidden=false, isHeader=false}}
local ready = {[6]=true}
C_QuestLog = {GetNumQuestLogEntries=function() return #quests end, GetInfo=function(i) return quests[i] end, IsComplete=function(id) return ready[id] or false end}
for _, q in ipairs(quests) do q.isHeader = q.isHeader or false end
on("PLAYER_ENTERING_WORLD") on("QUEST_LOG_UPDATE") assert(#timers == 1) flush() assert(not small())
ns.QuestData.list = {{kind="quest", id=5, distance=240}}
ready[5] = true on("QUEST_LOG_UPDATE") on("QUEST_LOG_UPDATE") flush()
assert(small() == "Raven Hill" and slim.text.text == L.momentQuestFar:format("240 yd") and slim.check.shown and slim.w == 300)
quests[#quests + 1] = {questID=8, title="At once", isHidden=false, isHeader=false} ready[8] = true on("QUEST_LOG_UPDATE") flush() over() assert(not small())
combat = true ready[7] = true on("QUEST_LOG_UPDATE") flush() table.remove(quests, 4) on("QUEST_LOG_UPDATE") flush() combat = false on("PLAYER_REGEN_ENABLED") flush() assert(not small())
quests[2].title = c.secret ready[5] = false on("QUEST_LOG_UPDATE") flush() ready[5] = true on("QUEST_LOG_UPDATE") flush() assert(not small())
db.quest = false quests[2].title = "Raven Hill" ready[5] = false on("QUEST_LOG_UPDATE") flush() ready[5] = true on("QUEST_LOG_UPDATE") flush() assert(not small()) db.quest = true

-- A new zone, in the color of its danger
local map, level, flying = 2, 20, false
C_Map = {GetBestMapForUnit=function() return map end} UnitLevel = function() return level end UnitOnTaxi = function() return flying end GetRealZoneText = function() return "Local name" end
ZoneTextFrame = new(nil, "Frame")
now = 1000 on("PLAYER_ENTERING_WORLD") flush() assert(not small())
map = 1 on("ZONE_CHANGED_NEW_AREA") assert(small() == "Local name" and slim.text.text == L.momentZoneText:format(18, 30, L.momentZone.right) and not slim.check.shown and not ZoneTextFrame.shown and slim.heading.ink[2] > .9)
over() on("ZONE_CHANGED_NEW_AREA") assert(not small())
map = 3 on("ZONE_CHANGED_NEW_AREA") assert(slim.text.text:find(L.momentZone.danger, 1, true) and slim.heading.ink[1] == 1) over()
map = 1 on("ZONE_CHANGED_NEW_AREA") assert(not small()) -- it was here a moment ago
now = 1300 map = 2 on("ZONE_CHANGED_NEW_AREA") assert(slim.text.text:find(L.momentZone.low, 1, true)) over()
flying = true map = 3 on("ZONE_CHANGED_NEW_AREA") map = 1 on("ZONE_CHANGED_NEW_AREA") assert(not small()) flying = false on("PLAYER_CONTROL_GAINED") assert(not small())
now = 1600 combat = true map = 3 on("ZONE_CHANGED_NEW_AREA") map = 1 on("ZONE_CHANGED_NEW_AREA") assert(#part.queue == 1) now = 1640 combat = false on("PLAYER_REGEN_ENABLED") flush() assert(not small()) -- old news
-- Over other zones into a new one: silent in the air, told after the landing, once the game no longer says that the player flies
now = 2000 flying = true map = 2 on("ZONE_CHANGED_NEW_AREA") map = 3 on("ZONE_CHANGED_NEW_AREA") assert(not small() and #part.queue == 0)
on("PLAYER_CONTROL_GAINED") assert(not small()) flying = false flush() assert(small() == "Local name" and slim.text.text:find(L.momentZone.danger, 1, true)) over()
map = 1 flying = true on("ZONE_CHANGED_NEW_AREA") map = 3 flying = false on("PLAYER_CONTROL_GAINED") flush() assert(not small()) -- back where it began
-- The pause after a banner does not end the one that an example has begun meanwhile
part.example = 0 part:Example() part:Over() part:Example() assert(part.root.shown) flush() part:Add("boss", "Later", "x") assert(#part.queue == 1) over() over() assert(not part.root.shown)
map = 99 on("ZONE_CHANGED_NEW_AREA") map = c.secret on("ZONE_CHANGED_NEW_AREA") assert(not small())
on("PLAYER_LEVEL_UP", 44) assert(shown() == "Level 44" and part.heading.shown and not slim.shown)
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
