requirement = {}

requirement.parameters = function(pathOrParam, Param)
    if Param then
        local cfg = root.assetJson(pathOrParam)
        return cfg[Param]
    else
        return config.getParameter(pathOrParam)
    end
end

requirement.hasQuest = function(quests)
    if type(quests) == "string" then
        return player.hasQuest(quests)
    else
        for _, questId in pairs(quests) do 
            if not player.hasQuest(questId) then
                return false
            end
        end
    end
    return true
end

requirement.hasCompletedQuest = function(quests)
    if type(quests) == "string" then
        return player.hasCompletedQuest(quests)
    else
        for _, questId in pairs(quests) do 
            if not player.hasCompletedQuest(questId) then
                return false
            end
        end
    end
    return true
end

requirement.hasCompletedIntro = function()
    return player.introComplete()
end
