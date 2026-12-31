-- Finds the chat windows of the game or, where it is installed, of the addon Chattynator.
--
--   ns.Chat.Each(fn)       fn(window) for every window. Docked windows of the game take turns: only the visible one.
--   ns.Chat.Box(window)    the region painted on the screen. The window itself also holds tabs, buttons and the edit box.
--   ns.Chat.Other()        whether Chattynator draws the chat
local _, ns = ...

local Chat = {}
ns.Chat = Chat

function Chat.Other() return ChattynatorHyperlinkHandler ~= nil end

function Chat.Box(window)
    return window.background or window.backdrop or window.visuals and window.visuals.backgroundTex
        or window.ScrollingMessagesWrapper or window.Background or window
end

function Chat.Each(fn)
    local host = ChattynatorHyperlinkHandler
    if host then
        for _, child in ipairs({ host:GetChildren() }) do
            if child.ScrollingMessages and child.TabsBar then fn(child) end
        end
        return
    end
    -- The game's own list also has the windows that open for a whisper.
    for _, name in ipairs(CHAT_FRAMES or {}) do
        local window = _G[name]
        if window and window:IsShown() then fn(window) end
    end
end
