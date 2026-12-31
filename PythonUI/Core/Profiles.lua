-- Setups of the whole addon: saved under a name for all characters, copied from another character, chosen by the
-- place where the player is, and written as one line of text for others.
--
-- A setup holds only what differs from the defaults:
--     { set = { [component] = { [option] = value } }, at = { [component] = places of windows }, all = { brightness, bordersOff, growing } }
-- Whatever comes from outside goes through Clean(): only options that exist, only values they may have.
-- Nothing about the player is in it.
local _, ns = ...
local L = ns.L

local Profiles = { KINDS = { "world", "dungeon", "battle" } }
ns.Profiles = Profiles

local MOST, NAME = 20, 24           -- saved setups, letters of a name
local PREFIX, LONGEST = "PUI1", 8000
local KINDS = { party = "dungeon", raid = "dungeon", scenario = "dungeon", pvp = "battle", arena = "battle" }
local PLACES = 12                   -- in one table of places
local ALL = { brightness = ns.BRIGHTNESS, bordersOff = ns.BORDERS_OFF, growing = ns.GROWING }
local LOAD = "profiles.load"

local function same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for key, value in pairs(a) do if not same(value, b[key]) then return false end end
    for key in pairs(b) do if a[key] == nil then return false end end
    return true
end
Profiles.Same = same

---------------------------------------------------------------------------
-- What is in a setup
---------------------------------------------------------------------------

local function part(value)
    return ns:Readable(value) and type(value) == "number" and value >= 0 and value <= 1
end

local function spot(value)
    if type(value) == "table" and part(value.x) and part(value.y) then return { x = value.x, y = value.y } end
end

-- One place, or one for each battleground. Everything else in the saved data is not ours to move.
local function places(value)
    if type(value) ~= "table" then return end
    local one = spot(value)
    if one then return one end
    local list, count = {}, 0
    for key, item in pairs(value) do
        local place = type(key) == "string" and #key <= 16 and spot(item)
        if place and count < PLACES then list[key], count = place, count + 1 end
    end
    return count > 0 and list or nil
end

-- sets, spots: component -> values. In the saved data of a character both are the same table.
local function clean(sets, spots, all)
    local data = { set = {}, at = {}, all = {} }
    for _, entry in ipairs(ns.Components.ordered) do
        local id = entry.component.id
        local from, where = type(sets) == "table" and sets[id], type(spots) == "table" and spots[id]
        local set, at = {}, {}
        if type(from) == "table" then
            for _, option in ipairs(entry.options) do
                local value = from[option.key]
                if value ~= nil and value ~= option.default and ns:Valid(option, value) then set[option.key] = value end
            end
        end
        if type(where) == "table" then
            for key, value in pairs(where) do
                if type(key) == "string" and #key <= 24 and not entry.keys[key] then at[key] = places(value) end
            end
        end
        if next(set) then data.set[id] = set end
        if next(at) then data.at[id] = at end
    end
    for key, option in pairs(ALL) do
        local value = type(all) == "table" and all[key]
        if value ~= nil and value ~= option.default and ns:Valid(option, value) then data.all[key] = value end
    end
    return data
end

function Profiles:Clean(data)
    if type(data) ~= "table" then return clean() end
    return clean(data.set, data.at, data.all)
end

-- The setup of a character, without one: as it is now
function Profiles:Capture(character)
    character = character or ns.character
    return clean(character.components, character.components, character)
end

-- Out of combat. Draws only what changes, and returns whether something did.
function Profiles:Apply(data)
    data = self:Clean(data)
    if same(data, self:Capture()) then return false end
    for _, entry in ipairs(ns.Components.ordered) do
        local id, db, dirty = entry.component.id, entry.db, entry.dirty
        local set, at = data.set[id] or {}, data.at[id] or {}
        for _, option in ipairs(entry.options) do
            local key, value = option.key, set[option.key]
            if value == nil then value = option.default end
            if db[key] ~= value then
                db[key] = value
                dirty[key == "enabled" and "enabled" or key == "scale" and "scale" or "theme"] = true
                ns:NotifySetting(id, key)
            end
        end
        local moved = {}
        for key, value in pairs(db) do
            if not entry.keys[key] and places(value) and not same(value, at[key]) then moved[key] = true end
        end
        for key, value in pairs(at) do if not same(value, db[key]) then moved[key] = true end end
        for key in pairs(moved) do
            db[key] = at[key]
            dirty.scale, dirty.theme = true, true -- every part places its windows then
        end
    end
    local function all(key)
        if data.all[key] ~= nil then return data.all[key] end
        return ALL[key].default
    end
    ns:SetBrightness(all("brightness"))
    ns:SetBordersOff(all("bordersOff"))
    ns:SetGrowing(all("growing"))
    if ns.category then for key in pairs(ALL) do pcall(Settings.NotifyUpdate, "PythonUI_" .. key) end end
    ns:QueueRefresh()
    return true
end

---------------------------------------------------------------------------
-- The list
---------------------------------------------------------------------------

function Profiles:List()
    if type(ns.database.profiles) ~= "table" then ns.database.profiles = {} end
    return ns.database.profiles
end

function Profiles:Names()
    local names = {}
    for name, data in pairs(self:List()) do
        if type(name) == "string" and type(data) == "table" then names[#names + 1] = name end
    end
    table.sort(names, function(a, b)
        local x, y = a:lower(), b:lower()
        if x ~= y then return x < y end
        return a < b
    end)
    return names
end

function Profiles:Has(name)
    return type(name) == "string" and name ~= "" and type(self:List()[name]) == "table"
end

-- A name as it may be saved, nil: not a name
function Profiles:Name(text)
    text = tostring(text or ""):gsub("[|%c]", ""):match("^%s*(.-)%s*$")
    if text == "" then return end
    if #text > NAME then
        local last = NAME
        while last > 0 and text:byte(last + 1) >= 128 and text:byte(last + 1) < 192 do last = last - 1 end -- no half letters
        text = text:sub(1, last):match("^(.-)%s*$")
    end
    return text ~= "" and text or nil
end

-- Every function below returns true, or false and what to tell the player.
function Profiles:Save(text, over)
    local name = self:Name(text)
    if not name then return false, L.profileNoName end
    if self:Has(name) and not over then return false, L.profileTaken:format(name) end
    if not self:Has(name) and #self:Names() >= MOST then return false, L.profileFull:format(MOST) end
    self:List()[name] = self:Capture()
    return true, L.profileSaved:format(name), name
end

local function each(fn)
    for _, character in pairs(ns.characters) do
        if type(character) == "table" and type(character.profile) == "table" then fn(character.profile) end
    end
end

function Profiles:Rename(from, text)
    local name = self:Name(text)
    if not self:Has(from) or not name then return false, L.profileNoName end
    if name == from then return true, L.profileSaved:format(name), name end
    if self:Has(name) then return false, L.profileTaken:format(name) end
    local list = self:List()
    list[name], list[from] = list[from], nil
    each(function(own)
        for _, key in ipairs({ "world", "dungeon", "battle", "slot" }) do if own[key] == from then own[key] = name end end
        if type(own.undo) == "table" and own.undo.slot == from then own.undo.slot = name end
    end)
    return true, L.profileSaved:format(name), name
end

function Profiles:Delete(name)
    if not self:Has(name) then return false, L.profileNoName end
    local mine = self:Own()
    if mine.auto and mine.slot == name then mine.undo = self:Remember() end
    self:List()[name] = nil
    each(function(own)
        for _, key in ipairs(self.KINDS) do if own[key] == name then own[key] = nil end end
    end)
    self:Again(true)
    return true, L.profileDeleted:format(name)
end

-- The other characters of the player: { { name, class, character }, ... }. A character has a name here once it
-- has logged in with this version, or if the game still knows it.
function Profiles:Characters()
    local list = {}
    for guid, character in pairs(ns.characters) do
        if type(character) == "table" and character ~= ns.character and type(character.components) == "table" then
            local who = type(character.who) == "table" and character.who or {}
            local name, class = who.name, who.class
            if type(name) ~= "string" and GetPlayerInfoByGUID then
                local ok, _, token, _, _, _, known = pcall(GetPlayerInfoByGUID, guid)
                if ok and ns:Readable(known) and type(known) == "string" and known ~= "" then name, class = known, ns:Readable(token) and token or nil end
            end
            if type(name) == "string" then list[#list + 1] = { name = name, class = class, character = character } end
        end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

---------------------------------------------------------------------------
-- Loading by hand
---------------------------------------------------------------------------

function Profiles:Own()
    local character = ns.character
    if type(character.profile) ~= "table" then character.profile = {} end
    return character.profile
end

local function later(fn)
    local waits = InCombatLockdown()
    ns:RunOutOfCombat(LOAD, function()
        fn()
        if Profiles.changed then Profiles.changed() end
    end)
    return waits
end

-- What brings the setup of now back. While the addon switches by itself: also for which kind of place, and the
-- saved setup that was in use there.
function Profiles:Remember()
    local own = self:Own()
    self:Keep()
    return { data = self:Capture(), kind = own.auto and self:Where() or nil, slot = own.auto and own.slot or nil }
end

-- data: a setup without a name. While the addon switches by itself it counts as a change to the setup in use.
function Profiles:Use(data, text)
    local waits = later(function()
        self:Own().undo = self:Remember()
        self:Apply(data)
        self:Keep()
    end)
    return true, waits and L.profileLater or text
end

function Profiles:Load(name)
    if not self:Has(name) then return false, L.profileNoName end
    local waits = later(function()
        if not self:Has(name) then return end
        local own = self:Own()
        own.undo = self:Remember()
        if own.auto then own[self:Where()], own.slot = name, name end
        self:Apply(self:List()[name])
    end)
    return true, waits and L.profileLater or L.profileLoaded:format(name)
end

function Profiles:Copy(character, name)
    return self:Use(self:Capture(character), L.profileCopied:format(name))
end

-- A second time brings the newer setup back.
function Profiles:Undo()
    local own = self:Own()
    if type(own.undo) ~= "table" or type(own.undo.data) ~= "table" then return false, L.profileNoUndo end
    local waits = later(function()
        local undo = own.undo
        if not (own.auto and undo.kind) then
            own.undo = self:Remember()
            self:Apply(undo.data)
            return self:Keep()
        end
        -- For the place where it was, even if the player is somewhere else now
        self:Keep()
        local slot = self:Has(own[undo.kind]) and own[undo.kind] or nil
        own.undo = { data = slot and self:List()[slot] or own.base, kind = undo.kind, slot = slot }
        own[undo.kind] = undo.slot
        if undo.slot then self:List()[undo.slot] = undo.data else own.base = undo.data end
        self:Show()
    end)
    return true, waits and L.profileLater or L.profileUndone
end

---------------------------------------------------------------------------
-- Switching by itself
--
-- Every kind of place has a saved setup or none. The places without one share the player's own setup (base).
-- slot is what is in use now, nil for the own one. When the player goes somewhere else or logs out, what is in use
-- is written back, so that changes stay with the place where they were made.
---------------------------------------------------------------------------

function Profiles:Where()
    local ok, inside, kind = pcall(IsInInstance or function() end)
    return ok and ns:Readable(inside) and inside and ns:Readable(kind) and KINDS[kind] or "world"
end

function Profiles:Keep()
    local own = self:Own()
    if not own.auto then return end
    if self:Has(own.slot) then
        self:List()[own.slot] = self:Capture()
    elseif not own.slot then -- otherwise it was deleted, and Switch() goes back to the own setup
        own.base = self:Capture()
    end
end

-- Puts on the setup of this place. Returns its name and whether something changed.
function Profiles:Show()
    local own = self:Own()
    local target = own[self:Where()]
    own.slot = self:Has(target) and target or nil
    local data = own.slot and self:List()[own.slot] or own.base
    return own.slot, type(data) == "table" and self:Apply(data)
end

-- fresh: after the login, when another character may have changed the saved setup
function Profiles:Switch(fresh)
    local own = self:Own()
    if not own.auto then return end
    local target = own[self:Where()]
    if not self:Has(target) then target = nil end
    if target == own.slot and not (fresh and target) then return end
    if not fresh then self:Keep() end
    local name, changed = self:Show()
    if changed and not fresh then ns:Report(L.profileSwitched:format(name or L.profileOwn)) end
end

function Profiles:Again(fresh)
    ns:RunOutOfCombat("profiles.switch", function()
        self:Switch(fresh)
        if self.changed then self.changed() end
    end)
end

function Profiles:SetAuto(on)
    local own = self:Own()
    if (own.auto or false) == on then return end
    if on then
        own.auto, own.slot, own.undo = true, nil, nil
        self:Keep()
        self:Again()
    else
        self:Keep() -- what the player sees now stays, and the own setup is one click away
        own.undo = own.slot and { data = own.base } or nil
        own.auto, own.slot, own.base = nil, nil, nil
    end
end

-- name nil: the player's own setup
function Profiles:Assign(kind, name)
    self:Own()[kind] = self:Has(name) and name or nil
    self:Again()
end

---------------------------------------------------------------------------
-- One line of text
---------------------------------------------------------------------------

local function sum(text)
    local value = 7
    for i = 1, #text do value = (value * 31 + text:byte(i)) % 2147483647 end
    return ("%08x"):format(value)
end

function Profiles:Export()
    local util = C_EncodingUtil
    if not util then return end
    local ok, code = pcall(function() return util.EncodeBase64(util.CompressString(util.SerializeCBOR(self:Capture()))) end)
    if ok and type(code) == "string" and code ~= "" then return PREFIX .. ":" .. sum(code) .. ":" .. code end
end

-- The setup in a text, nil: it is not one, or not all of it. The text is only read, never run.
function Profiles:Import(text)
    text = tostring(text or ""):gsub("%s", "")
    local check, code = text:match("^" .. PREFIX .. ":(%x+):([%w+/=]+)$")
    local util = C_EncodingUtil
    if not util or not check or #text > LONGEST or sum(code) ~= check then return end
    local ok, data = pcall(function() return util.DeserializeCBOR(util.DecompressString(util.DecodeBase64(code))) end)
    if ok and type(data) == "table" and type(data.set) == "table" then return self:Clean(data) end
end

function Profiles:UseCode(text)
    local data = self:Import(text)
    if not data then return false, L.profileBadCode end
    return self:Use(data, L.profileCodeUsed)
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------

local events = CreateFrame("Frame")
local started = false

function Profiles:Start()
    local name, _, class = UnitName and UnitName("player"), UnitClass("player")
    if ns:Readable(name) and type(name) == "string" and name ~= "" then
        ns.character.who = { name = name, class = ns:Readable(class) and class or nil }
    end
    started = true
    self:Again(true)
end

events:SetScript("OnEvent", function(_, event)
    if not started then return end
    if event == "PLAYER_LOGOUT" then return ns:Try("profiles", Profiles.Keep, Profiles) end
    C_Timer.After(0.5, function() Profiles:Again() end)
end)
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_LOGOUT" }) do pcall(events.RegisterEvent, events, event) end
