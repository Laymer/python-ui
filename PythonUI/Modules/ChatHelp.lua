-- Component "chatHelp": small helpers in the chat, for the game's own chat and for Chattynator.
--   Both: my name and words of the player stand out, the same line again and again shows once, and after a fight a
--   note tells who has whispered.
--   The game's own chat only, because Chattynator has these: tooltips for links under the mouse, web links to copy,
--   fast scrolling with Shift and Ctrl, and a window with the chat to copy.
--
-- Both chats send every message through the filters of the game. A message that the game keeps secret never
-- comes here, and in battlegrounds and arenas nothing is read at all. Nothing is ever sent.
--
--   ns.character.chatWords = "word, two words"
local _, ns = ...
local L = ns.L

local Help = {
    id = "chatHelp", title = "Chat Helpers",
    defaults = { enabled = true, scale = 1, name = true, words = true, sound = true, repeats = true, whispers = true,
        hover = true, web = true, wheel = true },
    options = {
        { type = "toggle", key = "name", label = "Highlight my name in messages" },
        { type = "toggle", key = "words", label = "Highlight my words in messages",
            tooltip = "For example LFM or the name of a dungeon. Set them with the button below or with /pythonui words." },
        { type = "toggle", key = "sound", label = "Sound for my name and my words", tooltip = "At most every ten seconds, and not in a fight." },
        { type = "toggle", key = "repeats", label = "Hide repeated messages in channels",
            tooltip = "The same line from the same player within two minutes shows only once. Only in channels and yells." },
        { type = "toggle", key = "whispers", label = "After a fight: who whispered to me", tooltip = "Whoever you have answered already is not in it." },
        { type = "toggle", key = "hover", label = "Show items and spells under the mouse", tooltip = "For links in the game's own chat. Chattynator does this by itself." },
        { type = "toggle", key = "web", label = "Click web links to copy them", tooltip = "In the game's own chat. Chattynator does this by itself." },
        { type = "toggle", key = "wheel", label = "Fast scrolling with Shift and Ctrl",
            tooltip = "In the game's own chat. Shift and the wheel go to the start or the end, Ctrl and the wheel go five times as far." },
    },
}
ns.ChatHelp = Help

local AGAIN = 120            -- seconds in which the same line counts as repeated
local QUIET = 10             -- seconds between two sounds
local KEEP = 300             -- lines that are remembered before the old ones are cleared
local MOST, SHORTEST = 20, 2 -- words of the player, and letters in one
local NAMES = 5              -- in one note
local FAST = 4               -- more steps of the wheel
local WAIT = 1               -- seconds after a fight
local MARK = "|cffffd84d%s|r"
local LINK = "|cff6fc3ff|Haddon:PythonUI:web:%s|h[%s]|h|r"
local ICON = "Interface\\Icons\\INV_Letter_15"
local TIPS = { item = true, spell = true, enchant = true, quest = true, achievement = true, currency = true }
local CHANNELS = { CHAT_MSG_CHANNEL = true, CHAT_MSG_YELL = true }
local EVENTS = { "SAY", "YELL", "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "CHANNEL", "WHISPER" }

local db
local enabled = false
local me
local words, longest = {}, {}    -- in the order of the player, and the longest first
local lines, lineCount = {}, 0   -- line id -> { source, hidden, text }: every window asks for the same line
local said = {}                  -- sender and text -> when it was shown
local lastSound
local missed, order = {}, {}     -- who has whispered in this fight
local note
local hooked = {}

local function read(fn, ...)
    if not fn then return end
    local value = fn(...)
    if ns:Readable(value) then return value end
end

local function away()
    local _, kind = IsInInstance()
    return not ns:Readable(kind) or kind == "pvp" or kind == "arena"
end

---------------------------------------------------------------------------
-- Words
---------------------------------------------------------------------------

function Help:Split(text)
    local list, known = {}, {}
    for word in (text or ""):gmatch("[^,;\n]+") do
        word = word:gsub("|", ""):match("^%s*(.-)%s*$"):lower()
        if #word >= SHORTEST and not known[word] and #list < MOST then
            known[word] = true
            list[#list + 1] = word
        end
    end
    return list
end

function Help:ReadWords()
    local saved = ns.character and ns.character.chatWords
    words, longest = self:Split(type(saved) == "string" and saved or ""), {}
    -- "Scarlet Monastery" before "Scarlet": else the short one would take its place.
    for i, word in ipairs(words) do longest[i] = word end
    table.sort(longest, function(a, b)
        if #a ~= #b then return #a > #b end
        return a < b
    end)
end

function Help:AskWords()
    self:ReadWords()
    ns.ChatText:Ask(L.chatWords, L.chatWordsNote, table.concat(words, ", "), function(text)
        if not ns.character then return end
        ns.character.chatWords = table.concat(Help:Split(text), ", ")
        Help:ReadWords()
        ns:Report(#words > 0 and L.chatWordsSet:format(table.concat(words, ", ")) or L.chatWordsNone)
    end)
end

-- Letters of other languages are bytes from 128 on.
local function letter(byte) return byte ~= nil and (byte >= 128 or string.char(byte):find("%w") ~= nil) end

-- The first place where this word stands alone
local function whole(low, word, start)
    while true do
        local from, to = low:find(word, start, true)
        if not from then return end
        if not letter(from > 1 and low:byte(from - 1) or nil) and not letter(low:byte(to + 1)) then return from, to end
        start = from + 1
    end
end

local function markPiece(piece, list)
    local low, at, out, found = piece:lower(), 1, {}, false
    while true do
        local from, to
        for _, word in ipairs(list) do
            local a, b = whole(low, word, at)
            if a and (not from or a < from) then from, to = a, b end
        end
        if not from then break end
        out[#out + 1] = piece:sub(at, from - 1)
        out[#out + 1] = MARK:format(piece:sub(from, to))
        at, found = to + 1, true
    end
    out[#out + 1] = piece:sub(at)
    return table.concat(out), found
end

-- fn(piece) for the plain parts. Links, pictures, colors and hidden names stay as they are.
local ENDS = { H = "|h.-|h", c = "|r", T = "|t", A = "|a", K = "|k" }
local function plain(text, fn)
    local out, at = {}, 1
    while at <= #text do
        local bar = text:find("|", at, true) or #text + 1
        if bar > at then out[#out + 1] = fn(text:sub(at, bar - 1)) end
        if bar > #text then break end
        local mark = ENDS[text:sub(bar + 1, bar + 1)]
        local stop = bar + 1
        if mark then stop = select(2, text:find(mark, bar + 2)) or #text end
        out[#out + 1] = text:sub(bar, stop)
        at = stop + 1
    end
    return table.concat(out)
end

-- text, and whether something was found
function Help:Mark(text)
    local list = {}
    if db.name and me then list[1] = me:lower() end
    if db.words then for _, word in ipairs(longest) do list[#list + 1] = word end end
    if #list == 0 then return text, false end
    local any = false
    local marked = plain(text, function(piece)
        local result, found = markPiece(piece, list)
        any = any or found
        return result
    end)
    return marked, any
end

local function address(word)
    local lead, link = word:match("^([%(<\"']*)(https?://%w%S+)$")
    if not link then lead, link = word:match("^([%(<\"']*)(www%.%w%S*%.%a%S*)$") end
    if not link then return end
    local tail = link:match("[%.,;!%?%)>\"']+$") or ""
    link = link:sub(1, #link - #tail)
    return lead .. LINK:format(link, link) .. tail
end

function Help:Links(text)
    return plain(text, function(piece) return (piece:gsub("%S+", address)) end)
end

---------------------------------------------------------------------------
-- Messages
---------------------------------------------------------------------------

local function ping()
    local now = GetTime()
    if lastSound and now - lastSound < QUIET or InCombatLockdown() then return end
    lastSound = now
    if PlaySound and SOUNDKIT and SOUNDKIT.TELL_MESSAGE then PlaySound(SOUNDKIT.TELL_MESSAGE) end
end

local function forget()
    lines, lineCount = {}, 0
    local now = GetTime()
    for key, at in pairs(said) do if now - at > AGAIN then said[key] = nil end end
end

-- hidden, text. once: the line has a number, so a second window with it is no repetition.
function Help:Look(event, text, sender, guid, once)
    local own = guid ~= nil and guid ~= "" and guid == read(UnitGUID, "player")
    if once and db.repeats and CHANNELS[event] and not own then
        local key = tostring(sender) .. "\n" .. text:lower():gsub("%s+", " ")
        local now = GetTime()
        if said[key] and now - said[key] < AGAIN then return true end
        said[key] = now
    end
    local result = text
    if db.web and not ns.Chat.Other() then result = self:Links(result) end
    if not own then
        local found
        result, found = self:Mark(result)
        -- A whisper has a sound of its own.
        if found and db.sound and event ~= "CHAT_MSG_WHISPER" then ping() end
    end
    return false, result
end

local function filter(_, event, text, sender, ...)
    if not enabled or not ns:Readable(text) or type(text) ~= "string" or not ns:Readable(sender) or away() then return false end
    local id, guid = select(9, ...), select(10, ...) -- lineID, senderGUID
    local counted = ns:Readable(id) and type(id) == "number" and id > 0
    if not ns:Readable(guid) then guid = nil end
    local known = counted and lines[id]
    if not known or known.source ~= text then
        local hidden, result = false, text
        -- A mistake here must never cost the player a message.
        ns:Try("chatHelp", function() hidden, result = Help:Look(event, text, sender, guid, counted) end)
        known = { source = text, hidden = hidden, text = result or text }
        if counted then
            if lineCount >= KEEP then forget() end
            lines[id], lineCount = known, lineCount + 1
        end
    end
    if known.hidden then return true end
    if known.text == text then return false end
    return false, known.text, sender, ...
end

---------------------------------------------------------------------------
-- Whispers in a fight
---------------------------------------------------------------------------

local function whisper(name)
    if not db.whispers or not InCombatLockdown() or away() or not ns:Readable(name) or type(name) ~= "string" or name == "" then return end
    if not missed[name] then order[#order + 1] = name end
    missed[name] = (missed[name] or 0) + 1
end

local function answered(name)
    if ns:Readable(name) and name then missed[name] = nil end
end

function Help:After()
    if not enabled or InCombatLockdown() then return end -- the next fight adds to it
    local list, more = {}, 0
    for _, name in ipairs(order) do
        local count = missed[name]
        if count then
            missed[name] = nil
            if #list < NAMES then
                local short = Ambiguate and not name:find("|", 1, true) and Ambiguate(name, "none") or name
                list[#list + 1] = count > 1 and L.chatTimes:format(short, count) or short
            else
                more = more + 1
            end
        end
    end
    missed, order = {}, {}
    if #list == 0 then return end
    if more > 0 then list[#list + 1] = L.chatMore:format(more) end
    note = ns.Notice:Show(L.chatMissed, table.concat(list, "\n"), { ICON })
end

---------------------------------------------------------------------------
-- The game's own chat
---------------------------------------------------------------------------

local tip = false
local function enter(_, window, link)
    if not enabled or not db.hover or ns.Chat.Other() then return end
    if not ns:Readable(link) or type(link) ~= "string" or not TIPS[link:match("^(%a+):") or ""] then return end
    GameTooltip:SetOwner(window, "ANCHOR_CURSOR_RIGHT")
    tip = true
    if pcall(GameTooltip.SetHyperlink, GameTooltip, link) then GameTooltip:Show() else GameTooltip:Hide() end
end

local function leave()
    if tip then GameTooltip:Hide() end
    tip = false
end

local function click(_, link)
    if not ns:Readable(link) or type(link) ~= "string" then return end
    local web = link:match("^addon:PythonUI:web:(.+)$")
    if web then ns.ChatText:Copy(L.chatWeb, web) end
end

-- After the game has scrolled one step.
local function wheel(window, way)
    if not enabled or not db.wheel then return end
    if IsShiftKeyDown() then
        if way > 0 then window:ScrollToTop() else window:ScrollToBottom() end
    elseif IsControlKeyDown() then
        for _ = 1, FAST do
            if way > 0 then window:ScrollUp() else window:ScrollDown() end
        end
    end
end

local function hookWindows()
    if ns.Chat.Other() then return end
    for _, name in ipairs(CHAT_FRAMES or {}) do
        local window = _G[name]
        if window and not hooked[window] then
            hooked[window] = true
            window:HookScript("OnMouseWheel", wheel)
        end
    end
end

-- Without pictures, links and colors: only what is to be read.
function Help:Clean(text)
    return (text:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", ""))
end

function Help:CopyChat()
    if ns.Chat.Other() then return ns:Report(L.chatCopyOther) end
    if away() then return ns:Report(L.chatCopyAway) end
    local window = SELECTED_DOCK_FRAME or DEFAULT_CHAT_FRAME
    local list = {}
    for i = 1, window and window.GetNumMessages and window:GetNumMessages() or 0 do
        local text = window:GetMessageInfo(i)
        if ns:Readable(text) and type(text) == "string" then list[#list + 1] = self:Clean(text) end
    end
    if #list == 0 then return ns:Report(L.chatCopyNone) end
    ns.ChatText:Copy(L.chatCopy, table.concat(list, "\n") .. "\n")
end

Help.actions = {
    { title = L.chatWords, label = L.chatWordsChange, run = function() Help:AskWords() end },
    { title = L.chatCopy, label = L.open, run = function() Help:CopyChat() end },
}

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local frame
local function start()
    if frame then return end
    frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event, _, name)
        if not enabled then return end
        if event == "PLAYER_REGEN_ENABLED" then
            if #order > 0 then C_Timer.After(WAIT, function() ns:Try("chatHelp", Help.After, Help) end) end
        elseif event == "UPDATE_CHAT_WINDOWS" then
            hookWindows()
        elseif event:find("INFORM", 1, true) then
            answered(name)
        else
            whisper(name)
        end
    end)
    for _, event in ipairs({ "PLAYER_REGEN_ENABLED", "UPDATE_CHAT_WINDOWS", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
        "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM" }) do
        frame:RegisterEvent(event)
    end
    local add = ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter or ChatFrame_AddMessageEventFilter
    if add then
        for _, name in ipairs(EVENTS) do add("CHAT_MSG_" .. name, filter) end
    end
    if EventRegistry then
        EventRegistry:RegisterCallback("ChatFrame.OnHyperlinkEnter", enter, Help)
        EventRegistry:RegisterCallback("ChatFrame.OnHyperlinkLeave", leave, Help)
        EventRegistry:RegisterCallback("SetItemRef", click, Help)
    end
end

function Help:OnInitialize(saved) db = saved end

function Help:SetScale() end -- text in the chat has its own size

function Help:SetEnabled(on)
    enabled = on and true or false
    if enabled then
        me = read(UnitName, "player")
        self:ReadWords()
        start()
        hookWindows()
    else
        missed, order = {}, {}
        if note then ns.Notice:Hide(note) end
        note = nil
    end
end

function Help:ApplyTheme() end

ns.Components:Register(Help)
