-- Component "menus": the art of the theme on the friends list and all other menus and windows of the game.
--
-- They are drawn by Windows.lua, which also has the switches for the ornaments. Here is only the list, with a page
-- of settings of its own. Left out are windows with a border that is part of their picture (calendar,
-- achievements) and those that addons cannot touch (shop).
local _, ns = ...
local Skin, Art = ns.Skin, ns.WindowArt

local SMALL_PICTURE = { 27, -24, 0.86 } -- the ready check
local INSET = 5 -- a window without a picture: its metal begins further inside (NineSliceLayouts.lua)
local NONE = Art.NO_PICTURE

local LIST = {
	-- The friends list with its side tabs, and the windows that open next to it
	{ key = "social", name = "SocialUIFrame" },
	{ key = "social", name = "SocialUIFrame", child = "IgnoreListFrame", picture = NONE, inset = INSET },
	{ key = "social", name = "SocialUIFrame", child = "BattleNetBroadcastFrame", border = "Border", dialog = true, plain = true },
	{ key = "social", name = "SocialUIFrame", child = "RaidInfoFrame", border = "Border", dialog = true, clear = true, plain = true },
	{ key = "social", name = "FriendsFrame" },
	{ key = "social", name = "FriendsFriendsFrame", border = "Border", dialog = true, plain = true },
	{ key = "social", name = "AddFriendFrame", border = "Border", dialog = true, plain = true },
	{ key = "social", name = "ChannelFrame" },
	{ key = "guild", name = "CommunitiesFrame" },
	{ key = "guild", name = "PetitionFrame" },
	{ key = "guild", name = "GuildRegistrarFrame" },
	{ key = "guild", name = "TabardFrame" },
	{ key = "guild", name = "GuildBankFrame", basic = true, picture = NONE },
	{ key = "group", name = "PVEFrame" },
	{ key = "group", name = "LFGListingFrame" },
	{ key = "group", name = "LFGBrowseFrame" },
	{ key = "group", name = "LFGWhoListFrame" },
	{ key = "mail", name = "MailFrame" },
	{ key = "mail", name = "OpenMailFrame" },
	{ key = "trade", name = "MerchantFrame" },
	{ key = "trade", name = "TradeFrame" },
	{ key = "trade", name = "AuctionHouseFrame" },
	{ key = "service", name = "ClassTrainerFrame" },
	{ key = "service", name = "PetStableFrame" },
	{ key = "service", name = "TaxiFrame", basic = true, picture = NONE },
	{ key = "service", name = "FlightMapFrame", border = "BorderFrame" },
	{ key = "service", name = "ItemSocketingFrame" },
	{ key = "service", name = "ItemUpgradeFrame" },
	{ key = "service", name = "ItemTextFrame" },
	{ key = "inspect", name = "InspectFrame" },
	{ key = "inspect", name = "DressUpFrame" },
	{ key = "inspect", name = "TransmogFrame" },
	{ key = "system", name = "GameMenuFrame", border = "Border", dialog = true },
	{ key = "system", name = "SettingsPanel", picture = NONE, inset = INSET },
	{ key = "system", name = "AddonList", picture = NONE, inset = INSET },
	{ key = "system", name = "EditModeManagerFrame", border = "Border", dialog = true, clear = true, plain = true },
	{ key = "system", name = "ChatConfigFrame", border = "Border", dialog = true },
	{ key = "system", name = "ColorPickerFrame", border = "Border", dialog = true, plain = true },
	{ key = "system", name = "MacroFrame" },
	{ key = "system", name = "ClickBindingFrame" },
	{ key = "system", name = "TimeManagerFrame" },
	{ key = "system", name = "HelpFrame", picture = NONE, inset = INSET },
	-- Small, and they may stand close together: no large ornaments
	{ key = "popups", name = "StaticPopup1", border = "BG", dialog = true, plain = true, pieces = { "Top" } },
	{ key = "popups", name = "StaticPopup2", border = "BG", dialog = true, plain = true, pieces = { "Top" } },
	{ key = "popups", name = "StaticPopup3", border = "BG", dialog = true, plain = true, pieces = { "Top" } },
	{ key = "popups", name = "StaticPopup4", border = "BG", dialog = true, plain = true, pieces = { "Top" } },
	{ key = "popups", name = "ReadyCheckListenerFrame", picture = SMALL_PICTURE, plain = true },
	{ key = "popups", name = "RolePollPopup", border = "Border", dialog = true, plain = true },
	{ key = "popups", name = "LFDRoleCheckPopup", border = "Border", dialog = true, plain = true },
	{ key = "popups", name = "LFGDungeonReadyDialog", border = "Border", dialog = true, clear = true, plain = true },
}

local Menus = {
	id = "menus",
	title = "Friends and Menus",
	defaults = { enabled = true, scale = 1, social = true, guild = true, group = true, mail = true, trade = true, service = true, inspect = true, system = true, popups = true },
	options = {
		{ key = "social", label = "Art on the friends list", type = "toggle",
			tooltip = "With the icons beside it, the raid, ignore and channel windows. Ornaments, crest, ring and side tab frames follow the page Windows." },
		{ key = "guild", label = "Art on the guild window and guild bank", type = "toggle" },
		{ key = "group", label = "Art on the group finder", type = "toggle" },
		{ key = "mail", label = "Art on the mailbox", type = "toggle" },
		{ key = "trade", label = "Art on vendors, trade and auction house", type = "toggle" },
		{ key = "service", label = "Art on trainers, stables, flight maps and books", type = "toggle" },
		{ key = "inspect", label = "Art on inspect and dressing room", type = "toggle" },
		{ key = "system", label = "Art on the game menu and settings", type = "toggle",
			tooltip = "All pages of the settings, also those of other addons. Also the addon list, macros, chat settings, clock and help." },
		{ key = "popups", label = "Art on small pop-up windows", type = "toggle",
			tooltip = "Questions of the game, ready checks and role checks." },
	},
}

local owner = { on = false, scale = 1 }
table.insert(Art.owners, owner)
Art.menus = owner -- SettingsLook.lua
for _, item in ipairs(LIST) do
	item.owner = owner
	table.insert(Art.windows, item)
end

function Menus:OnInitialize(savedOptions)
	owner.db = savedOptions
end

function Menus:SetScale(scale)
	owner.scale = Skin.Clamp(scale, 0.75, 1.5, 1)
	Art.Request()
end

function Menus:SetEnabled(isEnabled)
	owner.on = isEnabled and owner.db ~= nil
	Art.Request()
end

-- Windows.lua gets the same theme and paints both.
function Menus:ApplyTheme() end

ns.Components:Register(Menus)
