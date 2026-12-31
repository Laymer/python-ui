-- The window for quests that are too low: what is listed, what stays, and that nothing is dropped without a second yes.
local c, ns = ...
local quests, chosen, target, dropped, said = {}, 0, nil, {}, {}
local function quest(id, title, level, more) local q = {questID=id, title=title, difficultyLevel=level, isHeader=false, isHidden=false} for k, v in pairs(more or {}) do q[k] = v end quests[#quests + 1] = q end
local old = {C_QuestLog, UnitLevel, UnitClass, print}
print = function(_, text) said[#said + 1] = text end
UnitLevel, UnitClass = function() return 30 end, function() return "Rogue", "ROGUE" end
quests = {{isHeader=true, isHidden=false, title="Westfall"}}
quest(1, "Low", 12) quest(2, "Lower", 10) quest(3, "Fine", 25) quest(4, "Edge", 22) quest(5, "Done", 11, {done=true}) quest(6, "Hidden", 5, {isHidden=true}) quest(7, "Fixed", 9) quest(8, c.secret, 9) quest(9, "Secret", c.secret)
quests[#quests + 1] = {isHeader=true, isHidden=false, title="Rogue"} quest(10, "My class", 10)
C_QuestLog = {GetNumQuestLogEntries=function() return #quests end, GetInfo=function(i) return quests[i] end, GetTrivialRange=function() return 8 end,
    CanAbandonQuest=function(id) return id ~= 7 end, IsComplete=function(id) return id == 5 end, GetSelectedQuest=function() return chosen end,
    SetSelectedQuest=function(id) chosen = id end, SetAbandonQuest=function() target = chosen end, GetAbandonQuest=function() return target end,
    AbandonQuest=function() dropped[#dropped + 1] = target for i, q in ipairs(quests) do if q.questID == target then table.remove(quests, i) break end end end}
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI") c:event("PLAYER_LOGIN") c:flush()
local W = ns.QuestCleanup
ns.Plaque = {New=function() return {frame=CreateFrame(), Paint=function() end, SetShown=function() end} end}
local list = W:Low()
local names = {} for i, q in ipairs(list) do names[i] = q.title .. (q.keep and "*" or "") end
assert(table.concat(names, ",") == "Lower,Low,My class*,Done*", table.concat(names, ","))
chosen = 3
c.combat = true SlashCmdList.PYTHONUI("cleanup") assert(not W.root, "in combat") c.combat = false ns:Drain() assert(W.root, "none") assert(W.root.shown ~= false, "hidden")
W.rows[2].scripts.OnClick() assert(W:Count() == 1) W.rows[2].scripts.OnClick() assert(W:Count() == 2)
W.action.scripts.OnClick() assert(#dropped == 0 and W.sure) W.rows[2].scripts.OnClick() assert(not W.sure) W.rows[2].scripts.OnClick() -- another choice: asked again
W.action.scripts.OnClick() assert(#dropped == 0) W.action.scripts.OnClick()
assert(table.concat(dropped, ",") == "2,1" and chosen == 3 and W.root.shown == false and said[#said]:find("Lower, Low", 1, true))
-- The game means another quest: nothing is dropped
C_QuestLog.GetAbandonQuest = function() return 99 end assert(W:Drop(10) == false and #dropped == 2)
quests = {} W:Open() assert(#W.list == 0) C_QuestLog = nil assert(#W:Low() == 0 and W:Drop(1) == false)
ns.Plaque = nil
C_QuestLog, UnitLevel, UnitClass, print = unpack(old, 1, 4)
