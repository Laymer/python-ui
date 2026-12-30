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

-- An addon may not open the panel in combat. In the list on the left only the group of the page is open.
function ns:OpenSettings(category, group)
    if InCombatLockdown() then self:Report(L.later) end
    self:RunOutOfCombat("settings.open", function()
        for _, other in ipairs(self.settingGroups or {}) do other:SetExpanded(other == group) end
        Settings.OpenToCategory(category:GetID())
    end)
end

-- An option may be on two pages: the switch of a part is also in the list of its group.
function ns:NotifySetting(id, key)
    if not self.category then return end
    pcall(Settings.NotifyUpdate, "PythonUI_" .. id .. "_" .. key)
    if key == "enabled" then pcall(Settings.NotifyUpdate, "PythonUI_SWITCH_" .. id) end
end

function ns:SetOverride(value)
    if not self:Readable(value) or not self.state.slot then return end
    if value ~= "DEFAULT" and not self:Spec(self.state.class, value) then value = "AUTO" end
    self.slot.override = value
    self.refreshWindow = true
    self:QueueRefresh()
end

local function control(category, variable, option, getter, setter, short)
    local setting = Settings.RegisterProxySetting(category, variable, type(option.default),
        short or option.label, option.default, getter, setter)
    local tooltip = option.tooltip
    if short then tooltip = option.label .. (tooltip and "\n\n" .. tooltip or "") end
    if option.type == "toggle" then
        return Settings.CreateCheckbox(category, setting, tooltip)
    elseif option.type == "slider" then
        local options = Settings.CreateSliderOptions(option.min, option.max, option.step)
        if option.key == "scale" or option.percent then
            options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right,
                function(v) return math.floor(v * 100 + .5) .. "%" end)
        end
        return Settings.CreateSlider(category, setting, options, tooltip)
    else
        return Settings.CreateDropdown(category, setting, function()
            local choices = Settings.CreateControlTextContainer()
            local items = type(option.choices) == "function" and option.choices() or option.choices
            for _, item in ipairs(items) do choices:Add(item.value, item.label) end
            return choices:GetData()
        end, tooltip)
    end
end

local function heading(name) return CreateSettingsListSectionHeaderInitializer(name) end

local function opener(name, run, tooltip) return CreateSettingsButtonInitializer(name, L.open, run, tooltip, false) end

-- One short page for each component, below the page of its group. A controller moves from row to row, and a
-- single list of all options was so long that it did not get to the end.
local function addComponent(group, list, entry)
    local c = entry.component
    local category, layout = Settings.RegisterVerticalLayoutSubcategory(group, c.title)
    -- The search of the panel looks only at the first two levels. This copy is not in the list on the
    -- left (redirectCategory) and leads the search to the page.
    local index, found = Settings.RegisterVerticalLayoutSubcategory(ns.category, c.title)
    index.redirectCategory = category

    local function change(key, v)
        ns.Components:Set(c.id, key, v)
        -- The rows of the options that changed along with it show their new value.
        local presets = entry.keys[key].presets
        for other in pairs(presets and presets[v] or {}) do ns:NotifySetting(c.id, other) end
    end
    local function get(key) return function() return entry.db[key] end end

    local switch = Settings.RegisterProxySetting(group, "PythonUI_SWITCH_" .. c.id, "boolean", c.title,
        entry.keys.enabled.default, get("enabled"), function(v)
            change("enabled", v)
            Settings.NotifyUpdate("PythonUI_" .. c.id .. "_enabled")
        end)
    list:AddInitializer(CreateSettingsCheckboxWithButtonInitializer(switch, L.menuSettings,
        function() ns:OpenSettings(category, group) end, nil, false, L.menuSwitch))

    local rows, actions, short = {}, c.actions or {}, ns.Menu.SHORT[c.id] or {}
    local sections = ns.Menu:Sections(entry)
    for number, section in ipairs(sections) do
        if section.title and (#section > 0 or number == #sections and #actions > 0) then layout:AddInitializer(heading(section.title)) end
        for _, option in ipairs(section) do
            local key = option.key
            local row = control(category, "PythonUI_" .. c.id .. "_" .. key, option, get(key),
                function(v)
                    change(key, v)
                    if key == "enabled" then Settings.NotifyUpdate("PythonUI_SWITCH_" .. c.id) end
                end, short[key])
            if short[key] then row:AddSearchTags(option.label) end
            rows[key] = row
            found:AddInitializer(row)
            local needs = ns.Menu:Needs(c.id, key)
            if needs and rows[needs] then row:SetParentInitializer(rows[needs], get(needs)) end
        end
    end
    for _, action in ipairs(actions) do
        local row = CreateSettingsButtonInitializer(action.title, action.label, action.run, nil, true)
        layout:AddInitializer(row)
        found:AddInitializer(row)
    end
end

local function addGroup(main, info, entries)
    local category, layout = Settings.RegisterVerticalLayoutSubcategory(ns.category, L.menuGroups[info.key])
    ns.settingGroups[#ns.settingGroups + 1] = category
    local names = {}
    for _, entry in ipairs(entries) do names[#names + 1] = entry.component.title end
    main:AddInitializer(opener(L.menuGroups[info.key], function() ns:OpenSettings(category, category) end, table.concat(names, "\n")))
    layout:AddInitializer(heading(L.menuGroupNote))
    for _, entry in ipairs(entries) do ns:Try(entry.component.id, addComponent, category, layout, entry) end
end

function ns:SetupSettings()
    if not Settings or not Settings.RegisterProxySetting then return end
    local category, layout = Settings.RegisterVerticalLayoutCategory(L.title)
    self.category, self.settingGroups = category, {}
    statusHeader = heading(status())
    layout:AddInitializer(statusHeader)
    local function choices()
        local result = { {value = "AUTO", label = L.auto}, {value = "DEFAULT", label = L.default} }
        for _, spec in ipairs(self.Classes[self.state.class] or {}) do
            result[#result + 1] = {value = spec.key, label = spec.name}
        end
        return result
    end
    control(category, overrideKey, {type = "select", default = "AUTO", label = L.override, choices = choices},
        function() return self.slot.override end, function(v) self:SetOverride(v) end)

    -- The same styles as in the window of the first start. "own" is only shown, choosing it changes nothing.
    local styles, notes = {}, L.menuStyleNote
    for _, style in ipairs(self.Setup.STYLES) do
        styles[#styles + 1] = { value = style, label = L.setupNames[style] }
        notes = notes .. "\n\n" .. L.setupNames[style] .. ": " .. L.setupNotes[style]
    end
    styles[#styles + 1] = { value = "own", label = L.menuOwn }
    control(category, "PythonUI_style", {type = "select", default = "full", label = L.setupStyle, tooltip = notes, choices = styles},
        function() return self.Setup:Current() or "own" end,
        function(v) if v ~= "own" then self.Setup:Choose(v) end end)

    local brightness = self.BRIGHTNESS
    brightness.label, brightness.tooltip = L.brightness, L.brightnessNote
    control(category, "PythonUI_brightness", brightness, function() return self.brightness end,
        function(v) self:SetBrightness(v) end)

    local borders = self.BORDERS_OFF
    borders.label, borders.tooltip = L.bordersOff, L.bordersOffNote
    control(category, "PythonUI_bordersOff", borders, function() return self:BordersOff() end,
        function(v) self:SetBordersOff(v) end)

    local growing = self.GROWING
    growing.label, growing.tooltip = L.growing, L.growingNote
    control(category, "PythonUI_growing", growing, function() return self:Growing() end,
        function(v) self:SetGrowing(v) end)

    layout:AddInitializer(opener(L.profiles, function() self.ProfileWindow:Open() end, L.profilesNote))
    layout:AddInitializer(opener(L.gallery, function() self.Gallery:Open() end, L.galleryTip))
    layout:AddInitializer(opener(L.setupWindow, function() self.Setup:Open() end))
    layout:AddInitializer(opener(L.welcomeWindow, function() self.Welcome:Open() end))

    layout:AddInitializer(heading(L.menuAll))
    local placed = {}
    local function group(info, entries)
        if #entries > 0 then self:Try("settings." .. info.key, addGroup, layout, info, entries) end
    end
    for _, info in ipairs(self.Menu.GROUPS) do
        local entries = {}
        for _, id in ipairs(info) do
            entries[#entries + 1], placed[id] = self.Components.byID[id], true
        end
        group(info, entries)
    end
    local others = {}
    for _, entry in ipairs(self.Components.ordered) do
        if not placed[entry.component.id] then others[#others + 1] = entry end
    end
    group({ key = "more" }, others)
    Settings.RegisterAddOnCategory(category)
end
