local addon, ns = ...
ns.addon, ns.Stats = addon, {}

function ns:Readable(value)
    return (not issecretvalue or not issecretvalue(value))
        and (not canaccessvalue or canaccessvalue(value))
end

function ns:Report(context, detail)
    if not self:Readable(detail) then detail = "?" end
    print("|cffe7bf73Python UI|r", context, detail or "")
end

function ns:Try(context, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then self:Report(context, err) end
    return ok
end

function ns:Spec(class, key)
    for _, spec in ipairs(self.Classes[class] or {}) do
        if spec.key == key then return spec end
    end
end
