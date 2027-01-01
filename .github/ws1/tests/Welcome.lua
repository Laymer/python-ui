-- The window after the update to 3.0, and art that grows with the player.
local c, ns, start = ...
local function load(space)
    for _, name in ipairs({"Util"}) do assert(loadfile("PythonUI/Skins/" .. name .. ".lua"))("PythonUI", space) end
    for _, name in ipairs({"Warrior", "Rogue"}) do assert(loadfile("PythonUI/Themes/" .. name .. ".lua"))("PythonUI", space) end
    space.Plaque = {New=function() return {frame=CreateFrame(), Paint=function(_, theme) space.painted = theme end, SetShown=function() end} end}
    for _, id in ipairs({"living", "moments", "legend", "actionBars"}) do
        local defaults, options = {enabled=true, scale=1}, {}
        for _, key in ipairs({"air", "wrap", "sideArt", "hideGround", "endCaps", "blink", "sleep", "motion", "smoke", "emblem"}) do defaults[key], options[#options + 1] = true, {key=key, type="toggle", label=""} end
        space.Components:Register({id=id, title=id, defaults=defaults, options=options,
            OnInitialize=function() end, SetScale=function() end, SetEnabled=function() end, ApplyTheme=function(_, theme) space.seen = theme end})
    end
end
load(ns)
UISpecialFrames = {}
-- Somebody who already used the addon: once, right after the login
PythonUIDB = {characters={player1={components={}}}}
c:event("ADDON_LOADED", "PythonUI") c:event("PLAYER_LOGIN") c:flush()
local W = ns.Welcome
assert(W.root.shown and not ns.Setup.root and PythonUIDB.welcome == 3 and ns.painted)
local function row(key) return W.rows[key] end
local function db(id) return ns.Components.byID[id].db end
assert(row("blink").check.shown and row("motion").check.shown and row("moments").check.shown and not row("growing").check.shown)
row("blink").scripts.OnClick() assert(not db("living").blink and not row("blink").check.shown and db("living").motion)
row("air").scripts.OnClick() assert(not db("actionBars").air and db("actionBars").enabled) row("legend").scripts.OnClick() assert(not db("legend").enabled)
row("moments").scripts.OnClick() assert(not db("moments").enabled) row("moments").scripts.OnClick() assert(db("moments").enabled)
ns.Components:Set("living", "enabled", false) W:Paint() assert(not row("motion").check.shown)
row("blink").scripts.OnClick() assert(db("living").enabled and db("living").blink and row("blink").check.shown) -- the switch means what it says
W.buttons[3].scripts.OnClick() assert(not W.root.shown)
W:Start() assert(not W.root.shown)
c.combat = true SlashCmdList.PYTHONUI("welcome") assert(not W.root.shown) c.combat = false ns:Drain() assert(W.root.shown)

-- Growing art: the same theme with less in it, for the player only
local T, S = ns.Themes, ns.Skin
local function level(value) c.level = value c:event("PLAYER_LEVEL_UP", value) c:flush() return (T:GetActive()) end
local full = level(1)
assert(not full.bare and S.Texture(full, "barCaps"))
row("growing").scripts.OnClick() c:flush()
assert(ns:Growing() and PythonUIDB.characters.player1.growing and row("growing").check.shown)
local KEYS = {minimapFlanks=20, minimapOrnament=20, minimapCrown=40, windowWrap=40} -- the rest is there from the first level on
local before = {figure=0, crest=0, side=0}
for _, value in ipairs({1, 19, 20, 39, 40, 59, 60}) do
    local theme = level(value)
    for key, path in pairs(full.textures) do
        assert((S.Texture(theme, key) ~= nil) == (value >= (KEYS[key] or 1)), key .. " at " .. value)
    end
    for part, size in pairs(before) do
        local now = S.Grown(theme, part)
        assert(now >= size and now > .5 and (now == 1) == (value == 60), part .. " at " .. value)
        before[part] = now
    end
    assert(ns.seen == theme and theme.colors == full.colors)
end
-- A specialization has a ring and an armor of its own for each step, and every one of these pictures exists.
do
    local seen = 0
    for _, class in ipairs({"DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR"}) do
        if class ~= "ROGUE" and class ~= "WARRIOR" then assert(loadfile("PythonUI/Themes/" .. class:sub(1, 1) .. class:sub(2):lower() .. ".lua"))("PythonUI", ns) end
        for _, spec in ipairs(ns.Classes[class]) do
            local whole = T:Get(class, spec.key)
            for value, from in pairs({[1]=1, [19]=1, [20]=20, [59]=40}) do
                c.level = value
                local theme = T:Grown(whole)
                for _, key in ipairs({"portraitRing", "portraitDress"}) do
                    local path = theme.textures[key]
                    assert(path == whole.textures[key]:gsub("%.tga$", from .. ".tga"))
                    local file = assert(io.open((path:gsub("^Interface\\AddOns\\", ""):gsub("\\", "/")), "rb"), path) file:close()
                    seen = seen + 1
                end
                assert(theme.style.ring <= whole.style.ring and theme.style.smoke == whole.style.smoke and whole.style.ring == 1.324)
            end
            c.level = 60 assert(T:Grown(whole) == whole)
        end
    end
    assert(seen == 27 * 8)
end
assert(level(60) == full)
local young = level(30) assert(young ~= full and level(31) == young, "nothing is painted again within a step")
for from, step in pairs(T.STEPS) do assert(from == 1 or from % 20 == 0) for key in pairs(step.bare) do assert(type(key) == "string") end end
assert(T:Get("WARRIOR", "ARMS").bare == nil) -- other players
T:Preview("ROGUE", "COMBAT") c:flush() assert((T:GetActive()) == T:Get("ROGUE", "COMBAT")) T:Preview() c:flush() assert((T:GetActive()) == young)
c.level = c.secret c:event("PLAYER_TALENT_UPDATE") c:flush() assert((T:GetActive()) == full)
c.level = 30 ns:SetGrowing("x") assert(ns:Growing()) ns:SetGrowing(false) c:flush() assert((T:GetActive()) == full)

-- A fresh installation: first the window for the style, then this one
c, ns = start() load(ns)
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI") c:event("PLAYER_LOGIN") c:flush()
assert(ns.Setup.root.shown and not ns.Welcome.root)
ns.Setup.root.scripts.OnHide(ns.Setup.root) assert(ns.Welcome.root.shown and PythonUIDB.welcome == 3)
ns.Welcome.root:Hide() ns.Setup.root.scripts.OnHide(ns.Setup.root) assert(not ns.Welcome.root.shown)
UISpecialFrames = nil
