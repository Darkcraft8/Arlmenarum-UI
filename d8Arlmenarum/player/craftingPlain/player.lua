-- Crafting System that allow the player to do other thing while the items craft themselves
require "/scripts/util.lua"
require "/d8Arlmenarum/System/vanilla/util/recipe.lua"
crafting = {}
local currenciesConfig
local craftingStorage = {
    coGiveBacks = {},
    curRecipe = {
        --[[
            -- Template
            identifier = {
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
local itemConfigStorage = {}
local maxNumberOfActiveCraft = 20
local function getshortdescription(item)
    local itemName = item 
    if type(itemName) == "table" then
        itemName = arlm_recipeFunc.itemName(item)
    end
    if not itemName then pcall(sb.logError, "coudln't find shordescription for %s", item) return "AssetMissing" end
    if not itemConfigStorage[itemName] then
        itemConfigStorage[itemName] = root.itemConfig(itemName)
    end
    local itemConfig = itemConfigStorage[itemName]
    local shortdescription = (item.parameters or item[3] or {}).shortdescription or itemConfig.config.shortdescription
    local pattern = "%b^;"
    while string.find(shortdescription, pattern) do 
        shortdescription = string.gsub(shortdescription, pattern, "")
    end
    return shortdescription
end
local defaultMaxStack = 1000
function crafting.init()
    message.setHandler("ArlmUI_Crafting_Add", function(_, isLocal, recipe)
        if not isLocal then return end
        crafting.addCraft(recipe)
    end)
    message.setHandler("ArlmUI_Crafting_Remove", function(_, isLocal, recipe, amount, all)
        if not isLocal then return end
        crafting.removeCraft(recipe, amount, all)
    end)
    message.setHandler("ArlmUI_Crafting_Has", function(_, isLocal, recipe)
        if not isLocal then return end

        local identifier = ""
        if type(recipe) == "table" and not recipe.id then
            identifier = identifier..sb.printJson(recipe.input)
            identifier = identifier..sb.printJson(recipe.currencyInputs)
            identifier = identifier..sb.printJson(recipe.output)
        elseif type(recipe) == "string" then
            identifier = recipe
        elseif recipe then
			if recipe.id then 
				identifier = recipe.id
			end
        end

        if craftingStorage.curRecipe[identifier] then
            local returned = {
                time = craftingStorage.curRecipe[identifier].time,
                progress = craftingStorage.curRecipe[identifier].progress
            }
            return returned
        else
            return false
        end
    end)

    local playerSave = player.getProperty("ArlmUI_Crafting")
    if not playerSave then playerSave = {} end
    craftingStorage.curRecipe = playerSave.curRecipe or {}
    craftingStorage.coGiveBacks = playerSave.coGiveBacks or {}
    
    defaultMaxStack = root.assetJson("/items/defaultParameters.config:defaultMaxStack") or defaultMaxStack
    currenciesConfig = root.assetJson("/currencies.config")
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
            if debugMode then sb.logInfo("recipe.output %s", recipe.output) end
            if recipe.output[1] then
                if debugMode then sb.logInfo("attempting to give table item") end
                if type(recipe.output[1]) == "table" then
                    for _, item in pairs(recipe.output or {}) do 
                        player.giveItem(item)
                    end
                else
                    player.giveItem(recipe.output)
                end
            elseif recipe.output then
                if debugMode then sb.logInfo("attempting to give non table item") end
                player.giveItem(recipe.output)
            end
            recipe.time = recipe.time - 1
            recipe.progress = 0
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

    if craftingStorage.coGiveBacks then
        local mult = 10000 -- how many `item` are given per execution, it clamped between the current amount left, the max stack, and the multiplyer, it use the smallest of these
        
        for id, cfg in pairs(craftingStorage.coGiveBacks or {}) do
            --sb.logInfo("%s : %s", id, cfg)
            local hasItemLeft = false
            for shortdesc, item in pairs(cfg.item or {}) do
                hasItemLeft = true
                local itemName = arlm_recipeFunc.itemName(item)
                local gAmount = math.min(item.count, 1 * mult, (item.parameters or {}).maxStack or itemConfigStorage[itemName].config.maxStack or defaultMaxStack )

                player.giveItem({
                    name = item.name,
                    count = gAmount,
                    parameters = item.parameters
                })
                craftingStorage.coGiveBacks[id]["item"][shortdesc] = {
                    name = item.name,
                    count = item.count - gAmount,
                    parameters = item.parameters
                }

                if not (craftingStorage.coGiveBacks[id]["item"][shortdesc]["count"] > 0) then
                    craftingStorage.coGiveBacks[id]["item"][shortdesc] = nil
                end
            end

            local hasCurrencyLeft = false
            for currency, amount in pairs(cfg.currency or {}) do
                hasCurrencyLeft = true
                if amount > 0 then
                    local gAmount = math.min(amount, 1 * mult)
                    --sb.logInfo("%s", currency, player.currency(currency))
                    --player.addCurrency(currency, gAmount)
                    local representativeItem = currenciesConfig[currency]["representativeItem"]
                    player.giveItem({
                        name = representativeItem,
                        count = gAmount
                    })
                    --sb.logInfo("%s", currency, player.currency(currency))
                    craftingStorage.coGiveBacks[id]["currency"][currency] = amount - gAmount
                else
                    craftingStorage.coGiveBacks[id]["currency"][currency] = nil
                end
            end
            if not hasItemLeft then
                craftingStorage.coGiveBacks[id]["item"] = nil
            end
            if not hasCurrencyLeft then
                craftingStorage.coGiveBacks[id]["currency"] = nil
            end
            --sb.logInfo("%s, %s", (craftingStorage.coGiveBacks[id]["currency"] or craftingStorage.coGiveBacks[id]["item"]), not (craftingStorage.coGiveBacks[id]["currency"] or craftingStorage.coGiveBacks[id]["item"]))
            if not (craftingStorage.coGiveBacks[id]["currency"] or craftingStorage.coGiveBacks[id]["item"]) then
                craftingStorage.coGiveBacks[id] = nil
            end
        end
    end
end

function crafting.uninit()
    local playerSave = player.getProperty("ArlmUI_Crafting") or {}
    playerSave.curRecipe = craftingStorage.curRecipe
    playerSave.coGiveBacks = craftingStorage.coGiveBacks
    player.setProperty("ArlmUI_Crafting", playerSave)
end

function crafting.addCraft(recipe)
    local identifier = ""
    if recipe.id then
        identifier = recipe.id
    else
        identifier = identifier..sb.printJson(recipe.input)
        identifier = identifier..sb.printJson(recipe.currencyInputs)
        identifier = identifier..sb.printJson(recipe.output)
    end
    recipe.progress = 0    
    recipe.duration = math.max(recipe.duration, 0)
    if player.isAdmin() then
        recipe.duration = 0
    end
    recipe.input, recipe.currencyInputList = arlm_recipeFunc.inputDescriptor(recipe.input, recipe.currencyInputList)
    for i = 1, recipe.time do
        if not player.isAdmin() then
            for _, item in pairs(recipe.input or {}) do
                local consumed = player.consumeItem(item, true, recipe.matchInputParameters)
                if not consumed then
                    local itemName = arlm_recipeFunc.itemName(item)
                    if not itemConfigStorage[itemName] then
                        itemConfigStorage[itemName] = root.itemConfig(itemName)
                    end

                    local currency = arlm_recipeFunc.configParameter(item, "currency")
                    if currency then
                        player.consumeCurrency(currency, item.count)
                    end
                end
            end
            for name, amount in pairs(recipe.currencyInputs or {}) do
                player.consumeCurrency(name, amount)
            end
        end
    end    
    if craftingStorage.curRecipe[identifier] then
        recipe.progress = craftingStorage.curRecipe[identifier].progress + recipe.progress
        recipe.time = craftingStorage.curRecipe[identifier].time + recipe.time
    end

    craftingStorage.curRecipe[identifier] = recipe
end

function crafting.removeCraft(recipe, amount, all)
    local identifier = ""
    if recipe.id then
        identifier = recipe.id
    else
        identifier = identifier..sb.printJson(recipe.input)
        identifier = identifier..sb.printJson(recipe.currencyInputs)
        identifier = identifier..sb.printJson(recipe.output)
    end

    if craftingStorage.curRecipe[identifier] then
        if not craftingStorage.coGiveBacks then craftingStorage.coGiveBacks = {} end

        craftingStorage.coGiveBacks[identifier] = craftingStorage.coGiveBacks[identifier] or {}
        craftingStorage.coGiveBacks[identifier]["item"] = craftingStorage.coGiveBacks[identifier]["item"] or {}
        craftingStorage.coGiveBacks[identifier]["currency"] = craftingStorage.coGiveBacks[identifier]["currency"] or {}
        local _input, _currencyInputList = arlm_recipeFunc.inputDescriptor(craftingStorage.curRecipe[identifier].input, craftingStorage.curRecipe[identifier].currencyInputList)
        --sb.logInfo("%s | %s, %s", identifier, _input, _currencyInputList)
        local category = "item"
        for _, item in pairs(_input or {}) do 
            
            local itemName = arlm_recipeFunc.itemName(item)            
            if not craftingStorage.coGiveBacks[identifier][category] then craftingStorage.coGiveBacks[identifier][category] = {} end
            
            if all then
                if craftingStorage.coGiveBacks[identifier][category][getshortdescription(item)] then
                    craftingStorage.coGiveBacks[identifier][category][getshortdescription(item)]["count"] = craftingStorage.coGiveBacks[identifier][category][getshortdescription(item)]["count"] + (item.count * craftingStorage.curRecipe[identifier]["time"])
                else
                    craftingStorage.coGiveBacks[identifier][category][getshortdescription(item)] = {
                        name = itemName,
                        count = (item.count or item[2] or 1) * craftingStorage.curRecipe[identifier]["time"],
                        parameters = item.parameters
                    }
                end
            else
                local _item = {
                    name = itemName,
                    count = (item.count or item[2] or 1) * (amount or 1),
                    parameters = item.parameters
                }
                if craftingStorage.coGiveBacks[identifier][category][getshortdescription(item)] then
                    craftingStorage.coGiveBacks[identifier][category][getshortdescription(item)]["count"] = craftingStorage.coGiveBacks[identifier][category][getshortdescription(item)]["count"] + _item.count
                else
                    craftingStorage.coGiveBacks[identifier][category][getshortdescription(item)] = _item
                end
            end
            
        end
        category = "currency"
        for a, b in pairs(_currencyInputList or {}) do
            if all then
                craftingStorage.coGiveBacks[identifier][category][a] = b * craftingStorage.curRecipe[identifier]["time"]
            else
                craftingStorage.coGiveBacks[identifier][category][a] = b * (amount or 1)
            end
        end
        --sb.logInfo("%s | %s", identifier, craftingStorage.coGiveBacks[identifier])
        if all then
            craftingStorage.curRecipe[identifier] = nil
        else
            craftingStorage.curRecipe[identifier]["time"] = craftingStorage.curRecipe[identifier]["time"] - (amount or 1)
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