require "/d8Arlmenarum/interfaces/config.lua"
require "/d8Arlmenarum/System/vanilla/util/interface/itemDescriptor.lua"
require "/scripts/util.lua"
craftingStationDatabase = {}
recipeList = {}
state = "idle"
debugMode = false
local recipesCache = function(recipes, filters, noCategoryFilters, newCache)
    if not shared.ArlmUI then return end -- not shared.ArlmUI Env, cache would bloat player properties/config/status properties
    local id = ""
    --[[]]
    id = id .. ",r["
    for i, r in pairs(recipes or {}) do
        local _r = r
        if type(r) == "string" then 
            if string.find(r, "/") == 1 then
                _r = root.assetJson(r)
            end
        end
        local n = arlm_recipeFunc.configParameter(_r.output, "shortdescription")
        --sb.logInfo("%s : %s", n, string.sub(n, 1, 2))
        if i == 1 then
            id = string.format("%s%s=%s", id, i, string.sub(n, 1, 2))
        else
            id = string.format("%s:%s=%s", id, i, string.sub(n, 1, 2))
        end
    end
    id = string.format("%s],f[%s]", id, sb.printJson(filters or {}))
    id = string.format("%s,nCF[%s]", id, noCategoryFilters or false)
    --]]
    --[[
    id = id .. sb.printJson(recipes) .. sb.printJson(filters) -- i don't know if it more performant or not... likely not
    --]]

    if newCache then 
        shared.ArlmUI.recipe.cache[id] = newCache
    end
    --sb.logInfo("cache[%s] = %s", id, type(shared.ArlmUI.recipe.cache[id]))
    return shared.ArlmUI.recipe.cache[id]
end
function prepareCrafting()
    craftingStationDatabase = root.assetJson("/d8Arlmenarum/interfaces/craftingPlain/vanillaStyle/craftingStationDatabase.json")
    if not shared.ArlmUI then
        recipeList = root.assetJson("/d8Arlmenarum/System/oSB/data/recipeList.config:list")
    else
        recipeList = shared.ArlmUI.recipe.list
        if not shared.ArlmUI.recipe.cache then shared.ArlmUI.recipe.cache = {} end
    end
    --root.assetJson("/d8Arlmenarum/System/oSB/data/recipeList.config:list")-- root.assetsByExtension("recipe")
end

function filterRecipes(recipes, filters, noCategoryFilters, items) -- filter from a list... need to make one for arrays
    local recipes, filters, noCategoryFilters, items = copy(recipes), copy(filters), copy(noCategoryFilters), copy(items)
    if debugMode then sb.logInfo("filterRecipes called") end
    if coroutine.yield then coroutine.yield() end

    if type(filters) == "string" then filters = {filters} end
    local cache = recipesCache(recipes, filters, noCategoryFilters)
    if cache then
        if debugMode then sb.logInfo("cache found") end
    return cache end
    if debugMode then 
        sb.logInfo("filtering recipe with : %s", filters)
        sb.logInfo("recipe : %s", #recipes)
    end

    local time = 0
    local list = {}
    local shouldAdd = function(recipe, filters, items)
        if not recipe.groups then recipe.groups = {"plain", "all"} end
        for _, filter in pairs(filters or {}) do
            local outputedItemKind = arlm_recipeFunc.itemName(recipe.output)
            local shouldAdd = false
            if debugMode then sb.logInfo("outputedItemKind : %s", outputedItemKind) end
            for i = 1, #(recipe.groups) do
                if debugMode then sb.logInfo("filters : %s == %s -> %s", recipe.groups[i], filter, recipe.groups[i] == filter) end
                if recipe.groups[i] == filter then
                    shouldAdd = true
                    break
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
            if debugMode then sb.logInfo("shouldAdd : %s", shouldAdd) end
            return shouldAdd
        end
        return true
    end

    local checkCount = 1
    local checkMax = 150
    for _, recipe in pairs(recipes) do -- Taken and modified from my recipeHandler in Arlmenarum System
        if debugMode then sb.logInfo("checking recipes %s of %s", _, #recipes) end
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
        if checkCount == checkMax then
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
    if debugMode then sb.logInfo("[arlmUICraftPane|Base|Filter] list : %s", list) end
    recipesCache(recipes, filters, noCategoryFilters, list)
    return list
end