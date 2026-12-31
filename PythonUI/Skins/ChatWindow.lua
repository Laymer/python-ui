-- Component "chatWindow": the inside of the chat windows, of the game's chat and of Chattynator: tabs, ground and the
-- icons of the buttons. The border around them belongs to Frames.lua, the line to type in to ChatBar.lua.
--
-- Their own pictures are only made invisible and come back when this is off. Chattynator draws again whenever it
-- likes, so an invisible picture stays so no matter who sets its alpha. Messages are never read here.
local _, ns = ...
local Skin, Chat = ns.Skin, ns.Chat

local LAYOUT_KEY = "chatWindow.layout"
local FILL = "Interface\\AddOns\\PythonUI\\Media\\Resources\\Cast_%s_%s.tga"
local LOOK = 0.25                 -- seconds between looks at tabs: which one is open, which one has news
local TAB_HEIGHT, TAB_SIDE = 19, 4 -- what is painted of the game's tabs, see Frames.lua
local PICTURE = 260               -- a tab this wide shows the whole width of the material
local OPEN, REST = 0.54, 0.9      -- strength of the material in the open tab, and of the ground in all of them
local PULSE = 1.1                 -- seconds, one way
local WHITE = 0.6                 -- a theme's color as text: this much lighter

local ChatWindow = {
	id = "chatWindow",
	title = "Chat Window",
	defaults = { enabled = true, scale = 1, tabs = true, tabColor = false, news = true, ground = true, fill = 0.6, buttons = true },
	options = {
		{ key = "tabs", label = "Tabs in the look of your specialization", type = "toggle" },
		{ key = "tabColor", label = "Keep the color of each tab", type = "toggle", tooltip = "For Chattynator, where every tab has a color of its own." },
		{ key = "news", label = "Tabs with new messages pulse", type = "toggle", tooltip = "For Chattynator. The game's own chat has a light for that." },
		{ key = "ground", label = "Background in the color of your specialization", type = "toggle" },
		{ key = "fill", label = "Strength of the background", type = "slider", min = 0, max = 1, step = 0.05, percent = true },
		{ key = "buttons", label = "Icons beside the chat in your color", type = "toggle", tooltip = "The channel button keeps its own: it turns green while the voice chat is on." },
	},
}

local BORDER = { "TopLeftTexture", "TopTexture", "TopRightTexture", "LeftTexture", "RightTexture", "BottomLeftTexture", "BottomTexture", "BottomRightTexture" }
-- Beside the game's own chat. The channel button is not here: it turns green while the voice chat is on.
local GAME_BUTTONS = { "QuickJoinToastButton", "ChatFrameMenuButton", "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton", "TextToSpeechButton" }

local db, theme, class, key
local enabled, active = false, false
local tabs, grounds, buttons = {}, {}, {}

---------------------------------------------------------------------------
-- Their pictures
---------------------------------------------------------------------------

local muted = setmetatable({}, { __mode = "k" }) -- picture -> { alpha that its owner wants, off }
local ours = false

local function Mute(region, off)
	local state = muted[region]
	if not state then
		if not off then return end
		state = { alpha = region:GetAlpha() }
		muted[region] = state
		hooksecurefunc(region, "SetAlpha", function(_, alpha)
			if ours then return end
			state.alpha = alpha
			if state.off then
				ours = true
				region:SetAlpha(0)
				ours = false
			end
		end)
	end
	if state.off == off then return end
	state.off = off
	ours = true
	region:SetAlpha(off and 0 or state.alpha)
	ours = false
end

local function Light(name)
	local r, g, b = Skin.Color(theme, name)
	return r + (1 - r) * WHITE, g + (1 - g) * WHITE, b + (1 - b) * WHITE
end

---------------------------------------------------------------------------
-- Tabs
---------------------------------------------------------------------------

local function StopFlash(tab)
	local flash = tab.FlashAnimation or tab.background and tab.background.FlashAnimation
	if flash then flash:Stop() end
end

local function MuteTab(tab, entry, off)
	local count = tab:GetNumRegions()
	if off and entry.count == count and entry.off then return end
	entry.count, entry.off = count, off
	for _, region in ipairs({ tab:GetRegions() }) do
		if not entry.own[region] and region ~= tab.conversationIcon and region ~= tab.glow and region:IsObjectType("Texture")
			and region:GetDrawLayer() ~= "HIGHLIGHT" then
			Mute(region, off)
		end
	end
	-- One look of Chattynator has its pictures in a frame.
	if tab.background and tab.background.GetRegions then Mute(tab.background, off) end
	if off then StopFlash(tab) end
end

local function AttachTab(tab, game)
	local entry = { own = {}, game = game }
	tabs[tab] = entry
	-- On the tab itself: a frame of its own would cover the name.
	local function Piece(level)
		local texture = tab:CreateTexture(nil, "BACKGROUND", nil, level)
		if game then
			texture:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", TAB_SIDE, 0)
			texture:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -TAB_SIDE, 0)
			texture:SetHeight(TAB_HEIGHT)
		else
			texture:SetAllPoints(tab)
		end
		entry.own[texture] = true
		return texture
	end
	entry.ground, entry.fill = Piece(-7), Piece(-6)
	if not game then
		entry.news = Piece(-5)
		entry.news:Hide()
		entry.pulse = entry.news:CreateAnimationGroup()
		entry.pulse:SetLooping("BOUNCE")
		local alpha = entry.pulse:CreateAnimation("Alpha")
		alpha:SetFromAlpha(0.1)
		alpha:SetToAlpha(0.9)
		alpha:SetDuration(PULSE)
		alpha:SetSmoothing("IN_OUT")
		if tab.SetFlashing then
			-- Its own flash paints over everything, also over what is invisible.
			hooksecurefunc(tab, "SetFlashing", function()
				if entry.off then StopFlash(tab) end
			end)
		end
	end
	return entry
end

local function State(tab, entry)
	if entry.game then return tab.ActiveLeft ~= nil and tab.ActiveLeft:IsShown() and true or false, false end
	return tab.selected and true or false, db.news and tab.flashing and not tab.selected and true or false
end

local function TabText(tab, entry, open)
	-- The color of a whisper or a channel tells something: it stays.
	if tab.selectedColorTable then return end
	local text = tab:GetFontString()
	if not text then return end
	if not entry.ink then entry.ink = { text:GetTextColor() } end
	if open then text:SetTextColor(1, 1, 1) else text:SetTextColor(Light("text")) end
end

local function Material(texture, tab, own, strength)
	if own then
		texture:SetColorTexture(own.r * 0.5, own.g * 0.5, own.b * 0.5, 0.95)
	elseif class and key and key ~= "DEFAULT" and theme ~= ns.Neutral then
		texture:SetTexture(FILL:format(class, key))
		local width = tab:GetWidth()
		texture:SetTexCoord(0, not Skin.IsSecret(width) and Skin.Clamp(width / PICTURE, 0.1, 1, 0.3) or 0.3, 0, 1)
		texture:SetVertexColor(strength, strength, strength)
	else
		local r, g, b = Skin.Color(theme, "glow")
		texture:SetColorTexture(r * 0.5, g * 0.5, b * 0.5, 0.95)
	end
end

local function PaintTab(tab, entry)
	local on = active and db.tabs
	MuteTab(tab, entry, on)
	entry.ground:SetShown(on)
	if not on then
		entry.fill:Hide()
		if entry.news then entry.pulse:Stop() entry.news:Hide() end
		local text = entry.ink and tab:GetFontString()
		if text then text:SetTextColor(unpack(entry.ink)) end
		entry.ink, entry.key = nil, nil
		return
	end
	local open, news = State(tab, entry)
	local own = db.tabColor and not entry.game and tab.color or nil
	if own and not (own.r and own.g and own.b) then own = nil end
	local width = tab:GetWidth()
	local now = ("%s %s %s %s"):format(tostring(open), tostring(news), Skin.IsSecret(width) and "?" or tostring(width),
		own and ("%.2f %.2f %.2f"):format(own.r, own.g, own.b) or "")
	TabText(tab, entry, open) -- Chattynator paints the names again now and then
	if entry.key == now then return end
	entry.key = now
	local r, g, b = Skin.Color(theme, "primary")
	entry.ground:SetColorTexture(0.03 + 0.1 * r, 0.03 + 0.1 * g, 0.03 + 0.1 * b, REST)
	Material(entry.fill, tab, own, OPEN)
	entry.fill:SetShown(open)
	if entry.news then
		Material(entry.news, tab, own, OPEN)
		entry.news:SetShown(news)
		if news then entry.pulse:Play() else entry.pulse:Stop() end
	end
end

---------------------------------------------------------------------------
-- Ground and buttons
---------------------------------------------------------------------------

local function PaintGround(window)
	local on = active and db.ground
	local entry = grounds[window]
	if not entry then
		if not on then return end
		entry = { texture = window:CreateTexture(nil, "BACKGROUND", nil, -7) }
		grounds[window] = entry
	end
	entry.texture:SetShown(on)
	local box = Chat.Box(window)
	if entry.box ~= box then
		-- Another skin of the chat addon may bring another box.
		if entry.box and entry.box ~= window then Mute(entry.box, false) end
		entry.box = box
		entry.texture:ClearAllPoints()
		entry.texture:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
		entry.texture:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, 0)
	end
	-- Never the messages themselves, where a look has no picture behind them.
	if box ~= window and box ~= window.ScrollingMessagesWrapper then Mute(box, on) end
	-- The game's own window has a border of its own, in pieces.
	local name = not window.TabsBar and window.GetName and window:GetName()
	for _, part in ipairs(name and BORDER or {}) do
		local piece = _G[name .. part]
		if piece and piece.SetAlpha then Mute(piece, on) end
	end
	if on then
		local r, g, b = Skin.Color(theme, "primary")
		entry.texture:SetColorTexture(0.015 + 0.075 * r, 0.015 + 0.075 * g, 0.015 + 0.075 * b, db.fill)
	end
end

-- The picture of a button. Those of the game are golden: they lose their color first.
local function Picture(button)
	if button.Icon and button.Icon.SetVertexColor then return button.Icon, not Chat.Other() end
	if Chat.Other() then return end
	return button.FriendsButton or button.GetNormalTexture and button:GetNormalTexture() or nil, true
end

local function PaintButton(button)
	if not button or button == ChatFrameChannelButton then return end
	local entry = buttons[button]
	local on = active and db.buttons
	if not entry then
		local icon, golden = Picture(button)
		if not on or not icon then return end
		entry = { icon = icon, golden = golden, color = { icon:GetVertexColor() }, gray = golden and icon:IsDesaturated() or false }
		buttons[button] = entry
		button:HookScript("OnEnter", function() if entry.on then icon:SetVertexColor(1, 1, 1) end end)
		button:HookScript("OnLeave", function() if entry.on then icon:SetVertexColor(Light("glow")) end end)
	end
	if on then
		entry.on = true
		if entry.golden then entry.icon:SetDesaturated(true) end
		entry.icon:SetVertexColor(Light("glow"))
	elseif entry.on then
		entry.on = false
		if entry.golden then entry.icon:SetDesaturated(entry.gray) end
		entry.icon:SetVertexColor(unpack(entry.color))
	end
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

-- full: a new look for everything. Else only what has changed.
local function Look(full)
	Chat.Each(function(window)
		local list = window.TabsBar and window.TabsBar.Tabs
		if list then
			for _, tab in ipairs(list) do PaintTab(tab, tabs[tab] or AttachTab(tab, false)) end
			local bar = window.ButtonsBar
			for _, button in ipairs(bar and bar.buttons or {}) do
				if full or not buttons[button] then PaintButton(button) end
			end
			local down = bar and bar.ScrollToBottomButton
			if down and (full or not buttons[down]) then PaintButton(down) end
		end
		local ground = grounds[window]
		if full or not ground or ground.box ~= Chat.Box(window) then PaintGround(window) end
	end)
	if Chat.Other() then return end
	-- Also the tabs of windows that wait behind another one.
	for _, name in ipairs(CHAT_FRAMES or {}) do
		local tab = _G[name .. "Tab"]
		if tab and tab.ActiveLeft and tab:IsShown() then PaintTab(tab, tabs[tab] or AttachTab(tab, true)) end
	end
	for _, name in ipairs(GAME_BUTTONS) do
		if full or _G[name] and not buttons[_G[name]] then PaintButton(_G[name]) end
	end
end

local watcher
local function Layout()
	-- Without the hollow frame this is no theme of ours.
	active = enabled and Skin.Texture(theme, "frameBorder") ~= nil
	if not active and not watcher then return end
	if not watcher then
		watcher = CreateFrame("Frame")
		local wait = 0
		watcher:SetScript("OnUpdate", function(_, elapsed)
			wait = wait + elapsed
			if wait < LOOK then return end
			wait = 0
			-- Only pictures of ours and their alpha: allowed in combat.
			ns:Try("chatWindow", Look, false)
		end)
		if FCFTab_UpdateColors then
			hooksecurefunc("FCFTab_UpdateColors", function(tab)
				local entry = tabs[tab]
				if entry and active and db.tabs then entry.key = nil PaintTab(tab, entry) end
			end)
		end
	end
	watcher:SetShown(active)
	for tab, entry in pairs(tabs) do entry.key = nil PaintTab(tab, entry) end
	for window in pairs(grounds) do PaintGround(window) end
	for button in pairs(buttons) do PaintButton(button) end
	Look(true)
end

local function Request()
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function ChatWindow:OnInitialize(savedOptions) db = savedOptions end

function ChatWindow:SetScale() end -- the chat has its own size

function ChatWindow:SetEnabled(on)
	enabled = on and true or false
	Request()
end

function ChatWindow:ApplyTheme(newTheme, newClass, newKey)
	theme, class, key = newTheme, newClass, newKey
	Request()
end

ns.Components:Register(ChatWindow)
