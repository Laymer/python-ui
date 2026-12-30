local _, ns = ...
local themes = {}
ns.Themes = {}
local active, class, key = ns.Neutral, nil, "DEFAULT"
local preview -- { class, key }: the art that the gallery shows, always all of it

local optional = { "endCap", "barBack", "barFront", "barCaps", "barSmoke", "minimapSmoke",
    "minimapCrown", "minimapFlanks", "minimapSigils", "minimapCrest", "portraitRing", "portraitSmall", "portraitDress", "frameBorder", "windowCrest", "windowWrap", "slotFrame" }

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

-- The art of any specialization until the next call, nil: the player's own. Class and key of GetActive stay the
-- player's: reminders, values and power bars are about them.
function ns.Themes:Preview(token, spec)
    preview = token and { token, spec } or nil
    ns:QueueRefresh()
end

function ns.Themes:Fallback()
    return (themes[class] or {})[key] and ns.L.exact or ns.L.fallback
end

-- Art that grows with the player. From each of these levels on: the size of the figures at the action bar, of the emblem
-- and of the side pieces at the minimap, and what is still left out. The specializations also have a ring around the
-- portrait and an armor of the dragon for each step (PortraitRing1.tga ...). ring: as in style, for that picture.
ns.Themes.STEPS = {
    [1] = { figure = 0.64, crest = 0.68, side = 0.7, ring = 1.324 * 448 / 512, bare = { minimapOrnament = true, minimapCrown = true, minimapFlanks = true, windowWrap = true } },
    [20] = { figure = 0.76, crest = 0.8, side = 0.8, ring = 1.324 * 448 / 512, bare = { minimapCrown = true, windowWrap = true } },
    [40] = { figure = 0.88, crest = 0.9, side = 0.9, ring = 1.324, bare = {} },
    [60] = { figure = 1, crest = 1, side = 1, bare = {} },
}
local young = {} -- theme -> step -> the same theme with less art

local function with(base, changes)
    local copy = {}
    for name, value in pairs(base) do copy[name] = value end
    for name, value in pairs(changes) do copy[name] = value end
    return copy
end

function ns.Themes:Grown(theme)
    local level = ns:Growing() and theme ~= ns.Neutral and UnitLevel and UnitLevel("player")
    if not level or not ns:Readable(level) or level <= 0 or level >= 60 then return theme end
    local from = level >= 40 and 40 or level >= 20 and 20 or 1
    young[theme] = young[theme] or {}
    local copy = young[theme][from]
    if not copy then
        local step = self.STEPS[from]
        copy = with(theme, { bare = step.bare, grow = step })
        if theme.textures.minimapCrest then -- the art of a specialization
            local own = {}
            for _, name in ipairs({ "portraitRing", "portraitDress" }) do
                local path = theme.textures[name]
                own[name] = path and path:gsub("%.tga$", from .. ".tga")
            end
            copy.textures, copy.style = with(theme.textures, own), with(theme.style, { ring = step.ring })
        end
        young[theme][from] = copy
    end
    return copy
end

function ns.Themes:Resolve()
    local state, override = ns.state, ns.slot.override
    local spec = override == "AUTO" and state.spec or override
    local theme = self:Get(state.class, spec)
    theme = preview and self:Get(preview[1], preview[2]) or self:Grown(theme)
    local changed = class ~= state.class or key ~= spec or active ~= theme
    active, class, key = theme, state.class, spec
    return changed
end
