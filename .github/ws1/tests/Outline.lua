-- The frame around a chat window with a slim frame for every tab and button, without gaps.
local ns = {}
assert(loadfile("PythonUI/Skins/Outline.lua"))("PythonUI", ns)
local Outline = ns.Outline
local function near(a, b) return math.abs(a - b) < 0.01 end
local INNER, OUTER = 7.2, 12

local stairs = {{-33, 2, 82}, {2, 200, 20}, {200, 400, 0}}
local island = {{0, 100, 0}, {100, 200, 30}, {200, 400, 0}}

-- Area of what is drawn: every piece covers its own part of the band around the line.
local function area(piece)
    return piece.w * piece.h * (piece.vertex and 0.5 or 1)
end
local function check(steps, inner, outer, corners, plain)
    local bottom = -200
    local pieces = Outline.Pieces(steps, bottom, inner, outer, plain)
    local size, total, length = inner + outer, 0, 0
    local halves = 0
    for _, piece in ipairs(pieces) do
        assert(piece.w > 0 and piece.h > 0 and #piece.coords == 8)
        for _, v in ipairs(piece.coords) do assert(v >= 0 and v <= 1) end
        total = total + area(piece)
        if piece.vertex then
            halves = halves + 1
            local other = piece.dx ~= 0 and piece.vertex + (piece.dx > 0 and 2 or -2) or piece.vertex + (piece.dy > 0 and -1 or 1)
            assert(near(math.abs(piece.dy) + math.abs(piece.dx), size) and (piece.dx == 0 or piece.dy == 0))
            -- The moved corner takes the place in the picture of the corner it lands on.
            assert(piece.coords[piece.vertex * 2 - 1] == piece.coords[other * 2 - 1])
            assert(piece.coords[piece.vertex * 2] == piece.coords[other * 2])
        end
    end
    local straight = 0
    for _ in pairs(plain or {}) do straight = straight + 1 end
    assert(halves == 2 * (corners + straight), halves)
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
check(stairs, INNER, OUTER, 2, {[2]=true, [7]=true})

-- Layout of the whole window. Rects: left, bottom, right, top.
local function metrics() return {inner=INNER, outer=OUTER, edge=1.2, slim=2.6, from=27, to=38} end
local function layout(tabs, buttons, text, width, height)
    local m = metrics()
    local profile, bottom, plain, cells = Outline.Layout({tabs=tabs, buttons=buttons, text=text, outset=2.5}, width, height, m)
    assert(near(bottom, -height - 2.5))
    for i = 2, #profile do assert(near(profile[i - 1][2], profile[i][1])) end
    Outline.Pieces(profile, bottom, INNER, OUTER, plain)
    -- No two slim frames lie on top of each other, and each is drawn inside of itself.
    for i, cell in ipairs(cells) do
        for k = 1, i - 1 do
            local other = cells[k]
            local left = math.max(cell.wall and cell.open == "left" and cell.wall or cell[1], other[1])
            local w = math.min(cell[3], other[3]) - left
            local h = math.min(cell[4], other[4]) - math.max(cell[2], other[2])
            assert(w < 0.01 or h < 0.01 or cell[2] >= other[2], i .. " on " .. k)
        end
        local pieces = Outline.Cell(cell, m)
        assert(#pieces > 0)
        for _, q in ipairs(pieces) do
            assert(q.w > 0 and q.h > 0)
            local far = math.max(cell[3], cell.wall or cell[3])
            local close = math.min(cell[1], cell.wall or cell[1])
            assert(q.x >= close - 0.01 and q.x + q.w <= far + 0.01 and q.y <= cell[4] + 0.01 and q.y - q.h >= cell[2] - 0.01)
        end
    end
    return profile, plain, cells
end
-- Chattynator: tabs on the box, buttons inside of it with the first one looking over the edge.
local tabs = {{39, 0, 123, 26}, {135, 0, 203, 26}, {216, 0, 326, 26}}
local buttons = {{4, -16, 34, 18}, {4, -55, 34, -22}, {4, -95, 34, -62}}
local steps, plain, cells = layout(tabs, buttons, {39, 600}, 608, 280)
assert(#steps == 2 and #cells == 6 and plain[2] and plain[4] and not plain[1] and not plain[5] and not plain[6])
assert(near(steps[1][1], -2.5) and near(steps[2][2], 610.5) and steps[2][3] == 0)
assert(near(cells[1][2], cells[2][4]) and near(cells[1][2], -19)) -- one line in the middle of the gap
assert(near(cells[1].wall, cells[4][1]) and cells[1].low == 1.2)   -- first button and first tab share one too
assert(near(cells[3][2], steps[1][3] + 1.2))                      -- the text's frame starts below the last button
assert(near(cells[4][3], 125.3) and near(cells[5][1], 132.7) and near(cells[4][2], 1.2)) -- tabs keep their gap
-- Buttons down to the end: no room below them.
steps = layout(tabs, {{4, -16, 34, 18}, {4, -270, 34, -22}}, {39, 600}, 608, 280)
assert(#steps == 1 and near(steps[1][1], 35.5))
-- The same on the right side.
local other = {}
for i, r in ipairs(buttons) do other[i] = {608 - r[3], r[2], 608 - r[1], r[4]} end
local right, _, mirrored = layout({}, other, {8, 569}, 608, 280)
assert(#right == 2 and near(right[1][2], 608 - 35.5) and near(right[2][3], steps and mirrored[3][2] - 1.2))
for _, cell in ipairs(mirrored) do assert(cell.open == "left") end
-- Blizzard: buttons beside the box, one far above it. The text's frame stays a rectangle.
steps, plain, cells = layout({{4, 0, 58, 19}, {66, 0, 142, 19}}, {{-27, 51, -4, 81}, {-27, -27, -4, -5}, {-27, -168, -4, -146}}, {0, 450}, 450, 180)
assert(#steps == 1 and not (plain[1] or plain[2] or plain[3] or plain[4]) and #cells == 5)
assert(cells[1].open == nil and cells[2].open == "right" and near(cells[2][3], -3.7) and cells[2].wall == nil)
assert(#Outline.Cell(cells[1], metrics()) == 12) -- four corners of two halves, four lines
-- Nothing around it, buttons over the text, and frames too small to draw.
steps, plain, cells = layout({}, {{100, -50, 130, -20}}, {0, 450}, 450, 180)
assert(#steps == 1 and #cells == 0 and steps[1][3] == 2.5)
assert(#Outline.Cell({0, 0, 3, 20}, metrics()) == 0)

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
