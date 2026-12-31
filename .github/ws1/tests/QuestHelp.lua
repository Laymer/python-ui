-- Quest helper: what is taken and given back by itself and what never is, the best reward, and the marks for it.
local c, live = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local NAMES = [[CreateFrame UIParent C_Timer GetTime IsShiftKeyDown C_QuestLog C_GossipInfo GetNumActiveQuests GetActiveTitle GetActiveQuestID SelectActiveQuest GetNumAvailableQuests
    GetAvailableQuestInfo SelectAvailableQuest GetQuestID QuestFlagsPVP UnitIsPlayer QuestGetAutoAccept AcknowledgeAutoAcceptQuest AcceptQuest GetQuestMoneyToGet IsQuestCompletable
    CompleteQuest GetNumQuestChoices GetQuestReward GetQuestItemLink GetQuestItemInfo UnitLevel QuestFrame DUIQuestFrame QuestInfoRewardsFrame C_Item C_PlayerInfo GetInventoryItemLink]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] _G[name] = nil end
for name in ([[SetJustifyH SetWordWrap SetClampedToScreen]]):gmatch("%S+") do object[name] = function() end end
function object:SetText(t) self.text = t end
function object:SetWidth(w) self.w = w end
function object:GetStringWidth() return #(self.text or "") * 5 end
function object:GetCenter() return self.cx or 500, 300 end
function object:CreateFontString() return new(self, "text") end
local timers, did, now, shift, said = {}, {}, 100, false, {}
local function doing(name) return function(...) did[#did + 1] = name .. (select("#", ...) > 0 and tostring((...)) or "") end end
CreateFrame = function(kind, _, parent) return new(parent, kind) end
UIParent = new(nil, "Frame") UIParent:SetSize(1000, 600)
C_Timer = {After=function(_, fn) timers[#timers + 1] = fn end}
local function flush() for _ = 1, 20 do local n = #timers if n == 0 then return end for _ = 1, n do table.remove(timers, 1)() end end end
GetTime, IsShiftKeyDown = function() return now end, function() return shift end
local part
local ns = {L=(function() local l = {} assert(loadfile("PythonUI/Core/Locale.lua"))("PythonUI", l) return l.L end)(), Neutral={textures={}, colors={primary={1, 1, 1}}}, Classes=live.Classes,
    Components={Register=function(_, it) part = it end}, Try=function(_, _, fn, ...) fn(...) end, Readable=function(_, v) return not rawequal(v, c.secret) end,
    JudgeLoot=function(_, ...) return live:JudgeLoot(...) end, JudgeRewards=function(_, ...) return live:JudgeRewards(...) end, Money=live.Money}
local L = ns.L
for _, file in ipairs({"Util", "QuestHelp"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
local db = {} for k, v in pairs(part.defaults) do db[k] = v end
assert(not db.accept and not db.turnIn, "nothing is taken or given back without a yes")
local events
local frame = CreateFrame CreateFrame = function(...) local f = frame(...) events = events or f return f end
part:OnInitialize(db) part:SetScale(1) part:SetEnabled(true) part:ApplyTheme({textures={windowHeader="h"}, colors={}}, "DRUID", "FERAL")
local function on(event) did = {} now = now + 20 events.scripts.OnEvent(events, event) return table.concat(did, " ") end

---------------------------------------------------------------------------
-- Taking and giving back
---------------------------------------------------------------------------
local again, low, id, pvp, player, money, choices, auto = {}, {}, 5, false, false, 0, 0, false
C_QuestLog = {IsRepeatableQuest=function(q) return again[q] or false end, IsQuestTrivial=function(q) return low[q] or false end}
GetQuestID, QuestFlagsPVP, UnitIsPlayer = function() return id end, function() return pvp end, function() return player end
QuestGetAutoAccept, GetQuestMoneyToGet, GetNumQuestChoices, IsQuestCompletable = function() return auto end, function() return money end, function() return choices end, function() return true end
AcceptQuest, AcknowledgeAutoAcceptQuest, CompleteQuest, GetQuestReward = doing("accept"), doing("known"), doing("complete"), doing("reward")
local active, open = {{questID=1, isComplete=false, isTrivial=false}, {questID=2, isComplete=true, isTrivial=true}}, {{questID=3, isTrivial=true}, {questID=4, isTrivial=false}, {questID=c.secret}}
C_GossipInfo = {GetActiveQuests=function() return active end, GetAvailableQuests=function() return open end, SelectActiveQuest=doing("back"), SelectAvailableQuest=doing("take")}
for _, event in ipairs({"GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE"}) do assert(on(event) == "", event) end -- both are off
db.accept, db.turnIn = true, true
assert(on("GOSSIP_SHOW") == "back2") active[2].isComplete = false assert(on("GOSSIP_SHOW") == "take4")
now = now - 19 assert(on("GOSSIP_SHOW") == "") -- the same one again at once: a full bag, say
open[2].repeatable = true assert(on("GOSSIP_SHOW") == "") open[2].repeatable = nil again[4] = true assert(on("GOSSIP_SHOW") == "") again[4] = nil
shift = true assert(on("GOSSIP_SHOW") == "" and on("QUEST_DETAIL") == "" and on("QUEST_PROGRESS") == "" and on("QUEST_COMPLETE") == "") shift = false
assert(on("QUEST_DETAIL") == "accept") auto = true assert(on("QUEST_DETAIL") == "known") auto = false
pvp = true assert(on("QUEST_DETAIL") == "") pvp = false player = true assert(on("QUEST_DETAIL") == "") player = false
low[5] = true assert(on("QUEST_DETAIL") == "" and on("QUEST_PROGRESS") == "complete") low[5] = nil
again[5] = true assert(on("QUEST_DETAIL") == "" and on("QUEST_PROGRESS") == "" and on("QUEST_COMPLETE") == "") again[5] = nil
assert(on("QUEST_PROGRESS") == "complete" and on("QUEST_COMPLETE") == "reward0")
money = 5 assert(on("QUEST_PROGRESS") == "" and on("QUEST_COMPLETE") == "") money = 0
choices = 1 assert(on("QUEST_COMPLETE") == "") choices = 3 assert(on("QUEST_COMPLETE") == "") GetNumQuestChoices = function() return c.secret end assert(on("QUEST_COMPLETE") == "") GetNumQuestChoices = function() return choices end
-- The old window with a list
GetNumActiveQuests, GetNumAvailableQuests = function() return 1 end, function() return 2 end
local complete = true
GetActiveTitle, GetActiveQuestID = function() return "x", complete end, function() return 11 end
GetAvailableQuestInfo = function(i) return i == 1, 0, false, false, 11 + i end
SelectActiveQuest, SelectAvailableQuest = doing("old"), doing("new")
assert(on("QUEST_GREETING") == "old1") complete = false assert(on("QUEST_GREETING") == "new2")
db.accept, db.turnIn = false, false flush()

---------------------------------------------------------------------------
-- The rewards
---------------------------------------------------------------------------
local AGI, STA = "ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_STAMINA_SHORT"
local items = {
    [1] = {"Old Hood", {[AGI]=10}, 100}, [2] = {"Wolf Hood", {[AGI]=15}, 300}, [3] = {"Bear Hood", {[AGI]=20}, 200}, [4] = {"Gold Cup", {}, 900}, [5] = {"Hood of Tomorrow", {[AGI]=40}, 300, 62},
}
local function link(i) return "|Hitem:" .. i .. "::::|h[x]|h" end
local function find(text) return items[tonumber(text:match("item:(%d+)"))] end
C_Item = {GetItemInfo=function(text) local it = find(text) if it.loading then return end local gear = next(it[2]) ~= nil
        return it[1], text, 2, 1, it[4] or 1, "", "", 1, gear and "INVTYPE_HEAD" or "", 1, it[3], gear and 4 or 15, gear and 2 or 0 end,
    GetItemStats=function(text) return find(text)[2] end, GetItemSpell=function() end}
C_PlayerInfo = {CanUseItem=function(i) return (items[i][4] or 1) <= 60 end}
UnitLevel = function() return 60 end
local head = link(1) GetInventoryItemLink = function(_, place) return place == 1 and head or nil end
local offer = {2, 3, 4}
GetQuestItemLink = function(kind, i) assert(kind == "choice") return offer[i] and link(offer[i]) end
GetQuestItemInfo = function(_, i) return offer[i] and items[offer[i]][1], 1, offer[i] == 4 and 2 or 1 end
QuestFrame = new(UIParent, "Frame") QuestFrame:Hide() DUIQuestFrame = new(UIParent, "Frame") DUIQuestFrame:Hide()
local buttons = {} for i = 1, 4 do buttons[i] = new(QuestFrame, "Button") buttons[i].Icon = buttons[i]:CreateTexture() buttons[i].type = i < 4 and "choice" or "reward" end
QuestInfoRewardsFrame = {RewardButtons=buttons}
local plates
local function look(event) local before = CreateFrame CreateFrame = function(...) local f = before(...) if f.parent == UIParent then plates = plates or f end return f end on(event or "QUEST_COMPLETE") flush() CreateFrame = before end
choices = 3
look() assert(not plates) -- no window
QuestFrame:Show() look()
assert(plates.shown and plates[1].text.text:find("Best for Feral: Bear Hood", 1, true) and plates[1].text.text:find("+100%", 1, true) and plates[2].text.text:find("Gold Cup", 1, true) and plates[2].text.text:find("18s", 1, true))
assert(plates.points.TOP[1] == QuestFrame and plates.h == 62 and plates.w >= 270)
local function mark(i) for name, f in pairs(buttons[i]) do if name == "mark" then return f end end end
local marks = {} do local old = CreateFrame end
-- Loading: asked again. An empty place, a later level, nothing better, the same price
items[3].loading = true did = {} on("QUEST_COMPLETE") local n = #timers assert(n == 1) table.remove(timers, 1)() assert(plates[1].text.text:find("Wolf Hood", 1, true) and #timers == 1) items[3].loading = nil flush() assert(plates[1].text.text:find("Bear Hood", 1, true))
head = nil look() assert(plates[1].text.text:find(L.rewardNew, 1, true)) head = link(1)
offer = {5, 4, 4} look() assert(plates[1].text.text:find("at level 62", 1, true)) offer = {5, 2, 4} look() assert(plates[1].text.text:find("Wolf Hood", 1, true)) -- what can be worn now comes first
head = link(3) offer = {1, 2, 4} look() assert(not plates[1].shown and plates[2].shown and plates.h == 30)
offer = {4, 4, 4} look() assert(not plates.shown) offer = {2, 3, 4} head = link(1)
db.price = false look() assert(plates[1].shown and not plates[2].shown) db.reward = false look() assert(not plates.shown) db.reward, db.price = true, true
choices = 1 look() assert(not plates.shown) choices = 3 look("QUEST_DETAIL") assert(plates.shown) on("QUEST_FINISHED") assert(not plates.shown)
-- DialogueUI: beside its window, towards the middle of the screen
QuestFrame:Hide() DUIQuestFrame:Show() DUIQuestFrame.cx = 200 look() assert(plates.points.LEFT[1] == DUIQuestFrame) DUIQuestFrame.cx = 800 look() assert(plates.points.RIGHT[1] == DUIQuestFrame)
-- Secret answers and a window that closes while the items load
GetQuestItemLink = function() return c.secret end look() assert(not plates.shown)
GetQuestItemLink = function(_, i) return link(offer[i]) end on("QUEST_COMPLETE") events.scripts.OnEvent(events, "QUEST_FINISHED") flush() assert(not plates.shown)
part:SetEnabled(false) assert(not next(events.events))
-- DialogueUI asks which rewards are upgrades: once, never where Pawn answers, and nothing while the marks are off
local answer, added = nil, 0
DialogueUIAPI = {AddItemEvaluator=function(name, fn) assert(name == "Python UI") fn("item:1") answer, added = fn, added + 1 return true end}
PawnShouldItemLinkHaveUpgradeArrow = function() end part:SetEnabled(true) assert(added == 0) PawnShouldItemLinkHaveUpgradeArrow = nil
part:SetEnabled(true) part:SetEnabled(true) assert(added == 1)
local function says(i) local up, ready = answer(link(i)) return up == true, ready == true end
head = link(2)
assert(says(3) == true and says(1) == false and says(4) == false and says(5) == false)
items[3].loading = true assert(select(2, says(3)) == false) items[3].loading = nil
db.reward = false assert(says(3) == false) db.reward = true
part:SetEnabled(false) assert(says(3) == false) DialogueUIAPI = nil
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
