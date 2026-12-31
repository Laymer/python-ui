-- The window of the first start: styles, who sees it, and characters that come later.
local c, ns, start = ...

-- Every option that a style changes exists in the component of that name.
local function read(path) local f = assert(io.open(path)); local s = f:read("*a"); f:close(); return s end
local files = {actionBars="ActionBars", minimap="Minimap", portrait="Portrait", targetFrame="TargetArt", focusFrame="TargetArt", party="SmallArt", pet="SmallArt", targetOfTarget="SmallArt", frames="Frames",
    meters="Meters", loot="Loot", windows="Windows", castBar="CastBar", targetCast="TargetCast", scoreboard="Scoreboard", hud="Hud", wheel="Wheel", buffReminder="BuffReminder", chatBar="ChatBar", tooltip="Tooltip", resources="Resources", raid="Raid", combat="Combat", moments="Moments", homeward="Homeward"}
local function noop() end
local function fake(space)
    for id, file in pairs(files) do
        local code = read("PythonUI/Skins/" .. file .. ".lua")
        local defaults, options = assert(code:match("defaults = (%b{})"), id), {}
        assert(code:find('id = "' .. id .. '"', 1, true))
        defaults = assert(loadstring("return " .. defaults))()
        if file == "SmallArt" then defaults.aggro = true end -- an option of the party only
        local component = {id=id, title=id, defaults=defaults, options=options,
            OnInitialize=noop, ApplyTheme=noop, SetScale=noop, SetEnabled=noop}
        for key, kind in code:gmatch('{ key = "(%w+)", label = "[^"]+", type = "(%w+)"') do
            if kind == "toggle" then options[#options + 1] = {key=key, type=kind, label=key} end
            if key == "design" then options[#options + 1] = {key=key, type=kind, label=key, choices={{value="slim", label=""}, {value="classic", label=""}}} end
        end
        assert(space.Components:Register(component), id)
    end
end
fake(ns)
PythonUIDB = nil
UISpecialFrames = {}
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
local setup, db = ns.Setup, function(id) return ns.Components.byID[id].db end
assert(setup.root and setup.root.shown and UISpecialFrames[1] == "PythonUISetupFrame")
assert(setup:Current() == "full" and PythonUIDB.setup.style == "full" and PythonUIDB.setup.stats)

setup.cards.calm.scripts.OnClick()
assert(setup:Current() == "calm" and PythonUIDB.setup.style == "calm")
assert(not db("minimap").motion and not db("minimap").crown and db("minimap").ornament and db("actionBars").wrap)
setup.cards.minimal.scripts.OnClick()
assert(setup:Current() == "minimal" and not db("actionBars").wrap and db("actionBars").hideGround and not db("frames").smoke)
assert(db("windows").enabled and db("windows").slots and not db("windows").ring and not db("windows").crest)
assert(not db("party").enabled and not db("pet").enabled and db("focusFrame").enabled)
assert(db("tooltip").design == "slim" and not db("tooltip").sigil and db("chatBar").enabled and not db("chatBar").emblem)
assert(db("actionBars").enabled and db("portrait").bars and db("frames").chat)
setup.cards.full.scripts.OnClick() -- everything back to how it was
for id in pairs(files) do
    local entry = ns.Components.byID[id]
    for key, option in pairs(entry.keys) do assert(entry.db[key] == option.default, id .. "." .. key) end
end
db("minimap").crown = false
assert(setup:Current() == nil) -- a mix of the player's own
setup.stats.scripts.OnClick()
assert(not db("specWindow").enabled and not PythonUIDB.setup.stats and not setup.stats.check.shown)
setup.done.scripts.OnClick()
assert(not setup.root.shown)
setup.cards.minimal.scripts.OnClick()
c.combat = true
SlashCmdList.PYTHONUI("setup")
assert(not setup.root.shown) -- after the fight
c.combat = false
ns:Drain()
assert(setup.root.shown)

-- The settings offer the same three styles, and "own" for a mix.
do
    local style = c.controls.PythonUI_style
    local before = style.get()
    style.set("calm") assert(style.get() == "calm" and not ns.Components.byID.actionBars.db.motion)
    style.set("own") assert(style.get() == "calm")
    ns.Components:Set("actionBars", "motion", true) assert(style.get() == "own")
    style.set(before) assert(style.get() == before)
end

-- Another character of the account gets the same answer and is not asked. A known one is left alone.
local saved = PythonUIDB
local function login(guid)
    local client, space = start()
    fake(space)
    PythonUIDB, client.guid = saved, guid
    client:event("ADDON_LOADED", "PythonUI")
    client:event("PLAYER_LOGIN")
    return space
end
local other = login("player2")
assert(not other.Setup.root and other.Setup:Current() == "minimal" and not other.Components.byID.specWindow.db.enabled)
other.Setup:Choose("full")
other = login("player1")
assert(not other.Setup.root and other.Setup:Current() == "minimal")
-- Whoever used the addon before 1.0 is not asked either.
saved = {schemaVersion=1, characters={player1={components={}}}}
other = login("player1")
assert(not other.Setup.root and other.Setup:Current() == "full")
-- Parts that come with an update follow the style of a player who already has the addon.
for style, wanted in pairs({minimal=false, calm=true, full=true}) do
    local records = {actionBars={enabled=true}, castBar={enabled=true, motion=true}}
    saved = {schemaVersion=1, setup={style=style, stats=true}, characters={player1={components=records}}}
    other = login("player1")
    assert(not other.Setup.root and other.Components.byID.party.db.enabled == wanted and other.Components.byID.pet.db.enabled == wanted)
    assert(other.Components.byID.party.db.motion == (style ~= "calm") and records.castBar.motion) -- known parts stay
end
-- The party frames of 1.1.0 started as Slim: they get the new start, unless the player has changed them.
local function party(record)
    saved = {schemaVersion=1, characters={player1={components={party=record}}}}
    PythonUIDB = saved
    start():event("ADDON_LOADED", "PythonUI")
    return saved.characters.player1.components.party, saved.schemaVersion
end
local function slim(change)
    local record = {enabled=true, scale=1.2, style="slim", ring=false, emblem=false, smoke=false, glow=true, motion=true}
    for key, value in pairs(change) do record[key] = value end
    return record
end
local record, version = party(slim({}))
assert(version == 2 and record.style == nil and record.ring == nil and record.scale == 1.2)
assert(party(slim({glow=false})).style == "slim" and party(slim({smoke=true})).smoke and party(slim({style="full"})).style == "full")
UISpecialFrames, PythonUISetupFrame = nil, nil
