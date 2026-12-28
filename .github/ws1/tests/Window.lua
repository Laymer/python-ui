local c, ns = ...
PythonUIDB=nil
c:event("ADDON_LOADED","PythonUI")
c:event("PLAYER_LOGIN")
local w, stats = ns.SpecWindow, ns.StatPriority
local root = w.root
assert(root.shown and root.x==16 and root.y==-16 and not w.nav.shown)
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
assert(root.x==16)
w.db.position={x=.5,y=.5}
w:Place()
assert(root.x==512 and root.y==-384)
w.db.position={x=1,y=1}
w:SetScale(1.5)
assert(math.abs(root.x-(1024/1.5-256))<.001 and root.scale==1.5)
w:Reset()
assert(not w.db.position)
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
assert(w.nav.shown and module.theme==ns.Neutral and module.key=="FERAL")
w.nav.scripts.OnClick()
assert(w.selected==2 and root.h*root.scale<=768)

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
