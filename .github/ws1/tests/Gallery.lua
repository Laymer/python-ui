-- The gallery shows the art of every specialization, and the player's own values and art stay.
local c, ns = ...
local seen = {}
for _, name in ipairs({"Warrior", "Paladin", "Hunter", "Rogue", "Priest", "Shaman", "Mage", "Warlock", "Druid"}) do
    assert(loadfile("PythonUI/Themes/" .. name .. ".lua"))("PythonUI", ns)
end
local painted
local index = getmetatable(CreateFrame("Frame")).__index
local isShown = index.IsShown
local setAlpha = index.SetAlpha
index.SetAlpha = setAlpha or function(f, a) f.alpha = a end
index.IsShown = function(f) return f.shown and true or false end
ns.Plaque = { New = function() return { frame = CreateFrame("Frame"), SetShown = function() end, Paint = function(_, theme) painted = theme end } end }
ns.Components:Register({ id="probe", title="probe", OnInitialize=function() end, SetScale=function() end, SetEnabled=function() end,
    ApplyTheme=function(_, theme, class, key) seen = { theme, class, key } seen.count = (seen.count or 0) + 1 end })
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local own, class, key = ns.Themes:GetActive()
local override, G = ns.slot.override, ns.Gallery
assert(#G.list == 27)
SlashCmdList.PYTHONUI(" Gallery ") c:flush()
assert(G.root:IsShown())
local names = {}
for i, item in ipairs(G.list) do
    G:Show(i) c:flush()
    local theme, sameClass, sameKey = ns.Themes:GetActive()
    assert(theme == ns.Themes:Get(item.class, item.key) and theme ~= ns.Neutral and seen[1] == theme and painted == theme, item.key)
    assert(sameClass == class and sameKey == key and seen[2] == class and seen[3] == key)
    assert(theme.textures.minimapCrest and theme.textures.portraitSmall and theme.style.ring > 1.3)
    assert(not names[theme]) names[theme] = true
    c:event("PLAYER_TALENT_UPDATE") c:flush() -- the look stays while something about the player changes
    assert(ns.Themes:GetActive() == theme)
end
G:Show(28) assert(G.index == 1) G:Show(0) assert(G.index == 27)
G.root:Hide() if G.root.scripts.OnHide then G.root.scripts.OnHide(G.root) end c:flush()
assert(ns.Themes:GetActive() == own and seen[1] == own and ns.slot.override == override)
G:Open() c:flush() assert(G.root:IsShown())
G:Open() assert(not G.root:IsShown())
index.IsShown, index.SetAlpha = isShown, setAlpha
