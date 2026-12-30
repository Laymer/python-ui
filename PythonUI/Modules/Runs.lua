-- The last dungeons and raids with their numbers, and the best times. Dungeon.lua tells about a run when its last boss
-- dies, when the player leaves and at logout. One run is one entry, however often it is told.
--
-- The time of a run ends with its last boss, so nobody has to hurry to the exit. A best time belongs to that boss: the
-- wings of a dungeon share one name, and a visit to the third boss is no race against a full run.
--
--   ns.character.runs  = { { id, name, began, seconds, last = boss, killed, all, own, group, xp, coins, late }, ... }
--   ns.character.best  = { ["id:boss"] = { seconds, began, was } }
local _, ns = ...
local L, Parts = ns.L, ns.TrackerParts

local Runs = {}
ns.Runs = Runs

local KEEP = 10

local function count(value)
    return ns:Readable(value) and type(value) == "number" and value >= 0 and value < math.huge and value or nil
end

local function store(key)
    local character = ns.character
    if not character then return {} end
    if type(character[key]) ~= "table" then character[key] = {} end
    return character[key]
end

local function sound(entry)
    return type(entry) == "table" and type(entry.name) == "string" and type(entry.last) == "string" and entry.id ~= nil
        and count(entry.began) and count(entry.seconds) and count(entry.killed) and count(entry.own) and count(entry.group)
end

function Runs:List()
    local list = store("runs")
    for i = #list, 1, -1 do if not sound(list[i]) then table.remove(list, i) end end
    return list
end

local function key(entry) return entry.id .. ":" .. entry.last end

function Runs:Best(entry)
    local best = store("best")[key(entry)]
    return type(best) == "table" and count(best.seconds) and best or nil
end

local function redraw()
    local page = ns.XpPage
    if ns.XpTracker:Level() then
        ns.XpTracker.dirty = true -- the page looks at it every second
    elseif page.class then
        ns.XpTracker:Redraw() -- at level 60 its clock is hidden
    end
end

-- run: ns.Dungeon.run. listed: its list of bosses is complete. Returns the entry, nil: no boss died in this run.
function Runs:Note(run, listed)
    local killed, late, last = 0, false, nil
    for _, boss in ipairs(run.bosses) do
        if boss.killed then killed = killed + 1 end
        if count(boss.killed) then
            if not last or boss.killed >= last.killed then last = boss end
        elseif boss.killed then
            late = true -- it was dead before the player came: this time compares with nothing
        end
    end
    if not last then return end
    local entry = { id = run.id, name = run.name, began = run.began, seconds = last.killed, last = last.name, killed = killed,
        all = listed and #run.bosses or nil, own = run.own, group = run.group, xp = count(run.xp), coins = count(run.coins), late = late or nil }

    local list, at = self:List(), nil
    for i, other in ipairs(list) do if other.id == entry.id and other.began == entry.began then at = i end end
    local changed = not at
    for name, value in pairs(entry) do changed = changed or list[at][name] ~= value end
    if at then list[at] = entry else table.insert(list, 1, entry) end
    while #list > KEEP do table.remove(list) end

    local best = self:Best(entry)
    if not late and (not best or best.began ~= entry.began and entry.seconds < best.seconds) then
        store("best")[key(entry)] = { seconds = entry.seconds, began = entry.began, was = best and best.seconds or nil }
    end
    if changed then ns:Try("runs", redraw) end
    return entry
end

function Runs:IsBest(entry)
    local best = self:Best(entry)
    return best ~= nil and best.began == entry.began
end

-- What the best time is, in one line. "": there is none
function Runs:BestLine(entry)
    local best = self:Best(entry)
    if not best then return "" end
    if best.began ~= entry.began then return L.runBest:format(entry.last, Parts.clock(best.seconds)) end
    return count(best.was) and L.runNew:format(entry.last, Parts.clock(best.was)) or L.runFirst:format(entry.last)
end

-- 1234 -> "1,234", 12345 -> "12.3k"
function Runs:Short(value)
    value = math.floor(value + 0.5)
    if value >= 10000 then return ("%.1fk"):format(value / 1000) end
    if value >= 1000 then return ("%d,%03d"):format(math.floor(value / 1000), value % 1000) end
    return tostring(value)
end

local function describe(entry)
    local parts = { count(entry.all) and L.dungeonBosses:format(entry.killed, entry.all)
        or (entry.killed == 1 and L.dungeonKilledOne or L.dungeonKilled):format(entry.killed) }
    parts[2] = entry.own + entry.group > 0 and L.dungeonDeaths:format(entry.own, entry.group) or L.runAlive
    if (count(entry.xp) or 0) > 0 then parts[#parts + 1] = L.runXp:format(Runs:Short(entry.xp)) end
    if (count(entry.coins) or 0) > 0 then parts[#parts + 1] = ns:Money(entry.coins) end
    return table.concat(parts, "  ·  ")
end

-- The end of the experience page (XpTracker.lua)
function Runs:Draw(page)
    for i, entry in ipairs(self:List()) do
        if i == 1 then
            page.y = page.y + 2
            page:Line(L.runList, page.styles.heading)
        end
        page:Stat(i, entry.name .. "  " .. Parts.clock(entry.seconds), { { reason = describe(entry) } }, self:IsBest(entry) and 1 or 0.45)
    end
end
