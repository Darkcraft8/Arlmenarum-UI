require "/d8Arlmenarum/interfaces/config.lua"
require "/d8Arlmenarum/System/oSB/util/interface/itemDescriptor.lua"
require "/scripts/util.lua"
craftingStationDatabase = {}
recipeList = {}
inventoryChanged = false
function prepareCrafting()
    craftingStationDatabase = root.assetJson("/d8Arlmenarum/interfaces/craftingPlain/vanillaStyle/craftingStationDatabase.json")
    recipeList = root.assetJson("/d8Arlmenarum/recipeList.config:list")-- root.assetsByExtension("recipe")
end

function filter(recipes, filters, noCategoryFilters)
    local list = {}
    if type(filters) == "string" then filters = {filters} end
    local shouldAdd = function(recipe, filters)
        for _, filter in pairs(filters or {}) do
            for i = 1, #(recipe.groups) do
                if recipe.groups[i] == filter then
                    --sb.logInfo("%s == %s = %s", recipe.groups[i], filter, recipe.groups[i] == filter)
                    return true
                end
            end
        end
        return false
    end
    for _, recipe in pairs(recipes) do -- Taken and modified from my recipeHandler in Arlmenarum System
        local recipePath = copy(recipe)
        if type(recipe) == "string" then recipe = root.assetJson(recipe) end
        local add = false
        if noCategoryFilters then
            add = true
        else
            add = shouldAdd(recipe, filters)
        end
        if add then 
            if type(recipePath) == "string" then
                --sb.logInfo("recipePath %s, %s, %s", recipePath, sb.printJson(recipe.groups), sb.printJson(filters))
            else
                --sb.logInfo("recipePath {JSON}, %s, %s", sb.printJson(recipe.groups), sb.printJson(filters))
            end
            list[#list + 1] = recipe
        end
    end
    --sb.logInfo("list %s, %s", #list, sb.printJson(filters))
    return list, list
end
local inventoryTimer = 10
local lastInventory = ""
function update(dt)
    --[[ -- need to find a better way
        sb.setLogMap("Inv", "changed %s, timer %s", inventoryChanged, inventoryTimer)
        if (inventoryTimer or 0) > 0 then
            inventoryTimer = inventoryTimer - dt
            inventoryChanged = false
        else
            inventoryTimer = 10
            local curInv = sb.printJson(player.save().inventory.itemBags or {})
            if curInv ~= lastInventory then
                inventoryChanged = true
                lastInventory = curInv
            end
        end
    ]]
end
