local _, ns = ...
local registry = { ordered = {}, byID = {} }
ns.Components = registry

function ns:Valid(option, value)
    if not self:Readable(value) then return false end
    if option.type == "toggle" then return type(value) == "boolean" end
    if option.type == "slider" then
        if type(value) ~= "number" or type(option.min) ~= "number" or type(option.max) ~= "number"
            or type(option.step) ~= "number" or option.step <= 0 then return false end
        local steps = (value - option.min) / option.step
        return value >= option.min and value <= option.max and math.abs(steps - math.floor(steps + .5)) < .00001
    end
    if option.type ~= "select" or type(option.choices) ~= "table"
        or (type(value) ~= "string" and type(value) ~= "number") then return false end
    local found = false
    for _, item in ipairs(option.choices) do
        if type(item) ~= "table" or type(item.label) ~= "string" or type(item.value) ~= type(value) then return false end
        if value == item.value then found = true end
    end
    return found
end

-- An option may have presets: { [value] = { otherKey = value } }. Choosing the value sets the others, too.
local function describe(c)
    if type(c) ~= "table" or type(c.id) ~= "string" or c.id == "" or registry.byID[c.id]
        or type(c.title) ~= "string" then return end
    for _, method in ipairs({"OnInitialize", "ApplyTheme", "SetScale", "SetEnabled"}) do
        if type(c[method]) ~= "function" then return end
    end
    if c.defaults ~= nil and type(c.defaults) ~= "table" then return end
    ns.SayComponent(c)
    local defaults = c.defaults or {}
    local options = {
        { key = "enabled", type = "toggle", label = ns.L.enabled, default = true },
        { key = "scale", type = "slider", label = ns.L.scale, min = .75, max = 1.5, step = .05, default = 1 },
    }
    for _, option in ipairs(c.options or {}) do options[#options + 1] = option end
    local keys = {}
    for index, option in ipairs(options) do
        local key = option.key
        if type(key) ~= "string" or keys[key] or type(option.label) ~= "string" then return end
        local copy = {}
        for k, v in pairs(option) do copy[k] = v end
        copy.choices = option.choices or option.values
        if defaults[key] ~= nil then copy.default = defaults[key] end
        if not ns:Valid(copy, copy.default) then return end
        options[index], keys[key] = copy, copy
    end
    return { component = c, options = options, keys = keys, dirty = {} }
end

function registry:Register(c)
    local ok, entry = pcall(describe, c)
    if not ok or not entry or ns.started then
        ns:Report(ns.L.invalid, type(c) == "table" and c.id or "?")
        return false
    end
    self.byID[c.id], self.ordered[#self.ordered + 1] = entry, entry
    return true
end

local function call(entry, method, ...)
    local c = entry.component
    return ns:Try(c.id .. "." .. method, c[method], c, ...)
end

function registry:Initialize()
    local saved = ns.character and ns.character.brightness
    ns.brightness = ns:Valid(ns.BRIGHTNESS, saved) and saved or 1
    if ns.Borders then ns.Borders:SetWanted(ns:BordersOff()) end
    for _, entry in ipairs(self.ordered) do
        entry.db = ns:ComponentDB(entry)
        entry.ready = call(entry, "OnInitialize", entry.db)
    end
end

local put
function put(id, key, value)
    local entry = registry.byID[id]
    if not entry or not entry.keys[key] or not ns:Valid(entry.keys[key], value) then return false end
    entry.db[key] = value
    entry.dirty[key == "enabled" and "enabled" or key == "scale" and "scale" or "theme"] = true
    local presets = entry.keys[key].presets
    for other, chosen in pairs(presets and presets[value] or {}) do put(id, other, chosen) end
    return true
end

function registry:Set(id, key, value)
    local ok = put(id, key, value)
    if ok then ns:QueueRefresh() end
    return ok
end

-- values: id -> { key = value }. Many options at once, drawn only once.
function registry:SetAll(values)
    for id, options in pairs(values) do
        for key, value in pairs(options) do put(id, key, value) end
    end
    ns:QueueRefresh()
end

-- Glow and smoke of the whole addon, 1: as they were drawn (Skin.Style)
ns.BRIGHTNESS = { key = "brightness", type = "slider", min = .25, max = 1.25, step = .05, default = 1, percent = true }

function ns:SetBrightness(value)
    if not self:Valid(self.BRIGHTNESS, value) or value == self.brightness then return end
    self.brightness, self.character.brightness = value, value
    for _, entry in ipairs(registry.ordered) do entry.dirty.theme = true end
    self:QueueRefresh()
end

-- No borders while the player fights other players (Borders.lua)
ns.BORDERS_OFF = { key = "bordersOff", type = "toggle", default = false }

function ns:BordersOff()
    return self.character ~= nil and self.character.bordersOff == true
end

function ns:SetBordersOff(value)
    if not self:Valid(self.BORDERS_OFF, value) then return end
    self.character.bordersOff = value
    if self.Borders then self.Borders:SetWanted(value) end
end

-- More art with every step of levels instead of all at once (Themes.lua)
ns.GROWING = { key = "growing", type = "toggle", default = false }

function ns:Growing()
    return self.character ~= nil and self.character.growing == true
end

function ns:SetGrowing(value)
    if not self:Valid(self.GROWING, value) then return end
    self.character.growing = value
    self:QueueRefresh()
end

function ns:ApplyChanges(initial)
    local changed = self.Themes:Resolve()
    local refreshWindow = self.refreshWindow
    self.refreshWindow = nil
    for _, entry in ipairs(registry.ordered) do
        if entry.ready then
            local dirty = entry.dirty
            entry.dirty = {}
            if initial or dirty.scale then call(entry, "SetScale", entry.db.scale) end
            if initial or dirty.enabled then call(entry, "SetEnabled", entry.db.enabled) end
            if initial or changed or dirty.theme or (refreshWindow and entry.component == self.SpecWindow) then
                call(entry, "ApplyTheme", self.Themes:GetActive())
            end
        end
    end
    if changed then self.Setup:Paint() end -- the specialization may become known a moment after the login
end
