local c, ns = ...
assert(loadfile(".github/ws1/fixtures/QA.lua"))("PythonUI", ns)
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
ns:SetOverride("FURY")
local seen = {}
for i=1,36 do
    SlashCmdList.PYTHONUIQA(tostring(i))
    c:flush()
    local theme, token, key = ns.Themes:GetActive()
    local id = token .. key
    assert(not seen[id] and theme == ns.Neutral and ns.StatPriority.key == key)
    seen[id] = true
end
SlashCmdList.PYTHONUIQA("stop")
c:flush()
assert(ns.slot.override == "FURY" and ns.StatPriority.key == "FURY")
