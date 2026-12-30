-- Experience per hour, a page of the window beside the gold page: how fast, how long until the next level, and about
-- how many more enemies that takes.
--
-- The session starts by itself with the first experience the player gains. It waits after a login and after a while
-- without any, and goes on with the next gain. Only the button pauses it for good.
local _, ns = ...
local L, Parts = ns.L, ns.TrackerParts
local base = ns.StatPriority

local Tracker = {}
ns.XpTracker = Tracker

local HOUR = 3600
local SHOW = 120  -- seconds until there is a number: a single quest would promise too much
local IDLE = 900  -- without experience for so long, the player does something else
local KILLS = 10  -- the average is made of the last ones
local LAST = 60   -- no experience from this level on
local BAR = 8

local function count(value)
    return type(value) == "number" and value >= 0 and value < math.huge
end

local function number(fn)
    local value = fn and fn("player")
    return ns:Readable(value) and count(value) and value or nil
end

local function fresh()
    return { time = 0, gained = 0, kills = {}, running = false, paused = false }
end

function Tracker:Session()
    local character = ns.character
    if not character then return fresh() end
    local session = character.xp
    if type(session) ~= "table" or not count(session.time) or not count(session.gained) then
        session = fresh()
        character.xp = session
    end
    if type(session.kills) ~= "table" then session.kills = {} end
    return session
end

-- Adds the time since the last look.
function Tracker:Settle()
    local session = self:Session()
    if session.running and self.mark then
        local now = GetTime()
        session.time, self.mark = session.time + math.max(0, now - self.mark), now
        if now - (self.last or now) >= IDLE then
            session.time = math.max(0, session.time - (now - self.last))
            session.running, self.mark = false, nil
        end
    end
    return session
end

function Tracker:Start()
    local session = self:Session()
    session.running, session.paused = true, false
    self.mark = GetTime()
    self.last = self.mark
end

function Tracker:Toggle()
    local session = self:Settle()
    if not session.running then return self:Start() end
    session.running, session.paused, self.mark = false, true, nil
end

function Tracker:Reset()
    if ns.character then ns.character.xp = nil end
    self.mark = nil
end

function Tracker:HasSession()
    local session = self:Session()
    return session.running or session.time > 0
end

-- Experience an hour, nil: too early to tell
function Tracker:Rate()
    local session = self:Session()
    if session.time < SHOW or session.gained == 0 then return end
    return session.gained * HOUR / session.time
end

-- { xp, max, left, rest }, nil: nothing left to gain, or the game does not tell
function Tracker:Level()
    local level = number(UnitLevel)
    local xp, max = number(UnitXP), number(UnitXPMax)
    if not (level and xp and max) or level >= LAST or max == 0 or xp > max then return end
    local rest = GetXPExhaustion and GetXPExhaustion()
    return { level = level, xp = xp, max = max, left = max - xp, rest = ns:Readable(rest) and count(rest) and rest or 0 }
end

-- What one enemy gives, on average. nil: unknown
function Tracker:Kill()
    local sum, n = 0, 0
    for _, xp in ipairs(self:Session().kills) do
        if count(xp) then sum, n = sum + xp, n + 1 end
    end
    return n > 0 and sum > 0 and sum / n or nil
end

function Tracker:OnXp()
    local xp, max = number(UnitXP), number(UnitXPMax)
    local before, beforeMax = self.xp, self.max
    self.xp, self.max = xp, max
    if not (xp and max and before and beforeMax) then return end
    local gained = (xp < before or max ~= beforeMax) and beforeMax - before + xp or xp - before
    if gained <= 0 then return end
    ns.Dungeon:Gain("xp", gained)
    local session = self:Settle()
    if session.paused then return end
    if not session.running then self:Start() end
    self.last = GetTime()
    session.gained, self.dirty = session.gained + gained, true
end

-- "%s dies, you gain %d experience." as a pattern, in every language. Quests have a text without a name.
local function pattern(text)
    if type(text) ~= "string" then return end
    text = text:gsub("%%%d%$", "%%"):gsub("%%s", "\1"):gsub("%%d", "\2", 1)
    text = text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    return "^" .. text:gsub("\1", ".-"):gsub("\2", "(%%d+)")
end

function Tracker:OnText(text)
    if not ns:Readable(text) or type(text) ~= "string" or self:Session().paused then return end
    self.kill = self.kill or pattern(COMBATLOG_XPGAIN_FIRSTPERSON)
    local xp = self.kill and tonumber(text:match(self.kill))
    if not xp or xp <= 0 then return end
    local kills = self:Session().kills
    kills[#kills + 1] = xp
    while #kills > KILLS do table.remove(kills, 1) end
    self.dirty = true
end

local handlers = {
    PLAYER_XP_UPDATE = function(self) self:OnXp() end,
    CHAT_MSG_COMBAT_XP_GAIN = function(self, text) self:OnText(text) end,
    PLAYER_LOGOUT = function(self) self:Settle() end,
    UPDATE_EXHAUSTION = function(self) self.dirty = true end,
    PLAYER_ENTERING_WORLD = function(self, login)
        self.xp, self.max = number(UnitXP), number(UnitXPMax)
        local session = self:Session()
        if login then
            session.running, self.mark = false, nil
        elseif session.running then
            self.mark = self.mark or GetTime()
            self.last = self.last or self.mark
        end
    end,
}

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...)
    if ns.character then ns:Try("XpTracker", handlers[event], Tracker, ...) end
end)
for event in pairs(handlers) do pcall(events.RegisterEvent, events, event) end

---------------------------------------------------------------------------
-- What the player sees
---------------------------------------------------------------------------

local page = setmetatable({ id = "xpTracker", title = L.xp, tab = "XP" }, { __index = base })
ns.XpPage = page

local function short(value)
    value = math.floor(value + 0.5)
    if value >= 10000 then return ("%.1fk"):format(value / 1000) end
    if value >= 1000 then return ("%d,%03d"):format(math.floor(value / 1000), value % 1000) end
    return tostring(value)
end

function Tracker:Redraw()
    self.dirty = false
    page:Refresh(page.class, page.key)
    ns.SpecWindow:Layout()
end

function Tracker:Update()
    local session, level = self:Settle(), self:Level()
    local rate = self:Rate()
    local text = rate and short(rate) or "--"
    local need = rate and level and Parts.clock(math.min(level.left / rate, 99) * HOUR) or "--"
    if self.panel then
        local panel = self.panel
        panel.rate:SetText(text)
        panel.unit:SetText(session.running and (rate and L.xpHour or L.xpSoon) or session.paused and L.xpPaused
            or session.time > 0 and L.xpWaits or L.xpReady)
        panel.values[1]:SetText(Parts.clock(session.time))
        panel.values[2]:SetText(short(session.gained))
        panel.values[3]:SetText(need)
        panel.buttons[1]:SetText(session.running and L.goldPause or session.time > 0 and L.goldContinue or L.goldStart)
        panel.buttons[2]:SetText(L.goldReset)
    end
    if self.mini then
        self.mini.text:SetText((level and rate and L.xpMini:format(text, need, level.level + 1) or L.xpMiniSoon:format(text))
            .. (session.running and "" or L.goldMiniPaused))
    end
end

-- How far the level is, and the part that is rested
function Tracker:Bar(parent, y, level, theme)
    local bar = self.bar
    if not bar then
        bar = {}
        self.bar = bar
        for i, part in ipairs({ "ground", "rest", "fill" }) do
            bar[part] = parent:CreateTexture(nil, i == 1 and "BACKGROUND" or i == 2 and "BORDER" or "ARTWORK")
            bar[part]:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
            bar[part]:Show()
        end
    end
    local width = ns.SpecWindow.CONTENT
    local r, g, b = unpack(theme.colors.glow or theme.colors.accent)
    local at, rested = level.xp / level.max, math.min(1, (level.xp + level.rest) / level.max)
    bar.ground:SetColorTexture(r, g, b, 0.12)
    bar.rest:SetColorTexture(r, g, b, 0.3)
    bar.fill:SetColorTexture(r, g, b, 0.85)
    bar.ground:SetSize(width, BAR)
    bar.rest:SetSize(math.max(1, width * rested), BAR)
    bar.fill:SetSize(math.max(1, width * at), BAR)
end

function page:Draw()
    local level = Tracker:Level()
    if Tracker.panel then Tracker.panel:SetShown(level ~= nil) end
    if Tracker.bar then
        for _, part in pairs(Tracker.bar) do part:SetShown(level ~= nil) end
    end
    if not level then
        local own = number(UnitLevel)
        self:Line(own and own >= LAST and L.xpDone or L.xpUnknown, self.styles.note)
        return ns.Runs:Draw(self)
    end
    local theme = ns.Themes:GetActive()
    if not Tracker.panel then Parts.Panel(Tracker, self.parent, { L.goldTime, L.xpGained, L.xpNext }) end
    Parts.Dress(Tracker.panel, theme, self)
    Tracker:Update()
    Tracker:Bar(self.parent, self.y + 2, level, theme)
    self.y = self.y + BAR + 8
    self:Line(L.xpLevel:format(level.level, short(level.xp), short(level.max), math.floor(level.xp / level.max * 100)), self.styles.note)
    self.y = self.y + 2
    local kill = Tracker:Kill()
    if kill then
        self:Stat(">", L.xpKills:format(math.ceil(level.left / kill)), { { reason = L.xpKillsNote:format(short(kill)) } }, 1)
    end
    if level.rest > 0 then
        self:Stat("+", L.xpRest:format(short(level.rest)), { { reason = L.xpRestNote } }, 0.45)
    end
    self:Line(L.xpNote, self.styles.note)
    ns.Runs:Draw(self)
    self.y = self.y + 6
end

function Tracker:ShowMini(shown, y)
    return Parts.Mini(self, shown and self:HasSession() and self:Level() ~= nil, y, page.id)
end

ns.SpecWindow:RegisterModule(page)
