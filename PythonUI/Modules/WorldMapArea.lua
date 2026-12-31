-- The quest that is followed, on the world map: its sign is lit and its area is shown, as the game does it for a quest that
-- is chosen in it. The guide on the minimap lets go of that choice (Core/QuestData.lua), so both are drawn here: the lit
-- sign over the one of the game, and the area in the color of the specialization, from the same outline as on the minimap.
local _, ns = ...
local world, data = ns.WorldMap, ns.QuestData

local LINE, RIM, ROW = 3, 5.5, 2       -- widths of the outline and of its dark edge, height of a stripe of the ground
local GROUND = 0.24
local MOST = 700                      -- stripes: a very large area gets higher ones
local MARK = 20                       -- the sign, where the game has none to take the size from

local area
local rows, count = {}, {}

-- The quest in question, its outline and the continent. nil: nothing to show
function world:AreaOf()
    local db, guide = self.db, ns.QuestGuide
    if not (db and db.area and guide and guide.Loops) then return end
    local quest = data:First()
    if quest then return quest, guide:Loops(quest.id) end
end

-- Below the marks of the quests, where the game has its own areas
local function level(view)
    local found
    pcall(function()
        for pin in view.map:EnumeratePinsByTemplate("QuestBlobPinTemplate") do found = world.Number(pin:GetFrameLevel()) or found end
    end)
    return found and math.max(1, math.min(found, view.level)) or view.level
end

local function stripe(n, r, g, b)
    local one = area.ground[n]
    if not one then
        one = area:CreateTexture(nil, "BACKGROUND")
        area.ground[n] = one
    end
    one:SetColorTexture(r, g, b, GROUND)
    return one
end

local function stroke(n, r, g, b)
    local pair = area.lines[n]
    if not pair then
        pair = { area:CreateLine(nil, "BORDER"), area:CreateLine(nil, "ARTWORK") }
        area.lines[n] = pair
        pair[1]:SetColorTexture(0.03, 0.02, 0.02, 1)
        pair[1]:SetThickness(RIM)
        pair[2]:SetThickness(LINE)
    end
    pair[2]:SetColorTexture(r, g, b, 1)
    return pair
end

function world:DrawArea(view)
    local quest, loops = self:AreaOf()
    if not quest and not area then return end
    if not area then
        area = CreateFrame("Frame", nil, self.layer)
        area:SetAllPoints(self.layer)
        area:EnableMouse(false)
        area.ground, area.lines = {}, {}
        area.mark = data:NewIcon(self.layer)
        area.mark:EnableMouse(false) -- the sign of the game below it keeps its tooltip and its click
        self.area = area
    end
    local stripes, strokes = 0, 0
    local r, g, b = self:Color()
    area.mark:Hide()
    if quest then
        area:SetFrameLevel(level(view))
        if loops and area.CreateLine then
            local lines, low, high = {}, nil, nil
            for i, loop in ipairs(loops) do
                local line = {}
                for k, point in ipairs(loop) do
                    local x, y = self:At({ north = point[1], west = point[2], world = loops.world })
                    if not x then
                        line = nil
                        break
                    end
                    line[k] = { x, y }
                    low, high = math.min(low or y, y), math.max(high or y, y)
                end
                lines[#lines + 1] = line
            end
            low, high = math.max(0, low or 0), math.min(view.height, high or 0)
            local step = math.max(ROW, (high - low) / MOST)
            local first, final = math.ceil(low / step), math.floor(high / step)
            for row = first, final do count[row] = 0 end
            for _, line in ipairs(lines) do
                local before = line[#line]
                for _, point in ipairs(line) do
                    local x1, y1, x2, y2 = before[1], before[2], point[1], point[2]
                    if y1 ~= y2 then
                        for row = math.max(first, math.ceil(math.min(y1, y2) / step)), math.min(final, math.ceil(math.max(y1, y2) / step) - 1) do
                            local list = rows[row]
                            if not list then
                                list = {}
                                rows[row] = list
                            end
                            local n, x = count[row] + 1, x1 + (row * step - y1) * (x2 - x1) / (y2 - y1)
                            while n > 1 and list[n - 1] > x do
                                list[n] = list[n - 1]
                                n = n - 1
                            end
                            list[n] = x
                            count[row] = count[row] + 1
                        end
                    end
                    local dx, dy = x2 - x1, y2 - y1
                    local long = math.sqrt(dx * dx + dy * dy)
                    if long > 0 then
                        strokes = strokes + 1
                        local over = 0.3 * LINE / long -- no gap at a bend
                        for _, one in ipairs(stroke(strokes, r, g, b)) do
                            one:SetStartPoint("TOPLEFT", area, x1 - dx * over, -(y1 - dy * over))
                            one:SetEndPoint("TOPLEFT", area, x2 + dx * over, -(y2 + dy * over))
                            one:Show()
                        end
                    end
                    before = point
                end
            end
            for row = first, final do
                for n = 1, count[row] - 1, 2 do
                    local a, c = math.max(0, rows[row][n]), math.min(view.width, rows[row][n + 1])
                    if c > a then
                        stripes = stripes + 1
                        local one = stripe(stripes, r, g, b)
                        one:ClearAllPoints()
                        one:SetPoint("LEFT", area, "TOPLEFT", a, -row * step)
                        one:SetSize(c - a, step)
                        one:Show()
                    end
                end
            end
        end
        -- Where the game has its sign, and as large as that one
        local x, y, size = self:PinOf(quest.id)
        local spot = not x and (quest.game or quest.spot)
        if spot then x, y = self:At(spot) end
        if x and x > 0 and y > 0 and x < view.width and y < view.height then
            area.mark:ClearAllPoints()
            area.mark:SetPoint("CENTER", area, "TOPLEFT", x, -y)
            area.mark:SetFrameLevel(view.level + 1)
            data:Dress(area.mark, quest, true, size or MARK * self.db.scale, r, g, b)
            area.mark:Show()
        end
    end
    for i = stripes + 1, area.stripes or 0 do area.ground[i]:Hide() end
    for i = strokes + 1, area.strokes or 0 do
        area.lines[i][1]:Hide()
        area.lines[i][2]:Hide()
    end
    area.stripes, area.strokes = stripes, strokes
end
