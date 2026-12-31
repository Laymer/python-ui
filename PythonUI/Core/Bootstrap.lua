local addon, ns = ...
ns.addon, ns.Stats = addon, {}

function ns:Readable(value)
    return (not issecretvalue or not issecretvalue(value))
        and (not canaccessvalue or canaccessvalue(value))
end

-- The first result of a function of the game, nil if there is no such function, it fails or the value is secret.
function ns.Read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and ns:Readable(value) then return value end
end

local told = {}

function ns:Report(context, detail)
    if not self:Readable(detail) then detail = "?" end
    print("|cffe7bf73Python UI|r", context, detail or "")
end

function ns:Try(context, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        -- The same error once: something that runs all the time must not fill the chat.
        local message = tostring(context) .. (self:Readable(err) and tostring(err) or "?")
        if not told[message] then
            told[message] = true
            self:Report(context, err)
        end
    end
    return ok
end

function ns:Spec(class, key)
    for _, spec in ipairs(self.Classes[class] or {}) do
        if spec.key == key then return spec end
    end
end
