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

-- The specialization of the player that was inspected last. The client keeps those talents in a
-- configuration with a fixed number. Every talent names the group of its tree. Should that be missing,
-- the place tells: the three trees are blocks of columns side by side.
local function spentRanks(node)
    local most = 0
    for _, field in ipairs({ "ranksPurchased", "activeRank", "currentRank" }) do
        local ranks = node[field]
        if not ns:Readable(ranks) then return end
        if type(ranks) == "number" and ranks > most then most = ranks end
    end
    return most
end

local function readGroups(class, config)
    local nodes = C_Traits.GetTreeNodes(class.tree)
    if not isTable(nodes) then return end
    local index, totals, found = {}, { 0, 0, 0 }, {}
    for i, spec in ipairs(class) do index[spec.group] = i end
    for i = 1, #nodes do
        local node = ns:Readable(nodes[i]) and C_Traits.GetNodeInfo(config, nodes[i])
        if not isTable(node) or not isTable(node.groupIDs) then return end
        local spent = spentRanks(node)
        if not spent then return end
        for n = 1, #node.groupIDs do
            local group = node.groupIDs[n]
            local tree = ns:Readable(group) and index[group]
            if tree then
                totals[tree], found[tree] = totals[tree] + spent, true
                break
            end
        end
    end
    return found[1] and found[2] and found[3] and totals or nil
end

local function readColumns(class, config)
    local nodes = C_Traits.GetTreeNodes(class.tree)
    if not isTable(nodes) then return end
    local ranks, columns = {}, {}
    for i = 1, #nodes do
        local node = ns:Readable(nodes[i]) and C_Traits.GetNodeInfo(config, nodes[i])
        if not isTable(node) or not ns:Readable(node.posX) or type(node.posX) ~= "number" then return end
        local spent = spentRanks(node)
        if not spent then return end
        if not ranks[node.posX] then columns[#columns + 1] = node.posX end
        ranks[node.posX] = (ranks[node.posX] or 0) + spent
    end
    if #columns < 4 then return end
    table.sort(columns)
    local gaps = {}
    for i = 2, #columns do gaps[i - 1] = { at = i, size = columns[i] - columns[i - 1] } end
    table.sort(gaps, function(a, b) return a.size > b.size end)
    if gaps[2].size < 1.5 * gaps[3].size then return end
    local second, third = math.min(gaps[1].at, gaps[2].at), math.max(gaps[1].at, gaps[2].at)
    local totals = { 0, 0, 0 }
    for i, x in ipairs(columns) do
        local tree = i < second and 1 or i < third and 2 or 3
        totals[tree] = totals[tree] + ranks[x]
    end
    return totals
end

local function readInspected(token)
    local class = ns.Classes[token]
    if not (class and C_Traits and C_Traits.GetConfigInfo and C_Traits.GetTreeNodes and C_Traits.GetNodeInfo) then return end
    if C_Traits.HasValidInspectData then
        local valid = C_Traits.HasValidInspectData()
        if ns:Readable(valid) and valid == false then return end
    end
    local fixed = Constants and Constants.TraitConsts and Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID or -1
    local info = C_Traits.GetConfigInfo(fixed)
    if not isTable(info) or not isTable(info.treeIDs) then return end
    local tree = info.treeIDs[1]
    if not ns:Readable(tree) or tree ~= class.tree then return end
    local totals = readGroups(class, fixed) or readColumns(class, fixed)
    if not totals then return end
    local highest, key = 0, "DEFAULT"
    for i, spent in ipairs(totals) do
        if spent > highest then
            highest, key = spent, class[i].key
        elseif spent == highest then
            key = "DEFAULT"
        end
    end
    return key
end

-- "DEFAULT" without a clear specialization, nil if the game does not tell
function ns:ReadInspected(token)
    local ok, key = pcall(readInspected, token)
    return ok and key or nil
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
