-- Component "chatBar": the line of the chat window that you type in, of the game's chat and of Chattynator.
-- The art is a child of the edit box: it shows, moves and fades with it. The box itself keeps its size and place.
local _, ns = ...
local Skin, Plaque = ns.Skin, ns.Plaque

local LAYOUT_KEY = "chatBar.layout"
local INSET = 4            -- the panel is this much smaller than the box, so that it lies inside the chat window
local PIECES = { "Left", "Right", "Mid", "FocusLeft", "FocusRight", "FocusMid" }
local GROUNDS = { "background", "backgroundTex" } -- of Chattynator's looks
local LINES = { "header", "headerSuffix", "languageHeader", "prompt", "NewcomerHint" }
local WHITE = 0.55         -- a specialization's color as text: this much lighter, so that it is easy to read

local ChatBar = {
	id = "chatBar",
	title = "Chat Text Bar",
	defaults = {
		enabled = true, scale = 1, design = "classic", ornaments = false, emblem = true, smoke = false, motion = true,
		haze = true, glow = true, fill = 1, textSize = 1, textColor = "channel",
	},
	options = {
		{ key = "design", label = "Design", type = "select", choices = Plaque.DESIGNS, tooltip = "Sets the three switches below.",
			presets = {
				slim = { ornaments = false, emblem = false, smoke = false },
				classic = { ornaments = false, emblem = true, smoke = false },
				ornate = { ornaments = true, emblem = false, smoke = false },
				royal = { ornaments = true, emblem = true, smoke = true },
			} },
		{ key = "ornaments", label = "Large ornaments around the bar", type = "toggle" },
		{ key = "emblem", label = "Emblems at the sides", type = "toggle" },
		{ key = "smoke", label = "Smoke around the bar", type = "toggle" },
		{ key = "haze", label = "Smoke inside the bar", type = "toggle", tooltip = "Off: one plain color of your specialization." },
		{ key = "motion", label = "Moving smoke", type = "toggle" },
		{ key = "glow", label = "Brighter while you type", type = "toggle" },
		{ key = "fill", label = "Background", type = "slider", tooltip = "100% lets nothing behind it through.", min = 0, max = 1, step = 0.05, percent = true },
		{ key = "textSize", label = "Text size", type = "slider", min = 0.8, max = 1.4, step = 0.05, percent = true },
		{ key = "textColor", label = "Color of your text", type = "select",
			tooltip = "The name of the channel in front of it always keeps the channel's color.",
			choices = {
				{ value = "channel", label = "Color of the channel" },
				{ value = "theme", label = "Color of your specialization" },
				{ value = "white", label = "White" },
			} },
	},
}

local db, theme
local enabled, active = false, false
local artScale = 1
local bars = {} -- edit box -> { plaque, ledger, sizes = { text -> { ours, theirs } }, colored }

---------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------

-- The chat may choose a font of its own at any time: whatever is not our size is the new normal size.
local function Resize(bar, text, factor)
	if not (text and text.GetFont) then return end
	local file, size, flags = text:GetFont()
	if not file or Skin.IsSecret(size) or not size or size <= 0 then return end
	local own = bar.sizes[text]
	local normal = own and math.abs(size - own[1]) < 0.01 and own[2] or size
	local wanted = factor == 1 and normal or math.floor(normal * factor + 0.5)
	bar.sizes[text] = factor ~= 1 and { wanted, normal } or nil
	if math.abs(wanted - size) >= 0.01 then text:SetFont(file, wanted, flags) end
end

local function HeaderWidth(box)
	local width = 0
	for _, key in ipairs({ "header", "headerSuffix", "languageHeader" }) do
		local text = box[key]
		local part = text and text:IsShown() and text:GetWidth() or 0
		if Skin.IsSecret(part) then return end
		width = width + part
	end
	return width
end

-- The game writes the header first and then leaves room for it.
local function FitText(box, bar, factor)
	local before = HeaderWidth(box)
	Resize(bar, box, factor)
	for _, key in ipairs(LINES) do Resize(bar, box[key], factor) end
	local after = HeaderWidth(box)
	if before and after and math.abs(after - before) > 0.01 then
		local left, right, top, bottom = box:GetTextInsets()
		if not Skin.IsSecret(left) then box:SetTextInsets(left + after - before, right, top, bottom) end
	end
end

local function ColorText(box, bar)
	local kind = active and db.textColor or "channel"
	if kind == "channel" then
		if bar.colored and box.header then box:SetTextColor(box.header:GetTextColor()) end
		bar.colored = nil
		return
	end
	local r, g, b = 1, 1, 1
	if kind == "theme" then
		r, g, b = Skin.Color(theme, "glow")
		r, g, b = r + (1 - r) * WHITE, g + (1 - g) * WHITE, b + (1 - b) * WHITE
	end
	box:SetTextColor(r, g, b)
	bar.colored = true
end

---------------------------------------------------------------------------
-- One edit box
---------------------------------------------------------------------------

local function HideTheirs(box, bar)
	local name = box:GetName()
	local function Hide(region)
		if type(region) ~= "table" or not region.SetAlpha then return end
		bar.ledger:Save(region, "alpha")
		region:SetAlpha(0)
	end
	for _, piece in ipairs(PIECES) do Hide(name and _G[name .. piece]) end
	for _, key in ipairs(GROUNDS) do Hide(box[key]) end
end

local function UpdateLight(box, bar)
	bar.plaque:SetLit(active and db.glow and box:HasFocus() and true or false)
end

-- After the game or the chat addon has written the channel. Colors, fonts and our own frames: fine in combat.
local function OnHeader(box)
	local bar = bars[box]
	if not (bar and active) then return end
	HideTheirs(box, bar)
	FitText(box, bar, db.textSize)
	ColorText(box, bar)
	-- The box comes to the front when it opens.
	bar.plaque.frame:SetFrameLevel(math.max(0, box:GetFrameLevel() - 1))
	bar.plaque.holder:SetFrameLevel(bar.plaque.frame:GetFrameLevel())
end

local function Attach(box)
	if bars[box] then return bars[box] end
	local plaque = Plaque.New(box, { border = 0.36, wrap = 0.17, smoke = 0.3, flanks = 46, solid = true })
	plaque.frame:SetPoint("TOPLEFT", box, "TOPLEFT", INSET, -INSET)
	plaque.frame:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -INSET, INSET)
	local bar = { plaque = plaque, ledger = Skin.NewLedger(), sizes = {} }
	bars[box] = bar
	hooksecurefunc(box, "UpdateHeader", OnHeader)
	for _, event in ipairs({ "OnEditFocusGained", "OnEditFocusLost" }) do
		box:HookScript(event, function() if active then UpdateLight(box, bar) end end)
	end
	return bar
end

local function Paint(box)
	local bar = Attach(box)
	bar.plaque:Paint(theme, db, artScale)
	bar.plaque:SetShown(true)
	OnHeader(box)
	UpdateLight(box, bar)
end

local function Restore(box, bar)
	bar.plaque:SetShown(false)
	bar.plaque:SetLit(false)
	bar.ledger:RestoreAll()
	FitText(box, bar, 1)
	ColorText(box, bar)
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local function EachBox(visit)
	-- Chattynator uses this one alone, for all of its windows.
	if ChattynatorHyperlinkHandler then
		if ChatFrame1EditBox then visit(ChatFrame1EditBox) end
		return
	end
	for _, name in ipairs(CHAT_FRAMES or {}) do
		local box = _G[name .. "EditBox"]
		if box then visit(box) end
	end
end

local hooked = false
local function Layout()
	-- Without the hollow frame this is no theme of ours.
	active = enabled and Skin.Texture(theme, "frameBorder") ~= nil
	if active then
		EachBox(function(box) if box.UpdateHeader then Paint(box) end end)
		-- A whisper may open a window of its own later on.
		if not hooked and ChatFrameUtil and ChatFrameUtil.ActivateChat then
			hooked = true
			hooksecurefunc(ChatFrameUtil, "ActivateChat", function(box)
				if active and not bars[box] and not ChattynatorHyperlinkHandler then ns:RunOutOfCombat(LAYOUT_KEY, Layout) end
			end)
		end
	else
		for box, bar in pairs(bars) do Restore(box, bar) end
	end
end

local function Request()
	ns:RunOutOfCombat(LAYOUT_KEY, Layout)
end

function ChatBar:OnInitialize(savedOptions)
	db = savedOptions
end

function ChatBar:SetScale(scale)
	artScale = Skin.Clamp(scale, 0.75, 1.5, 1)
	Request()
end

function ChatBar:SetEnabled(isEnabled)
	enabled = isEnabled and true or false
	Request()
end

function ChatBar:ApplyTheme(newTheme)
	theme = newTheme
	Request()
end

ns.Components:Register(ChatBar)
