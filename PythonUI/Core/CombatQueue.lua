local _, ns = ...
local pending = {}
local refresh = "PythonUI.core"

function ns:RunOutOfCombat(key, fn)
    if InCombatLockdown() then
        pending[key] = fn
    else
        pending[key] = nil
        self:Try(key, fn)
    end
end

function ns:Pending()
    return next(pending) ~= nil
end

function ns:Drain()
    while next(pending) and not InCombatLockdown() do
        local key = pending[refresh] and refresh or next(pending)
        local fn = pending[key]
        pending[key] = nil
        self:Try(key, fn)
    end
end

function ns:QueueRefresh()
    self:RunOutOfCombat(refresh, function() self:ApplyChanges() end)
    self:UpdateSettings()
end
