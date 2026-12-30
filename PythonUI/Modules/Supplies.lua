-- Component "supplies": three short notes that save a way back.
--   Leaving a city or an inn: food, water, ammunition or class reagents are low.
--   Few free bag slots: once, and again only after the player has made room.
--   A long craft cooldown is over. The page of the professions shows the time that is left.
-- Nothing wrong, no note, and never one in combat, in battlegrounds or in dungeons.
--
--   ns.character.crafts = { [group] = { ready = server time, spell, told } }
local _, ns = ...
local L, Data = ns.L, ns.SupplyData

local Supplies = {
    id = "supplies", title = "Supplies and Crafting",
    defaults = { enabled = true, scale = 1, food = true, foodLow = 5, water = true, waterLow = 10, ammo = true, arrows = 200,
        reagents = true, reagentLow = 5, bags = true, slots = 3, crafts = true },
    options = {
        { type = "toggle", key = "food", label = "Leaving town: little food",
            tooltip = "Counts food for your level. What is more than 25 levels below you does not count." },
        { type = "slider", key = "foodLow", label = "Food is little below", min = 1, max = 40, step = 1 },
        { type = "toggle", key = "water", label = "Leaving town: little water", tooltip = "For classes with mana." },
        { type = "slider", key = "waterLow", label = "Water is little below", min = 1, max = 40, step = 1 },
        { type = "toggle", key = "ammo", label = "Leaving town: little ammunition", tooltip = "For hunters." },
        { type = "slider", key = "arrows", label = "Ammunition is little below", min = 50, max = 1000, step = 50 },
        { type = "toggle", key = "reagents", label = "Leaving town: few reagents",
            tooltip = "Only for spells you know. For an Ankh and the runes of a mage, one is enough." },
        { type = "slider", key = "reagentLow", label = "Reagents are few below", min = 1, max = 20, step = 1 },
        { type = "toggle", key = "bags", label = "Tell me when my bags are almost full" },
        { type = "slider", key = "slots", label = "Free bag slots are few below", min = 1, max = 15, step = 1 },
        { type = "toggle", key = "crafts", label = "Tell me when a long craft is ready again",
            tooltip = "Transmutes, Mooncloth and others. Craft it once, or open the profession once, so that the addon knows the time." },
    },
}
ns.Supplies = Supplies

local OUTSIDE = 3           -- seconds after the border: who only looks out of the door is back by then
local AGAIN = 900           -- the same note does not come again before
local BELOW = 25            -- levels
local ROOM = 2              -- free slots above the limit until the bags may be a topic again
local LATER, MINUTE = 16, 60
local LONG, SAME = 600, 120 -- seconds: a cooldown worth keeping, and two times that mean the same one
local FOOD, WATER = "Interface\\Icons\\INV_Misc_Food_15", "Interface\\Icons\\INV_Drink_07"
local BAG = "Interface\\Icons\\INV_Misc_Bag_08"

local db
local enabled = false
local resting               -- nil until the game has told
local last, lastTime        -- the last note about supplies
local full, bagsDue         -- the bags are a topic already, their note still has to come
local note, retry, reading, clock
local read = ns.Battle.Read

local function count(value) return ns:Readable(value) and type(value) == "number" and value >= 0 and value < math.huge and value or nil end

local function now() return GetServerTime and count(read(GetServerTime)) or time() end

-- No place or no time for a note
local function wrong()
    local _, kind = IsInInstance()
    return not enabled or InCombatLockdown() or (ns:Readable(kind) and kind ~= nil and kind ~= "none") or read(UnitIsDeadOrGhost, "player") == true
end

---------------------------------------------------------------------------
-- What is low. Each returns a line and a picture, or nothing.
---------------------------------------------------------------------------

local function have(id) return count(read(C_Item and C_Item.GetItemCount, id)) end

-- nil: the game does not tell
local function edible(list)
    local level, all = count(read(UnitLevel, "player")), 0
    if not level then return end
    for needs, items in pairs(list) do
        if needs <= level and needs >= level - BELOW then
            for _, id in ipairs(items) do
                local own = have(id)
                if not own then return end
                all = all + own
            end
        end
    end
    return all
end

local function food()
    local own = edible(Data.food)
    if own and own < db.foodLow then return own == 0 and L.supplyNoFood or L.supplyFood:format(own), FOOD end
end

local function water(class)
    if class == "WARRIOR" or class == "ROGUE" then return end
    local own = edible(Data.water)
    if own and own < db.waterLow then return own == 0 and L.supplyNoWater or L.supplyWater:format(own), WATER end
end

local function ammo()
    local line, pictures = ns.ReadyList.Ammo(db.arrows)
    return line, pictures and pictures[1]
end

local function knows(entry)
    for i = 2, #entry do
        if read(C_SpellBook and C_SpellBook.IsSpellKnown, entry[i]) == true or read(IsPlayerSpell, entry[i]) == true then return true end
    end
end

local function reagents(class)
    local names, picture = {}, nil
    for _, group in ipairs(Data.reagents[class] or {}) do
        for _, entry in ipairs(group) do
            if knows(entry) then
                local own, name = have(entry[1]), read(C_Item and C_Item.GetItemInfo, entry[1])
                if own and own < (group.one and 1 or db.reagentLow) and type(name) == "string" then
                    names[#names + 1] = L.supplyItem:format(name, own)
                    picture = picture or read(C_Item.GetItemIconByID, entry[1])
                end
                break
            end
        end
    end
    if #names > 0 then return L.supplyReagents:format(table.concat(names, ", ")), picture end
end

local CHECKS = { { "food", food }, { "water", water }, { "ammo", ammo }, { "reagents", reagents } }

-- { lines }, { pictures }
function Supplies:Look()
    local lines, pictures = {}, {}
    local class = select(2, UnitClass("player"))
    for _, check in ipairs(CHECKS) do
        if db[check[1]] then
            local line, picture = check[2](class)
            lines[#lines + 1] = line
            if line then pictures[#pictures + 1] = picture end
        end
    end
    return lines, pictures
end

---------------------------------------------------------------------------
-- The notes
---------------------------------------------------------------------------

local function tell(title, text, pictures)
    if ns.Notice then note = ns.Notice:Show(title, text, pictures, { scale = db.scale }) end
end

function Supplies:Hide()
    if note and ns.Notice then ns.Notice:Hide(note) end
    note = nil
end

function Supplies:Leave()
    if wrong() or read(IsResting) ~= false then return end
    local lines, pictures = self:Look()
    if #lines == 0 then return end
    local text = table.concat(lines, "\n")
    if text == last and GetTime() - lastTime < AGAIN then return end
    last, lastTime = text, GetTime()
    tell(L.supplyTitle, text, pictures)
end

local function moved(quiet)
    local before = resting
    resting = read(IsResting)
    if quiet or before ~= true or resting ~= false then return end
    C_Timer.After(OUTSIDE, function() ns:Try("supplies", Supplies.Leave, Supplies) end)
end

---------------------------------------------------------------------------
-- Craft cooldowns
---------------------------------------------------------------------------

local function crafts()
    local character = ns.character
    if not character then return {} end
    if type(character.crafts) ~= "table" then character.crafts = {} end
    for group, entry in pairs(character.crafts) do
        if type(entry) ~= "table" or not count(entry.ready) or not count(entry.spell) then character.crafts[group] = nil end
    end
    return character.crafts
end

local function nameOf(group, entry)
    if group == "transmute" then return L.craftTransmute end
    local name = group == "shaker" and read(C_Item and C_Item.GetItemInfo, Data.shaker[1]) or read(C_Spell and C_Spell.GetSpellName, entry.spell)
    return type(name) == "string" and name or L.craftOther
end

local function keep(group, spell, left)
    if not left or left < LONG then return end
    local list, ready = crafts(), now() + left
    local old = list[group]
    if old and math.abs(old.ready - ready) < SAME then return end
    list[group] = { ready = ready, spell = spell }
    return true
end

-- Seconds until a craft is ready, from the open window, or from the cooldowns of the player. nil: not known
local function left(spell)
    local seconds = count(read(C_TradeSkillUI and C_TradeSkillUI.GetRecipeCooldown, spell))
    if seconds and seconds > 0 then return seconds end
    local info = read(C_Spell and C_Spell.GetSpellCooldown, spell)
    if type(info) ~= "table" then return end
    local start, long = count(info.startTime), count(info.duration)
    local rest = start and long and long >= LONG and start + long - GetTime()
    if rest and rest > 0 and rest <= long then return rest end
end

function Supplies:ReadCrafts(made)
    local changed = false
    for spell, craft in pairs(Data.crafts) do changed = keep(craft[1], spell, left(spell)) or changed end
    local cooldown = C_Container and C_Container.GetItemCooldown or C_Item and C_Item.GetItemCooldown
    if cooldown then
        local ok, start, long = pcall(cooldown, Data.shaker[1])
        start, long = ok and count(start), ok and count(long)
        local rest = start and long and long >= LONG and start + long - GetTime()
        if rest and rest <= long then changed = keep("shaker", Data.shaker[2], rest) or changed end
    end
    -- Just made, and the game keeps the time to itself: the length is known.
    local craft = made and (Data.crafts[made] or made == Data.shaker[2] and { "shaker", Data.shaker[3] })
    local entry = craft and crafts()[craft[1]]
    if craft and not (entry and entry.ready > now() + LONG) then changed = keep(craft[1], made, craft[2] * 3600) or changed end
    if changed then self:Redraw() end
    self:Wait()
end

-- { { name, icon, left = seconds or 0 }, ... } the next one first
function Supplies:Crafts()
    local list = {}
    for group, entry in pairs(crafts()) do
        list[#list + 1] = { name = nameOf(group, entry), left = math.max(0, entry.ready - now()), icon = read(C_Spell and C_Spell.GetSpellTexture, entry.spell) }
    end
    table.sort(list, function(a, b)
        if a.left ~= b.left then return a.left < b.left end
        return a.name < b.name
    end)
    return list
end

local function span(seconds)
    local minutes = math.ceil(seconds / 60)
    if minutes >= 1440 then return L.craftDays:format(math.floor(minutes / 1440), math.floor(minutes % 1440 / 60)) end
    if minutes >= 60 then return L.craftHours:format(math.floor(minutes / 60), minutes % 60) end
    return L.craftMinutes:format(minutes)
end

-- On the page of Professions.lua
function Supplies:Draw(page)
    local list = enabled and db.crafts and self:Crafts() or {}
    if #list == 0 then return end
    page:Line(L.craftHeading, page.styles.heading)
    for _, craft in ipairs(list) do
        page:Stat("+", craft.name, { { reason = craft.left > 0 and L.craftLeft:format(span(craft.left)) or L.craftReady } }, craft.left > 0 and 0.45 or 1)
    end
    page.y = page.y + 4
end

function Supplies:Redraw()
    local page = ns.ProfessionPage
    if page.parent and page.parent:IsVisible() then page:Redraw() end
end

-- Looks again each minute while something is still to come
function Supplies:Wait()
    if clock or not enabled or not db.crafts then return end
    local open = false
    for _, entry in pairs(crafts()) do open = open or not entry.told end
    if not open then return end
    clock = true
    C_Timer.After(MINUTE, function()
        clock = nil
        ns:Try("supplies", function()
            Supplies:Redraw()
            Supplies:Check()
            Supplies:Wait()
        end)
    end)
end

---------------------------------------------------------------------------
-- Bags and crafts: whatever is due, one after the other
---------------------------------------------------------------------------

local function bags()
    local free = ns.ReadyList.Free()
    if not free then return end
    if free >= db.slots + ROOM then full, bagsDue = false, false end
    if free < db.slots and not full then full, bagsDue = true, full ~= nil end -- nil: it was so at the login
    if full == nil then full = false end
    if free >= db.slots then bagsDue = false end
    return free
end

function Supplies:Check()
    local free = bags()
    if wrong() then return end -- the end of the fight or the next place looks again
    local names, pictures, done = {}, {}, {}
    if db.crafts then
        for group, entry in pairs(crafts()) do
            if not entry.told and entry.ready <= now() then
                names[#names + 1] = nameOf(group, entry)
                pictures[#pictures + 1] = read(C_Spell and C_Spell.GetSpellTexture, entry.spell)
                done[#done + 1] = entry
            end
        end
    end
    local bagsNow = db.bags and bagsDue
    if #names == 0 and not bagsNow then return end
    if ns.Notice and ns.Notice.root and ns.Notice.root:IsShown() then -- another note is there
        if not retry then
            retry = true
            C_Timer.After(LATER, function()
                retry = nil
                ns:Try("supplies", Supplies.Check, Supplies)
            end)
        end
        return
    end
    if #names > 0 then
        for _, entry in ipairs(done) do entry.told = true end
        table.sort(names)
        tell(L.craftTitle, table.concat(names, ", "), pictures)
        if bagsNow then self:Check() end
    else
        bagsDue = false
        tell(L.supplyBags, free == 0 and L.readyFull or L.readyBags:format(free), { BAG })
    end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local function readSoon(seconds, made)
    if reading and not made then return end
    reading = true
    C_Timer.After(seconds, function()
        reading = false
        if enabled then ns:Try("supplies", Supplies.ReadCrafts, Supplies, made) end
    end)
end

local handlers = {
    PLAYER_REGEN_DISABLED = function(self) self:Hide() end,
    PLAYER_REGEN_ENABLED = function(self) self:Check() end,
    PLAYER_UPDATE_RESTING = function() moved() end,
    BAG_UPDATE_DELAYED = function(self) self:Check() end,
    TRADE_SKILL_SHOW = function() readSoon(0.5) end,
    TRADE_SKILL_LIST_UPDATE = function() readSoon(0.5) end,
    UNIT_SPELLCAST_SUCCEEDED = function(_, _, _, spell)
        if ns:Readable(spell) and (Data.crafts[spell] or spell == Data.shaker[2]) then readSoon(1, spell) end
    end,
    PLAYER_ENTERING_WORLD = function(self, login, reload)
        moved(login or reload)
        readSoon(6)
        C_Timer.After(8, function() if enabled then ns:Try("supplies", self.Check, self) end end)
    end,
}
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...)
    if enabled and ns.character then ns:Try("supplies", handlers[event], Supplies, ...) end
end)
for event in pairs(handlers) do
    if event == "UNIT_SPELLCAST_SUCCEEDED" then pcall(events.RegisterUnitEvent, events, event, "player") else pcall(events.RegisterEvent, events, event) end
end

function Supplies:Example()
    if not enabled then return ns:Report(L.supplyOff) end
    if InCombatLockdown() then return end
    tell(L.supplyTitle, L.supplyFood:format(2) .. "\n" .. L.readyAmmo:format(120), { FOOD, "Interface\\Icons\\INV_Ammo_Arrow_02" })
end
Supplies.actions = { { title = Supplies.title, label = L.battlePreview, run = function() Supplies:Example() end } }

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

function Supplies:OnInitialize(saved) db = saved end
function Supplies:SetScale() end -- the next note has it
function Supplies:SetEnabled(on)
    enabled = on and true or false
    if enabled then
        if resting == nil then resting = read(IsResting) end
        self:Wait()
    else
        self:Hide()
    end
    self:Redraw()
end
function Supplies:ApplyTheme() self:Redraw() end

ns.Components:Register(Supplies)
