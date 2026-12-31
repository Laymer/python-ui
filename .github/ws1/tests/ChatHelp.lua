-- Chat helpers: marked words, repeated lines, whispers in a fight, web links and the copy window.
local c, ns = ...
local names = { "ChatFrameUtil", "EventRegistry", "IsInInstance", "InCombatLockdown", "GetTime", "UnitGUID", "UnitName", "PlaySound", "SOUNDKIT", "CHAT_FRAMES",
    "ChatFrame1", "ChattynatorHyperlinkHandler", "GameTooltip", "IsShiftKeyDown", "IsControlKeyDown", "Ambiguate", "SELECTED_DOCK_FRAME", "issecretvalue", "print" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
local filters, calls, place, combat, time, sounds, printed = {}, {}, "none", false, 1000, 0, {}
ChatFrameUtil = { AddMessageEventFilter = function(event, fn) assert(not filters[event]) filters[event] = fn end }
EventRegistry = { RegisterCallback = function(_, event, fn, owner) calls[event] = function(...) return fn(owner, ...) end end }
IsInInstance = function() return place ~= "none", place end
InCombatLockdown = function() return combat end
GetTime = function() return time end
UnitGUID = function() return "me" end
UnitName = function() return "Ann" end
PlaySound = function() sounds = sounds + 1 end
SOUNDKIT = { TELL_MESSAGE = 1 }
Ambiguate = function(name) return (name:gsub("%-.*", "")) end
local shift, ctrl, moved = false, false, {}
IsShiftKeyDown = function() return shift end
IsControlKeyDown = function() return ctrl end
local lines = {}
ChatFrame1 = { HookScript = function(self, _, fn) assert(not self.wheel) self.wheel = fn end, IsShown = function() return true end,
    GetNumMessages = function() return #lines end, GetMessageInfo = function(_, i) return lines[i] end }
for _, name in ipairs({ "ScrollToTop", "ScrollToBottom", "ScrollUp", "ScrollDown" }) do ChatFrame1[name] = function() moved[#moved + 1] = name end end
CHAT_FRAMES, SELECTED_DOCK_FRAME, ChattynatorHyperlinkHandler = { "ChatFrame1" }, ChatFrame1, nil
local tip = {}
GameTooltip = { SetOwner = function() end, SetHyperlink = function(_, link) tip.link = link end, Show = function() tip.shown = true end, Hide = function() tip.shown = false end }
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local H, L = ns.ChatHelp, ns.L
for _, option in ipairs(H.options) do assert(H.defaults[option.key] ~= nil, option.key) end
for event in pairs(filters) do assert(not event:find("INSTANCE") and not event:find("BATTLEGROUND") and not event:find("SYSTEM") and not event:find("COMBAT")) end
local function set(key, value) ns.Components:Set("chatHelp", key, value) c:flush() end
local id = 0
-- The arguments as the game sends them. Returns hidden, text.
local function say(event, text, sender, guid, number)
    id = number or id + 1
    local result = { filters["CHAT_MSG_" .. event]({}, "CHAT_MSG_" .. event, text, sender or "Bob", "", "4. Trade", "", "", 0, 4, "Trade", 0, id, guid or "bob", 0, false) }
    if not result[1] and result[2] then
        assert(#result == 15 and result[3] == (sender or "Bob") and result[12] == id and result[13] == (guid or "bob") and result[15] == false)
    end
    return result[1], result[2] or text
end
local Y = "|cffffd84d"
local function text(...) local hidden, t = say(...) assert(hidden == false) return t end

-- My name: whole words, any case, never inside of links or colors
assert(text("GUILD", "hello Ann!") == "hello " .. Y .. "Ann|r!" and sounds == 1)
assert(text("GUILD", "ann, ANN") == Y .. "ann|r, " .. Y .. "ANN|r" and sounds == 1) -- not twice in ten seconds
time = 1020
assert(text("GUILD", "Annette, Hann, Ann\195\169, x_Ann") == "Annette, Hann, Ann\195\169, x_" .. Y .. "Ann|r")
local link = "|cff1eff00|Hitem:1::Ann:|h[Ring of Ann]|h|r"
assert(text("GUILD", link) == link and text("GUILD", "|Hplayer:Ann|h[Ann]|h |TAnn:0|t |KAnn|k") == "|Hplayer:Ann|h[Ann]|h |TAnn:0|t |KAnn|k")
assert(text("GUILD", "Ann " .. link .. " Ann") == Y .. "Ann|r " .. link .. " " .. Y .. "Ann|r")
assert(text("GUILD", "a || Ann") == "a || " .. Y .. "Ann|r" and text("GUILD", "broken |Hx Ann") == "broken |Hx Ann" and text("GUILD", "end |") == "end |")
assert(text("GUILD", "Ann here", "Ann", "me") == "Ann here") -- my own message
assert(text("GUILD", "50% of Ann") == "50% of " .. Y .. "Ann|r")
local before = sounds time = 1100
assert(text("WHISPER", "Ann?") == Y .. "Ann|r?" and sounds == before)
combat = true text("GUILD", "Ann") assert(sounds == before) combat = false

-- My words
assert(#H:Split(" LFM ,lfm, a, Scarlet Monastery;Scarlet\n|cffred") == 4)
local many = {} for i = 1, 40 do many[i] = "word" .. i end assert(#H:Split(table.concat(many, ",")) == 20)
local ask = ns.ChatText.Ask
print = function(...) printed[#printed + 1] = table.concat({ ... }, " ") end
ns.ChatText.Ask = function(_, _, _, old, save) assert(old == "") save("Scarlet, LFM, Scarlet Monastery, (dps)") end
H:AskWords()
assert(ns.character.chatWords == "scarlet, lfm, scarlet monastery, (dps)" and #printed == 1)
assert(text("CHANNEL", "LFM Scarlet Monastery need (dps)") == Y .. "LFM|r " .. Y .. "Scarlet Monastery|r need " .. Y .. "(dps)|r")
set("words", false) assert(text("SAY", "LFM Ann") == "LFM " .. Y .. "Ann|r") set("words", true)
set("name", false) assert(text("SAY", "LFM Ann") == Y .. "LFM|r Ann") set("name", true)
ns.ChatText.Ask = function(_, _, _, old, save) assert(old == "scarlet, lfm, scarlet monastery, (dps)") save(" ") end
H:AskWords() assert(ns.character.chatWords == "" and text("SAY", "LFM") == "LFM")

-- The same line again: hidden, but shown in every window, and only in channels and yells
assert(text("CHANNEL", "WTS sword", "Eve", "eve", 900) and text("CHANNEL", "WTS sword", "Eve", "eve", 900))
assert(say("CHANNEL", "wts  sword", "Eve", "eve") == true)
assert(text("CHANNEL", "WTS sword", "Joe", "joe") and text("GUILD", "hi", "Eve", "eve") and text("GUILD", "hi", "Eve", "eve"))
assert(text("CHANNEL", "mine", "Ann", "me") and text("CHANNEL", "mine", "Ann", "me"))
assert(text("CHANNEL", "no number", "Eve", "eve", 0) and text("CHANNEL", "no number", "Eve", "eve", 0))
time = time + 121 assert(text("CHANNEL", "WTS sword", "Eve", "eve"))
set("repeats", false) assert(text("CHANNEL", "WTS sword", "Eve", "eve")) set("repeats", true)
for i = 1, 700 do say("CHANNEL", "line " .. i, "Eve", "eve", 5000 + i) end

-- Web links, only in the game's own chat
local function web(a) return "|cff6fc3ff|Haddon:PythonUI:web:" .. a .. "|h[" .. a .. "]|h|r" end
assert(text("SAY", "see https://a.example/b?c=1, ok") == "see " .. web("https://a.example/b?c=1") .. ", ok")
assert(text("SAY", "(www.a.example)") == "(" .. web("www.a.example") .. ")")
assert(text("SAY", "http is not www. or a.b") == "http is not www. or a.b")
assert(text("SAY", "https://ann.example Ann") == web("https://ann.example") .. " " .. Y .. "Ann|r")
ChattynatorHyperlinkHandler = {} assert(text("SAY", "https://a.example") == "https://a.example") ChattynatorHyperlinkHandler = nil
local copied
local copy = ns.ChatText.Copy
ns.ChatText.Copy = function(_, _, what) copied = what end
calls.SetItemRef("addon:PythonUI:web:https://a.example/x:1") assert(copied == "https://a.example/x:1")
copied = nil calls.SetItemRef("addon:Other:web:x") calls.SetItemRef("item:1") assert(copied == nil)

-- The mouse
calls["ChatFrame.OnHyperlinkEnter"](ChatFrame1, "item:19019", "x") assert(tip.link == "item:19019" and tip.shown)
calls["ChatFrame.OnHyperlinkLeave"]() assert(not tip.shown)
calls["ChatFrame.OnHyperlinkEnter"](ChatFrame1, "player:Bob", "x") assert(tip.link == "item:19019" and not tip.shown)
ChatFrame1.wheel(ChatFrame1, 1) assert(#moved == 0)
shift = true ChatFrame1.wheel(ChatFrame1, 1) ChatFrame1.wheel(ChatFrame1, -1) shift = false
ctrl = true ChatFrame1.wheel(ChatFrame1, -1) ctrl = false
assert(table.concat(moved, " ") == "ScrollToTop ScrollToBottom ScrollDown ScrollDown ScrollDown ScrollDown")

-- Copying the chat
H:CopyChat() assert(copied == nil and #printed == 3)
lines = { "|cffffffff[|Hplayer:Bob|h[Bob]|h|r]: hi |TInterface\\x:0|t", "two" }
H:CopyChat() assert(copied == "[[Bob]]: hi \ntwo\n", copied) copied = nil
place = "pvp" H:CopyChat() assert(copied == nil)

-- Nothing is read in battlegrounds and arenas
assert(say("GUILD", "Ann") == false and text("GUILD", "Ann") == "Ann")
place = "none"
-- Nor what the game keeps secret
issecretvalue = function(v) return v == "hidden Ann" end
assert(text("GUILD", "hidden Ann") == "hidden Ann") issecretvalue = kept.issecretvalue

-- Whispers in a fight
local frame
for _, f in ipairs(c.made) do if (f.watched or {}).CHAT_MSG_WHISPER then frame = f end end
local shown, notice = nil, ns.Notice
ns.Notice = { Show = function(_, title, t) shown = t return {} end, Hide = function() end }
local function on(event, name) frame.scripts.OnEvent(frame, event, "text", name) end
local function pump() local due = c.timers c.timers = {} for _, t in ipairs(due) do t[2]() end end
on("CHAT_MSG_WHISPER", "Bob-Realm") on("PLAYER_REGEN_ENABLED") pump() assert(not shown)
combat = true
on("CHAT_MSG_WHISPER", "Bob-Realm") on("CHAT_MSG_WHISPER", "Eve-Realm") on("CHAT_MSG_WHISPER", "Bob-Realm") on("CHAT_MSG_WHISPER", "Joe-Realm")
on("CHAT_MSG_WHISPER_INFORM", "Joe-Realm")
combat = false on("PLAYER_REGEN_ENABLED") pump() assert(shown == "Bob (2)\nEve", shown)
shown = nil on("PLAYER_REGEN_ENABLED") pump() assert(not shown)
combat = true for i = 1, 7 do on("CHAT_MSG_WHISPER", "P" .. i) end
combat = false on("PLAYER_REGEN_ENABLED") combat = true pump() assert(not shown) -- the next fight has begun
combat = false on("PLAYER_REGEN_ENABLED") pump() assert(shown == "P1\nP2\nP3\nP4\nP5\n" .. L.chatMore:format(2), shown)
set("whispers", false) shown = nil combat = true on("CHAT_MSG_WHISPER", "Bob") combat = false on("PLAYER_REGEN_ENABLED") pump() assert(not shown)

-- Off: every message passes as it is
set("enabled", false)
assert(text("GUILD", "Ann https://a.example") == "Ann https://a.example")
ns.Notice, ns.ChatText.Ask, ns.ChatText.Copy = notice, ask, copy
for _, name in ipairs(names) do _G[name] = kept[name] end
