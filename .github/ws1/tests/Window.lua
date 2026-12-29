local c, ns = ...
PythonUIDB=nil
c:event("ADDON_LOADED","PythonUI")
c:event("PLAYER_LOGIN")
local w, stats = ns.SpecWindow, ns.StatPriority
local root = w.root
assert(root.shown and root.x==4 and root.y==-4 and w.nav.shown and #w.tabs==6 and w.selected==1)
local function occupy(x,y,width,height)
    local f=CreateFrame()
    f.left,f.bottom=x,768-y-height
    f:SetSize(width,height)
    f:Show()
    return f
end
PlayerFrame=occupy(0,0,180,90)
PetFrame=occupy(0,90,120,40)
PartyFrame=occupy(0,130,130,240)
w:Place()
assert(root.x==138 and root.y==-138)
PartyFrame.left=c.secret
w:Place()
assert(root.x==4)
-- The button list of the controller interface comes and goes in the same corner.
local kept = {InputUtil, GetCVarBool, GamepadPersistentInputLegend, hooksecurefunc}
local on, hook = false, nil
InputUtil = {IsGamepadUIEnabled=function() return on end}
GetCVarBool = function() return true end
GamepadPersistentInputLegend = {HideAllGroups=function() end}
hooksecurefunc = function(_, name, fn) assert(name == "HideAllGroups"); hook = fn end
PlayerFrame, PetFrame, PartyFrame = nil, nil, nil
w:WatchLegend()
w:Place()
assert(root.x == 4 and root.y == -4)
on = true
hook()
assert(root.x == 4 and root.y == -201)
on = false
hook()
assert(root.y == -4)
InputUtil, GetCVarBool, GamepadPersistentInputLegend, hooksecurefunc = unpack(kept, 1, 4)
w.db.position={x=.5,y=.5}
w:Place()
assert(root.x==512 and root.y==-384)
w.db.position={x=1,y=1}
w:SetScale(1.5)
assert(math.abs(root.x-(1024/1.5-250))<.001 and root.scale==1.5)
w:Reset()
assert(not w.db.position)
-- The button hides everything but the header, also in combat, and is remembered.
local opened = root.h
c.combat = true
w.toggle.scripts.OnClick()
assert(w.db.minimized and not w.scroll.shown and not w.panel.shown and root.h < 40 and root.shown)
w:ApplyTheme(ns.Themes:GetActive())
c.combat = false
w:Layout()
assert(not w.scroll.shown and root.h < 40)
w.toggle.scripts.OnClick()
assert(not w.db.minimized and w.scroll.shown and w.panel.shown and root.h == opened)
c.class,c.level="SHAMAN",39
c:event("PLAYER_ENTERING_WORLD")
c:flush()
ns:SetOverride("RESTORATION")
assert(stats.buttons[1].text==ns.L.preview)
stats.buttons[1].scripts.OnClick()
assert(stats.preview and stats.buttons[1].text==ns.L.back)
c.level=60
c:event("PLAYER_LEVEL_UP")
c:flush()
assert(not stats.preview and stats.buttons[1].text==ns.L.more)
stats.buttons[1].scripts.OnClick()
assert(stats.expanded and stats.lines[stats.n].text:match("^https://"))
-- Every stat of every list has a reason, and lines stay short enough to read at a glance.
for class, specs in pairs(ns.Stats) do
    for key, entries in pairs(specs) do
        for _, entry in ipairs(entries) do
            local where, listed = class .. " " .. key .. " " .. entry.variant .. ": ", {}
            for _, text in ipairs(entry.stats) do
                for _, item in ipairs(ns:StatReasons(class, key, entry, text)) do
                    assert(item.reason and #item.reason > 10 and #item.reason <= 95, where .. item.label)
                    listed[item.label] = true
                end
            end
            local skipped = ns:SkippedStats(class, key, entry)
            assert(#skipped >= 1, where .. "nothing to skip")
            for _, item in ipairs(skipped) do
                assert(item.reason and not listed[item.label], where .. item.label)
            end
        end
    end
end
-- PvP: an order, reasons and stats to skip for every specialization. Gold: places for every class.
local function short(text, max, where) assert(type(text)=="string" and #text >= 3 and #text <= max, where .. tostring(text)) end
for class, specs in pairs(ns.Stats) do
    for key in pairs(specs) do
        local where, seen = "PvP " .. class .. " " .. key .. ": ", {}
        local info = assert(ns:PvpStats(class, key), where)
        assert(#info.stats >= 4 and #info.skip >= 1 and info.source:match("^https://[%w%./%-]+$"), where)
        for _, list in ipairs({ info.stats, info.skip }) do
            for _, item in ipairs(list) do
                short(item.label, 30, where)
                short(item.reason, 95, where .. item.label .. " ")
                assert(not seen[item.label], where .. item.label .. " twice")
                seen[item.label] = true
            end
        end
    end
    local farms = assert(ns.Gold.classes[class], class)
    assert(#farms == 3)
end
assert(not ns:PvpStats("ROGUE", "DEFAULT"))
local function farm(f, where)
    short(f[1], 30, where) short(f.where, 60, where) short(f.how, 95, where)
    assert(f[2] <= f[3] and f[3] <= 60 and (f.pays or 1) > 0, where .. f[1])
end
for class, farms in pairs(ns.Gold.classes) do for _, f in ipairs(farms) do farm(f, class .. " ") end end
for _, name in ipairs({ "world", "gathering" }) do for _, f in ipairs(ns.Gold[name]) do farm(f, name .. " ") end end
for level = 10, 60 do -- there is always a place to go
    local found
    for _, f in ipairs(ns.Gold.world) do found = found or level >= f[2] and level <= f[3] end
    assert(found, "no farm at level " .. level)
end
local stat, names = ns.GoldPage.Stat, {}
ns.GoldPage.Stat = function(self, mark, name, ...) names[#names + 1] = mark .. " " .. name return stat(self, mark, name, ...) end
ns.GoldPage:Refresh("MAGE", "FROST")
ns.GoldPage.Stat = nil
assert(names[1]=="1 Maraudon Scepter run" and names[2]=="2 Whip Lashers", names[1]) -- best paid first
-- Nothing is wider than the space inside the painted rim.
for _, page in ipairs({ stats, ns.PvpPage, ns.GoldPage, ns.GearPage }) do
    assert(#page.lines > 0 and page.lines ~= (page == stats and {} or stats.lines))
    for _, line in ipairs(page.lines) do assert(line.x + line.w <= w.CONTENT) end
end
assert(w.CONTENT + 2 * 35 * w.panel.scale <= root.w)
c.class="DRUID"
c:event("PLAYER_ENTERING_WORLD")
c:flush()
ns:SetOverride("FERAL")
assert(stats.b==3)
stats.buttons[2].scripts.OnClick()
assert(ns.slot.variants["FERAL:60"]:match("Bear"))
c.slot=2
c:event("ACTIVE_TALENT_GROUP_CHANGED")
c:flush()
ns:SetOverride("FERAL")
assert(stats.b==3 and not ns.slot.variants["FERAL:60"])
local module={id="test",title="Test",Create=function(self,parent) parent:SetHeight(5000) end,
    ApplyTheme=function(self,theme) self.theme=theme end,
    Refresh=function(self,_,key) self.key=key end}
assert(w:RegisterModule(module) and not w:RegisterModule(module))
assert(w.nav.shown and #w.tabs==7 and module.theme==ns.Neutral and module.key=="FERAL")
w.tabs[7].scripts.OnClick()
assert(w.selected==7 and w.db.page=="test" and root.h*root.scale<=768)
-- A fight, a pet or a new group member draws the window again: the reader keeps the place. Another page starts at the top.
local clip = w.scroll:GetHeight()
w.scroll:SetVerticalScroll(20)
w:Layout()
assert(w.scroll:GetVerticalScroll() == math.min(20, math.max(0, w.host:GetHeight() - clip)))
w:Layout(true)
assert(w.scroll:GetVerticalScroll() == 0)
-- Tabs also switch in combat, and the page is remembered.
c.combat=true
w.tabs[2].scripts.OnClick()
c.combat=false
assert(w.selected==2 and w.db.page=="pvpStats" and w.modules[2].container.shown and not w.modules[7].container.shown)
w.selected=1
w:PlaceTabs()
assert(w.selected==2)

-- Match the WS3 recipe contract independently of the neutral field names.
local art = {name="Test Feral", colors={
    primary={.2,.3,.4,1}, secondary={.1,.2,.3,1}, accent={1,.8,.2,1}, text={1,1,1,1},
}, textures={}}
for key in ("buttonBackdrop buttonBorder buttonPressed buttonHover buttonGlow barPlate minimapRing minimapOrnament windowPanel windowHeader endCap"):gmatch("%S+") do
    art.textures[key]="Interface\\AddOns\\PythonUI\\Themes\\DRUID\\" .. key .. ".tga"
end
assert(ns.Themes:Register("DRUID","FERAL",art))
assert(module.theme==art and ns.Themes:GetActive()==art)
ns:SetOverride("DEFAULT")
assert(module.theme==ns.Neutral)
