local _, ns = ...

local function ensure(parent, key)
    if type(parent[key]) ~= "table" then parent[key] = {} end
    return parent[key]
end

local migrations = {
    function(db) ensure(db, "characters") end,
}

function ns:LoadDB()
    local db = type(PythonUIDB) == "table" and PythonUIDB or {}
    local version = tonumber(db.schemaVersion) or 0
    if version > #migrations then
        self:Report(self.L.newer, version)
        db, version = {}, 0
    else
        PythonUIDB = db
    end
    for i = math.max(0, math.floor(version)) + 1, #migrations do
        migrations[i](db)
        db.schemaVersion = i
    end
    db.schemaVersion = #migrations
    self.database, self.characters = db, ensure(db, "characters")
end

function ns:BindCharacter()
    local guid = UnitGUID("player")
    if self:Readable(guid) and type(guid) == "string" and guid ~= "" then
        self.newCharacter = self.characters[guid] == nil
        self.character = ensure(self.characters, guid)
    else
        self:Report(self.L.temporary)
        self.character = {}
    end
    self.records = ensure(self.character, "components")
end

function ns:BindSlot(state)
    local slot = {}
    if self:Readable(state.slot) and (state.slot == 1 or state.slot == 2) and self.Classes[state.class] then
        slot = ensure(ensure(self.character, "slots"), state.slot)
    end
    if slot.override ~= "DEFAULT" and not self:Spec(state.class, slot.override) then
        slot.override = "AUTO"
    end
    ensure(slot, "variants")
    self.slot = slot
end

local function fill(db, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            fill(ensure(db, key), value)
        elseif type(db[key]) ~= type(value) then
            db[key] = value
        end
    end
end

function ns:ComponentDB(entry)
    entry.fresh = self.records[entry.component.id] == nil -- this character has not met this part before
    local db = ensure(self.records, entry.component.id)
    fill(db, entry.component.defaults or {})
    for _, option in ipairs(entry.options) do
        if not self:Valid(option, db[option.key]) then db[option.key] = option.default end
    end
    return db
end
