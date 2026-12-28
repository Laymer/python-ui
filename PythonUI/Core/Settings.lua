local _, ns = ...
local L = ns.L
local overrideKey = "PythonUI_OVERRIDE"
local statusFrame

local function status()
    local state, theme = ns.state, ns.Themes:GetActive()
    local spec = ns:Spec(state.class, state.spec)
    return L.status:format(spec and spec.name or state.spec, theme.name, ns.Themes:Fallback(),
        ns:Pending() and L.pending or "")
end

function ns:UpdateSettings()
    if not self.category then return end
    Settings.NotifyUpdate(overrideKey)
    if statusFrame and statusFrame.customNameUpdateFunc == status then
        statusFrame.Title:SetTextToFit(status())
    end
end

function ns:SetOverride(value)
    if not self:Readable(value) or not self.state.slot then return end
    if value ~= "DEFAULT" and not self:Spec(self.state.class, value) then value = "AUTO" end
    self.slot.override = value
    self.refreshWindow = true
    self:QueueRefresh()
end

local function control(variable, option, getter, setter)
    local setting = Settings.RegisterProxySetting(ns.category, variable, type(option.default),
        option.label, option.default, getter, setter)
    if option.type == "toggle" then
        Settings.CreateCheckbox(ns.category, setting)
    elseif option.type == "slider" then
        local options = Settings.CreateSliderOptions(option.min, option.max, option.step)
        if option.key == "scale" then
            options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right,
                function(v) return math.floor(v * 100 + .5) .. "%" end)
        end
        Settings.CreateSlider(ns.category, setting, options)
    else
        Settings.CreateDropdown(ns.category, setting, function()
            local choices = Settings.CreateControlTextContainer()
            local items = type(option.choices) == "function" and option.choices() or option.choices
            for _, item in ipairs(items) do choices:Add(item.value, item.label) end
            return choices:GetData()
        end)
    end
end

local function addComponent(layout, entry)
    local c = entry.component
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(c.title))
    for _, option in ipairs(entry.options) do
        local key = option.key
        control("PythonUI_" .. c.id .. "_" .. key, option,
            function() return entry.db[key] end,
            function(v) ns.Components:Set(c.id, key, v) end)
    end
    if c == ns.SpecWindow then
        layout:AddInitializer(CreateSettingsButtonInitializer("", L.reset, function() c:Reset() end))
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
    control(overrideKey, {type = "select", default = "AUTO", label = L.override, choices = choices},
        function() return self.slot.override end, function(v) self:SetOverride(v) end)

    local header = CreateSettingsListSectionHeaderInitializer(status())
    header.customNameUpdateFunc = status
    local init, reset = header.InitFrame, header.Resetter
    function header:InitFrame(frame)
        init(self, frame)
        statusFrame = frame
    end
    function header:Resetter(frame)
        statusFrame, frame.customNameUpdateFunc = nil, nil
        reset(self, frame)
    end
    layout:AddInitializer(header)
    for _, entry in ipairs(self.Components.ordered) do
        self:Try(entry.component.id, addComponent, layout, entry)
    end
    Settings.RegisterAddOnCategory(category)
end
