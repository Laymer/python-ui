-- The page of the professions: skills and their next limit, the note at a limit, what was gathered, secret values.
local c, ns = ...
local names = { "GetProfessions", "GetProfessionInfo", "C_Item", "GetTime", "LOOT_ITEM_SELF", "LOOT_ITEM_SELF_MULTIPLE", "InCombatLockdown" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
local time, combat, mine, skills = 1000, false, {}, {}
GetTime = function() return time end
InCombatLockdown = function() return combat end
GetProfessions = function() return mine[1], mine[2], mine[3], mine[4], mine[5] end -- the last ones: first aid, fishing, cooking
GetProfessionInfo = function(i) local s = skills[i] return s[1], "icon" .. i, s[2], s[3], 1, 0, 100 + i end
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %s.", "You receive loot: %sx%d."
-- id -> class, kind, name, price
local items = { [2447] = { 7, 9, "Peacebloom", 10 }, [765] = { 7, 9, "Silverleaf", 10 }, [2770] = { 7, 7, "Copper Ore", 5 }, [2589] = { 7, 5, "Linen Cloth", 13 },
    [248825] = { 7, 6, "Fel Leather", 100 }, [6358] = { 7, 11, "Oily Blackmouth", 4 }, [774] = { 7, 11, "Malachite", 7 },
    [3371] = { 7, 11, "Empty Vial", 1 }, [25] = { 2, 7, "Worn Shortsword", 7 }, [4306] = { 7, 5, nil, nil } }
local asked = {}
C_Item = {
    GetItemInfoInstant = function(id) local i = items[id] if i then return id, "", "", "", 1, i[1], i[2] end end,
    GetItemInfo = function(link) local i = items[tonumber(tostring(link):match("%d+"))] if i and i[3] then return i[3], nil, nil, nil, nil, nil, nil, nil, nil, nil, i[4] end end,
    RequestLoadItemDataByID = function(id) asked[id] = (asked[id] or 0) + 1 end,
}
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local W, G, L, page = ns.Professions, ns.Gather, ns.L, ns.ProfessionPage
for _, option in ipairs(W.options) do assert(W.defaults[option.key] ~= nil, option.key) end
local notes, notice = {}, ns.Notice
ns.Notice = { Show = function(_, title, text, icons) notes[#notes + 1] = { title, text, icons } end }
local skill, gold, count
for _, f in ipairs(c.made) do
    local w = f.watched or {}
    if w.SKILL_LINES_CHANGED then skill = f end
    if w.CHAT_MSG_LOOT and w.PLAYER_MONEY then gold = f end
    if w.GET_ITEM_INFO_RECEIVED and w.PLAYER_LOGOUT and not w.CHAT_MSG_LOOT then count = f end
end
assert(skill and gold and count)
local function look() skill.scripts.OnEvent(skill, "SKILL_LINES_CHANGED") c:flush() end
local function says(text)
    for _, line in ipairs(page.lines) do if line.shown and tostring(line.text):find(text, 1, true) then return true end end
    return false
end
local function loot(id, n) gold.scripts.OnEvent(gold, "CHAT_MSG_LOOT", "You receive loot: |cff|Hitem:" .. id .. "::|h[x]|h|r" .. (n and "x" .. n or "") .. ".") end

ns.SpecWindow:Open("professions")
assert(says(L.skillsNone))

-- The next limit: how far, now, at the limit, the last one. Books and quests only for the second ones.
skills = { { "Mining", 40, 75 }, { "Herbalism", 130, 150 }, { "First Aid", 225, 225 }, { "Fishing", 125, 150 }, { "Cooking", 290, 300 } }
mine = { 1, 2, 3, 4, 5 }
look()
assert(#notes == 0) -- it only tells about what changes
assert(says("Mining") and says("40 / 75") and says(L.skillLeft:format(10, 150)))
assert(says(L.skillReady:format(225, L.skillTrainer)) and says(L.skillReady:format(225, L.skillBook)) and says(L.skillFull:format(300, L.skillQuest)))
assert(says(L.skillLast:format(10, 300)) and #page.bars == 5)
local list = W:Skills() assert(list[3].name == "Cooking" and list[5].name == "First Aid" and list[3].second and not list[2].second)
skills[5] = { "Cooking", 300, 300 } look() assert(says(L.skillDone) and #notes == 0)
-- A few points more by race
assert(W:Next({ rank = 1, most = 90 }) == 150 and W:Next({ rank = 1, most = 315 }) == nil)
-- One is gone: its bar, too
mine = { 1 } look() assert(page.bars[1].fill.shown and page.bars[2].fill.shown == false and not says("Herbalism"))

-- The note at the limit: once, and after the fight
skills[1] = { "Mining", 75, 75 } combat = true look() assert(#notes == 0)
combat = false skill.scripts.OnEvent(skill, "PLAYER_REGEN_ENABLED")
assert(#notes == 1 and notes[1][1] == L.skillNote:format("Mining", 75) and notes[1][3][1] == "icon1")
look() skill.scripts.OnEvent(skill, "PLAYER_REGEN_ENABLED") assert(#notes == 1)
ns.Components:Set("professions", "note", false) c:flush()
skills[1] = { "Mining", 149, 150 } look() skills[1] = { "Mining", 150, 150 } look() assert(#notes == 1)
ns.Components:Set("professions", "note", true) c:flush()

-- Secret, missing and broken answers
skills[1] = { c.secret, 1, 75 } look() assert(#W:Skills() == 0)
skills[1] = { "Mining", c.secret, 75 } assert(#W:Skills() == 0)
skills[1] = { "Mining", 1, 0 } assert(#W:Skills() == 0)
mine = { c.secret } assert(#W:Skills() == 0)
GetProfessions = function() error("no") end look() assert(#W:Skills() == 0)
GetProfessions = nil look() assert(says(L.skillsNone))

-- Gathering: it starts with the first one, by the kinds of the game and by our lists
local function session() return G:Session() end
assert(not session().running)
loot(25) loot(3371) loot(99999) assert(not session().running and session().gained == 0)
loot(2447) loot(2447, 4) loot(765, 2) loot(2770, 3) loot(248825) loot(6358) loot(774) loot(2589, 2)
assert(session().running and session().gained == 15 and session().items[2447] == 5)
local groups, worth = G:Groups()
local kinds = {} for i, group in ipairs(groups) do kinds[i] = group.kind .. group.amount end
assert(table.concat(kinds, " ") == "herbs7 ore3 gems1 leather1 cloth2 fish1", table.concat(kinds, " "))
assert(worth == 70 + 15 + 100 + 4 + 7 + 26 and groups[1].items[1].name == "Peacebloom")
time = time + 200 G:Redraw()
assert(G.panel.rate.text == "270" and G.panel.values[2].text == "15" and G.panel.values[3].text == ns:Money(worth), G.panel.rate.text)
assert(says("Herbs: 7") and says("5 Peacebloom, 2 Silverleaf"))
gold.scripts.OnEvent(gold, "CHAT_MSG_LOOT", c.secret)
gold.scripts.OnEvent(gold, "CHAT_MSG_LOOT", "Somebody receives loot: |Hitem:2447::|h[x]|h.") assert(session().gained == 15)
-- The gold tracker still counts only while it runs
assert(ns.GoldTracker:Session().items == 0) ns.GoldTracker:Start() loot(2447) assert(ns.GoldTracker:Session().items == 10) ns.GoldTracker:Pause()
-- An item that the game has to ask about: once
loot(4306) G:Groups() G:Groups() assert(asked[4306] == 1 and says("Herbs: 7"))
items[4306] = { 7, 5, "Silk Cloth", 150 } count.scripts.OnEvent(count, "GET_ITEM_INFO_RECEIVED", 4306, true)
assert(G.dirty) G:Redraw() assert(says("1 Silk Cloth"))
count.scripts.OnEvent(count, "GET_ITEM_INFO_RECEIVED", c.secret)

-- Pause, waiting, a new login, reset
G.panel.buttons[1].scripts.OnClick() loot(2447) assert(session().paused and session().items[2447] == 6)
G.panel.buttons[1].scripts.OnClick() loot(2447) assert(session().items[2447] == 7)
local before = session().time time = time + 1000 G:Update() assert(not session().running and session().time == before)
loot(2447) assert(session().running)
count.scripts.OnEvent(count, "PLAYER_ENTERING_WORLD", true) assert(not session().running and session().gained > 0)
G.panel.buttons[2].scripts.OnClick() assert(session().gained == 0 and not says("Herbs"))
-- More than six kinds in a group
for id = 101, 108 do items[id] = { 7, 9, "Herb" .. id, 1 } loot(id) end
G:Redraw() assert(says("Herb106 and 2 more"))
-- Broken saved data
for _, bad in ipairs({ 5, {}, { time = "x", gained = 1 }, { time = 1, gained = 1, items = 5 }, { time = 1, gained = 1, items = { x = 1, [2447] = "a" } } }) do
    ns.character.gather = bad G:Redraw() loot(2447) assert(session().items[2447] == 1) G:Reset()
end

-- Never in a profile
local function holds(t, key) for k, v in pairs(t) do if k == key or type(v) == "table" and holds(v, key) then return true end end return false end
assert(not holds(ns.Profiles:Capture(), "gained"))

-- Switches
ns.Components:Set("professions", "gather", false) c:flush()
assert(not G.panel.shown) loot(2447) assert(session().gained == 0)
ns.Components:Set("professions", "gold", false) ns.Components:Set("professions", "skills", false) c:flush() assert(says(L.dungeonEmpty))
ns.Components:Set("professions", "skills", true) ns.Components:Set("professions", "gather", true) c:flush() assert(G.panel.shown)
ns.Components:Set("professions", "enabled", false) c:flush() assert(says(L.skillsOff) and not G.panel.shown)
loot(2447) assert(session().gained == 0)
ns.Notice = notice
for _, name in ipairs(names) do _G[name] = kept[name] end
