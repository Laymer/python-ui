local c, ns, start = ...
local log = {}
local component = {
    id="test", title="Example",
    defaults={enabled=true, scale=1, custom=false, mode="a", nested={flag=true}},
    options={
        {key="custom", type="toggle", label="Custom"},
        {key="mode", type="select", label="Mode", values={{value="a",label="A"},{value="b",label="B"}}},
    },
}
function component:OnInitialize(db) self.db=db; table.insert(log,"init") end
function component:SetEnabled(value) self.enabled=value; table.insert(log,"enabled") end
function component:SetScale(value) self.scale=value; table.insert(log,"scale") end
function component:ApplyTheme(_,class,key) self.key=key; table.insert(log,"theme") end
local function noop() end
assert(ns.Components:Register({id="broken",title="Broken",OnInitialize=error,
    SetEnabled=noop,SetScale=noop,ApplyTheme=noop}))
assert(ns.Components:Register(component))
assert(not ns.Components:Register(component))
local t = ns.Themes
local theme = {name="Test",colors=ns.Neutral.colors,textures={}}
assert(not t:Register("MAGE","FIRE",theme))
for key in pairs(ns.Neutral.textures) do theme.textures[key]="Interface/AddOns/PythonUI/test.tga" end
assert(t:Register("MAGE","DEFAULT",theme))
assert(t:Get("MAGE","FIRE")==theme and t:Get("PRIEST","HOLY")==ns.Neutral)
local fire = {name="Fire", colors=theme.colors,textures=theme.textures}
assert(t:Register("MAGE","FIRE",fire))
assert(not t:Register("MAGE","FIRE",theme) and t:Get("MAGE","FIRE")==fire)
local invalid = {name="Bad",colors={accent={1,2,3,4}},textures=theme.textures}
assert(not t:Register("MAGE","FROST",invalid))
local bar = {}
for key, path in pairs(theme.textures) do bar[key]=path end
bar.barBack = "not a texture"
assert(not t:Register("MAGE","FROST",{name="Bar",colors=theme.colors,textures=bar}))
bar.barBack = "Interface/AddOns/PythonUI/test.tga"
assert(t:Register("MAGE","FROST",{name="Bar",colors=theme.colors,textures=bar}))
local db = {enabled=false,scale=12,mode="bad",extra=2}
PythonUIDB = {characters={player1={components={test=db,other={x=1}},slots={[1]={override="FIRE"}}}}}
c:event("ADDON_LOADED","Other")
assert(not ns.characters)
c:event("ADDON_LOADED","PythonUI")
c.combat = true
c:event("PLAYER_LOGIN")
assert(table.concat(log,",")=="init,scale,enabled,theme")
assert(ns:Pending() and ns.slot.override=="AUTO" and PythonUIDB.schemaVersion==2)
assert(component.db==db and db.mode=="a" and db.scale==1 and not db.enabled and not db.custom)
assert(db.extra==2 and ns.records.other.x==1)
db.nested.flag=false
assert(component.defaults.nested.flag)
local controls = c.controls
-- Settings: groups with a page for each component, short enough for a controller, and only stock rows.
local pages, main = c.pages, c.pages[1]
assert(main.controls == 5) -- specialization, art style, brightness, borders and growing art
local function named(name, parent)
    for id, page in ipairs(pages) do
        if page.name == name and page.parent == parent and not page.category.redirectCategory then return page, id end
    end
end
local function button(page, name)
    for _, row in ipairs(page.rows) do
        local own = row.data.name or row.data.setting and row.data.setting.id
        if own == name and row.data.buttonClick then return row.data.buttonClick end
    end
end
local seen, last = 0, nil
for _, entry in ipairs(ns.Components.ordered) do
    local id, title, place = entry.component.id, entry.component.title, nil
    for _, info in ipairs(ns.Menu.GROUPS) do for _, other in ipairs(info) do if other == id then place = info.key end end end
    assert(place or id == "test" or id == "broken", id .. " is in no group")
    local group = named(ns.L.menuGroups[place or "more"], main)
    local page, number = named(title, group)
    assert(page and button(main, group.name) and button(group, "PythonUI_SWITCH_" .. id))
    button(group, "PythonUI_SWITCH_" .. id)() assert(not c.opened) -- not in combat
    last = { number, group }
    -- Each option once, also in the copy for the search.
    local shown, copy = {}, nil
    for _, other in ipairs(pages) do if other.category.redirectCategory == page.category then copy = other end end
    assert(copy and copy.parent == main)
    for _, row in ipairs(page.rows) do
        local setting = row.data.setting
        if setting then
            assert(not shown[setting.id]) shown[setting.id] = true
            local known = false
            for _, other in ipairs(copy.rows) do known = known or other == row end
            assert(known)
        end
    end
    for _, option in ipairs(entry.options) do assert(shown["PythonUI_" .. id .. "_" .. option.key], option.key) end
    seen = seen + 1
end
assert(#pages == 1 + #ns.settingGroups + 2 * seen)
for _, page in ipairs(pages) do
    for _, row in ipairs(page.rows) do
        assert(rawget(row, "InitFrame") == nil and rawget(row, "Resetter") == nil and rawget(row, "customNameUpdateFunc") == nil)
    end
end
local reset
for _, page in ipairs(pages) do
    for _, row in ipairs(page.rows) do reset = reset or row.data.buttonText == ns.L.reset end
end
assert(reset, "no button to reset the window")
controls.PythonUI_SWITCH_test.set(true) assert(controls.PythonUI_test_enabled.get()) controls.PythonUI_SWITCH_test.set(false)
controls.PythonUI_test_scale.set(1.3)
controls.PythonUI_test_enabled.set(true)
controls.PythonUI_test_mode.set("b")
controls.PythonUI_OVERRIDE.set("ARMS")
assert(component.scale==1 and db.scale==1.3 and db.enabled and db.mode=="b")
assert(not ns.Components:Set("test","scale",1.33))
assert(not ns.Components:Set("test","mode",false))
assert(not ns.Components:Set("test","custom",c.secret))
local ran = 0
ns:RunOutOfCombat("x",function() ran=100 end)
ns:RunOutOfCombat("x",function() ran=ran+1 end)
ns:RunOutOfCombat("bad",error)
c.combat=false
c:event("PLAYER_REGEN_ENABLED")
assert(c.opened == last[1] and last[2].open) -- the last one that was asked for
button(main, ns.L.menuGroups.stats)()
assert(pages[c.opened].name == ns.L.menuGroups.stats and pages[c.opened].open and not last[2].open)
assert(main.rows[1].data.name:find("Protection", 1, true) == nil)
assert(ran==1 and component.enabled and component.scale==1.3 and component.key=="ARMS")
assert(not ns:Pending())
assert(c:flush()==5) -- One invalidated login timer plus the new bounded series.
controls.PythonUI_test_enabled.set(false)
ns:SetOverride("FURY")
assert(not component.enabled and component.key=="FURY")
local count=#log
controls.PythonUI_test_custom.set(true)
assert(#log==count+1 and log[#log]=="theme")
c.slot=2
c:event("ACTIVE_TALENT_GROUP_CHANGED")
c:event("TRAIT_CONFIG_UPDATED",11)
assert(#c.timers==1)
c:flush()
assert(ns.slot.override=="AUTO")
ns:SetOverride("ARMS")
c.slot=1
c:event("PLAYER_ENTERING_WORLD")
c:flush()
assert(component.key=="FURY" and controls.PythonUI_OVERRIDE.get()=="FURY")
-- Changes in the group and the end of a fight bring no news for the window: it is not built again.
do
    local apply, asked = ns.ApplyChanges, 0
    function ns:ApplyChanges(...) if self.refreshWindow then asked = asked + 1 end return apply(self, ...) end
    for _, event in ipairs({"GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED", "UNIT_PET"}) do c:event(event) c:flush() end
    assert(asked == 0)
    c.level = c.level - 1
    c:event("GROUP_ROSTER_UPDATE") c:flush() assert(asked == 1)
    c.level = c.level + 1
    c:event("UI_SCALE_CHANGED") c:flush() assert(asked == 2)
    ns.ApplyChanges = apply
end
-- The same error is told once.
do
    local said, print_ = 0, print
    print = function() said = said + 1 end
    for _ = 1, 3 do ns:Try("again", function() error("x") end) end
    ns:Try("again", function() error("y") end)
    print = print_
    assert(said == 2)
end
c.slot=c.secret
c:event("PLAYER_TALENT_UPDATE")
c:flush()
ns:SetOverride("ARMS")
assert(ns.slot.override=="AUTO" and ns.character.slots[2].override=="ARMS")
SlashCmdList.PYTHONUI("status")
c.combat=true
local function stop() ran=ran+1; c.combat=true end
ns:RunOutOfCombat("1",stop)
ns:RunOutOfCombat("2",stop)
ns:RunOutOfCombat("3",function() ran=99 end)
c.combat=false
ns:RunOutOfCombat("3",noop)
ns:Drain()
assert(ran==2 and ns:Pending())
c.combat=false
ns:Drain()
assert(ran==3 and not ns:Pending())
c.guid="player2"
ns:BindCharacter()
assert(not ns.records.test)
c.guid=c.secret
ns:BindCharacter()
assert(not ns.characters[c.secret])
PythonUIDB={schemaVersion=99,characters="preserve"}
ns:LoadDB()
assert(PythonUIDB.characters=="preserve")
