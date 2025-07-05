-- Crafting System that allow the player to do other thing while the items craft themselves
crafting = {}
local craftingStorage = {
    curRecipe = {
        --[[
            -- Template
            {
                time = 1,
                duration = 1,

                currencyInputs = {},
                input = {},
                output = {},

                progress = 0
            }
        ]]
    }
}
local maxNumberOfActiveCraft = 1
function crafting.init()
    message.setHandler("ArlmUI_Crafting_Add", function(_, isLocal, recipe)
        if not isLocal then return end
        crafting.addCraft(recipe)
    end)
    message.setHandler("ArlmUI_Crafting_Remove", function(_, isLocal, recipe)
        if not isLocal then return end
        crafting.removeCraft(recipe)
    end)
    local playerSave = player.getProperty("ArlmUI_Crafting")
    if not playerSave then playerSave = {} end
    craftingStorage.curRecipe = playerSave.curRecipe or {}
end

function crafting.update(dt)
    local craftUpdated = 0
    local hasRecipe = false
    for id, recipe in pairs(craftingStorage.curRecipe or {}) do 
        hasRecipe = true
        craftUpdated = craftUpdated + 1
        if recipe.progress < 1 then
            recipe.progress = recipe.progress + (dt / recipe.duration)
        else
            if recipe.output[1] then
                for _, item in pairs(recipe.output or {}) do 
                    player.giveItem(item)
                end
            elseif recipe.output then
                player.giveItem(recipe.output)
            end
            recipe.time = recipe.time - 1
        end

        if craftUpdated >= maxNumberOfActiveCraft then 
            break
        end
    end
    craftUpdated = 0
    for id, recipe in pairs(craftingStorage.curRecipe or {}) do
        if recipe.time <= 0 then craftingStorage.curRecipe[id] = nil end
        if craftUpdated >= maxNumberOfActiveCraft then 
            break
        end
    end

    if hasRecipe then
        
    end
end

function crafting.uninit()
    local playerSave = player.getProperty("ArlmUI_Crafting") or {}
    playerSave.curRecipe = craftingStorage.curRecipe
    player.setProperty("ArlmUI_Crafting", playerSave)
end

function crafting.addCraft(recipe)
    local identifier = ""
    identifier = identifier..sb.printJson(recipe.input)
    identifier = identifier..sb.printJson(recipe.currencyInputs)
    identifier = identifier..sb.printJson(recipe.output)
    recipe.progress = 0
    if craftingStorage.curRecipe[identifier] then
        recipe.progress = craftingStorage.curRecipe[identifier].progress + recipe.progress
        recipe.time = craftingStorage.curRecipe[identifier].time + recipe.time
    end

    for i = 1, recipe.time do
        for _, item in pairs(recipe.input or {}) do
            player.consumeItem(item, false, recipe.matchInputParameters)
        end
        for name, amount in pairs(recipe.currencyInputs or {}) do
            player.consumeCurrency(name, amount)
        end
    end

    craftingStorage.curRecipe[identifier] = recipe
end

function crafting.removeCraft(recipe, amount, all)
    local identifier = ""
    identifier = identifier..sb.printJson(recipe.input)
    identifier = identifier..sb.printJson(recipe.currencyInputs)
    identifier = identifier..sb.printJson(recipe.output)

    if craftingStorage.curRecipe[identifier] then
        if all then
            for i = 1, craftingStorage.curRecipe[identifier].time do 
                for _, item in pairs(recipe.input or {}) do
                    player.giveItem(item)
                end
                for name, amount in pairs(recipe.currencyInputs or {}) do
                    player.addCurrency(name, amount)
                end
            end
            craftingStorage.curRecipe[identifier] = nil
        else
            for i = 1, amount do 
                for _, item in pairs(recipe.input or {}) do
                    player.giveItem(item)
                end
                for name, amount in pairs(recipe.currencyInputs or {}) do
                    player.addCurrency(name, amount)
                end
                craftingStorage.curRecipe[identifier].time = craftingStorage.curRecipe[identifier].time - 1
            end
            if craftingStorage.curRecipe[identifier].time <= 0 then
                craftingStorage.curRecipe[identifier] = nil
            end
        end
    end
end

function init()
    crafting.init()

end

function update(dt)
    crafting.update(dt)

end

function uninit()
    crafting.uninit()

end