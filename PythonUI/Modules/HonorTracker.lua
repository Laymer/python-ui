-- Honor per hour and the last battlegrounds, the top of the PvP page. The clock works like the one of the
-- experience page (XpTracker.lua): it starts with the first honor or with a battleground, waits after a login and
-- after a while without honor, and goes on with the next gain. In a battleground it never waits.
--
-- Honor is a currency, the PvP rank is a renown. The game keeps the numbers of a single player secret while a
-- match runs, so kills and deaths of a battleground are read when it is over.
local _, ns = ...
local L, Parts = ns.L, ns.TrackerParts
local base = ns.StatPriority

-- Only its functions: the panel, the bar and the times are our own.
local Tracker = {}
for name, value in pairs(ns.XpTracker) do if type(value) == "function" then Tracker[name] = value end end
ns.HonorTracker = Tracker

local HOUR = 3600
local HONOR = 1792      -- Constants.CurrencyConsts.HONOR_CURRENCY_ID
local RANK = 2800       -- Constants.MajorFactionsConsts.PVP_RANK_POINTS_FACTION_ID
local BAR = 8
local KEEP, SHOWN = 30, 10      -- battlegrounds that are saved and shown
local TRIES, AGAIN = 8, 1       -- the numbers may come a moment after the end

local function count(value)
    return type(value) == "number" and value >= 0 and value < math.huge
end

local function read(...) return ns.Battle.Read(...) end

local function field(info, key)
    local value = type(info) == "table" and info[key]
    return ns:Readable(value) and count(value) and value or nil
end

function Tracker:Session()
    local character = ns.character
    local session = character and character.honor
    if type(session) ~= "table" or not count(session.time) or not count(session.gained) then
        session = { time = 0, gained = 0, running = false, paused = false }
        if character then character.honor = session end
    end
    for _, key in ipairs({ "kills", "points" }) do if not count(session[key]) then session[key] = 0 end end
    return session
end

function Tracker:Reset()
    if ns.character then ns.character.honor = nil end
    self.mark = nil
end

function Tracker:Settle()
    if ns.Battle.map then self.last = GetTime() end
    return ns.XpTracker.Settle(self)
end

-- { rank, points, need, last }, nil: the game does not tell
function Tracker:Rank()
    local info = read(C_MajorFactions and C_MajorFactions.GetMajorFactionProgressionInfo, RANK)
    local rank, points, need = field(info, "renownLevel"), field(info, "renownReputationEarned"), field(info, "renownLevelThreshold")
    if not (rank and points and need) then return end
    local most = field(info, "maxLevel")
    return { rank = rank, points = points, need = need, last = most ~= nil and most > 0 and rank >= most }
end

-- A gain starts the clock, unless the player has paused it.
function Tracker:Gain(key, amount)
    local session = self:Settle()
    if session.paused then return end
    if not session.running then self:Start() end
    self.last, self.dirty = GetTime(), true
    session[key] = session[key] + amount
end

function Tracker:OnHonor(id, change)
    if ns:Readable(id) and id == HONOR and ns:Readable(change) and count(change) and change > 0 then self:Gain("gained", change) end
end

function Tracker:OnKills()
    local kills, before = read(GetPVPSessionStats), self.kills
    if not count(kills) then return end
    self.kills = kills
    if before and kills > before then self:Gain("kills", kills - before) end -- the game starts at zero each day
end

function Tracker:OnRank()
    local now, before = self:Rank(), self.rank
    if not now then return end
    self.rank = now
    if not before then return end
    if now.rank == before.rank + 1 and ns.Moments then ns.Moments:Add("battle", L.momentRank:format(now.rank), L.momentRankText) end
    local gained = now.points - before.points
    if now.rank == before.rank + 1 then gained = gained + before.need elseif now.rank ~= before.rank then return end
    if gained > 0 then self:Gain("points", gained) end
end

-- Points of the PvP rank an hour. They need not be the same as honor.
function Tracker:RankRate()
    local session = self:Session()
    return self:Rate() and session.points > 0 and session.points * HOUR / session.time or nil
end

---------------------------------------------------------------------------
-- Battlegrounds
---------------------------------------------------------------------------

function Tracker:Matches()
    local character = ns.character
    if not character then return {} end
    if type(character.matches) ~= "table" then character.matches = {} end
    return character.matches
end

local function result(own)
    local winner = read(C_PvP and C_PvP.GetActiveMatchWinner)
    local side = winner == 0 and "horde" or winner == 1 and "alliance"
    return not side and "draw" or side == own and "won" or "lost"
end

function Tracker:Note(try)
    local map = ns.Battle.map
    if not map or self.noted then return end
    local guid = read(UnitGUID, "player")
    local info = guid and read(C_PvP and C_PvP.GetScoreInfoByPlayerGuid, guid)
    local kills = field(info, "honorableKills")
    if not kills and try < TRIES then
        if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
        return C_Timer.After(AGAIN, function() ns:Try("honor.match", Tracker.Note, Tracker, try + 1) end)
    end
    self.noted = true
    local matches, seconds = self:Matches(), read(C_PvP and C_PvP.GetActiveMatchDuration)
    table.insert(matches, 1, { map = map.id, result = result(ns.Battle:Own()), honor = field(info, "honorGained"), kills = kills,
        deaths = field(info, "deaths"), seconds = count(seconds) and seconds or nil, at = read(GetServerTime) })
    while #matches > KEEP do table.remove(matches) end
    self.dirty = true
    if matches[1].result == "won" and ns.Moments then ns.Moments:Add("battle", L.momentWon, map.title) end
    if kills and ns.MatchSummary then ns.MatchSummary:Open(matches[1], info, guid) end
end

local handlers = {
    CURRENCY_DISPLAY_UPDATE = function(self, id, _, change) self:OnHonor(id, change) end,
    PLAYER_PVP_KILLS_CHANGED = function(self) self:OnKills() end,
    UPDATE_FACTION = function(self) self:OnRank() end,
    MAJOR_FACTION_RENOWN_LEVEL_CHANGED = function(self) self:OnRank() end,
    PVP_MATCH_COMPLETE = function(self) C_Timer.After(AGAIN, function() ns:Try("honor.match", Tracker.Note, Tracker, 1) end) end,
    PLAYER_LOGOUT = function(self) self:Settle() end,
    PLAYER_ENTERING_WORLD = function(self, login)
        self.kills, self.rank = read(GetPVPSessionStats), self:Rank()
        local session = self:Session()
        if login then
            session.running, self.mark = false, nil
        elseif session.running then
            self.mark, self.last = self.mark or GetTime(), self.last or GetTime()
        end
    end,
}

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...)
    if ns.character then ns:Try("HonorTracker", handlers[event], Tracker, ...) end
end)
for event in pairs(handlers) do pcall(events.RegisterEvent, events, event) end

-- Called by Battle.lua with every battleground, nil: the player has left it
function Tracker:Enter(map)
    self.noted = map ~= nil and read(C_PvP and C_PvP.IsMatchComplete) == true -- a reload after the end: it is on the list
    if ns.MatchSummary then ns.MatchSummary:Close() end
    if not map then return end
    local session = self:Settle()
    if not session.running and not session.paused then self:Start() end
    self.dirty = true
end

---------------------------------------------------------------------------
-- What the player sees
---------------------------------------------------------------------------

local function short(value)
    value = math.floor(value + 0.5)
    if value >= 10000 then return ("%.1fk"):format(value / 1000) end
    if value >= 1000 then return ("%d,%03d"):format(math.floor(value / 1000), value % 1000) end
    return tostring(value)
end

function Tracker:Redraw()
    self.dirty = false
    ns.PvpPage:Refresh(ns.PvpPage.class, ns.PvpPage.key)
    ns.SpecWindow:Layout()
end

function Tracker:Update()
    local session = self:Settle()
    local rate, rank, pace = self:Rate(), self:Rank(), self:RankRate()
    local text = rate and short(rate) or "--"
    local need = rank and not rank.last and pace and rank.need > rank.points
        and Parts.clock(math.min((rank.need - rank.points) / pace, 99) * HOUR) or "--"
    if self.panel then
        local panel = self.panel
        panel.rate:SetText(text)
        panel.unit:SetText(session.running and (rate and L.honorHour or L.honorSoon) or session.paused and L.honorPaused
            or session.time > 0 and L.honorWaits or L.honorReady)
        panel.values[1]:SetText(short(session.gained))
        panel.values[2]:SetText(short(session.kills))
        panel.values[3]:SetText(need)
        panel.buttons[1]:SetText(session.running and L.goldPause or session.time > 0 and L.goldContinue or L.goldStart)
        panel.buttons[2]:SetText(L.goldReset)
    end
    if self.mini then
        self.mini.text:SetText(L.honorMini:format(text, short(session.gained)) .. (session.running and "" or L.goldMiniPaused))
    end
end

function Tracker:RankBar(page, rank, theme)
    local bar = self.bar
    if not bar then
        bar = {}
        self.bar = bar
        for i, part in ipairs({ "ground", "fill" }) do bar[part] = page.parent:CreateTexture(nil, i == 1 and "BACKGROUND" or "ARTWORK") end
    end
    for _, part in pairs(bar) do part:SetShown(rank ~= nil) end
    if not rank then return end
    local r, g, b = unpack(theme.colors.glow or theme.colors.accent)
    local at = (rank.last or rank.need <= 0) and 1 or math.min(1, rank.points / rank.need)
    bar.ground:SetColorTexture(r, g, b, 0.12)
    bar.fill:SetColorTexture(r, g, b, 0.85)
    bar.ground:SetSize(ns.SpecWindow.CONTENT, BAR)
    bar.fill:SetSize(math.max(1, ns.SpecWindow.CONTENT * at), BAR)
    for _, part in pairs(bar) do part:SetPoint("TOPLEFT", page.parent, "TOPLEFT", 0, -page.y - 2) end
    page.y = page.y + BAR + 8
    page:Line(rank.last and L.honorLast:format(rank.rank) or L.honorRank:format(rank.rank, short(rank.points), short(rank.need)), page.styles.note)
end

local names = {}
for _, map in pairs(ns.Battle.MAPS) do names[map.id] = map.title end

local function describe(match)
    local parts = { L.honorResults[match.result] }
    if count(match.honor) then parts[#parts + 1] = L.honorPoints:format(short(match.honor)) end
    if count(match.kills) and count(match.deaths) then parts[#parts + 1] = L.honorKills:format(match.kills, match.deaths) end
    return table.concat(parts, "  ·  ")
end

-- The top of the PvP page (Pages.lua)
function Tracker:Draw(page)
    local theme = ns.Themes:GetActive()
    if not self.panel then Parts.Panel(self, page.parent, { L.honor, L.honorKilled, L.honorNext }) end
    Parts.Dress(self.panel, theme, page)
    self:Update()
    self:RankBar(page, self:Rank(), theme)
    page:Line(L.honorNote, page.styles.note)
    local shown = 0
    for _, match in ipairs(self:Matches()) do
        if shown < SHOWN and type(match) == "table" and names[match.map] and L.honorResults[match.result] then
            if shown == 0 then
                page.y = page.y + 2
                page:Line(L.honorMatches, page.styles.heading)
            end
            shown = shown + 1
            page:Stat(shown, names[match.map] .. (count(match.seconds) and "  " .. Parts.clock(match.seconds) or ""), { { reason = describe(match) } }, match.result == "won" and 1 or 0.45)
        end
    end
    page.y = page.y + 8
end

function Tracker:ShowMini(shown, y)
    return Parts.Mini(self, shown and self:HasSession(), y, "pvpStats")
end
