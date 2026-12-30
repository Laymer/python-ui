-- The PvP and gold pages of the window. They are written like the stat page and share its parts.
local _, ns = ...
local L = ns.L
local base = ns.StatPriority
local style = base.styles

local function page(id, title, tab)
    return setmetatable({ id = id, title = title, tab = tab }, { __index = base })
end

function base:Source(date, version, sources)
    self.y = self.y + 4
    self:Button(self.expanded and L.less or L.more, function() self.expanded = not self.expanded end)
    if not self.expanded then return end
    self:Line(date .. "  ·  " .. version, style.small)
    for _, source in ipairs(sources) do self:Line(source, style.small) end
end

local pvp = page("pvpStats", L.pvp, "PvP")
ns.PvpPage = pvp

function pvp:Draw()
    local info = ns:PvpStats(self.class, self.key)
    ns.HonorTracker:Draw(self)
    self:Line(L.pvp, style.heading)
    if not info then return self:Line(L.pickSpec, style.note) end
    self:Line(L.pvpNote, style.note)
    self.y = self.y + 2
    self:Stats(info.stats, info.skip)
    self:Source(ns.PvpDate, ns.PvpVersion, { info.source })
end

local gold = page("goldFarms", L.gold, "Gold")
ns.GoldPage = gold

-- The best paid farm first, those without an estimate last. Without a level: all of them.
function gold:Farms(title, farms, level)
    local fit = {}
    for i, farm in ipairs(farms) do
        if not level or level >= farm[2] and level <= farm[3] then fit[#fit + 1] = { farm = farm, at = i } end
    end
    if #fit == 0 then return end
    table.sort(fit, function(a, b)
        local x, y = a.farm.pays or 0, b.farm.pays or 0
        if x ~= y then return x > y end
        return a.at < b.at
    end)
    self:Line(title, style.heading)
    for shown, item in ipairs(fit) do
        local farm = item.farm
        local about = { { label = L.where, reason = farm.where }, { label = L.how, reason = farm.how } }
        if farm.pays then about[3] = { label = L.pays, reason = (farm.most and L.upTo or L.perHour):format(farm.pays) } end
        self:Stat(shown, farm[1], about, shown == 1 and 1 or 0.45)
    end
    self.y = self.y + 6
end

function gold:Draw(level)
    local data = ns.Gold
    local class = data.classes[self.class]
    ns.GoldTracker:Draw(self, level)
    self:Line(L.goldNote, style.note)
    if class then
        self:Farms(L.goldClass, class)
        if class.note then
            self:Line(class.note, style.note)
            self.y = self.y + 6
        end
    end
    self:Farms(L.goldWorld:format(level), data.world, level)
    self:Farms(L.goldGather, data.gathering, level)
    self:Source(data.date, data.gameVersion, data.sources)
end

ns.SpecWindow:RegisterModule(pvp)
ns.SpecWindow:RegisterModule(gold)
