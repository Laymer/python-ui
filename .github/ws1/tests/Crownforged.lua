-- End-to-end selection with the shipped registrations and the real stat window.
local c, ns, start = ...

local function setClass(token)
    local specs = ns.Classes[token]
    c.class, c.tree, c.groups = token, specs.tree, {}
    for i, spec in ipairs(specs) do
        c.groups[i%3+1] = {treeID=specs.tree, groupID=spec.group, skillLineID=spec.skill}
    end
end

local function login(saved)
    PythonUIDB = saved
    assert(ns.Themes:Get("WARRIOR", "ARMS") == ns.Neutral)
    for line in io.lines("PythonUI/Themes/Themes.xml") do
        local file = line:match('<Script file="([^"]+)"')
        if file then assert(loadfile("PythonUI/Themes/" .. file))("PythonUI", ns) end
    end
    setClass("WARRIOR")
    c:points(0, 0, 0)
    c:event("ADDON_LOADED", "PythonUI")
    c:event("PLAYER_LOGIN")
    c:flush()
end

local function active(expected)
    local theme, token, key = ns.Themes:GetActive()
    assert(not ns.state.error and token == c.class and key == expected, expected)
    assert(theme == ns.Themes:Get(token, key) and ns.SpecWindow.theme == theme)
end

local function update(event, expected)
    c:event(event)
    c:flush()
    active(expected)
end

login(nil)
assert(PythonUIDB.schemaVersion == 2 and ns.slot.override == "AUTO")
active("DEFAULT")
assert(ns.Themes:Get("UNKNOWN", "PROTECTION") == ns.Neutral)
assert(ns.Themes:Get("WARRIOR", "MISSING") == ns.Themes:Get("WARRIOR", "DEFAULT"))

c:points(20, 20, 11)
update("PLAYER_TALENT_UPDATE", "DEFAULT")
c:points(21, 19, 11)
update("PLAYER_TALENT_UPDATE", "ARMS")
c.staged = true
c:points(19, 21, 11)
update("TRAIT_CONFIG_UPDATED", "ARMS")
assert(ns.state.preview)
c.staged = false
update("TRAIT_CONFIG_UPDATED", "FURY")
c:points(11, 19, 21)
update("PLAYER_TALENT_UPDATE", "PROTECTION")

for _, key in ipairs({"FURY", "PROTECTION", "DEFAULT", "ARMS"}) do
    c.controls.PythonUI_OVERRIDE.set(key)
    active(key)
end
c.slot = 2
update("ACTIVE_TALENT_GROUP_CHANGED", "PROTECTION")
assert(ns.slot.override == "AUTO")
ns:SetOverride("FURY")
active("FURY")
c.slot = 1
update("ACTIVE_TALENT_GROUP_CHANGED", "ARMS")

c.combat = true
ns:SetOverride("DEFAULT")
ns:SetOverride("PROTECTION")
c.controls.PythonUI_specWindow_enabled.set(false)
c.controls.PythonUI_specWindow_scale.set(1.25)
active("ARMS")
local window = ns.SpecWindow.root
assert(ns:Pending() and window.shown and window.scale == 1)
c.combat = false
update("PLAYER_REGEN_ENABLED", "PROTECTION")
assert(not ns:Pending() and not window.shown and window.scale == 1.25)
c.slot = 2
update("ACTIVE_TALENT_GROUP_CHANGED", "FURY")

ns:SetOverride("AUTO")
-- Every specialization (including Paladin Protection) and every class default
-- must resolve directly, without using a fallback from another registration.
local function title(s) return s:sub(1, 1) .. s:sub(2):lower() end
local function check(token, key, leader)
    local points = {0, 0, 0}
    if leader then points[leader] = 31 end
    c:points(unpack(points))
    update("PLAYER_TALENT_UPDATE", key)
    local theme, count = ns.Themes:Get(token, key), 0
    local dir = "Interface\\AddOns\\PythonUI\\Media\\" .. title(token) .. "\\" .. title(key) .. "\\"
    for field, path in pairs(theme.textures) do
        assert(path == dir .. field:sub(1, 1):upper() .. field:sub(2) .. ".tga", path)
        count = count + 1
    end
    assert(count == (key == "DEFAULT" and 26 or 28)) -- with the emblem of the minimap and the ring of small frames
end
for token, specs in pairs(ns.Classes) do
    setClass(token)
    check(token, "DEFAULT")
    for i, spec in ipairs(specs) do check(token, spec.key, i) end
end

-- Load a 0.5.0 schema-1 character in a new session.
local db = {enabled=false, scale=.85, minimized=true, position={x=.25, y=.5}}
local char = {components={specWindow=db}, slots={{override="FURY"}, {override="DEFAULT"}}}
local saved = {schemaVersion=1, characters={player1=char, player2={untouched=true}}}
c, ns = start()
login(saved)
active("FURY")
assert(PythonUIDB == saved and saved.characters.player2.untouched and ns.character == char)
assert(ns.SpecWindow.db == db and db.position.x == .25 and db.minimized)
assert(not ns.SpecWindow.root.shown and ns.SpecWindow.root.scale == .85)
c.slot = 2
update("ACTIVE_TALENT_GROUP_CHANGED", "DEFAULT")
assert(ns.slot.override == "DEFAULT" and char.slots[1].override == "FURY")

-- Resolve actual registrations by the represented unit, even with a Warrior override.
local classes = {player="WARRIOR", target="WARRIOR", focus="PALADIN", party1="MAGE"}
local env = setmetatable({
    UnitGUID = function(unit) return unit end,
    UnitClass = function(unit) return "", classes[unit] end,
    UnitExists = function(unit) return classes[unit] ~= nil end,
    UnitIsPlayer = function() return true end,
    UnitIsUnit = function(a, b) return a == b end,
}, {__index=_G})
local units = setmetatable({}, {__index=ns})
for _, file in ipairs({"Core/Inspect", "Skins/Util", "Skins/UnitThemes"}) do
    setfenv(assert(loadfile("PythonUI/" .. file .. ".lua")), env)("PythonUI", units)
end
local known = units.Inspect.known
known.focus, known.party1 = {key="PROTECTION"}, {key="FROST"}
ns:SetOverride("FURY")
assert(units.UnitTheme("player", {}) == ns.Themes:Get("WARRIOR", "FURY"))
assert(units.UnitTheme("target", {}) == ns.Themes:Get("WARRIOR", "DEFAULT"))
for _, key in ipairs({"ARMS", "FURY", "PROTECTION"}) do
    known.target = {key=key}
    assert(units.UnitTheme("target", {wait=true}) == ns.Themes:Get("WARRIOR", key))
    assert(units.UnitTheme("focus", {wait=true}) == ns.Themes:Get("PALADIN", "PROTECTION"))
    assert(units.UnitTheme("party1", {}) == ns.Themes:Get("MAGE", "FROST"))
end
