-- Components "targetFrame" and "focusFrame": both frames in the art of whoever is in them, the mirror image of
-- the player frame. While the game is about to tell the specialization of a player (ns.Inspect) Blizzard's
-- plain frame shows, never the wrong art; if it does not, the art of the class. A dragon around a creature
-- glows by rank. Which art: UnitThemes.lua.
local _, ns = ...
local Skin, UnitArt = ns.Skin, ns.UnitArt
local Yes = Skin.Yes

-- Both are 232 x 100, from the same template. Everything fits Blizzard's metal frame, measured on
-- the screen: its ring has the center 181.25, -50 and the radius 32.5. That is not the center of the portrait picture in TargetFrame.xml.
-- The metal around name, health and mana reaches from 21, -23.5 to the ring and down to -71.6; the border ends right at it.
local PLACE = {
	x = 181.25, y = -50, size = 58 / 60, mirrored = true,
	bars = { left = 18.6, top = -21.1, right = 170, bottom = -74 },
}

-- The smallest creatures ("minus") have no mana bar: name and health end 20 units higher.
local SMALL_BOTTOM = -54

-- The game hangs the target of target below the portrait, where our ornaments are. There is no room further down
-- (buffs, cast bar), so it goes to the lower right of them. Units of the target frame, from its upper left corner.
-- We keep the game's own anchor and change only its distance: whatever the game sets later replaces ours.
local BESIDE = { x = 247, y = -78, portrait = 67 } -- portrait: how far the art reaches from its middle
local GAME = { [false] = { 12, 10 }, [true] = { 20, 8 } } -- TargetFrame.xml, FocusFrameMixin:SetSmallSize

local RANKS = { rare = { 0.72, 0.84, 1 }, elite = { 1, 0.72, 0.2 }, boss = { 1, 0.14, 0.08 } }

-- hostName: Blizzard's frame, unit: who is in it
local function Create(Target, hostName, unit)
	local layoutKey = Target.id .. ".layout"
	Target.defaults = { enabled = true, scale = 1, monsters = true, dragon = true, ornament = true, bars = true, smoke = true, motion = true, aggro = true, room = true }
	Target.options = {
		{ key = "monsters", label = "Art for creatures and NPCs, friendly ones too", type = "toggle" },
		{ key = "dragon", label = "Dragon outline: silver rare, gold elite, red boss", type = "toggle" },
		{ key = "bars", label = "Art around name, health and mana", type = "toggle" },
		{ key = "ornament", label = "Ornaments around the portrait", type = "toggle" },
		{ key = "smoke", label = "Smoke", type = "toggle" },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
		{ key = "aggro", label = "Flash when this player has aggro", type = "toggle",
			tooltip = "In the color of that player's specialization, while a creature is attacking the player in this frame." },
		{ key = "room", label = "Keep the target of target clear of the art", type = "toggle",
			tooltip = "Moves the small frame to the lower right of the portrait. Off: where the game puts it." },
	}

	local db, host
	local enabled, active = false, false
	local artScale = 1
	local art, painted
	local dressed, moved = false, false
	local fit = 1

	-- The same questions as Blizzard's GetBossPortraitFrameData, which chooses the dragon.
	local function Rank()
		if Yes(UnitIsBossMob(unit)) then return "boss" end
		local rank = UnitClassification(unit)
		if Skin.IsSecret(rank) then return end
		if rank == "worldboss" then return "boss" end
		return (rank == "rare" or rank == "rareelite") and "rare" or rank == "elite" and "elite" or nil
	end

	local function UpdateDragon()
		local dragon = host.TargetFrameContainer.BossPortraitFrameTexture
		local shown = dragon and Yes(dragon:IsShown())
		local color = shown and db.dragon and RANKS[Rank() or ""]
		if color then art:Outline(dragon, color[1], color[2], color[3], true) else art:Outline(nil) end
		local size = shown and UnitArt.DRAGON_FIT or 1
		if size ~= fit then
			fit = size
			art:Resize(artScale * fit)
		end
	end

	local function UpdateAggro()
		if art then art:SetAlarm(active and db.aggro and Yes(UnitIsPlayer(unit)) and UnitArt.HasAggro(unit)) end
	end

	-- Textures of our own only: a new target may come in combat.
	local function Update()
		if not art then return end
		local theme, hidden
		if active then theme, hidden = ns.UnitTheme(unit, { monsters = db.monsters, wait = true }) end
		local shown = Skin.Texture(theme, "portraitRing") ~= nil
		if shown and (theme ~= painted or dressed) then
			painted, dressed = theme, false
			art:Paint(theme, db, artScale)
			fit = 1
		end
		if shown and Skin.IsSecret(hidden) then
			dressed = true -- the next one may be of another class, or a creature
			art:Dress(hidden)
		end
		if shown then
			UpdateDragon()
			local rank = UnitClassification(unit)
			art:SetBottom(not Skin.IsSecret(rank) and rank == "minus" and SMALL_BOTTOM or nil)
		end
		UpdateAggro()
		art.frame:SetShown(shown)
	end

	-- Out of combat only: the small frame is protected.
	local function PlaceSmall()
		local small = host and host.totFrame
		if not (small and small.GetPoint) or small:GetNumPoints() ~= 1 then return end
		local point, to, from, x, y = small:GetPoint(1)
		if point ~= "TOPRIGHT" or from ~= "BOTTOMRIGHT" or to ~= host then return end -- another addon has moved it
		local wantX, wantY = unpack(GAME[host.smallSize and true or false])
		if active and db.room and db.ornament then
			local scale, more = small:GetScale(), BESIDE.portrait * math.max(0, artScale - 1)
			wantX = (BESIDE.x + more - host:GetWidth()) / scale + small:GetWidth()
			wantY = (BESIDE.y + host:GetHeight()) / scale
		elseif not moved then
			return
		end
		moved = active and db.room and db.ornament or false
		if math.abs(x - wantX) > 0.1 or math.abs(y - wantY) > 0.1 then small:SetPoint(point, to, from, wantX, wantY) end
	end

	local function Layout()
		host = _G[hostName]
		active = enabled and host ~= nil and host.TargetFrameContainer ~= nil
		if active and not art then
			art = UnitArt.New(host, PLACE)
			art.frame:Hide()
			pcall(art.frame.RegisterUnitEvent, art.frame, "UNIT_THREAT_SITUATION_UPDATE", unit)
			art.frame:RegisterEvent("PLAYER_REGEN_ENABLED")
			art.frame:SetScript("OnEvent", UpdateAggro)
			ns.Inspect:Watch(Update)
			-- Blizzard's frame has just chosen its dragon, or a neutral creature has become an enemy.
			for _, method in ipairs({ "CheckClassification", "CheckFaction" }) do
				if type(host[method]) == "function" then hooksecurefunc(host, method, Update) end
			end
			if type(host.SetSmallSize) == "function" then -- the focus frame, when its size changes in the Edit Mode
				hooksecurefunc(host, "SetSmallSize", function() ns:RunOutOfCombat(layoutKey .. ".small", PlaceSmall) end)
			end
		end
		PlaceSmall()
		painted = nil
		Update()
	end

	function Target:OnInitialize(savedOptions)
		db = savedOptions
	end

	function Target:SetScale(scale)
		artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
		ns:RunOutOfCombat(layoutKey, Layout)
	end

	function Target:SetEnabled(isEnabled)
		enabled = isEnabled and true or false
		ns:RunOutOfCombat(layoutKey, Layout)
	end

	function Target:ApplyTheme()
		ns:RunOutOfCombat(layoutKey, Layout)
	end

	ns.Components:Register(Target)
end

Create({ id = "targetFrame", title = "Target Frame" }, "TargetFrame", "target")
Create({ id = "focusFrame", title = "Focus Frame" }, "FocusFrame", "focus")
