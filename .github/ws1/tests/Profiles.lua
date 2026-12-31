-- Saved setups: what is in one, switching by place, the code to share, and nothing about the player in any of them.
local c, ns, start = ...
local GLOBALS, before = { "print", "UnitName", "IsInInstance", "C_EncodingUtil", "RAID_CLASS_COLORS" }, {}
for _, key in ipairs(GLOBALS) do before[key] = _G[key] end
local function noop() end
local calls = {}
local function fake(space)
    assert(space.Components:Register({ id="art", title="art", defaults={ glow=true, size=1 },
        options={ { key="glow", type="toggle", label="glow" }, { key="size", type="slider", label="size", min=.5, max=2, step=.1 },
            { key="design", type="select", label="design", default="slim", choices={ {value="slim", label="a"}, {value="round", label="b"} },
                presets={ round={ glow=false } } } },
        OnInitialize=noop, ApplyTheme=function() calls.theme = (calls.theme or 0) + 1 end,
        SetScale=function() calls.scale = (calls.scale or 0) + 1 end,
        SetEnabled=function() calls.enabled = (calls.enabled or 0) + 1 end }))
end
fake(ns)
local place, lines, name = nil, {}, "Anna"
IsInInstance = function() return place ~= nil, place or "none" end
UnitName = function() return name end
print = function(...) lines[#lines + 1] = table.concat({ ... }, " ") end
PythonUIDB = { schemaVersion = 2, characters = { other = { who = { name = "Berta", class = "MAGE" }, gold = 77,
    components = { art = { glow = false, design = "nonsense", secret = "x", position = { x = .2, y = .3 }, bad = { x = 5, y = 1 } } }, brightness = .5 },
    nameless = { components = {} } } }
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local P, art = ns.Profiles, ns.Components.byID.art.db
local own = P:Own()
local function go(kind)
    place = kind
    for _, f in ipairs(c.made) do if f.watched and f.watched.ZONE_CHANGED_NEW_AREA and f.watched.PLAYER_LOGOUT then f.scripts.OnEvent(f, "ZONE_CHANGED_NEW_AREA") end end
    c:flush()
end
local function same(a, b) return P.Same(a, b) end

-- Only what differs from the defaults, only options and places
assert(same(P:Capture(), { set={}, at={}, all={} }))
ns.Components:Set("art", "glow", false)
art.position, art.note, art.places = { x=.25, y=.5, who="me" }, "Anna", { alterac={ x=.1, y=.2 }, broken={ x=2, y=0 } }
ns.character.purse = 123456
local now = P:Capture()
assert(same(now, { set={ art={ glow=false } }, at={ art={ position={ x=.25, y=.5 }, places={ alterac={ x=.1, y=.2 } } } }, all={} }))

-- Names
assert(not P:Save("   ") and not P:Save("||"))
local ok, _, saved = P:Save("  Big|cff |nfight ")
assert(ok and saved == "Bigcff nfight")
assert(P:Delete(saved) and #P:Names() == 0)
assert(P:Name(("\195\164"):rep(20)) == ("\195\164"):rep(12) and P:Name("a" .. ("\195\164"):rep(20)) == "a" .. ("\195\164"):rep(11))
assert(P:Save("Raid") and not P:Save("Raid") and P:Save("Raid", true))

-- Loading takes everything over and draws once; undo brings it back, and again
ns.Components:Set("art", "glow", true)
ns.Components:Set("art", "size", 1.5)
ns.Components:Set("art", "design", "round")
ns.Components:Set("art", "glow", true) -- against its preset
art.position = nil
ns:SetBrightness(.5)
ns:SetBordersOff(true)
local mine = P:Capture()
assert(mine.set.art.design == "round" and mine.set.art.glow == nil and mine.all.brightness == .5 and mine.all.bordersOff)
calls = {}
assert(P:Load("Raid"))
assert(same(P:Capture(), now) and art.size == 1 and art.design == "slim" and ns.brightness == 1 and not ns:BordersOff())
assert(calls.theme == 1)
assert(calls.scale == 1 and not calls.enabled and art.note == "Anna" and ns.character.purse == 123456)
assert(P:Undo() and same(P:Capture(), mine) and art.glow == true)
assert(P:Undo() and same(P:Capture(), now))
assert(P:Undo() and same(P:Capture(), mine))
calls = {}
P:Apply(mine)
assert(not next(calls)) -- nothing changed, nothing is drawn

-- In a fight it waits
c.combat = true
local _, said = P:Load("Raid")
assert(said == ns.L.profileLater and same(P:Capture(), mine))
c.combat = false
ns:Drain()
assert(same(P:Capture(), now))
P:Undo()

-- Another character: only valid values
local others = P:Characters()
assert(#others == 1 and others[1].name == "Berta" and others[1].class == "MAGE")
assert(P:Copy(others[1].character, "Berta"))
assert(same(P:Capture(), { set={ art={ glow=false } }, at={ art={ position={ x=.2, y=.3 } } }, all={ brightness=.5 } }))
assert(art.secret == nil and art.bad == nil and ns.character.purse == 123456)
P:Undo()
assert(same(P:Capture(), mine))

-- Switching by place. Changes stay with the setup of the place.
P:Save("Battle")
P:SetAuto(true)
assert(own.auto and not own.slot and same(own.base, mine))
P:Assign("battle", "Battle")
P:Assign("dungeon", "Raid")
assert(same(P:Capture(), mine))
go("party")
assert(own.slot == "Raid" and same(P:Capture(), now) and lines[#lines]:find("Raid", 1, true))
ns.Components:Set("art", "size", .5)
local dungeon = P:Capture()
go("pvp")
assert(own.slot == "Battle" and same(P:Capture(), mine) and same(P:List().Raid, dungeon))
go("raid")
assert(own.slot == "Raid" and same(P:Capture(), dungeon))
c.combat = true
go(nil)
assert(same(P:Capture(), dungeon) and own.slot == "Raid")
c.combat = false
ns:Drain()
assert(own.slot == nil and same(P:Capture(), mine))

-- A code or a copy in a dungeon changes the setup of the dungeon, never the own one
go("party")
P:Copy(others[1].character, "Berta")
local berta = P:Capture()
assert(own.slot == "Raid" and same(P:List().Raid, berta) and same(own.base, mine))
P:Undo()
assert(same(P:List().Raid, dungeon) and same(P:Capture(), dungeon) and same(own.base, mine))
-- Loading another one there: undo leaves the loaded one as it was, also from somewhere else
P:Load("Battle")
assert(own.dungeon == "Battle" and same(P:Capture(), mine))
go(nil)
P:Undo()
assert(own.dungeon == "Raid" and same(P:List().Raid, dungeon) and same(P:List().Battle, mine) and same(P:Capture(), mine))
-- Deleting the one in use goes back to the own one; undo brings it back
go("party")
P:Delete("Raid")
assert(not own.slot and not own.dungeon and same(P:Capture(), mine) and same(own.base, mine))
P:Undo()
assert(own.slot == "Raid" and same(P:Capture(), dungeon))
assert(P:Rename("Raid", "Dungeon") and own.slot == "Dungeon" and own.dungeon == "Dungeon" and not P:Has("Raid"))
assert(not P:Rename("Dungeon", "Battle"))
own.undo = {slot="Dungeon", kind="dungeon", data={}} P:Rename("Dungeon", "Cave") assert(own.undo.slot == "Cave" and own.dungeon == "Cave") P:Rename("Cave", "Dungeon") own.undo = nil
-- Off: what is there stays, the own one is one click away
P:SetAuto(false)
assert(not own.auto and not own.base and same(P:Capture(), dungeon))
P:Undo()
assert(same(P:Capture(), mine))
go("pvp")
assert(same(P:Capture(), mine))
go(nil)

-- The code
assert(P:Export() == nil and not P:UseCode("x"))
local function pack(v)
    if type(v) ~= "table" then return type(v) == "string" and ("%q"):format(v) or tostring(v) end
    local out = {}
    for k, x in pairs(v) do out[#out + 1] = "[" .. pack(k) .. "]=" .. pack(x) end
    return "{" .. table.concat(out, ",") .. "}"
end
local broken
C_EncodingUtil = {
    SerializeCBOR=pack, CompressString=function(s) return s end, DecompressString=function(s) return s end,
    EncodeBase64=function(s) return (s:gsub(".", function(x) return ("%02x"):format(x:byte()) end)) end,
    DecodeBase64=function(s) return (s:gsub("%x%x", function(x) return string.char(tonumber(x, 16)) end)) end,
    DeserializeCBOR=function(s) if broken then error("broken") end return assert(loadstring("return " .. s))() end,
}
local code = P:Export()
assert(code:find("^PUI1:%x+:") and same(P:Import(code), mine) and same(P:Import(" " .. code:sub(1, 30) .. "\n" .. code:sub(31)), mine))
assert(not code:find(C_EncodingUtil.EncodeBase64("Anna"), 1, true) and not code:find(C_EncodingUtil.EncodeBase64("123456"), 1, true))
local function refused(text)
    local before, undo = P:Capture(), own.undo
    local good, why = P:UseCode(text)
    assert(not good and why == ns.L.profileBadCode and same(P:Capture(), before) and own.undo == undo)
end
for _, text in ipairs({ "", "hello", code:sub(1, -2), code .. "ab", code:gsub("PUI1", "PUI9"), "PUI1:0:" .. code:match("([^:]+)$"), code .. ("a"):rep(9000) }) do refused(text) end
refused(nil)
broken = true
refused(code)
broken = false
-- A true code with strange content: only what is valid counts
local real = P.Capture
P.Capture = function() return { set={ art={ glow="yes", size=99, design="round", enabled=1, extra=true }, gone={ a=1 }, [1]=2 },
    at={ art={ position={ x=0/0, y=.1 }, glow={ x=.1, y=.1 }, spot={ x=.4, y=.4, z={} } } }, all={ brightness=9, bordersOff=true, evil=1 } } end
local odd = P:Export():gsub("nan", "nil")
P.Capture = real
local clean = P:Import(odd)
assert(clean == nil or same(clean, { set={ art={ design="round" } }, at={ art={ spot={ x=.4, y=.4 } } }, all={ bordersOff=true } }))

-- The most
for i = 1, 30 do P:Save("n" .. i) end
assert(#P:Names() == 20)
for i = 1, 30 do P:Delete("n" .. i) end

-- The window
RAID_CLASS_COLORS = { MAGE = { r=.2, g=.8, b=.9 } }
SlashCmdList.PYTHONUI("profiles")
local w = ns.ProfileWindow
assert(w.root.shown and w.undo.enabled and not w.load.enabled and not w.kinds.battle.enabled)
local function click(label)
    for _, row in ipairs(w.rows) do if row.shown and row.label.text == label then return row.scripts.OnClick() end end
    error("no line " .. label)
end
click("Battle")
assert(w.load.enabled and w.over.enabled and w.about.text == ns.L.profileInUse and w.name.text == "Battle")
click(ns.L.profileSets) -- a heading does nothing
assert(w.pick.name == "Battle")
w.name:SetText("Duel")
w.rename.scripts.OnClick()
assert(P:Has("Duel") and not P:Has("Battle") and w.pick.name == "Duel")
w.delete.scripts.OnClick()
assert(P:Has("Duel") and w.delete.text == ns.L.profileSure)
w.delete.scripts.OnClick()
assert(not P:Has("Duel") and not w.pick and not w.load.enabled)
click("Berta")
assert(w.load.text == ns.L.profileCopy and not w.delete.enabled and not w.rename.enabled)
w.load.scripts.OnClick()
assert(same(P:Capture(), berta))
w.undo.scripts.OnClick()
assert(same(P:Capture(), mine))
w.name:SetText("New")
w.new.scripts.OnClick()
assert(P:Has("New") and w.pick.name == "New")
w.auto.scripts.OnClick()
assert(own.auto and w.auto.check.shown and w.kinds.world.enabled)
local first = w.kinds.world.text
for _ = 1, #P:Names() + 1 do w.kinds.world.scripts.OnClick(w.kinds.world, "LeftButton") end
assert(w.kinds.world.text == first) -- once around
w.kinds.world.scripts.OnClick(w.kinds.world, "RightButton")
assert(own.world == P:Names()[#P:Names()] and own.slot == own.world)
w.auto.scripts.OnClick()
w.export.scripts.OnClick()
assert(w.code.text == P:Export())
w.import.scripts.OnClick()
assert(w.message.text == ns.L.profileCodeUsed)
w.done.scripts.OnClick()
assert(not w.root.shown)
for _, line in ipairs(lines) do assert(not line:find("profiles.lua", 1, true) and not line:lower():find("attempt"), line) end

-- The next login on another character sees the same list, and this one by its name
P:SetAuto(true)
P:Assign("world", "New")
for _, f in ipairs(c.made) do if f.watched and f.watched.PLAYER_LOGOUT then f.scripts.OnEvent(f, "PLAYER_LOGOUT") end end
local other, space = start()
fake(space)
other.guid, name = "player2", "Cora"
other:event("ADDON_LOADED", "PythonUI")
other:event("PLAYER_LOGIN")
other:flush()
assert(space.Profiles:Has("New") and #space.Profiles:Characters() == 2 and space.Profiles:Characters()[1].name == "Anna")
assert(space.character.who.name == "Cora")
for _, key in ipairs(GLOBALS) do _G[key] = before[key] end
