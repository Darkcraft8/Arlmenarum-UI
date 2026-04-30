require "/d8Arlmenarum/interfaces/config.lua"
require "/d8Arlmenarum/System/vanilla/util/interface/itemDescriptor.lua"
require "/scripts/util.lua"
craftingStationDatabase = {}
recipeList = {}
state = "idle"
function prepareCrafting()
    craftingStationDatabase = root.assetJson("/d8Arlmenarum/interfaces/craftingPlain/vanillaStyle/craftingStationDatabase.json")
    recipeList = root.assetJson("/d8Arlmenarum/recipeList.config:list")-- root.assetsByExtension("recipe")
end

function filterRecipes(recipes, filters, noCategoryFilters) -- filter from a list... need to make one for arrays
    local recipes, filters, noCategoryFilters = copy(recipes), copy(filters), copy(noCategoryFilters)
    local time = 0
    local list = {}
    if type(filters) == "string" then filters = {filters} end
    local shouldAdd = function(recipe, filters)
        for _, filter in pairs(filters or {}) do
            for i = 1, #(recipe.groups) do
                if recipe.groups[i] == filter then
                    return true
                end
            end
        end
        return false
    end
    local checkCount = 1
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
            list[#list + 1] = recipe
        end
        if checkCount == 150 then
            checkCount = 1
            util.wait(0.025, function() 
                sb.setLogMap("0|arlmUICraftPane|Base|Filter", "Recipe are being filtered pls wait")
            end)
            time = time + (script.updateDt() + 0.025)
        else
            checkCount = checkCount + 1
        end
        sb.setLogMap("0|arlmUICraftPane|Base|Filter", "Recipe are being filtered pls wait : %s", checkCount)
    end
    sb.setLogMap("0|arlmUICraftPane|Base|Filter", "Finished filtering recipes in %ss", time)
    --sb.logInfo("[arlmUICraftPane|Base|Filter] list : %s", list)
    return list
end

function update(dt)
    
end

