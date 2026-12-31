-- The languages. Core/Locales/<language>.lua holds ns.Words: { [English text] = the text in that language }, only for
-- the language of the game. What is not in it stays English, so a new text never needs a translation to work.
-- ns.Say(text) is the text in the language of the game.
local _, ns = ...
local words = ns.Words
ns.Words = nil

function ns.Say(text) return words and words[text] or text end

-- Every text in a table, at any depth. The keys stay.
function ns.SayAll(list)
    if not words then return list end
    for key, value in pairs(list) do
        if type(value) == "string" then
            list[key] = words[value] or value
        elseif type(value) == "table" then
            ns.SayAll(value)
        end
    end
    return list
end

-- The texts of a component for the settings: title, options with their choices, buttons
function ns.SayComponent(component)
    if not words then return end
    component.title = ns.Say(component.title)
    for _, option in ipairs(component.options or {}) do
        option.label, option.tooltip = ns.Say(option.label), option.tooltip and ns.Say(option.tooltip)
        local choices = option.choices or option.values
        for _, choice in ipairs(type(choices) == "table" and choices or {}) do choice.label = ns.Say(choice.label) end
    end
    for _, action in ipairs(component.actions or {}) do action.title, action.label = ns.Say(action.title), ns.Say(action.label) end
end

ns.SayAll(ns.L)
