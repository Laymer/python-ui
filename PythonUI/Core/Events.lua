local addon, ns = ...
local frame = CreateFrame("Frame")
local queued, generation = false, 0
local delays = { .1, .4, 1 }

-- These come all the time in a battleground, mostly without any news about the player.
local COMMON = { GROUP_ROSTER_UPDATE = true, PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = true, UNIT_PET = true }
local news, last = true, nil

-- Everything that the window of the addon shows about the player
local function signature(state)
    local level, parts = UnitLevel and UnitLevel("player"), {}
    for _, key in ipairs({ "class", "slot", "config", "spec", "error", "preview" }) do parts[#parts + 1] = tostring(state[key]) end
    for _, spent in ipairs(state.totals or {}) do parts[#parts + 1] = tostring(spent) end
    parts[#parts + 1] = ns:Readable(level) and tostring(level) or "?"
    return table.concat(parts, "|")
end

local function resolve(attempt, ticket, initial)
    if ticket ~= generation then return end
    local state = ns:Detect()
    ns.state = state
    ns:BindSlot(state)
    local now = signature(state)
    if initial or news or now ~= last then ns.refreshWindow = true end
    news, last = false, now
    if initial then
        ns.Components:Initialize()
        ns:ApplyChanges(true)
        ns:Try("Settings", ns.SetupSettings, ns)
        ns:Try("Setup", ns.Setup.Start, ns.Setup)
        ns:Try("Profiles", ns.Profiles.Start, ns.Profiles)
        ns:Try("Welcome", ns.Welcome.Start, ns.Welcome)
    else
        ns:QueueRefresh()
    end
    if state.error and delays[attempt] then
        C_Timer.After(delays[attempt], function() resolve(attempt + 1, ticket) end)
    end
end

function ns:Schedule()
    if queued then return end
    queued, generation = true, generation + 1
    C_Timer.After(0, function()
        queued = false
        resolve(1, generation)
    end)
end

frame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name == addon and not ns.characters then ns:LoadDB() end
    elseif event == "PLAYER_LOGIN" and not ns.started then
        ns.started = true
        ns:BindCharacter()
        resolve(1, generation, true)
    elseif ns.started then
        if event == "PLAYER_REGEN_ENABLED" then
            ns:Drain()
            ns:UpdateSettings()
        end
        news = news or not COMMON[event]
        ns:Schedule()
    end
end)

for event in ([[
    ADDON_LOADED PLAYER_LOGIN PLAYER_ENTERING_WORLD PLAYER_LEVEL_UP PLAYER_LEVEL_CHANGED PLAYER_TALENT_UPDATE
    ACTIVE_TALENT_GROUP_CHANGED ACTIVE_COMBAT_CONFIG_CHANGED ACTIVE_PLAYER_SPECIALIZATION_CHANGED
    TRAIT_CONFIG_CREATED TRAIT_CONFIG_UPDATED TRAIT_CONFIG_LIST_UPDATED TALENTS_INVOLUNTARILY_RESET
    PLAYER_REGEN_DISABLED PLAYER_REGEN_ENABLED EDIT_MODE_LAYOUTS_UPDATED DISPLAY_SIZE_CHANGED
    UI_SCALE_CHANGED GROUP_ROSTER_UPDATE
]]):gmatch("%S+") do
    pcall(frame.RegisterEvent, frame, event)
end
-- In a raid the pets of others change all the time.
pcall(frame.RegisterUnitEvent, frame, "UNIT_PET", "player")
-- UnitLevel may still give the old level when PLAYER_LEVEL_UP comes.
pcall(frame.RegisterUnitEvent, frame, "UNIT_LEVEL", "player")
