-- The open bags and the bank, part of the component "windows": a slim frame on every place for an item.
--
-- The windows of the game are in the list of Windows.lua. Baganator shows its own instead. It tells other addons
-- about its windows and buttons (Baganator.API.Skins), so we never look inside it. With another look than its
-- "Blizzard" one, or without borders, its windows stay as they are.
local _, ns = ...
local Skin, Art = ns.Skin, ns.WindowArt

local SHADE = 0.72 -- the frames stay behind the colors of the items
local INSET = 5    -- a window without a picture: its metal begins further inside (NineSliceLayouts.lua)
local BAGS = 7
local WINDOW_TAGS = { backpack = true, bank = true, guild = true }

local on = false
local slots, labels = {}, {} -- button -> its frame; the headings in Baganator
local hooked = {}
local listening = false

local function PaintItem(button)
	local border = slots[button]
	if not border then
		if not on then return end
		border = Art.CreateSlim(button, "ARTWORK", 0, button:GetWidth())
		border:SetVertexColor(SHADE, SHADE, SHADE)
		slots[button] = border
	elseif border.path == on then
		return
	end
	border.path = on
	if on then border:SetTexture(on) end
	border:SetShown(on and true or false)
end

---------------------------------------------------------------------------
-- The game
---------------------------------------------------------------------------

local function PaintBag(bag)
	for _, button in ipairs(bag.Items or {}) do PaintItem(button) end
end

local function PaintBank(bank)
	for button in bank.itemButtonPool:EnumerateActive() do PaintItem(button) end
end

-- A bag fills itself with buttons when it opens, the bank when a page is chosen.
local function Follow(frame, method, paint)
	if not (frame and frame[method]) then return end
	if not hooked[frame] then
		hooked[frame] = true
		hooksecurefunc(frame, method, paint)
	end
	paint(frame)
end

---------------------------------------------------------------------------
-- Baganator
---------------------------------------------------------------------------

local function PaintLabel(button)
	Art.PaintText(button:GetFontString(), Art.active and Art.db.bags or false, 0.2)
end

local function Take(details)
	local kind, region = details.regionType, details.region
	if not region then return end
	if kind == "ItemButton" then
		slots[region] = slots[region] or false
		PaintItem(region)
	elseif kind == "CategoryLabel" or kind == "CategorySectionHeader" then
		labels[region] = true
		PaintLabel(region)
	elseif kind == "ButtonFrame" then
		for _, tag in ipairs(details.tags or {}) do
			if WINDOW_TAGS[tag] then
				table.insert(Art.extra, { key = "bags", window = region, picture = Art.NO_PICTURE, inset = INSET, loose = true, ground = true })
				return true
			end
		end
	end
end

function Art.FindBags()
	local skins = Baganator and Baganator.API and Baganator.API.Skins
	if listening or not (skins and skins.GetAllFrames and skins.RegisterListener and skins.GetCurrentSkin) then return end
	listening = true
	local function Ours() return skins.GetCurrentSkin() == "blizzard" end
	-- It draws its first windows when the game has logged in, before or after us.
	for _, details in ipairs(skins.GetAllFrames()) do
		if Ours() then Take(details) end
	end
	skins.RegisterListener(function(details)
		if Ours() and Take(details) then Art.Request() end
	end)
end

Art.late.Baganator = true

---------------------------------------------------------------------------

table.insert(Art.parts, function()
	on = Art.active and Art.db.bags and Art.db.bagSlots and Skin.Texture(Art.theme, "buttonBorder") or false
	for button in pairs(slots) do PaintItem(button) end
	for button in pairs(labels) do PaintLabel(button) end
	if on or next(hooked) then
		for i = 1, BAGS do Follow(_G["ContainerFrame" .. i], "UpdateItemLayout", PaintBag) end
		Follow(ContainerFrameCombinedBags, "UpdateItemLayout", PaintBag)
		if BankPanel and BankPanel.itemButtonPool then Follow(BankPanel, "GenerateItemSlotsForSelectedTab", PaintBank) end
	end
end)
