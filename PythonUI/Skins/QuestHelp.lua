-- Component "questHelp": help while the player talks to somebody about a quest. It takes quests and gives them back by
-- itself, both off until the player wants it, and it points at the best reward and at the one that sells for most.
-- It never picks a reward: that is always up to the player.
--
-- The marks stand on the rewards in the window of the game. The names stand on two slim plates beside the window, also
-- with DialogueUI, whose rewards have no room for marks. Shift skips the help for one conversation.
local _, ns = ...
local L, Skin = ns.L, ns.Skin

local help = {
	id = "questHelp",
	title = "Quest Helper",
	defaults = { enabled = true, scale = 1, reward = true, price = true, accept = false, turnIn = false },
	options = {
		{ key = "reward", label = "Mark the best reward for my spec", type = "toggle", tooltip = "An estimate from the stats, compared with what you wear. It says nothing if none is better. You still choose." },
		{ key = "price", label = "Mark the reward that sells for most", type = "toggle", tooltip = "What a vendor pays, not the auction house." },
		{ key = "accept", label = "Take quests by itself", type = "toggle",
			tooltip = "Not those that are too low for you, that can be repeated, that make you a target for PvP, or that another player shares. Hold Shift to skip it." },
		{ key = "turnIn", label = "Give finished quests back by itself", type = "toggle",
			tooltip = "Not those that cost money or can be repeated, and never when you have to choose a reward. Hold Shift to skip it." },
	},
	actions = { { title = L.cleanTitle, label = L.cleanLook, run = function() ns.QuestCleanup:Open() end } },
}
ns.QuestHelp = help

local AGAIN = 8                  -- seconds until the same quest is tried again: a full bag must not go around in circles
local TRIES, WAIT = 8, 0.4       -- the game may still be loading the items
local ARROW, COIN = 17, 15       -- marks on a reward
local WIDE, MOST, HIGH, GAP = 270, 420, 30, 2 -- the plates
local GREEN = { 0.42, 0.95, 0.45 }
local MONEY = "Interface\\MoneyFrame\\UI-GoldIcon"

local db, theme, class, key
local enabled, scale = false, 1
local events, plates
local marks = {}
local tried = {}
local visit = 0

local Read = Skin.Read

local function Number(fn, ...)
	local value = Read(fn, ...)
	return type(value) == "number" and value or 0
end

---------------------------------------------------------------------------
-- Taking quests and giving them back
---------------------------------------------------------------------------

local function Once(what)
	local now = GetTime()
	if tried[what] and now - tried[what] < AGAIN then return false end
	tried[what] = now
	return true
end

local function Skips() return Read(IsShiftKeyDown) == true end

-- Repeated quests are often a trade: materials for reputation.
local function Again(id) return Read(C_QuestLog and C_QuestLog.IsRepeatableQuest, id) == true end
local function Low(id) return Read(C_QuestLog and C_QuestLog.IsQuestTrivial, id) == true end

-- quests of a list that is made of { id, take, low, again }
local function Choose(done, new)
	if db.turnIn then
		for _, quest in ipairs(done) do
			if not Again(quest.id) and Once("back" .. quest.id) then
				quest.take()
				return true
			end
		end
	end
	if db.accept then
		for _, quest in ipairs(new) do
			if not (quest.low or quest.again or Low(quest.id) or Again(quest.id)) and Once("take" .. quest.id) then
				quest.take()
				return true
			end
		end
	end
end

local function Gossip()
	local talk = C_GossipInfo
	if Skips() or not talk then return end
	local done, new = {}, {}
	local function Look(list, get, take, active)
		for _, info in ipairs(Read(get) or {}) do
			local id = type(info) == "table" and info.questID
			if ns:Readable(id) and type(id) == "number" and ns:Readable(info.isComplete) and ns:Readable(info.isTrivial) and ns:Readable(info.repeatable) and ns:Readable(info.isIgnored)
				and not info.isIgnored and (not active or info.isComplete) then
				list[#list + 1] = { id = id, low = info.isTrivial, again = info.repeatable, take = function() take(id) end }
			end
		end
	end
	Look(done, talk.GetActiveQuests, talk.SelectActiveQuest, true)
	Look(new, talk.GetAvailableQuests, talk.SelectAvailableQuest)
	Choose(done, new)
end

local function Greeting()
	if Skips() then return end
	local done, new = {}, {}
	for i = 1, Number(GetNumActiveQuests) do
		local ok, _, complete = pcall(GetActiveTitle, i)
		local id = Number(GetActiveQuestID, i)
		if ok and ns:Readable(complete) and complete and id > 0 then done[#done + 1] = { id = id, take = function() SelectActiveQuest(i) end } end
	end
	for i = 1, Number(GetNumAvailableQuests) do
		local ok, low, _, again, _, id = pcall(GetAvailableQuestInfo, i)
		if ok and ns:Readable(low) and ns:Readable(again) and ns:Readable(id) and type(id) == "number" and id > 0 then
			new[#new + 1] = { id = id, low = low, again = again, take = function() SelectAvailableQuest(i) end }
		end
	end
	Choose(done, new)
end

local function Offer()
	if not db.accept or Skips() then return end
	local id = Number(GetQuestID)
	if id == 0 or Low(id) or Again(id) or Read(QuestFlagsPVP) or Read(UnitIsPlayer, "questnpc") then return end
	if Read(QuestGetAutoAccept) then
		if AcknowledgeAutoAcceptQuest then AcknowledgeAutoAcceptQuest() end
	elseif AcceptQuest then
		AcceptQuest()
	end
end

local function Free(id) return id ~= 0 and not Again(id) and Number(GetQuestMoneyToGet) == 0 end

local function Progress()
	if not db.turnIn or Skips() or not Read(IsQuestCompletable) or not Free(Number(GetQuestID)) then return end
	CompleteQuest()
end

local function Finish()
	local choices = Read(GetNumQuestChoices)
	if not db.turnIn or Skips() or choices ~= 0 or not Free(Number(GetQuestID)) then return end
	GetQuestReward(0)
end

---------------------------------------------------------------------------
-- The rewards
---------------------------------------------------------------------------

local function Clear()
	visit = visit + 1
	for _, mark in pairs(marks) do mark:Hide() end
	if plates then plates:Hide() end
end

local function Mark(button)
	local mark = marks[button]
	if not mark then
		mark = CreateFrame("Frame", nil, button)
		mark:SetAllPoints(button.Icon)
		mark:SetFrameLevel(button:GetFrameLevel() + 6)
		mark:EnableMouse(false)
		mark.arrow = Skin.Sign(mark:CreateTexture(nil, "OVERLAY"), "up")
		mark.arrow:SetVertexColor(GREEN[1], GREEN[2], GREEN[3])
		mark.arrow:SetSize(ARROW, ARROW)
		mark.arrow:SetPoint("CENTER", mark, "TOPLEFT", 6, -6)
		mark.coin = mark:CreateTexture(nil, "OVERLAY")
		mark.coin:SetTexture(MONEY)
		mark.coin:SetSize(COIN, COIN)
		mark.coin:SetPoint("CENTER", mark, "TOPRIGHT", -5, -6)
		marks[button] = mark
	end
	return mark
end

-- The window that shows the quest, and whether it is the one of the game
local function Window()
	local other = DUIQuestFrame
	if other and other:IsVisible() then return other, false end
	if QuestFrame and QuestFrame:IsVisible() then return QuestFrame, true end
end

local function Plates()
	if plates then return plates end
	plates = CreateFrame("Frame", nil, UIParent)
	plates:Hide()
	plates:SetClampedToScreen(true)
	plates:EnableMouse(false)
	for i = 1, 2 do
		local plate = CreateFrame("Frame", nil, plates)
		plate:EnableMouse(false)
		plate.strip = Skin.NewStrip(plate)
		plate.sign = plate:CreateTexture(nil, "OVERLAY")
		plate.sign:SetSize(15, 15)
		plate.sign:SetPoint("LEFT", plate, "LEFT", 22, 0)
		plate.text = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		plate.text:SetPoint("LEFT", plate.sign, "RIGHT", 6, 0)
		plate.text:SetJustifyH("LEFT")
		plate.text:SetWordWrap(false)
		plates[i] = plate
	end
	Skin.Sign(plates[1].sign, "up"):SetVertexColor(GREEN[1], GREEN[2], GREEN[3])
	plates[2].sign:SetTexture(MONEY)
	return plates
end

-- lines: { [1] = the best one, [2] = the one that sells for most }
local function Tell(window, own, lines)
	local frame = Plates()
	local wide = WIDE
	for i = 1, 2 do
		if lines[i] then
			frame[i].text:SetWidth(0)
			frame[i].text:SetText(lines[i])
			local long = frame[i].text:GetStringWidth()
			if ns:Readable(long) and type(long) == "number" then wide = math.max(wide, math.min(MOST, long + 66)) end
		end
	end
	local at = 0
	for i = 1, 2 do
		local plate = frame[i]
		plate:SetShown(lines[i] ~= nil)
		if lines[i] then
			plate:ClearAllPoints()
			plate:SetPoint("TOP", frame, "TOP", 0, -at)
			plate:SetSize(wide, HIGH)
			plate.text:SetWidth(wide - 64)
			plate.strip:Fit(wide, HIGH)
			plate.strip:Paint(theme)
			at = at + HIGH + GAP
		end
	end
	frame:SetScale(scale)
	frame:SetSize(wide, math.max(1, at - GAP))
	frame:SetFrameStrata(own and "HIGH" or "FULLSCREEN")
	frame:ClearAllPoints()
	if own then
		frame:SetPoint("TOP", window, "BOTTOM", 0, -4)
	else
		-- A tall window: beside it, towards the middle of the screen
		local x, middle = window:GetCenter(), UIParent:GetCenter()
		local left = ns:Readable(x) and ns:Readable(middle) and x and middle and x * window:GetEffectiveScale() < middle * UIParent:GetEffectiveScale()
		frame:SetPoint(left and "LEFT" or "RIGHT", window, left and "RIGHT" or "LEFT", left and 14 or -14, 0)
	end
	frame:Show()
end

local function SpecName()
	for _, spec in ipairs(ns.Classes and ns.Classes[class] or {}) do if spec.key == key then return spec.name end end
	return L.rewardYou
end

local function Rewards(try)
	local count = Number(GetNumQuestChoices)
	if not (enabled and theme and (db.reward or db.price)) or count < 2 then return end
	local mine = visit
	local list, wait = {}, false
	for i = 1, count do
		local link = Read(GetQuestItemLink, "choice", i)
		local ok, name, _, amount = pcall(GetQuestItemInfo, "choice", i)
		if type(link) == "string" then
			list[i] = { link = link, name = ok and ns:Readable(name) and type(name) == "string" and name or nil, count = ok and ns:Readable(amount) and type(amount) == "number" and amount or 1 }
		else
			list[i], wait = false, true -- it may be a currency, or still on its way
		end
	end
	local level = Read(UnitLevel, "player")
	local best, sell, more = ns:JudgeRewards(list, class, key, level)
	if (wait or more) and try < TRIES then
		C_Timer.After(WAIT, function() if mine == visit then ns:Try("questHelp.rewards", Rewards, try + 1) end end)
	end
	best, sell = db.reward and best or nil, db.price and sell or nil
	for _, mark in pairs(marks) do mark:Hide() end
	local window, own = Window()
	if not window or not (best or sell) then
		if plates then plates:Hide() end
		return
	end
	if own then
		local buttons = QuestInfoRewardsFrame and QuestInfoRewardsFrame.RewardButtons or {}
		for i = 1, count do
			local button = buttons[i]
			if button and button.Icon and button:IsShown() and button.type == "choice" and (best and best.index == i or sell and sell.index == i) then
				local mark = Mark(button)
				mark.arrow:SetShown(best ~= nil and best.index == i)
				mark.coin:SetShown(sell ~= nil and sell.index == i)
				mark:Show()
			end
		end
	end
	local lines = {}
	if best then
		local gain = best.gain and L.rewardGain:format(best.gain) or L.rewardNew
		if best.level then gain = L.rewardLater:format(best.level) end
		lines[1] = L.rewardBest:format(SpecName(), list[best.index].name or L.rewardThis) .. "  |cff6bf273" .. gain .. "|r"
	end
	if sell then lines[2] = L.rewardSell:format(list[sell.index].name or L.rewardThis) .. "  |cffffd65c" .. ns:Money(sell.price) .. "|r" end
	Tell(window, own, lines)
end

-- After the window itself has been drawn
local function Later()
	Clear()
	local mine = visit
	C_Timer.After(0, function() if mine == visit then ns:Try("questHelp.rewards", Rewards, 1) end end)
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local handlers = {
	GOSSIP_SHOW = Gossip,
	QUEST_GREETING = function() Clear() Greeting() end,
	QUEST_DETAIL = function() Later() Offer() end,
	QUEST_PROGRESS = function() Clear() Progress() end,
	QUEST_COMPLETE = function() Later() Finish() end,
	QUEST_FINISHED = Clear,
}

-- DialogueUI puts an arrow on every reward with a higher item level, also on cloth for a bear. It lets one addon answer
-- in its place: this one, unless Pawn does it already.
local asked = false
local function Answer()
	local add = DialogueUIAPI and DialogueUIAPI.AddItemEvaluator
	if asked or type(add) ~= "function" or PawnShouldItemLinkHaveUpgradeArrow then return end
	asked = true
	ns:Try("questHelp.dialogue", add, "Python UI", function(link)
		if not (enabled and theme and db.reward) then return false, true end
		local verdict, wait = ns:JudgeLoot(link, class, key, Read(UnitLevel, "player"))
		return verdict ~= nil and verdict.kind == "upgrade", not wait
	end)
end

local function Refresh()
	local on = enabled and theme ~= nil
	if not events then
		if not on then return end
		events = CreateFrame("Frame")
		events:SetScript("OnEvent", function(_, event) ns:Try("questHelp", handlers[event]) end)
	end
	for event in pairs(handlers) do
		if on then pcall(events.RegisterEvent, events, event) else events:UnregisterEvent(event) end
	end
	if on and db.reward then Answer() end
	if not on or not (db.reward or db.price) then return Clear() end
	if plates and plates:IsShown() then Later() end
end

function help:OnInitialize(saved) db = saved end

function help:ApplyTheme(newTheme, newClass, newKey)
	theme, class, key = newTheme, newClass, newKey
	Refresh()
end

function help:SetEnabled(on)
	enabled = on and true or false
	Refresh()
end

function help:SetScale(value)
	scale = Skin.Clamp(value, 0.75, 1.5, 1)
	if plates then plates:SetScale(scale) end
end

ns.Components:Register(help)
