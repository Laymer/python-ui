local client = { slot = 1, class = "WARRIOR", level = 60, guid = "player1", timers = {}, controls = {} }
local function fail() error("restricted value accessed") end
client.secret = setmetatable({}, {__tostring=fail, __add=fail, __lt=fail, __mul=fail})
function issecretvalue(v) return rawequal(v, client.secret) end
function UnitGUID() return client.guid end
function UnitLevel() return client.level end
function UnitClass() return "localized", client.class end
function InCombatLockdown() return client.combat end
function GetBuildInfo() return "1.60.1", "71619" end
SlashCmdList = {}
C_Timer = { After = function(delay, fn) table.insert(client.timers, {delay,fn}) end }
function client:flush()
    local count = 0
    while #self.timers > 0 do
        count = count + 1
        assert(count < 10, "unbounded timer")
        table.remove(self.timers, 1)[2]()
    end
    return count
end

local frame = {}
local function noop() end
for method in ([[
    RegisterEvent SetMovable SetClampedToScreen SetAllPoints EnableMouse RegisterForDrag
    EnableMouseWheel SetScrollChild SetTexture SetVertexColor SetTextColor
    SetJustifyH SetNonSpaceWrap ClearAllPoints ClearTextureSlice SetTextureSliceMargins StartMoving StopMovingOrSizing
    SetNormalTexture SetPushedTexture SetHighlightTexture SetFontObject SetColorTexture SetWordWrap
]]):gmatch("%S+") do frame[method] = noop end
function CreateFrame()
    local f = setmetatable({scripts={}, scale=1}, {__index=frame})
    client.events = client.events or f
    return f
end
frame.CreateTexture, frame.CreateFontString = CreateFrame, CreateFrame
function frame:SetScript(name, fn) self.scripts[name] = fn end
function frame:SetSize(w,h) self.w,self.h=w,h end
function frame:GetSize() return self.w,self.h end
function frame:SetWidth(w) self.w=w end
function frame:SetHeight(h) self.h=h end
function frame:GetHeight() return self.h end
function frame:SetVerticalScroll(v) self.scroll=v end
function frame:GetVerticalScroll() return self.scroll or 0 end
function frame:GetVerticalScrollRange() return 5000 end
function frame:GetStringHeight() return 14 end
function frame:SetPoint(_,a,b,c,d) self.x,self.y=c or a,d or b end
function frame:SetText(text) self.text=text end
function frame:SetShown(v) self.shown=v end
function frame:Hide() self.shown=false end
function frame:Show() self.shown=true end
function frame:IsVisible() return self.shown end
function frame:GetEffectiveScale() return self.scale end
function frame:SetScale(scale) self.scale=scale end
function frame:GetRect() return self.left,self.bottom,self.w,self.h end
UIParent = CreateFrame()
UIParent:SetSize(1024,768)
client.events = nil
function client:event(event, ...)
    self.events.scripts.OnEvent(self.events, event, ...)
end

MinimalSliderWithSteppersMixin = {Label={Right=1}}
Settings = {
    RegisterVerticalLayoutCategory = function() return {}, {AddInitializer=noop} end,
    RegisterProxySetting = function(_,id,t,_,default,get,set)
        assert(type(get()) == t and type(default) == t)
        client.controls[id] = {get=get,set=set}
    end,
    CreateSliderOptions = function() return {SetLabelFormatter=noop} end,
    CreateSlider=noop, CreateDropdown=noop, CreateCheckbox=noop,
    NotifyUpdate=noop, RegisterAddOnCategory=noop,
}
function CreateSettingsListSectionHeaderInitializer() return {} end
CreateSettingsButtonInitializer = noop
Enum = {TraitConfigType={CamelotCombat=4, Combat=1}}
C_SpecializationInfo = {
    GetActiveSpecGroup=function() return client.slot end,
    GetCombatConfigIDForSpecGroup=function(slot) return slot+10 end,
}
C_ClassTalents = {GetActiveConfigID=function() return client.active or client.slot+10 end}
C_Traits = {
    GetConfigInfo=function(id) return {ID=id,treeIDs={client.tree},type=4} end,
    ConfigHasStagedChanges=function() return client.staged or false end,
    GetGroupDisplayInfoByTreeID=function() return client.groups end,
    GetGroupCurrencyInfo=function() return client.rows end,
}
function client:points(a,b,c)
    self.rows = {}
    for i, spent in ipairs({a,b,c}) do
        table.insert(self.rows, 1, {traitNodeGroupID=self.groups[i%3+1].groupID,currencyInfos={{spent=spent}}})
    end
end
return client
