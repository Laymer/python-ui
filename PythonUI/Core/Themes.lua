local _, ns = ...
local themes = {}
ns.Themes = {}
local active, class, key = ns.Neutral, nil, "DEFAULT"

local optional = { "endCap", "barBack", "barFront", "barCaps", "barSmoke", "minimapSmoke",
    "minimapCrown", "minimapFlanks", "minimapSigils", "portraitRing", "portraitDress", "frameBorder", "windowCrest", "windowWrap", "slotFrame" }

local function texture(path)
    return type(path) == "string" and path:lower():gsub("/", "\\"):match("^interface\\addons\\.+%.tga$")
end

local function invalid(theme)
    if type(theme) ~= "table" or type(theme.name) ~= "string" or not theme.name:find("%S")
        or theme.name == "Neutral" then return "name" end
    local fields = { "glow" }
    for field in pairs(ns.Neutral.colors) do fields[#fields + 1] = field end
    for _, field in ipairs(fields) do
        local color = type(theme.colors) == "table" and theme.colors[field]
        if field == "glow" and color == nil then color = theme.colors and theme.colors.accent end -- optional
        if type(color) ~= "table" or #color ~= 4 then return field end
        for i = 1, 4 do
            local v = color[i]
            if type(v) ~= "number" or not (v >= 0 and v <= 1) then return field end
        end
    end
    for field in pairs(ns.Neutral.textures) do
        local path = type(theme.textures) == "table" and theme.textures[field]
        if not texture(path) then return field end
    end
    for _, field in ipairs(optional) do
        local path = theme.textures[field]
        if path ~= nil and not texture(path) then return field end
    end
end

function ns.Themes:Register(token, spec, theme)
    local bucket = themes[token] or {}
    local reason = not ns.Classes[token] and "class"
        or (spec ~= "DEFAULT" and not ns:Spec(token, spec)) and "spec"
        or bucket[spec] and "duplicate" or invalid(theme)
    if reason then
        ns:Report(ns.L.invalid, tostring(token) .. "/" .. tostring(spec) .. " " .. reason)
        return false
    end
    themes[token], bucket[spec] = bucket, theme
    if ns.started then ns:QueueRefresh() end
    return true
end

function ns.Themes:Get(token, spec)
    local bucket = themes[token] or {}
    return bucket[spec] or bucket.DEFAULT or ns.Neutral
end

function ns.Themes:GetActive()
    return active, class, key
end

function ns.Themes:Fallback()
    return (themes[class] or {})[key] and ns.L.exact or ns.L.fallback
end

function ns.Themes:Resolve()
    local state, override = ns.state, ns.slot.override
    local spec = override == "AUTO" and state.spec or override
    local theme = self:Get(state.class, spec)
    local changed = class ~= state.class or key ~= spec or active ~= theme
    active, class, key = theme, state.class, spec
    return changed
end
