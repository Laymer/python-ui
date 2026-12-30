local _, ns = ...
local L = ns.L
local overrideKey = "PythonUI_OVERRIDE"
local statusHeader

local function status()
    local state, theme = ns.state, ns.Themes:GetActive()
    local spec = ns:Spec(state.class, state.spec)
    return L.status:format(spec and spec.name or state.spec, theme.name, ns.Themes:Fallback(),
        ns:Pending() and L.pending or "")
end

function ns:UpdateSettings()
    if not self.category then return end
    Settings.NotifyUpdate(overrideKey)
    -- Only our own data. The rows on the screen are Blizzard's and shared by all pages: code or
    -- fields of an addon on them stop the controller navigation of the whole panel.
    if statusHeader and statusHeader.data then statusHeader.data.name = status() end
end

-- An addon may not open the panel in combat.
function ns:OpenSettings(category)
    if InCombatLockdown() then self:Report(L.later) end
    self:RunOutOfCombat("settings.open", function() Settings.OpenToCategory(category:GetID()) end)
end

function ns:SetOverride(value)
    if not self:Readable(value) or not self.state.slot then return end
    if value ~= "DEFAULT" and not self:Spec(self.state.class, value) then value = "AUTO" end
    self.slot.override = value
    self.refreshWindow = true
    self:QueueRefresh()
end

local function control(category, variable, option, getter, setter)
    local setting = Settings.RegisterProxySetting(category, variable, type(option.default),
        option.label, option.default, getter, setter)
    if option.type == "toggle" then
        Settings.CreateCheckbox(category, setting, option.tooltip)
    elseif option.type == "slider" then
        local options = Settings.CreateSliderOptions(option.min, option.max, option.step)
        if option.key == "scale" or option.percent then
            options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right,
                function(v) return math.floor(v * 100 + .5) .. "%" end)
        end
        Settings.CreateSlider(category, setting, options, option.tooltip)
    else
        Settings.CreateDropdown(category, setting, function()
            local choices = Settings.CreateControlTextContainer()
            local items = type(option.choices) == "function" and option.choices() or option.choices
            for _, item in ipairs(items) do choices:Add(item.value, item.label) end
            return choices:GetData()
        end, option.tooltip)
    end
end

-- One short page for each component. A controller moves from row to row, and a single list of all
-- options was so long that it did not get to the end.
local function addComponent(main, entry)
    local c = entry.component
    local category, layout = Settings.RegisterVerticalLayoutSubcategory(ns.category, c.title)
    main:AddInitializer(CreateSettingsButtonInitializer(c.title, L.open, function() ns:OpenSettings(category) end, nil, false))
    for _, option in ipairs(entry.options) do
        local key = option.key
        control(category, "PythonUI_" .. c.id .. "_" .. key, option,
            function() return entry.db[key] end,
            function(v)
                ns.Components:Set(c.id, key, v)
                -- The rows of the options that changed along with it show their new value.
                for other in pairs(option.presets and option.presets[v] or {}) do
                    Settings.NotifyUpdate("PythonUI_" .. c.id .. "_" .. other)
                end
            end)
    end
    for _, action in ipairs(c.actions or {}) do
        layout:AddInitializer(CreateSettingsButtonInitializer(action.title, action.label, action.run, nil, true))
    end
end

function ns:SetupSettings()
    if not Settings or not Settings.RegisterProxySetting then return end
    local category, layout = Settings.RegisterVerticalLayoutCategory(L.title)
    self.category = category
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.general))
    local function choices()
        local result = { {value = "AUTO", label = L.auto}, {value = "DEFAULT", label = L.default} }
        for _, spec in ipairs(self.Classes[self.state.class] or {}) do
            result[#result + 1] = {value = spec.key, label = spec.name}
        end
        return result
    end
    control(category, overrideKey, {type = "select", default = "AUTO", label = L.override, choices = choices},
        function() return self.slot.override end, function(v) self:SetOverride(v) end)

    local brightness = self.BRIGHTNESS
    brightness.label, brightness.tooltip = L.brightness, L.brightnessNote
    control(category, "PythonUI_brightness", brightness, function() return self.brightness end,
        function(v) self:SetBrightness(v) end)

    local borders = self.BORDERS_OFF
    borders.label, borders.tooltip = L.bordersOff, L.bordersOffNote
    control(category, "PythonUI_bordersOff", borders, function() return self:BordersOff() end,
        function(v) self:SetBordersOff(v) end)

    layout:AddInitializer(CreateSettingsButtonInitializer(L.profiles, L.open, function() self.ProfileWindow:Open() end, L.profilesNote, false))

    statusHeader = CreateSettingsListSectionHeaderInitializer(status())
    layout:AddInitializer(statusHeader)
    for _, entry in ipairs(self.Components.ordered) do
        self:Try(entry.component.id, addComponent, layout, entry)
    end
    -- The same choices as in the window of the first start, also for controllers.
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.setupStyle))
    for _, style in ipairs(self.Setup.STYLES) do
        layout:AddInitializer(CreateSettingsButtonInitializer(L.setupNames[style], L.setupUse,
            function() self.Setup:Choose(style) end, L.setupNotes[style], false))
    end
    layout:AddInitializer(CreateSettingsButtonInitializer(L.setupWindow, L.open, function() self.Setup:Open() end, nil, false))
    Settings.RegisterAddOnCategory(category)
end
