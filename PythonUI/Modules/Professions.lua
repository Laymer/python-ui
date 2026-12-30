-- Component "professions", and its page of the window: a bar for each profession, how far it is until the limit can be
-- raised, and what the player gathers (Gather.lua). A short note tells when a skill has reached its limit.
--
-- The limits are those of the original game, which Forever has kept: 75, 150, 225 and 300, and the next one can be
-- learned from skill 50, 125 and 200. The levels that a trainer may ask for are not known for sure, so the page only
-- says that there may be one.
local _, ns = ...
local L = ns.L
local base = ns.StatPriority

local page = setmetatable({ id = "professions", title = L.professions, tab = "Skills" }, { __index = base })
ns.ProfessionPage = page

local STEP, HIGHEST = 75, 300
local FROM = { [75] = 50, [150] = 125, [225] = 200 } -- limit -> skill that the next one needs
local BAR, ICON, ROOM = 8, 26, 62                    -- ROOM: for the numbers
local SETTLE = 0.5                                   -- the game tells about skills several times at once

local Work = {
    id = "professions", title = "Professions",
    defaults = { enabled = true, scale = 1, skills = true, gold = true, gather = true, note = true },
    options = {
        { type = "toggle", key = "skills", label = "Bars of my professions" },
        { type = "toggle", key = "gold", label = "Crafts for gold",
            tooltip = "What your professions can sell for a profit. The prices come from the addon Auctionator, if you have it." },
        { type = "toggle", key = "gather", label = "Count what I gather",
            tooltip = "Herbs, ore and stone, gems, leather, cloth and fish. It starts with the first one." },
        { type = "toggle", key = "note", label = "Tell me when a skill has reached its limit" },
    },
}
ns.Professions = Work

local db
local enabled = false
local seen = {}       -- skill line -> rank
local shown = ""      -- what the page was drawn with
local told            -- a note that waits for the end of a fight
local planned = false

local function count(value) return ns:Readable(value) and type(value) == "number" and value >= 0 and value or nil end

---------------------------------------------------------------------------
-- What the game tells
---------------------------------------------------------------------------

-- { { name, icon, rank, most, line, second = cooking, fishing or first aid }, ... }
function Work:Skills()
    local list = {}
    if not (GetProfessions and GetProfessionInfo) then return list end
    local ok, first, other, aid, fishing, cooking = pcall(GetProfessions)
    if not ok then return list end
    local places = { first or false, other or false, cooking or false, fishing or false, aid or false }
    for i, index in ipairs(places) do
        if ns:Readable(index) and index then
            local good, name, icon, rank, most, _, _, line = pcall(GetProfessionInfo, index)
            rank, most = good and count(rank), good and count(most)
            if rank and most and most > 0 and ns:Readable(name) and type(name) == "string" then
                list[#list + 1] = { name = name, icon = ns:Readable(icon) and icon or nil, rank = rank, most = most,
                    line = count(line) or name, second = i > 2 }
            end
        end
    end
    return list
end

-- The next limit, the skill it needs, and who raises it. nil: this is the last one
function Work:Next(skill)
    local limit = math.floor(skill.most / STEP) * STEP -- some races have a few points more
    if limit >= HIGHEST then return end
    local next = limit + STEP
    -- A book and a quest: only for cooking, fishing and first aid
    local from = skill.second and (next == HIGHEST and L.skillQuest or next == HIGHEST - STEP and L.skillBook) or L.skillTrainer
    return next, FROM[limit] or 0, from
end

function Work:Goal(skill)
    local next, needs, from = self:Next(skill)
    if not next then return skill.rank >= skill.most and L.skillDone or L.skillLast:format(skill.most - skill.rank, skill.most) end
    if skill.rank >= skill.most then return L.skillFull:format(next, from) end
    if skill.rank >= needs then return L.skillReady:format(next, from) end
    return L.skillLeft:format(needs - skill.rank, next)
end

---------------------------------------------------------------------------
-- The note
---------------------------------------------------------------------------

function Work:Tell()
    if not told or InCombatLockdown() then return end
    if ns.Notice then ns.Notice:Show(told.title, told.text, { told.icon }) end
    told = nil
end

function Work:Look()
    if ns.GoldCrafts:ReadRecipes() then shown = "" end
    local now = {}
    for _, skill in ipairs(self:Skills()) do
        local before = seen[skill.line]
        seen[skill.line] = skill.rank
        now[#now + 1] = skill.name .. skill.rank .. "/" .. skill.most
        local next, _, from = self:Next(skill)
        if enabled and db.note and next and before and before < skill.most and skill.rank >= skill.most then
            told = { title = L.skillNote:format(skill.name, skill.rank), text = L.skillNoteText:format(next, from), icon = skill.icon }
        end
    end
    now = table.concat(now, " ")
    if now ~= shown then
        shown = now
        page:Redraw()
    end
    self:Tell()
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event)
    if not ns.started then return end
    if event == "PLAYER_REGEN_ENABLED" then return ns:Try("professions", Work.Tell, Work) end
    if planned then return end
    planned = true
    C_Timer.After(SETTLE, function()
        planned = false
        ns:Try("professions", Work.Look, Work)
    end)
end)
for _, event in ipairs({ "SKILL_LINES_CHANGED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "TRADE_SKILL_LIST_UPDATE" }) do pcall(events.RegisterEvent, events, event) end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------

function page:Redraw()
    if not self.class then return end -- the window has not been drawn yet
    self:Refresh(self.class, self.key)
    ns.SpecWindow:Layout()
end

function page:Bar(i, skill, theme)
    self.bars = self.bars or {}
    local bar = self.bars[i]
    if not bar then
        bar = {}
        self.bars[i] = bar
        for at, part in ipairs({ "ground", "fill", "icon" }) do
            bar[part] = self.parent:CreateTexture(nil, at == 1 and "BACKGROUND" or "ARTWORK")
        end
        bar.icon:SetSize(ICON, ICON)
        bar.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    end
    local width, x = ns.SpecWindow.CONTENT, ICON + 6
    local r, g, b = unpack(theme.colors.glow or theme.colors.accent)
    self:Text(skill.name, { font = "GameFontNormal", color = "accent", x = x, width = width - x - ROOM }, self.y)
    self:Text(L.skillRank:format(skill.rank, skill.most), { x = width - ROOM, width = ROOM, align = "RIGHT" }, self.y)
    bar.icon:SetTexture(skill.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    bar.icon:SetPoint("TOPLEFT", self.parent, "TOPLEFT", 0, -self.y)
    bar.ground:SetColorTexture(r, g, b, 0.12)
    bar.fill:SetColorTexture(r, g, b, 0.85)
    bar.ground:SetSize(width - x, BAR)
    bar.fill:SetSize(math.max(1, (width - x) * math.min(1, skill.rank / skill.most)), BAR)
    for _, part in ipairs({ "ground", "fill" }) do bar[part]:SetPoint("TOPLEFT", self.parent, "TOPLEFT", x, -self.y - ICON + BAR) end
    for _, part in pairs(bar) do part:Show() end
    self.y = self.y + ICON + 3
    self.y = self.y + self:Text(Work:Goal(skill), { font = "GameFontHighlightSmall", x = x, dim = 0.85 }, self.y) + 8
end

function page:Draw()
    for _, bar in ipairs(self.bars or {}) do for _, part in pairs(bar) do part:Hide() end end
    if not enabled then
        ns.Gather:Draw(self) -- hides its panel
        return self:Line(L.skillsOff, self.styles.note)
    end
    local skills, theme = Work:Skills(), ns.Themes:GetActive()
    if db.skills then
        self:Line(L.professions, self.styles.heading)
        for i, skill in ipairs(skills) do self:Bar(i, skill, theme) end
        self:Line(#skills > 0 and L.skillsNote or L.skillsNone, self.styles.note)
        self.y = self.y + 4
    end
    ns.Supplies:Draw(self)
    if db.gold then ns.GoldCrafts:Draw(self, skills) end
    ns.Gather:Draw(self)
    if not (db.skills or db.gather or db.gold) then self:Line(L.dungeonEmpty, self.styles.note) end
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local function apply()
    ns.Gather:SetEnabled(enabled and db.gather)
    page:Redraw()
end

function Work:OnInitialize(saved) db = saved end
function Work:SetScale() end -- the window has a size of its own
function Work:SetEnabled(on)
    enabled = on and true or false
    apply()
end
function Work:ApplyTheme() apply() end

ns.Components:Register(Work)
ns.SpecWindow:RegisterModule(page)
