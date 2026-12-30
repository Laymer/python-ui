-- The whole settings menu: every part of the addon with its real options, in its group and below its headings.
local c, ns = ...
local function noop() end

-- The files of the art make frames when they are loaded. Here only what they register counts.
local any = {}
local function same() return any end
setmetatable(any, { __index=same, __call=same, __add=same, __sub=same, __mul=same, __div=same, __unm=same, __concat=function() return "" end })
local inside = setmetatable({}, { __index=function(_, key)
    if key == "Components" then return { Register=function(_, part)
        for _, name in ipairs({ "OnInitialize", "ApplyTheme", "SetScale", "SetEnabled" }) do part[name] = noop end
        assert(ns.Components:Register(part), part.id)
        return true
    end } end
    return ns[key] or any
end })
local world = setmetatable({}, { __index=function(_, key) if _G[key] == nil then return any end return _G[key] end })
local list = assert(io.open("PythonUI/Skins/Skins.xml")) local xml = list:read("*a") list:close()
for file in xml:gmatch('Script file="([^"]+)"') do
    local code = assert(io.open("PythonUI/Skins/" .. file)) local text = code:read("*a") code:close()
    if file == "Plaque.lua" or text:find("Components:Register", 1, true) then
        setfenv(assert(loadstring(text, "@" .. file)), world)("PythonUI", inside)
    end
end
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
local pages, controls = c.pages, c.controls

local grouped = {}
for _, info in ipairs(ns.Menu.GROUPS) do for _, id in ipairs(info) do assert(not grouped[id], id) grouped[id] = true end end
for _, entry in ipairs(ns.Components.ordered) do assert(grouped[entry.component.id], entry.component.id .. " is in no group") end
for _, info in ipairs(ns.Menu.GROUPS) do
    assert(ns.L.menuGroups[info.key])
    for _, id in ipairs(info) do assert(ns.Components.byID[id], id) end
end
for id, sections in pairs(ns.Menu.PAGES) do
    for _, section in ipairs(sections) do
        assert(ns.L.menuHeads[section[1]])
        for i = 2, #section do assert(ns.Components.byID[id].keys[section[i]], id .. " " .. section[i]) end
    end
end
-- An option that needs another one stands below it and is gray while that one is off.
for id, needs in pairs(ns.Menu.NEEDS) do
    for key, other in pairs(needs) do
        local above, found
        for _, page in ipairs(pages) do
            for _, row in ipairs(page.rows) do
                local own = row.data.setting and row.data.setting.id
                if own == "PythonUI_" .. id .. "_" .. other then above = row end
                if own == "PythonUI_" .. id .. "_" .. key then found = row end
            end
        end
        assert(found and found.above == above, id .. " " .. key)
        local entry = ns.Components.byID[id]
        assert(found.check() == entry.db[other])
    end
end
-- The switch in the list of the group is the same as the one on the page.
controls.PythonUI_SWITCH_actionBars.set(false) assert(controls.PythonUI_actionBars_enabled.get() == false)
controls.PythonUI_actionBars_enabled.set(true) assert(controls.PythonUI_SWITCH_actionBars.get() == true)

-- The game cuts labels off: 29 letters in a page, 22 in the list on the left. Short ones keep the whole sentence.
for _, page in ipairs(pages) do assert(#page.name <= 22 or page == pages[1], page.name) end
for id, control in pairs(controls) do assert(#control.name <= 29, id .. ": " .. control.name) end
for id, labels in pairs(ns.Menu.SHORT) do
    for key, short in pairs(labels) do
        assert(ns.Components.byID[id].keys[key], id .. " " .. key)
        for _, page in ipairs(pages) do
            for _, row in ipairs(page.rows) do
                local own = row.data.setting
                if own and own.id == "PythonUI_" .. id .. "_" .. key then
                    local whole = ns.Components.byID[id].keys[key].label
                    assert(own.name == short and row.data.tooltip:find(whole, 1, true) == 1 and row.tags[1] == whole)
                end
            end
        end
    end
end

-- Pages stay short, and no heading stands above nothing.
for _, page in ipairs(pages) do
    assert(#page.rows <= 28, page.name)
    for i, row in ipairs(page.rows) do
        local following = page.rows[i + 1]
        local function title(r) return not r.data.setting and not r.data.buttonClick end
        if title(row) then assert(following and not title(following), page.name .. ": " .. tostring(row.data.name)) end
    end
end
-- The menu as text, for reading: MENU=1
if os.getenv("MENU") then
do local n=0
for _, page in ipairs(pages) do if not page.category.redirectCategory then
 print("MENU", (page.parent and (page.parent.parent and "    " or "  ") or "")..page.name)
 for _, row in ipairs(page.rows) do local s=row.data.setting
  local label = row.data.name
  if s then local id,k = s.id:match("PythonUI_(%w+)_(%w+)$") if id == "SWITCH" then id, k = k, "group" end; local e = id and ns.Components.byID[id]; label = k=="group" and ("[x] "..e.component.title.."  <"..tostring(row.data.buttonText)..">") or e and ((row.above and "   > " or "")..s.name) or s.name
  elseif row.data.buttonClick then label = row.data.name.."  <"..tostring(row.data.buttonText)..">" else label="== "..label end
  print("MENU", "          "..tostring(label)) end end end end
end
