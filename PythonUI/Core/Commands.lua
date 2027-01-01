local _, ns = ...
SLASH_PYTHONUI1 = "/pythonui"
SlashCmdList.PYTHONUI = function(message)
    if message:lower():match("^%s*status%s*$") and ns.state then
        local state = ns.state
        local version, build = GetBuildInfo()
        local theme, _, key = ns.Themes:GetActive()
        ns:Report(ns.L.diagnostic:format(
            ns:Readable(version) and version or "?", ns:Readable(build) and build or "?",
            state.class or "?", state.slot or "?", state.config or "?",
            state.totals and table.concat(state.totals, "/") or "?", state.spec,
            ns.slot.override, key, theme.name, ns.Themes:Fallback(), tostring(ns:Pending()),
            state.error or (state.preview and ns.L.staged) or "OK"))
    elseif message:lower():match("^%s*setup%s*$") and ns.started then
        ns.Setup:Open()
    elseif message:lower():match("^%s*welcome%s*$") and ns.started then
        ns.Welcome:Open()
    elseif message:lower():match("^%s*profiles?%s*$") and ns.started then
        ns.ProfileWindow:Open()
    elseif message:lower():match("^%s*book%s*$") and ns.started then
        ns.LegendBook:Toggle()
    elseif message:lower():match("^%s*ranks%s*$") and ns.started then
        ns.OldRanks:Open()
    elseif message:lower():match("^%s*cleanup%s*$") and ns.started then
        ns.QuestCleanup:Open()
    elseif message:lower():match("^%s*gallery%s*$") and ns.started then
        ns.Gallery:Open()
    elseif message:lower():match("^%s*words?%s*$") and ns.started then
        ns.ChatHelp:AskWords()
    elseif message:lower():match("^%s*copy%s*$") and ns.started then
        ns.ChatHelp:CopyChat()
    elseif message:lower():match("^%s*speed%s*$") and ns.started then
        ns.Speed:Toggle()
    elseif message:lower():match("^%s*battle%s*$") and ns.started then
        ns.BattleWindow:NextPreview()
    elseif message:lower():match("^%s*dungeon%s*$") and ns.started then
        ns.DungeonWindow:Example(true)
    elseif message:lower():match("^%s*raidcheck%s*$") and ns.started then
        ns.RaidCheck:Toggle()
    elseif message:lower():match("^%s*leader%s*$") and ns.started then
        ns.LeaderBar:Toggle()
    elseif message:lower():match("^%s*record%s*$") and ns.started then
        ns.BattleRecord:Toggle()
    elseif ns.category then
        ns:OpenSettings(ns.category)
    else
        ns:Report(ns.L.unavailable)
    end
end
