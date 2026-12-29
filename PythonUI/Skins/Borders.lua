-- Hides the borders around bars and frames while the player fights other players, if the player wants that.
-- What hides: the art around action bars, controller bars, unit frames, chat, cast bar, experience bars and meters.
-- What stays: the thin frames of the buttons, dark grounds behind text, the ring of the minimap, windows and tooltips.
--
--   ns.Borders:Watch(owner)       owner:SetBorderAlpha(alpha) is called with 0 to 1, at once if they are hidden now
--   ns.Borders:SetWanted(wanted)  the option of the player
local _, ns = ...
local Skin = ns.Skin

local Borders = { alpha = 1, owners = {} }
ns.Borders = Borders

local SECONDS = 0.4
local STEP = 1 / 15 -- every step paints all borders anew
local wanted, fighting, against = false, false, false
local events, fader

function Borders:Watch(owner)
	self.owners[#self.owners + 1] = owner
	if self.alpha < 1 then owner:SetBorderAlpha(self.alpha) end
end

-- Only the alpha of our own frames and textures changes: allowed in combat.
local function Apply(alpha)
	Borders.alpha = alpha
	for _, owner in ipairs(Borders.owners) do owner:SetBorderAlpha(alpha) end
end

local function FadeTo(goal)
	if goal == Borders.alpha then
		if fader then fader:SetScript("OnUpdate", nil) end
		return
	end
	fader = fader or CreateFrame("Frame")
	local wait = 0
	fader:SetScript("OnUpdate", function(frame, elapsed)
		wait = wait + elapsed
		if wait < STEP then return end
		local step, alpha = wait / SECONDS, Borders.alpha
		wait = 0
		alpha = goal > alpha and math.min(goal, alpha + step) or math.max(goal, alpha - step)
		Apply(alpha)
		if alpha == goal then frame:SetScript("OnUpdate", nil) end
	end)
end

local function Yes(value)
	return not Skin.IsSecret(value) and value and true or false
end

local function InBattle()
	local _, kind = IsInInstance()
	if kind == "pvp" or kind == "arena" then return true end
	if not fighting then
		against = false
	elseif Yes(UnitPlayerControlled("target")) and Yes(UnitCanAttack("player", "target")) then
		against = true -- until the fight is over, even without a target
	end
	return against
end

local function Update(_, event)
	if event == "PLAYER_REGEN_DISABLED" then fighting = true end
	if event == "PLAYER_REGEN_ENABLED" then fighting = false end
	FadeTo(wanted and InBattle() and 0 or 1)
end

function Borders:SetWanted(value)
	wanted = value and true or false
	if not wanted and not events then return end
	if not events then
		events = CreateFrame("Frame")
		events:SetScript("OnEvent", Update)
	end
	for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
		if wanted then events:RegisterEvent(event) else events:UnregisterEvent(event) end
	end
	fighting = InCombatLockdown() and true or false
	Update()
end
