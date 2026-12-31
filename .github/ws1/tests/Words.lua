-- The languages: every pack has the same places for numbers and names as the English text, no loose escape signs, and
-- nothing that would be translated a second time. The addon starts in each of them.
local c, ns = ...
local kept = GetLocale
local FORMAT = "%%[%-%+ #0]*%d*%.?%d*[%a%%]"
local function places(text)
    local list = {}
    for place in text:gmatch("%%%d*%.?%d*[sdfg%%]") do list[#list + 1] = place end
    return table.concat(list, " ")
end
assert(ns.Say("Holy") == "Holy" and ns.Words == nil)
local function run(file, space) return assert(loadfile("PythonUI/Core/" .. file))("PythonUI", space) end

local english = {}
do
    local space = {}
    GetLocale = nil
    run("Locale.lua", space) run("Words.lua", space)
    local function walk(list) for _, value in pairs(list) do if type(value) == "table" then walk(value) elseif type(value) == "string" then english[value] = true end end end
    walk(space.L)
end
local files, first = { "deDE", "frFR", "esES", "ptBR", "ruRU", "koKR", "zhCN", "zhTW" }, nil
for _, name in ipairs(files) do
    local space = {}
    GetLocale = function() return "enUS" end
    run("Locales/" .. name .. ".lua", space)
    assert(space.Words == nil, name)
    GetLocale = function() return name end
    run("Locales/" .. name .. ".lua", space)
    local words, count = assert(space.Words, name), 0
    for text, other in pairs(words) do
        count = count + 1
        assert(places(text) == places(other) or not text:find("%%[sd]"), name .. ": " .. text)
        assert(not other:find("|", 1, true) and other:find("%S"), name .. ": " .. text)
        assert(words[other] == nil or words[other] == other, name .. " twice: " .. text .. " -> " .. other)
    end
    -- Every pack knows the same texts, up to a few that are the same word in both languages.
    first = first or count
    assert(math.abs(count - first) < 25, name .. " " .. count)
    run("Locale.lua", space) run("Words.lua", space)
    assert(space.Words == nil and space.L.menuGroups.raid ~= "Raid and Healing" and space.L.title == "Python UI", name)
    local part = { title = "Raid Check", options = { { label = "Only for this test" }, { label = "Style", tooltip = "Sets the four switches below.",
        choices = { { value = "a", label = "Slim" } } } }, actions = { { title = "Raid Check", label = "Move" } } }
    space.SayComponent(part)
    assert(part.title ~= "Raid Check" and part.actions[1].title == part.title and part.actions[1].label ~= "Move", name)
    assert(part.options[1].label == "Only for this test" and part.options[2].choices[1].label ~= "Slim" and part.options[2].choices[1].value == "a", name)
end
GetLocale = function() return "esMX" end
local space = {}
run("Locales/esES.lua", space)
assert(space.Words)
GetLocale = kept
