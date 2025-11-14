-- Todo : Add any required game postInit process here


    --[[ 
        Recipe List Fetcher, fetch and insert recipes path in groups that they are present inside of... 
        Also, getting recipes this way seem to cause less stutter than root.assetsByExtension("recipe") :D
    ]]
    local fileList = assets.byExtension("recipe")
    local listPath = "/d8Arlmenarum/recipeList.config"
    local list = assets.json(listPath)
    local count = 0
    local registered = {
        list = {},
        byGroup = {} 
    }
    for i = 1, #fileList do
        local recipe = fileList[i]
        local alreadyExist = false
        for _, group in pairs(assets.json(recipe).groups) do 
            if not registered.byGroup[group] then registered.byGroup[group] = {} end
            table.insert(registered.byGroup[group], recipe)
        end
        table.insert(registered.list, recipe)
        count = count + 1
    end

    if count > 0 then
        local path = listPath .. ".patch"
        assets.add(path, registered)
        assets.patch(listPath, path)
    end
--]]
