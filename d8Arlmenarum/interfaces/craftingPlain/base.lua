require "/d8Arlmenarum/interfaces/config.lua"
require "/d8Arlmenarum/System/vanilla/util/interface/itemDescriptor.lua"
require "/scripts/util.lua"
craftingStationDatabase = {}
recipeList = {}
state = "idle"
function prepareCrafting()
    craftingStationDatabase = root.assetJson("/d8Arlmenarum/interfaces/craftingPlain/vanillaStyle/craftingStationDatabase.json")
    recipeList = shared.ArlmUI.recipe.list --root.assetJson("/d8Arlmenarum/System/oSB/data/recipeList.config:list")-- root.assetsByExtension("recipe")
end

function filterRecipes(recipes, filters, noCategoryFilters, items) -- filter from a list... need to make one for arrays
    local recipes, filters, noCategoryFilters, items = copy(recipes), copy(filters), copy(noCategoryFilters), copy(items)
    if coroutine.yield then coroutine.yield() end
    --sb.logInfo("filtering recipe with : %s", filters)
    local time = 0
    local list = {}
    if type(filters) == "string" then filters = {filters} end
    local shouldAdd = function(recipe, filters, items)
        if not recipe.groups then recipe.groups = {"plain", "all"} end
        for _, filter in pairs(filters or {}) do
            local outputedItemKind = arlm_recipeFunc.itemName(recipe.output)
            local shouldAdd = false
            for i = 1, #(recipe.groups) do
                if recipe.groups[i] == filter then
                    shouldAdd = true
                end
            end
            if items then
                shouldAdd = false
                for i = 1, #(items) do
                    local itemName = items[i]
                    if compare(outputedItemKind, itemName) then 
                        shouldAdd = true
                    end
                end
            end
            return shouldAdd
        end
        return false
    end
    local checkCount = 1
    for _, recipe in pairs(recipes) do -- Taken and modified from my recipeHandler in Arlmenarum System
        local recipePath = copy(recipe)
        local skip = false
        if type(recipe) == "string" then 
            if string.find(recipe, "/") then
                recipe = root.assetJson(recipe)
            else
                local list = root.recipesForItem(recipe)
                local new = nil
                for _, p in pairs(list or {}) do
                    local add = shouldAdd(p, filters, items)
                    if add then
                        new = p
                        break
                    end
                end
                if not new then 
                    skip = true
                else
                    recipe = new
                end
            end
        end
        local add = false
        if not skip then
            if noCategoryFilters then
                add = true
            else
                add = shouldAdd(recipe, filters, items)
            end
        end
        if add then 
            list[#list + 1] = recipe
        end
        if checkCount == 150 then
            util.wait(0.025, function() 
                sb.setLogMap("0|arlmUICraftPane|Base|Filter", "Recipe are being filtered pls wait : %s", checkCount)
            end)
            checkCount = 1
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