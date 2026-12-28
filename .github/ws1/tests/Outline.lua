-- The hollow frame bent around steps: which steps stay, and pieces that meet without gaps.
local ns = {}
assert(loadfile("PythonUI/Skins/Outline.lua"))("PythonUI", ns)
local Outline = ns.Outline
local function near(a, b) return math.abs(a - b) < 0.01 end
local INNER, OUTER = 7.2, 12

local function profile(expected, left, right, humps)
    local list = Outline.Profile(left, right, humps, INNER, OUTER)
    assert(#list == #expected, #list)
    for i, segment in ipairs(expected) do
        for k = 1, 3 do assert(near(list[i][k], segment[k]), i .. " " .. k .. ": " .. list[i][k]) end
    end
    return list
end
profile({{0, 400, 0}}, 0, 400, {})
profile({{0, 400, 22}}, 0, 400, {{-5, 420, 22}})                          -- never wider than the box
profile({{0, 300, 22}, {300, 400, 0}}, 0, 400, {{0, 300, 22}})
profile({{0, 300, 22}, {300, 400, 0}}, 0, 400, {{40, 300, 22}, {4, 35, 15}}) -- small steps join
profile({{0, 400, 22}}, 0, 400, {{0, 390, 22}})                            -- no room for a step
profile({{0, 300, 19.2}, {300, 400, 0}}, 0, 400, {{0, 300, 5}})            -- low humps are lifted
local stairs = profile({{-33, 2, 82}, {2, 200, 20}, {200, 400, 0}}, -33, 400, {{2, 200, 20}, {-33, 2, 82}})
local island = profile({{0, 100, 0}, {100, 200, 30}, {200, 400, 0}}, 0, 400, {{100, 200, 30}})

-- Area of what is drawn: every piece covers its own part of the band around the line.
local function area(piece)
    return piece.w * piece.h * (piece.vertex and 0.5 or 1)
end
local function check(steps, inner, outer, corners)
    local bottom = -200
    local pieces = Outline.Pieces(steps, bottom, inner, outer)
    local size, total, length = inner + outer, 0, 0
    local halves = 0
    for _, piece in ipairs(pieces) do
        assert(piece.w > 0 and piece.h > 0 and #piece.coords == 8)
        for _, v in ipairs(piece.coords) do assert(v >= 0 and v <= 1) end
        total = total + area(piece)
        if piece.vertex then
            halves = halves + 1
            local other = piece.dy > 0 and piece.vertex - 1 or piece.vertex + 1
            assert(near(math.abs(piece.dy), size) and piece.dx == 0)
            -- The moved corner takes the place in the picture of the corner it lands on.
            assert(piece.coords[piece.vertex * 2 - 1] == piece.coords[other * 2 - 1])
            assert(piece.coords[piece.vertex * 2] == piece.coords[other * 2])
        end
    end
    assert(halves == 2 * corners, halves)
    local width = steps[#steps][2] - steps[1][1]
    length = 2 * width + (steps[1][3] - bottom) + (steps[#steps][3] - bottom)
    for i = 2, #steps do length = length + math.abs(steps[i][3] - steps[i - 1][3]) end
    -- A band along the line: each outer corner adds outer and takes inner, each inner corner turns it round.
    local expected = length * size + (outer * outer - inner * inner) * (4 + corners - corners)
    assert(near(total, expected), total .. " " .. expected)
    return pieces
end
check({{0, 400, 0}}, INNER, OUTER, 0)
check(stairs, INNER, OUTER, 2)
check(island, INNER, OUTER, 2)
check(stairs, 13.2, 6, 2) -- the wide frames of the Warrior

-- Drawing reuses its textures and straightens them again.
local made = 0
local function texture()
    made = made + 1
    local t = {moved={}}
    function t:SetTexture(v) self.path = v end
    function t:SetTexCoord(...) assert(select("#", ...) == 8) end
    function t:ClearAllPoints() end
    function t:SetPoint(_, _, _, x, y) self.x, self.y = x, y end
    function t:SetSize(w, h) self.w, self.h = w, h end
    function t:SetVertexOffset(i, x, y) self.moved[i] = {x, y} end
    function t:SetShown(v) self.shown = v end
    function t:Hide() self.shown = false end
    return t
end
local holder, pool = {CreateTexture = texture}, {}
local many = Outline.Pieces(stairs, -200, INNER, OUTER)
Outline.Draw(pool, holder, holder, "border", many)
assert(made == #many)
local few = Outline.Pieces({{0, 400, 0}}, -200, INNER, OUTER)
Outline.Draw(pool, holder, holder, "border", few)
assert(made == #many and #few == 8)
for i, t in ipairs(pool) do
    assert(t.shown == (i <= #few))
    if t.shown then for v = 1, 4 do assert(t.moved[v][1] == 0 and t.moved[v][2] == 0) end end
end
