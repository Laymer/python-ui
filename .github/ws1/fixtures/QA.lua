-- Loaded only in the outside-checkout QA copy, through Skins.xml.
local _, ns = ...
local detect, simulated, run = ns.Detect, nil, 0
function ns:Detect()
    return simulated or detect(self)
end
local observer = { id = "qaObserver", title = "QA observer", defaults = {} }
function observer:OnInitialize() end
function observer:SetEnabled() end
function observer:SetScale() end
function observer:ApplyTheme(theme, class, key)
    print("Python UI QA", simulated and "SIMULATED" or "LIVE", class, key, theme.name)
end
ns.Components:Register(observer)

local matrix = {}
for class, specs in pairs(ns.Classes) do
    for _, spec in ipairs(specs) do
        matrix[#matrix + 1] = {class = class, spec = spec.key}
    end
    matrix[#matrix + 1] = {class = class, spec = "DEFAULT"}
end
SLASH_PYTHONUIQA1 = "/pythonuiqa"
SlashCmdList.PYTHONUIQA = function(msg)
    run = run + 1
    local ticket = run
    local function step(i)
        if ticket ~= run then return end
        simulated = matrix[i]
        ns:Schedule()
        if simulated and msg == "all" then C_Timer.After(2, function() step(i+1) end) end
    end
    step(msg == "all" and 1 or tonumber(msg) or 0)
end
