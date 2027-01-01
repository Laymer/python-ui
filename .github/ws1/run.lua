local root = ".github/ws1/"
local files = arg
local function start()
    local client, ns = dofile(root .. "fixtures/Client.lua"), {}
    for _, file in ipairs(files) do assert(loadfile(file))("PythonUI", ns) end
    return client, ns
end
for _, suite in ipairs({"Detection", "Words", "Core", "Window", "Setup", "Welcome", "Moments", "Legend", "Homeward", "MapTools", "MinimapBar", "Flight", "QuestHelp", "Cleanup", "Menu", "Profiles", "Gear", "Enchants", "Quests", "GoldTracker", "XpTracker", "Battle", "QuestTracker", "WorldMap", "Honor", "Summary", "Dungeon", "DungeonQuests", "Runs", "Professions", "Gallery", "Supplies", "GoldCrafts", "BigSignal", "Procs", "ChatHelp", "ChatWindow", "Living", "ReadyList", "Hud", "Target", "Groups", "Buffs", "Upgrade", "Ranks", "Town", "Raid", "RaidWindows", "RaidAuras", "MapMates", "Combat", "Speed", "Loot", "Windows", "Pages", "Calm", "BarWrap", "Outline", "Gamepad", "Meters", "CastBar", "Plaque", "Resources", "Borders", "QA", "Crownforged"}) do
    local c, ns = start()
    assert(loadfile(root .. "tests/" .. suite .. ".lua"))(c, ns, start)
    print(suite .. " passed")
end
