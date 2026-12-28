local _, ns = ...

-- Keep only the most recent committed configuration for each of the player's slots.
local committed = {}

local function isTable(value)
    return ns:Readable(value) and type(value) == "table"
end

local function isInteger(value)
    return ns:Readable(value) and type(value) == "number" and value >= 0 and value % 1 == 0
end

local function readConfig(slot)
    local active, mapped
    if C_ClassTalents and C_ClassTalents.GetActiveConfigID then
        active = C_ClassTalents.GetActiveConfigID()
    end
    if C_SpecializationInfo.GetCombatConfigIDForSpecGroup then
        mapped = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(slot)
    end
    if not ns:Readable(active) or not ns:Readable(mapped) then
        return nil, "CONFIG_RESTRICTED"
    end
    if active and mapped and active ~= mapped then
        return nil, "CONFIG_MISMATCH"
    end
    local id = active or mapped
    if not isInteger(id) or id == 0 then return nil, "CONFIG_UNAVAILABLE" end
    return id
end

local function matchesConfig(info, config, tree)
    local types = Enum and Enum.TraitConfigType
    if not types or not isTable(info) or not ns:Readable(info.ID) or info.ID ~= config
        or not isInteger(info.type) or (info.type ~= types.CamelotCombat and info.type ~= types.Combat)
        or not isTable(info.treeIDs) then
        return false
    end
    for i = 1, #info.treeIDs do
        local id = info.treeIDs[i]
        if ns:Readable(id) and id == tree then return true end
    end
    return false
end

-- Both API arrays may be reordered. Validate the entire display map before
-- interpreting missing currency rows as zero investment.
local function readTotals(class, config)
    local groups = C_Traits.GetGroupDisplayInfoByTreeID(class.tree)
    if not isTable(groups) or #groups ~= #class then return nil, "GROUPS_UNAVAILABLE" end
    local ids, index, seen = {}, {}, {}
    for i, spec in ipairs(class) do
        ids[i], index[spec.group] = spec.group, i
    end
    for i = 1, #groups do
        local row = groups[i]
        if not isTable(row) or not ns:Readable(row.groupID) then return nil, "GROUP_UNAVAILABLE" end
        local n = index[row.groupID]
        if not n or seen[n] or not ns:Readable(row.treeID) or row.treeID ~= class.tree
            or not ns:Readable(row.skillLineID) or row.skillLineID ~= class[n].skill then
            return nil, "GROUP_MISMATCH"
        end
        seen[n] = true
    end

    local rows = C_Traits.GetGroupCurrencyInfo(config, ids)
    if not isTable(rows) then return nil, "CURRENCY_UNAVAILABLE" end
    local totals = { 0, 0, 0 }
    for i = 1, #rows do
        local row = rows[i]
        if not isTable(row) or not ns:Readable(row.traitNodeGroupID) then return nil, "CURRENCY_UNAVAILABLE" end
        local n = index[row.traitNodeGroupID]
        if not seen[n] then return nil, "CURRENCY_MISMATCH" end
        seen[n] = nil
        local currencies = row.currencyInfos
        if not isTable(currencies) or not isTable(currencies[1]) or not isInteger(currencies[1].spent) then
            return nil, "SPENT_UNAVAILABLE"
        end
        totals[n] = currencies[1].spent
    end
    return totals
end

local function detect(result)
    local _, token = UnitClass("player")
    if not ns:Readable(token) or not ns.Classes[token] then return "CLASS_UNAVAILABLE" end
    result.class = token
    local class = ns.Classes[token]
    if not C_SpecializationInfo or not C_SpecializationInfo.GetActiveSpecGroup then return "SLOT_UNAVAILABLE" end
    local slot = C_SpecializationInfo.GetActiveSpecGroup()
    if not ns:Readable(slot) or (slot ~= 1 and slot ~= 2) then return "SLOT_UNAVAILABLE" end
    result.slot = slot

    local config, problem = readConfig(slot)
    if not config then return problem end
    result.config = config
    if not C_Traits or not C_Traits.GetConfigInfo or not C_Traits.ConfigHasStagedChanges
        or not C_Traits.GetGroupDisplayInfoByTreeID or not C_Traits.GetGroupCurrencyInfo then
        return "TRAITS_UNAVAILABLE"
    end
    if not matchesConfig(C_Traits.GetConfigInfo(config), config, class.tree) then return "INVALID_CONFIG" end

    local staged = C_Traits.ConfigHasStagedChanges(config)
    if not ns:Readable(staged) or type(staged) ~= "boolean" then return "STAGING_UNAVAILABLE" end
    if staged then
        result.preview = true
        local last = committed[slot]
        if not last or last.class ~= token or last.config ~= config then return "PREVIEW_NO_CACHE" end
        result.spec, result.totals = last.spec, last.totals
        return
    end

    local totals, reason = readTotals(class, config)
    if not totals then return reason end
    local highest = 0
    for i, spent in ipairs(totals) do
        if spent > highest then
            highest, result.spec = spent, class[i].key
        elseif spent == highest then
            result.spec = "DEFAULT"
        end
    end
    result.totals = totals
    committed[slot] = { class = token, config = config, spec = result.spec, totals = totals }
end

function ns:Detect()
    local result = { spec = "DEFAULT" }
    -- Transient API failures must still leave a readable class and slot available
    -- for a manual override. Never expose a client exception as a status value.
    local ok, reason = pcall(detect, result)
    if ok then
        result.error = reason
    else
        result.error = "TALENT_API_ERROR"
    end
    return result
end
