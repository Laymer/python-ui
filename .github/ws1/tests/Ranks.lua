-- A new rank takes the place of the old one: only where the highest rank was, never by a guess.
local c, ns = ...
local listener
for _, f in ipairs(c.made) do if f.watched and f.watched.LEARNED_SPELL_IN_SKILL_LINE then listener = f end end
assert(listener, "nobody listens")

-- Frostbolt has the ranks 11, 12 and 13, Fire Blast 21 and 22.
local spells = {[11]={"Frostbolt", 1}, [12]={"Frostbolt", 2}, [13]={"Frostbolt", 3}, [21]={"Fire Blast", 1}, [22]={"Fire Blast", 2}, [30]={"Blink", 1}}
local known, bar, cursor, puts, broken, loose, flown = {}, {}, nil, 0, false, false, false
local function highest(name)
    local best
    for id, spell in pairs(spells) do
        if known[id] and spell[1] == name and (not best or spell[2] > spells[best][2]) then best = id end
    end
    return best
end
local gone = {"GetActionInfo", "GetCursorInfo", "ClearCursor", "C_SpellBook", "C_Spell", "C_ActionBar"}
GetActionInfo = function(slot) assert(slot >= 1 and slot <= 180); local on = bar[slot]; if on then return on[1], on[2] end end
GetCursorInfo = function() if cursor then return cursor[1], 1, 0, cursor[2] end end
ClearCursor = function() cursor = nil end
C_Spell = {
    GetSpellName=function(id) return spells[id] and spells[id][1] end,
    GetSpellSubtext=function(id) return "Rank " .. spells[id][2] end,
    GetSpellInfo=function(name) local id = highest(name) return id and {spellID=id} end,
    PickupSpell=function(id) assert(not c.combat and known[id]); cursor = {"spell", id} end,
}
C_SpellBook = {
    FindSpellBookSlotForSpell=function(id, hidden, flyouts)
        assert(hidden)
        if known[id] and flown then return flyouts ~= false and 900 or nil, 0 end
        if known[id] then return loose and highest(spells[id][1]) or id, 0 end
    end,
    GetSpellBookItemInfo=function(index) if index == 900 then return {actionID=7} end return {spellID=index, actionID=index} end,
    IsSpellBookItemLowRank=function(index) return highest(spells[index][1]) ~= index end,
    IsSpellKnown=function(id) return known[id] or false end,
}
C_ActionBar = {IsHighestSpellRank=function(id) return known[id] and highest(spells[id][1]) == id or false end, PutActionInSlot=function(slot)
    assert(not c.combat and cursor)
    puts = puts + 1
    if broken then return end
    local old = bar[slot]
    bar[slot], cursor = cursor, old
end}
local db = {newRanks=true}
ns.Components.byID.actionBars = {db=db}
local said, report = {}, ns.Report
ns.Report = function(_, context, detail) said[#said + 1] = context .. " " .. detail end
local function fire(event, ...) listener.scripts.OnEvent(listener, event, ...) end
local function learn(...)
    for _, id in ipairs({...}) do known[id] = true; fire("LEARNED_SPELL_IN_SKILL_LINE", id, 1, false) end
    fire("SPELLS_CHANGED")
    return c:flush()
end
local function on(slot) return bar[slot] and bar[slot][2] end

-- Nothing happens before the spellbook is there: until then every rank could look like the highest.
c.timers = {}
known = {[11]=true, [21]=true, [30]=true}
bar = {[1]={"spell", 11}, [75]={"spell", 11}, [180]={"spell", 21}, [3]={"macro", 11}, [4]={"item", 11}, [5]={"spell", 30}, [6]={"spell", c.secret}}
fire("SPELLS_CHANGED") assert(#c.timers == 0)
fire("PLAYER_ENTERING_WORLD") fire("PLAYER_ENTERING_WORLD")
assert(c:flush() == 3 and puts == 0) -- two loading screens, one look

-- One rank: every page, one look, one message. Macros and items stay.
assert(learn(12) == 1)
assert(on(1) == 12 and on(75) == 12 and on(180) == 21 and on(5) == 30 and bar[3][2] == 11 and bar[4][2] == 11 and bar[6][2] == c.secret)
assert(puts == 2 and not cursor and #said == 1 and said[1] == ns.L.newRanks .. " Frostbolt (Rank 2)")
learn() assert(puts == 2 and #said == 1)
-- A lower rank put there on purpose stays. Two spells at once share a message.
bar[2] = {"spell", 11}
fire("ACTIONBAR_SLOT_CHANGED", 2) c:flush()
learn(13, 22)
assert(on(1) == 13 and on(75) == 13 and on(180) == 22 and on(2) == 11 and #said == 2 and said[2]:find("Frostbolt (Rank 3)", 1, true) and said[2]:find("Fire Blast (Rank 2)", 1, true))

local function again()
    known, bar, puts, said, cursor = {[11]=true}, {[1]={"spell", 11}}, 0, {}, nil
    fire("ACTIONBAR_SLOT_CHANGED", 1) c:flush()
    assert(puts == 0)
end
-- Two ranks at once: the higher one.
again() learn(12, 13) assert(on(1) == 13 and puts == 1)
-- The game names the place of the new rank when asked for an old one.
loose = true again() learn(12) assert(on(1) == 12)
again() known[12], bar[2] = true, {"spell", 11}
fire("ACTIONBAR_SLOT_CHANGED", 2) c:flush() assert(on(1) == 12 and on(2) == 11)
loose = false
-- Spells that the spellbook shows in a menu of its own
flown = true again() learn(12) assert(on(1) == 12)
flown = false
-- Without the event with the number, and without a readable one
again() known[12] = true fire("SPELLS_CHANGED") c:flush() assert(on(1) == 12)
again() known[12] = true fire("LEARNED_SPELL_IN_SKILL_LINE", c.secret) c:flush() assert(on(1) == 12)
-- In a fight and with something on the cursor: later. What the player holds is never lost.
again() c.combat = true learn(12) assert(on(1) == 11)
c.combat = false ns:Drain() assert(on(1) == 12)
again() cursor = {"item", 5} known[12] = true
fire("SPELLS_CHANGED") table.remove(c.timers, 1)[2]()
assert(on(1) == 11 and cursor[2] == 5 and #c.timers == 1)
cursor = nil c:flush() assert(on(1) == 12)
-- The game refuses: one try, no message, an empty cursor.
again() broken = true learn(12) learn()
assert(on(1) == 11 and puts == 1 and #said == 0 and not cursor)
broken = false learn(13) assert(on(1) == 13)
-- Another spell in its place, an unknown one, and an empty button
again() bar[1] = {"spell", 30} learn(12) assert(on(1) == 30)
again() known[11] = nil learn() assert(on(1) == 11 and puts == 0)
again() bar[1] = nil learn(12) assert(not bar[1])
-- Turned off: nothing changes, also not later for what was learned meanwhile.
again() db.newRanks = false learn(12) assert(on(1) == 11)
db.newRanks = true learn() assert(on(1) == 11 and puts == 0)
-- The list of old ranks that the player asks for, and only what he has chosen changes.
again() known[12], known[21], known[22] = true, true, true
bar = {[1]={"spell", 11}, [9]={"spell", 11}, [2]={"spell", 21}, [3]={"spell", 22}, [4]={"macro", 11}, [5]={"spell", c.secret}, [6]={"spell", 30}}
C_Spell.GetSpellTexture = function(id) return id end
local list = ns.SpellRanks:Old()
assert(#list == 2 and list[1].from == "Fire Blast (Rank 1)" and list[1].to == "Fire Blast (Rank 2)" and list[1].icon == 22)
assert(list[2].old == 11 and list[2].new == 12 and #list[2].slots == 2 and puts == 0)
cursor = {"item", 5} assert(ns.SpellRanks:Replace(list) == nil and cursor and puts == 0) cursor = nil
bar[9] = {"spell", 30} -- changed since the list was made
local names = ns.SpellRanks:Replace({list[2]})
assert(#names == 1 and names[1] == "Frostbolt (Rank 2)" and on(1) == 12 and on(9) == 30 and on(2) == 21 and not cursor)
assert(#ns.SpellRanks:Old() == 1)
broken = true assert(#ns.SpellRanks:Replace(ns.SpellRanks:Old()) == 0) broken = false
-- A game without these functions
again() C_SpellBook = nil known[12] = true fire("SPELLS_CHANGED") c:flush() assert(on(1) == 11)
ns.Components.byID.actionBars, ns.Report = nil, report
for _, name in ipairs(gone) do _G[name] = nil end
c.timers = {}
