-- How the settings are sorted: groups of pages, and headings on the longer pages. A test makes sure
-- that every part of the addon is in one group and that each key below exists.
local _, ns = ...
local L = ns.L

local Menu = {}
ns.Menu = Menu

Menu.GROUPS = {
    { key = "bars", "actionBars", "castBar", "procs", "resources", "wheel", "living" },
    { key = "units", "portrait", "pet", "targetFrame", "targetOfTarget", "focusFrame", "targetCast", "party" },
    { key = "raid", "raid", "dispels", "ownHeals", "healerMana", "tankTargets", "readyCheck", "raidCheck", "leaderBar" },
    { key = "screen", "minimap", "infoPlate", "drawer", "frames", "chatWindow", "chatBar", "chatHelp", "tooltip", "hud", "meters" },
    { key = "quests", "questTracker", "questGuide", "worldMap", "mapMates", "questHelp" },
    { key = "windows", "windows", "menus", "loot" },
    { key = "stats", "specWindow", "professions" },
    { key = "alerts", "combat", "buffReminder", "supplies", "town", "flight", "moments", "legend", "homeward" },
    { key = "pvp", "battle", "scoreboard", "matchSummary" },
    { key = "dungeons", "dungeon", "readyList", "runSummary" },
}

-- Pages with headings of their own. What is not named stays at the top.
local PAGES = {
    actionBars = {
        { "art", "wrap", "sideArt", "endCaps", "platesMainOnly", "hideGround", "motion", "air", "rich", "calm" },
        { "buttons", "depth", "glow", "rangeTint", "newRanks" },
        { "text", "clearText", "textSize", "shortKeys", "keyColor", "hideKeys", "macroNames" },
        { "others", "gamepad", "force" },
    },
    windows = {
        { "which", "character", "spellbook", "map", "quest", "professions", "legacy", "collections", "bags" },
        { "art", "wrap", "ring", "crest" },
        { "inside", "slots", "tabs", "stats", "pages", "crafting", "bagSlots" },
    },
    chatBar = {
        { "art", "ornaments", "emblem", "smoke", "haze", "motion", "glow", "fill" },
        { "text", "textSize", "textColor" },
    },
    chatWindow = {
        { "tabs", "tabs", "news", "tabColor" },
        { "ground", "ground", "fill", "buttons" },
    },
    chatHelp = {
        { "messages", "name", "words", "sound", "repeats", "whispers" },
        { "ownChat", "hover", "web", "wheel" },
    },
    combat = {
        { "ready", "ready", "seconds", "big", "bigSeconds", "bigSize" },
        { "stun", "stun", "stunSize" },
        { "health", "health", "red", "motion" },
    },
    battle = {
        { "where", "wsg", "ab", "av", "ds" },
        { "shows", "captures", "flags", "finish", "general", "carriers" },
    },
    supplies = {
        { "leaving", "food", "foodLow", "water", "waterLow", "ammo", "arrows", "reagents", "reagentLow" },
        { "anytime", "bags", "slots", "crafts" },
    },
    minimap = {
        { "art", "ornament", "crown", "smoke", "motion" },
        { "addons", "zoomBack", "fadeAddonButtons", "force" },
    },
    worldMap = {
        { "route", "inside", "area", "route", "whole", "card", "cardSize", "loot", "tidy" },
        { "blizzard", "levels", "flights", "dungeons", "coords", "fade", "move", "mapSize" },
    },
    specWindow = { { "small", "miniGold", "miniXp", "miniHonor" } },
}
Menu.PAGES = PAGES

-- On all other pages these keys stand together below the rest.
local ART = {}
for key in ("ornament ornaments ring emblem emblems sigil crest crown highlight glow smoke motion dark fill dragon dress"):gmatch("%a+") do ART[key] = true end

-- These stand with the buttons for an example and the position, at the end of the page.
local PLACE = { locked = true, movable = true, height = true }

-- Without the first option the second one does nothing.
local NEEDS = {
    actionBars = { textSize = "clearText" },
    chatWindow = { fill = "ground", tabColor = "tabs", news = "tabs" },
    combat = { seconds = "ready", bigSeconds = "big", bigSize = "big", stunSize = "stun" },
    readyList = { wear = "gear", arrows = "ammo", slots = "bags" },
    supplies = { foodLow = "food", waterLow = "water", arrows = "ammo", reagentLow = "reagents", slots = "bags" },
}
Menu.NEEDS = NEEDS

-- The game cuts a label off after about 29 letters. The whole sentence is in the tooltip then, and in the search.
local dragonArt, creatures, whole = "Dragon outline by rank", "Art for creatures and NPCs", "Name, health and mana"
Menu.SHORT = {
    actionBars = {
        depth = "Shadow and rim", glow = "Proc glow", rangeTint = "Red when out of range", platesMainOnly = "Background: main bar only",
        wrap = "Art around the main bar", sideArt = "Art around the other bars", hideGround = "No solid background",
        calm = "Calmer in combat", gamepad = "Controller bars", endCaps = "End caps", clearText = "Sharper text", textSize = "Text size",
        keyColor = "Color of key names", hideKeys = "Hide key names", macroNames = "Macro names", newRanks = "Update spell ranks",
        force = "Use with other bar addons",
    },
    castBar = { fill = "Bar in your spec's style" },
    procs = { own = "Abilities and talents", target = "Effects on my target", gear = "Weapons, enchants and gear", amount = "Timers at the same time" },
    resources = { power = "Mana, rage or energy bar", points = "Combo points", totems = "Totem rings", shards = "Soul shard counter" },
    wheel = { crown = "Large ornaments", highlight = "Selection in spec color", smoke = "Smoke" },
    portrait = { bars = whole, ornament = "Portrait ornaments", dragon = "Dragon outline and emblem", dress = "Mytikas dragon decorations" },
    pet = { ring = "Portrait ornaments", emblem = "Emblem beside the bars" },
    targetOfTarget = { ring = "Portrait ornaments", emblem = "Emblem beside the bars" },
    party = { ring = "Portrait ornaments", emblem = "Emblem beside the bars", aggro = "Flash on aggro" },
    targetFrame = { monsters = creatures, dragon = dragonArt, bars = whole, ornament = "Portrait ornaments", aggro = "Flash on aggro", room = "Move target of target" },
    focusFrame = { monsters = creatures, dragon = dragonArt, bars = whole, ornament = "Portrait ornaments", aggro = "Flash on aggro", room = "Move target of target" },
    targetCast = { target = "Target", focus = "Focus", monsters = creatures },
    raid = { emblem = "Faint class emblem" },
    dispels = { ring = "Ring around the frame" },
    healerMana = { outside = "Also in the open world", drinks = "Show who is drinking" },
    tankTargets = { outside = "Also in the open world" },
    raidCheck = { auto = "Open with a ready check" },
    leaderBar = { party = "Also in a party of five", seconds = "Countdown in seconds" },
    minimap = { zoomBack = "Zoom goes back by itself", force = "Use with minimap addons" },
    questTracker = { battle = "Hide in battlegrounds", items = "Quest item buttons", party = "Quests of my party", smoke = "Smoke" },
    questGuide = { ways = "Show the guide", distance = "Goal and distance", look = "Areas in your spec's look", allAreas = "Areas of all near quests", hide = "Hide the blue quest areas", body = "Way to my body", chosen = "No white quest area" },
    worldMap = {
        route = "Level route on the map", whole = "Show the whole route", card = "\"Your way\" beside the map", cardSize = "Size of \"Your way\"",
        loot = "Upgrades in dungeons", levels = "Levels of the zones", flights = "Flight points", dungeons = "Dungeon entrances",
        coords = "Coordinates", fade = "Fade while I walk", move = "Drag the map by its title", mapSize = "Size of the map window",
        smoke = "Smoke around \"Your way\"", tidy = "Hide Questie's coordinates",
    },
    frames = { bags = "Bags", micro = "Micro menu", chat = "Chat windows", experience = "Experience and reputation", depth = "Shadow under bag buttons" },
    chatBar = { ornaments = "Large ornaments" },
    chatWindow = { tabs = "Tabs in your spec's look", tabColor = "Keep the color of each tab", news = "Pulse on new messages", ground = "Background in spec color", fill = "Background strength", buttons = "Icons in your spec's color" },
    chatHelp = {
        name = "Highlight my name", words = "Highlight my words", sound = "Sound for name and words", repeats = "Hide repeated messages", whispers = "Whispers after a fight",
        hover = "Item tooltips under mouse", web = "Copy web links", wheel = "Fast scrolling",
    },
    tooltip = { ornaments = "Large ornaments", sigil = "Faint emblem inside", smoke = "Smoke" },
    hud = { tracker = "Quest tracker", buffs = "Buffs and debuffs", timers = "Breath and fatigue", alerts = "Loot and level messages", smoke = "Smoke" },
    windows = {
        character = "Character", spellbook = "Spellbook and talents", map = "Map and quest log", quest = "Quests and conversations",
        professions = "Professions", legacy = "Legacy", collections = "Collections", bags = "Bags and bank", wrap = "Large ornaments",
        ring = "Ring around the picture", crest = "Crest on top", slots = "Gear and spell frames", tabs = "Side tab frames", stats = "Character stats",
        pages = "Other character pages", crafting = "Profession pages", bagSlots = "Item frames in the bags",
    },
    menus = {
        social = "Friends list", guild = "Guild and guild bank", group = "Group finder", mail = "Mailbox", trade = "Vendor, trade, auctions",
        service = "Trainer, stable, flights", inspect = "Inspect and dressing room", system = "Game menu and settings", popups = "Small pop-ups",
    },
    loot = { art = "Loot and roll windows", upgrades = "Point out upgrades", greed = "Greed hint with price", motion = "Movement and flashing", movable = "Windows can be dragged" },
    specWindow = { miniGold = "Gold per hour", miniXp = "Experience per hour", miniHonor = "Honor per hour" },
    professions = { note = "Tell me at the skill limit" },
    combat = {
        ready = "Flash on the button", seconds = "Cooldown in seconds, at least", big = "Big icon", bigSeconds = "Cooldown in seconds, at least", bigSize = "Size of the icon",
        stun = "Art around the alert", stunSize = "Size in percent", health = "Smoke around the screen", red = "Red warning in percent",
    },
    buffReminder = { height = "Distance from the top", party = "Party needs my buffs", raid = "Raid needs my buffs", hold = "Stay until it is back" },
    supplies = {
        food = "Little food", water = "Little water", ammo = "Little ammunition", reagents = "Few reagents", foodLow = "Less than", waterLow = "Less than",
        arrows = "Less than", reagentLow = "Less than", bags = "Bags almost full", slots = "Free slots, less than", crafts = "Long craft is ready again",
    },
    town = { trainer = "New spells at my trainer", sellJunk = "Sell gray items", repair = "Repair everything" },
    battle = {
        wsg = "Warsong Gulch", ab = "Arathi Basin", av = "Alterac Valley", ds = "Darkspear Islands", captures = "Bases and graveyards", flags = "Flag timers",
        finish = "Who wins and when", general = "Generals get weaker", carriers = "Flag carriers",
    },
    scoreboard = { boards = "Scoreboard and end screen", panel = "Class look inside", score = "Score at the top", emblem = "Emblems", smoke = "Smoke" },
    matchSummary = { smoke = "Smoke", emblem = "Emblems" },
    runSummary = { hourly = "Experience and gold", smoke = "Smoke", emblem = "Emblems" },
    dungeon = { deaths = "Deaths" },
    drawer = { list = "The game's addon list too" },
    questHelp = { reward = "Mark the best reward", price = "Mark what sells for most", accept = "Take quests by itself", turnIn = "Give quests back by itself" },
    flight = { landed = "Tell me new flight times" },
    moments = { smoke = "Smoke", emblem = "Emblems", quest = "Quest ready to turn in", zone = "New zone and its levels" },
    legend = { cards = "Show new cards", motion = "Pages and cards move" },
    infoPlate = { gear = "State of my gear", bags = "Free room in my bags" },
    readyList = { wear = "Below, in percent", buffs = "Buffs, poisons, blessings", arrows = "Less than", slots = "Free slots, less than" },
}

function Menu:Needs(id, key)
    return NEEDS[id] and NEEDS[id][key]
end

-- The options of a page in the order they are shown: a list of { title=, option, option, ... }. The last one
-- also gets the buttons of the page.
function Menu:Sections(entry)
    local id, top, rest, art = entry.component.id, {}, {}, { L.menuHeads.art }
    local place = { L.menuHeads[id == "town" and "tools" or "place"] }
    local result, placed = { top }, {}
    for _, section in ipairs(PAGES[id] or {}) do
        local list = { L.menuHeads[section[1]] }
        for i = 2, #section do
            local option = entry.keys[section[i]]
            if option then list[#list + 1], placed[section[i]] = option, true end
        end
        result[#result + 1] = list
    end
    for _, option in ipairs(entry.options) do
        local key = option.key
        if key == "enabled" or key == "scale" or key == "design" or key == "style" then
            top[#top + 1] = option
        elseif PLACE[key] then
            place[#place + 1] = option
        elseif not placed[key] then
            local list = PAGES[id] and top or ART[key] and art or rest
            list[#list + 1] = option
        end
    end
    -- A heading for only one kind of options says nothing.
    if #art > 1 and #rest > 0 then
        table.insert(rest, 1, L.menuHeads.shows)
        result[2], result[3] = rest, art
    else
        for i = 2, #art do top[#top + 1] = art[i] end
        for _, option in ipairs(rest) do top[#top + 1] = option end
    end
    result[#result + 1] = place
    for _, list in ipairs(result) do list.title = list ~= top and table.remove(list, 1) or nil end
    return result
end

ns.SayAll(Menu.SHORT)
