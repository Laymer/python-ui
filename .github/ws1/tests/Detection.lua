local c, ns = ...
-- Independent fixture from the build 71619 display-group and skill-line join.
local matrix = {
    WARRIOR={1117,11650,26,11657,256,11670,257,"ARMS","FURY","PROTECTION"},
    PALADIN={1100,11486,594,11541,267,11559,184,"HOLY","PROTECTION","RETRIBUTION"},
    HUNTER={1091,11372,50,11371,163,11370,51,"BEAST_MASTERY","MARKSMANSHIP","SURVIVAL"},
    ROGUE={1111,11580,253,11573,38,11572,39,"ASSASSINATION","COMBAT","SUBTLETY"},
    PRIEST={1114,11608,613,11615,56,11622,78,"DISCIPLINE","HOLY","SHADOW"},
    SHAMAN={1082,11326,375,11363,373,11362,374,"ELEMENTAL","ENHANCEMENT","RESTORATION"},
    MAGE={1112,11582,237,11594,8,11601,6,"ARCANE","FIRE","FROST"},
    WARLOCK={1116,11629,355,11636,354,11637,593,"AFFLICTION","DEMONOLOGY","DESTRUCTION"},
    DRUID={1089,11328,574,11347,134,11340,573,"BALANCE","FERAL","RESTORATION"},
}
local total, records, leveling = 0, 0, 0
for token, row in pairs(matrix) do
    c.class, c.tree, c.groups = token, row[1], {}
    for i=1,3 do
        c.groups[i%3+1] = {treeID=row[1], groupID=row[i*2], skillLineID=row[i*2+1]}
    end
    for i=1,3 do
        local key = row[i+7]
        local points = {15,16,15}
        points[i] = 20
        c:points(unpack(points))
        assert(ns:Detect().spec == key, key)
        total = total+1
        local entries = ns.Stats[token][key]
        for _, entry in ipairs(entries) do
            records = records+1
            assert(entry.source:match("^https://") and entry.gameVersion == "1.60.1")
            assert(entry.date:match("^2026%-%d%d%-%d%d$"))
            print("DATE " .. entry.date)
            assert(entry.minLevel >= 1 and entry.maxLevel <= 60 and entry.minLevel <= entry.maxLevel)
            assert(#entry.stats > 0 and entry.variant ~= "")
            for _, stat in ipairs(entry.stats) do assert(type(stat)=="string" and stat~="") end
        end
        for level=10,60 do
            local seen = {}
            for _, entry in ipairs(entries) do
                if level >= entry.minLevel and level <= entry.maxLevel then
                    assert(not seen[entry.variant])
                    seen[entry.variant] = true
                end
            end
            if level == 10 and next(seen) then leveling = leveling+1 end
            assert(next(seen) or (token=="SHAMAN" and key=="RESTORATION" and level<60))
        end
    end
    c:points(0,0,0)
    local empty = ns:Detect()
    assert(empty.spec == "DEFAULT" and not empty.error)
    c:points(20,20,11)
    assert(ns:Detect().spec == "DEFAULT")
    c:points(17,17,17)
    assert(ns:Detect().spec == "DEFAULT")
    c:points(1)
    assert(ns:Detect().spec == row[8])
    c.staged = true
    c:points(0,4)
    assert(ns:Detect().spec == row[8])
    c.slot = 2
    assert(ns:Detect().error == "PREVIEW_NO_CACHE")
    c.slot, c.staged = 1,false
    c:points(1)
    assert(ns:Detect().spec == row[8])
    c:points()
    assert(ns:Detect().spec == "DEFAULT")
    c:points(0,7)
    assert(ns:Detect().spec == row[9])
end
assert(total==27 and leveling==26)
print(total .. " specs, " .. records .. " records, " .. leveling .. " leveling specs")
c:points(c.secret)
assert(ns:Detect().error == "SPENT_UNAVAILABLE")
c.groups[1].skillLineID = 9999
assert(ns:Detect().error == "GROUP_MISMATCH")
c.groups[1] = nil
assert(ns:Detect().error)
c.class = "ALIEN"
assert(ns:Detect().error == "CLASS_UNAVAILABLE")
c.class, c.slot = "MAGE", c.secret
assert(ns:Detect().error == "SLOT_UNAVAILABLE")
c.slot, c.active = 1, 12
assert(ns:Detect().error == "CONFIG_MISMATCH")
C_ClassTalents = nil
assert(ns:Detect().config == 11)
C_SpecializationInfo.GetCombatConfigIDForSpecGroup = nil
assert(ns:Detect().error == "CONFIG_UNAVAILABLE")
C_SpecializationInfo = nil
assert(ns:Detect().error == "SLOT_UNAVAILABLE")
