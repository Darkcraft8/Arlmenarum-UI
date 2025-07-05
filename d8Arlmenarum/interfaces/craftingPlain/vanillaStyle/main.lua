require("/d8Arlmenarum/interfaces/craftingPlain/main.lua")
require "/shared/darkcraft8/d8ToolTipUtil/tooltips.lua"
require "/scripts/vec2.lua"
require "/scripts/util.lua"
require "/scripts/poly.lua"

local additionLimit = 20
local additionCount = 0
local coPopulateList
local characterUuid
local paneCfgs = { 
    useSmallIcon = true,
    skipDuration = false,
    useNearbyStation = true -- Unfinished
}
local curRecipe
local requiresBlueprint
local listPath = "recipe.list"
local listSmollPath = "recipe.listSmoll"
local sourceListPath = "sources.list"
local catListPath = "category.list"
local playerConfig = {}
local objectQueryTimer = 0
local objectAnalisesStorage = {}
local objectInRange = {}
local objectSourceWidget = {}
local objectSource = {}
local catSimpleInfo = {}
local recipeWidgetList = {}
local paneSize
local panePose
local target = {0, 0}
local currMin = 1

-- beautification func
    function entry(dt)
        target = {panePose[1], (panePose[2])}
        
        if not vec2.eq(pane.getPosition(), target) then
            pane.setPosition(vec2.approach(pane.getPosition(), target, dt * (60 * 16)))
        else
            entryAchieved = true
        end
    end

    function exit(dt)
        target = {panePose[1], (panePose[2] + paneSize[2] + 50) * (-1)}
        if not vec2.eq(pane.getPosition(), target) then
            pane.setPosition(vec2.approach(pane.getPosition(), target, dt * (60 * 32)))
        else
            exitAchieved = true
        end
    end
--

function init()
    D8Tooltip:init()
    requiresBlueprint = config.getParameter("requiresBlueprint", true)
    disableTimer = config.getParameter("disableTimer", false)
    
    paneSize = pane.getSize()
    panePose = pane.getPosition()
    if cinematics then pane.setPosition({panePose[1], (panePose[2] + paneSize[2] + 50) * (-1)}) end
    catSimpleInfo = root.assetJson("/d8Arlmenarum/interfaces/craftingPlain/vanillaStyle/catSimpleInfo.json") or {}
    local function updateList()
        
        -- Plain Crafting
            local plainCraftingCFG = root.assetJson("/interface/windowconfig/crafting.config")

            craftingStationDatabase.plain.shortdescription = plainCraftingCFG.paneLayout.windowtitle.title
            craftingStationDatabase.plain.description = plainCraftingCFG.paneLayout.windowtitle.subtitle
            craftingStationDatabase.plain.icon = plainCraftingCFG.paneLayout.windowtitle.icon.file
            if #plainCraftingCFG.paneLayout.categories.buttons > 0 then
                craftingStationDatabase.plain.category = {}
                for _, catCfg in ipairs(plainCraftingCFG.paneLayout.categories.buttons) do
                    local simpleInfo = catSimpleInfo[catCfg.data.filter[1]] or {}
                    local newCategory = {
                        shortdescription = simpleInfo.shortdescription or "",
                        icon = simpleInfo.icon or "/assetmissing.png",
                        filter = catCfg.data.filter or {}
                    }
                    
                    table.insert(craftingStationDatabase.plain.category, newCategory)
                end
            end
        --
    end
    prepareCrafting()
    updateList()
    local playerSave = player.getProperty("ArlmUI_Crafting")
    playerConfig = root.assetJson("/player.config")
    
    characterUuid = player.uniqueId()
    if root.getConfigurationPath then
        if root.getConfigurationPath("arlmenarumUI.craftingPlain") then
            --paneCfgs = root.getConfigurationPath("arlmenarumUI.craftingPlain")
        end
    end
    populateSource()
    if player.isAdmin() then widget.setText("tbSpinCount", 1) end
end
local _update = update
local filterHaveMaterials = false
local materialTimer = 0
local originalPosition = {
    source = {},
    recipe = {}
}
local admin = false
function update(dt)
    _update(dt)
    D8Tooltip:update(dt)
    
    local shouldBeOpen = player.getProperty("Arlmenarum_UI_openedScriptPane")[config.getParameter("boundPaneName", "ReplaceMe")]
    --sb.setLogMap("boundPaneName", "%s, shouldBeOpen %s", config.getParameter("boundPaneName", "ReplaceMe"), shouldBeOpen)
    if not shouldBeOpen then doExit = true end
    if cinematics then
        if not entryAchieved and shouldBeOpen then entry(dt) end
        if doExit and not exitAchieved then 
            exit(dt)
            return
        elseif doExit and exitAchieved then
            pane.dismiss()
            return
        end
    else
        if doExit then
            pane.dismiss()
            return
        end
    end
    --sb.setLogMap("paneCfgs", "%s", paneCfgs)
    if paneCfgs.useNearbyStation then objectQuery(dt) end
    if coPopulateList then 
        if coroutine.status(coPopulateList) ~= "dead" then
            local status, error = coroutine.resume(coPopulateList)
            if error then sb.logInfo("%s, %s", (status), error) end
        end
    end
    
    if paneCfgs.useSmallIcon ~= widget.getChecked("btnUseSmollIcon") then
        paneCfgs.useSmallIcon = widget.getChecked("btnUseSmollIcon")
        materialTimer = 0
        if paneCfgs.useSmallIcon then
            widget.setVisible(listSmollPath, true)
            widget.setVisible(listPath, false)
            populateList(nil, listSmollPath)
        else 
            widget.setVisible(listPath, true)
            widget.setVisible(listSmollPath, false)
            populateList(nil, listPath)
        end
        
    end

    if widget.getChecked("btnFilterHaveMaterials") ~= filterHaveMaterials then
        filterHaveMaterials = widget.getChecked("btnFilterHaveMaterials")
        materialTimer = 0
        
        --populateList()
    end
    sb.setLogMap("1| crafting pane", "filterHaveMaterials %s, materialTimer %s tick, timer tick speed %s", filterHaveMaterials, materialTimer, (1 / 5))
    if materialTimer <= 0 then
        local hiddenOffset = 0
        if (not player.isAdmin()) or (player.isAdmin() ~= admin) then
            for recipeIndex, recipeWidget in pairs(recipeWidgetList or {}) do
                if originalPosition.recipe[recipeWidget] then widget.setPosition(recipeWidget, originalPosition.recipe[recipeWidget]) end
                local data = widget.getData(recipeWidget)
                local canCraft = true
                for _, input in pairs(data.inputList) do 
                    if not (player.isAdmin() or player.hasItem(input, data.matchInputParameters)) then
                        canCraft = false
                        break
                    end
                end
                local pos = widget.getPosition(recipeWidget)
                originalPosition.recipe[recipeWidget] = originalPosition.recipe[recipeWidget] or pos
                
                if filterHaveMaterials then
                    widget.setVisible(recipeWidget..".notcraftableoverlay", false)
                    widget.setVisible(recipeWidget, canCraft)
                    pos = originalPosition.recipe[recipeWidgetList[recipeIndex - hiddenOffset]]
                    widget.setPosition(recipeWidget, pos)
                    if not canCraft then
                        hiddenOffset = hiddenOffset + 1
                    end
                else
                    widget.setVisible(recipeWidget..".notcraftableoverlay", not canCraft)
                    widget.setVisible(recipeWidget, true)
                end
                data.canCraft = canCraft
                widget.setData(recipeWidget, data)
            end
            admin = player.isAdmin()
        end
        --populateList()
        materialTimer = 0.5
    else
        materialTimer = materialTimer - dt
    end
end

function uninit()
    if root.setConfigurationPath then
        if not root.getConfiguration("arlmenarumUI") then root.setConfiguration("arlmenarumUI", {}) end
        root.setConfigurationPath("arlmenarumUI.craftingPlain", paneCfgs or {})
    end
    if root.assetJson("/arlmenarumUI.config")["customBoundPane"][config.getParameter("boundPane")] then
        interface.bindRegisteredPane(config.getParameter("boundPane"))["dismiss"]()
    end
    player.setProperty("d8TooltipUtilOpen", false)
    pane.dismiss()
end
local plainCraft = {}
function populateSource()
    local firstAdded = nil
    for catName, catCfg in pairs(craftingStationDatabase or {}) do
        if catCfg.plain then plainCraft[catName] = catCfg end
    end 
    widget.clearListItems(sourceListPath)
    for catName, catCfg in pairs(plainCraft or {}) do 
        local id = widget.addListItem(sourceListPath)
        local path = sourceListPath .. "." .. id
        widget.setImage(path .. ".icon", catCfg.icon or "/assetmissing.png")
        catCfg.tooltipText = (catCfg.shortdescription or "")
        if catCfg.description then 
            catCfg.tooltipText = catCfg.tooltipText .. "\n" .. (catCfg.description or "")
        end
        widget.setData(path, catCfg)
        if not firstAdded then firstAdded = id end
    end

    for catName, catCfg in pairs(objectSource or {}) do
        local id = widget.addListItem(sourceListPath)
        local path = sourceListPath .. "." .. id
        widget.setImage(path .. ".icon", catCfg.icon or "/assetmissing.png")
        catCfg.tooltipText = (catCfg.shortdescription or "")
        if catCfg.description then 
            catCfg.tooltipText = catCfg.tooltipText .. "\n" .. (catCfg.description or "")
        end
        widget.setData(path, catCfg)
        if not firstAdded then firstAdded = id end
        objectSourceWidget[catName] = path
    end
    
    widget.setListSelected(sourceListPath, firstAdded)
end
-- object feature
    --[[ Todo
        make the interactionRadius check for the player facing direction and if there is an obstruction
    ]]
    local scannedObject = {}
    function objectQuery(dt)
        sb.setLogMap("2 |objectQueryTimer", "%s", objectQueryTimer)
        
        if objectQueryTimer > 0 then objectQueryTimer = objectQueryTimer - dt else
            objectQueryTimer = 1.5
            local objectQuery = world.objectQuery(world.entityPosition(player.id()), playerConfig.interactRadius)
            local returnFilter = function(objectId)
                if not objectAnalisesStorage[tostring(objectId)] then
                    objectAnalisesStorage[tostring(objectId)] = (world.getObjectParameter(objectId, "interactData") or {}).filter
                    local upgradeStages = world.getObjectParameter(objectId, "upgradeStages")
                    local startingUpgradeStage = world.getObjectParameter(objectId, "startingUpgradeStage") or 1
                    if upgradeStages then
                        if upgradeStages[startingUpgradeStage].interactData then
                            objectAnalisesStorage[tostring(objectId)] = upgradeStages[startingUpgradeStage].interactData.filter
                        elseif (world.getObjectParameter(objectId, "interactData") or {})[startingUpgradeStage] then
                            objectAnalisesStorage[tostring(objectId)] = (world.getObjectParameter(objectId, "interactData") or {})[startingUpgradeStage]
                        else
                            objectAnalisesStorage[tostring(objectId)] = (world.getObjectParameter(objectId, "interactData") or {})
                        end
                    end
                end
                return objectAnalisesStorage[tostring(objectId)]
            end
            objectInRange = {}
            local addedSource = false
            for _, objectId in ipairs(objectQuery or {}) do
                local objectParam = world.getObjectParameter(objectId, "")
                if not scannedObject[objectParam.objectName .. objectId] then
                    local toSourceWidget = function(objectId)
                        newSource = {
                            shortdescription = "",
                            description = "",
                            icon = "/interface/crafting/craftingicon.png",
                            filter = {},
                            recipe = {},
                            category = {
                                {
                                    shortdescription = "All",
                                    icon = "/items/active/weapons/fist/fisticon.png",
                                    filter = {"all"}
                                }
                            }
                        }
                        local interactData = (objectParam.interactData or {})
                        local upgradeStages = world.getObjectParameter(objectId, "upgradeStages")
                        local startingUpgradeStage = world.getObjectParameter(objectId, "startingUpgradeStage") or 1

                        if upgradeStages then
                            local upgradeStage = upgradeStages[startingUpgradeStage]
                            if upgradeStage.addonConfig then
                                local pos = world.entityPosition(objectId)
                                local objectSpaces = poly.boundBox(world.objectSpaces(objectId))
                                objectSpaces[3] = objectSpaces[3] + 1
                                objectSpaces[4] = objectSpaces[4] + 1
                                local querySpace = {
                                    vec2.add({objectSpaces[1], objectSpaces[2]}, pos),
                                    vec2.add({objectSpaces[3], objectSpaces[4]}, pos)
                                }
                                debugPoly = objectId

                                for _, addon in pairs(upgradeStage.addonConfig.usesAddons or {}) do
                                    local queryParam = {
                                        boundMode = "metaboundbox",
                                        withoutEntityId = objectId,
                                        name = addon.name
                                    }
                                    local hasAddon = world.entityQuery(vec2.add(querySpace[1], {-1, -1}), vec2.add(querySpace[2], {1, 1}), queryParam)
                                    for _, id in ipairs(hasAddon or {}) do
                                        local addonParam = world.getObjectParameter(id, "addonConfig")
                                        if addonParam then
                                            local addonName = nil
                                            if addonParam.isAddons then
                                                for _, objectAddon in pairs(addonParam.isAddons or {}) do
                                                    if objectAddon.name == addon.name then
                                                        addonName = objectAddon.name
                                                        break
                                                    end
                                                end 
                                            end
                                            local entityName = world.entityName(id)
                                            if addonName then 
                                                hasAddon = addon
                                                break
                                            end
                                        end
                                    end
                                    if not hasAddon.name then
                                        hasAddon = false
                                    else
                                        upgradeStage = util.mergeTable(upgradeStage, addon.addonData)
                                        break
                                    end
                                end
                            end
                            interactData = upgradeStage.interactData or interactData[startingUpgradeStage] or interactData
                        end
                        local iConfig = interactData.config
                        if type(interactData.config) == "string" then iConfig = root.assetJson(interactData.config) end
                        
                        newSource.shortdescription = iConfig.paneLayout.windowtitle.title
                        newSource.description = iConfig.paneLayout.windowtitle.subtitle
                        newSource.icon = iConfig.paneLayout.windowtitle.icon.file
                        newSource.filter = interactData.filter or (objectParam.interactData or {}).filter
                        newSource.category[1].filter = newSource.filter

                        if interactData.recipes then
                            newSource.recipes = interactData.recipes
                        end

                        for _, cfg in ipairs(iConfig.paneLayout.categories.buttons) do 
                            local info = catSimpleInfo[cfg.data.filter[1]] or {}
                            local newCat = {
                                shortdescription = info.shortdescription or cfg.data.filter[1],
                                icon = info.icon or "/items/active/weapons/fist/fisticon.png",
                                filter = cfg.data.filter
                            }
                            table.insert(newSource.category, newCat)
                        end

                        if interactData.paneLayoutOverride then
                            if interactData.paneLayoutOverride.windowtitle.title then
                                newSource.shortdescription = interactData.paneLayoutOverride.windowtitle.title
                            end
                            if interactData.paneLayoutOverride.windowtitle.subtitle then
                                newSource.description = interactData.paneLayoutOverride.windowtitle.subtitle
                            end
                            if interactData.paneLayoutOverride.windowtitle.icon.file then
                                newSource.icon = interactData.paneLayoutOverride.windowtitle.icon.file
                            end

                            if interactData.paneLayoutOverride.categories then
                                local addFilterToAll = function(filters)
                                    for i = 1, #filters do
                                        local filter = filters[i]
                                        local add = true
                                        for _, filterB in ipairs(newSource.category[1].filter) do 
                                            if filter == filterB then add = false end
                                        end
                                        if add then
                                            table.insert(newSource.category[1].filter, filter)                                        
                                        end
                                    end
                                end
                                for _, cfg in ipairs(interactData.paneLayoutOverride.categories.buttons or {}) do 
                                    local info = catSimpleInfo[cfg.data.filter[1]] or {}
                                    addFilterToAll(cfg.data.filter)
                                    local newCat = {
                                        shortdescription = info.shortdescription or cfg.data.filter[1],
                                        icon = info.icon or "/items/active/weapons/fist/fisticon.png",
                                        filter = cfg.data.filter
                                    }
                                    table.insert(newSource.category, newCat)
                                end
                                
                            end

                        end

                        for i = 1, #newSource.category do 
                            newSource.category[i].parentId = objectId
                            newSource.category[i].requiresBlueprint = interactData.requiresBlueprint
                            if interactData.requiresBlueprint == nil then
                                newSource.category[i].requiresBlueprint = requiresBlueprint
                            end
                        end
                        newSource.description = "^gray;" .. newSource.description

                        objectSource[objectParam.objectName .. objectId] = newSource
                        sb.logInfo("%s added as recipe sauce", objectParam.objectName .. objectId)
                    end
                    local objectFilters = craftingStationDatabase[objectParam.objectName] or returnFilter(objectId)
                    if (objectParam.createdBy or objectParam.madeBy) then
                        objectFilters = returnFilter(objectId)
                    elseif not craftingStationDatabase[objectParam.objectName] then
                        objectFilters = returnFilter(objectId)
                    end
                    sb.setLogMap("2 |object ".. objectParam.objectName.. "" .. objectId, "%s, %s", objectFilters, objectParam.interactAction)
                    if objectFilters or objectParam.interactAction == "OpenCraftingInterface" then
                        objectInRange[tostring(objectId)] = true

                        if not objectSource[objectParam.objectName .. objectId] then
                            toSourceWidget(objectId)
                            addedSource = true
                        end
                        --objectSourceWidget
                    end
                    scannedObject[objectParam.objectName .. objectId] = true
                end
            end
            if addedSource then populateSource() end
        end
    end
--

-- source select
    local categoryRecipes = {}
    function sauceSelected()
        local select = widget.getListSelected(sourceListPath)

        if select then 
            local data = widget.getData(sourceListPath.."."..select)
            --sb.logInfo("data %s", data)
            widget.clearListItems(catListPath)
            if data.filter or data.group then 
                categoryRecipes = prepareList(recipeList, data.filter or data.group)
            else
                categoryRecipes = recipeList
            end
            
            if data.recipes then
                if data.addRecipes then 
                    for _, recipe in ipairs(data.recipes) do
                        table.insert(categoryRecipes, recipe)
                    end
                else
                    categoryRecipes = data.recipes
                end
            end

            local first = nil
            for _, catCfg in ipairs(data.category) do
                local id = widget.addListItem(catListPath)
                local path = catListPath .. "." .. id
                local tooltip = catCfg.shortdescription
                local icon = catCfg.icon or "/assetmissing.png"

                widget.setImage(path .. ".icon", icon)
                catCfg.tooltipText = (catCfg.shortdescription or "")
                if catCfg.description then 
                    catCfg.tooltipText = catCfg.tooltipText .. "\n" .. (catCfg.description or "")
                end
                widget.setData(path, catCfg)
                if not first then first = id end
            end
            widget.setListSelected(catListPath, first)
        end
    end
--

-- category
    local lastRecipeList = {}
    local recipeListStorage = {}
    function catSelected()
        local select = widget.getListSelected(catListPath)

        if select then 
            local data = widget.getData(catListPath.."."..select)
            local databaseName = catListPath..".".. (data.parentId or "") .. sb.printJson(data.filter)
            if not recipeListStorage[databaseName] then
                recipeListStorage[databaseName] = prepareList(categoryRecipes, data.filter)
            end
            local displayedRecipeList = recipeListStorage[databaseName]
            --sb.logInfo("%s", sb.printJson(displayedRecipeList))
            if paneCfgs.useSmallIcon then
                widget.setVisible(listSmollPath, true)
                widget.setVisible(listPath, false)
                populateList(displayedRecipeList, listSmollPath, data.requiresBlueprint)
            else 
                widget.setVisible(listPath, true)
                widget.setVisible(listSmollPath, false)
                populateList(displayedRecipeList, listPath, data.requiresBlueprint)
            end
            lastRecipeList = displayedRecipeList
        end
    end
--

-- recipe
    local itemConfigStorage = {}
    function prepareList(recipes, filters)
        local list = filter(recipes, filters) or {}
        -- if im not wrong the game does an "any" search when it come to filters meaning that only one filter need to be correct for the recipes to appear
        
        table.sort(list, function(a, b)
            local function getshortdescription(item)
                local itemName = item.item or item.name
                if not itemConfigStorage[itemName] then
                    itemConfigStorage[itemName] = root.itemConfig(itemName)
                end
                local itemConfig = itemConfigStorage[itemName]
                local shortdescription = (item.parameters or {}).shortdescription or itemConfig.config.shortdescription
                local pattern = "%b^;"
                while string.find(shortdescription, pattern) do 
                    shortdescription = string.gsub(shortdescription, pattern, "")
                end
                return shortdescription
            end
            local ashortdescription, bshortdescription = string.lower(getshortdescription(a.output or a.output)), string.lower(getshortdescription(b.output or b.output))
            return ashortdescription < bshortdescription
        end)

        return list
    end
    local prevRecipeListCfg = {
        _recipeList = {},
        _listPath = nil,
        requiresBlueprint = true
    }
    local lastSelectedRecipe
    local recipePopDelay = 0
    function populateList(_recipeList, _listPath, requiresBlueprint)
        local _recipeList, requiresBlueprint = (_recipeList or prevRecipeListCfg._recipeList), requiresBlueprint
        if requiresBlueprint == nil then
            requiresBlueprint = prevRecipeListCfg.requiresBlueprint
        end
        if not _recipeList or not _listPath then return end
        originalPosition.recipe = {}
        widget.clearListItems(listPath)
        widget.clearListItems(listSmollPath)
        recipeWidgetList = {}
        coPopulateList = coroutine.create(function(_recipeList, _listPath)
            sb.setLogMap("1 |Recipe Populate Co Status", "Starting")
            local recipeList, _listPath = _recipeList, _listPath
            local time = script.updateDt()
            local addedCount = 0
            local hiddenOffset = {0, 0}
            local listCfg = config.getParameter("gui")["recipe"]["children"]["list"]
            if paneCfgs.useSmallIcon then
                listCfg = config.getParameter("gui")["recipe"]["children"]["listSmoll"]
            end
            hiddenOffset = vec2.add(listCfg.schema.spacing, listCfg.schema.memberSize)

            for _, recipe in ipairs(recipeList) do
                
                time = time + script.updateDt()
                local add = true
                if requiresBlueprint then
                    add = player.isAdmin() or (player.blueprintKnown(recipe.output))
                    --sb.logInfo("%s | added %s", recipe.output.item or recipe.output.name, add)
                end
                local canCraft = true
                if not player.isAdmin() then 
                    for _, input in pairs(recipe.input) do 
                        if not player.hasItem(input, recipe.matchInputParameters) then
                            if filterHaveMaterials then
                                --add = false
                            end
                            canCraft = false
                            break
                        end
                    end
                end
                if add then
                    sb.setLogMap("1 |Recipe Populate Co Status", "adding recipe n°%s | time %s", _, time)
                    addedCount = addedCount + 1
                    additionCount = additionCount + 1
                    local id = widget.addListItem(_listPath)
                    local path = _listPath .. "." .. id
                    local itemName = recipe.output.item or recipe.output.name
                    if not itemConfigStorage[itemName] then
                        itemConfigStorage[itemName] = root.itemConfig(itemName)
                    end
                    local itemConfig = itemConfigStorage[itemName]
                    local shortdescription = (recipe.output.parameters or {}).shortdescription or itemConfig.config.shortdescription
                    local price = (recipe.output.parameters or {}).price
                    if not price then price = itemConfig.config.price end
                    if not shortdescription then sb.logError(recipe.output) end
                    widget.setText(path..".itemName", shortdescription)
                    widget.setItemSlotItem(path..".itemIcon", recipe.output)
                    widget.setText(path..".priceLabel", price or 0)
                    widget.setVisible(path..".notcraftableoverlay", not canCraft)
                    
                    widget.setData(path, {
                        inputList = recipe.input,
                        matchInputParameters = recipe.matchInputParameters,
                        canCraft = canCraft,
                        hiddenOffset = hiddenOffset,
                        columns = listCfg.columns,
                        itemConfig = {
                            name = itemName,
                            count = recipe.output.count or 0,
                            parameters = (recipe.output.parameters or {}),
                            config = itemConfig.config,
                            directory = itemConfig.directory
                        },
                        recipe = recipe
                    })
                    table.insert(recipeWidgetList, path)
                    if lastSelectedRecipe == sb.printJson(recipe) then
                        widget.setListSelected(_listPath, id)
                    end
                    if additionCount >= additionLimit then
                        additionCount = 0
                        util.wait(recipePopDelay)
                        time = time + script.updateDt() + recipePopDelay
                    end
                end
            end
            sb.setLogMap("1 |Recipe Populate Co Status", "Finished adding %s recipes in %ss", addedCount, time)
        end)
        local status, error = coroutine.resume(coPopulateList, _recipeList, _listPath)
        if error then sb.logInfo("%s, %s", (status), error) end
        prevRecipeListCfg = {
            _recipeList = _recipeList,
            _listPath = _listPath,
            requiresBlueprint = requiresBlueprint
        }
    end

    function recipeSelected()
        local effList = copy(listPath)
        if paneCfgs.useSmallIcon then
            effList = copy(listSmollPath)
        end
        local select = widget.getListSelected(effList)
        if select then 
            local data = widget.getData(effList.."."..select)
            if data then
                local itemCfg = data.itemConfig
                local configParameters = function(paramName)
                    return (itemCfg.parameters or {})[paramName] or itemCfg.config[paramName]
                end
                
                widget.setItemSlotItem("currentRecipeIcon", itemCfg)
                populateCraftDescription("description", itemCfg)
                lastSelectedRecipe = sb.printJson(data.recipe)
                curRecipe = data.recipe
                if data.canCraft then
                    widget.setText("tbSpinCount", 1)
                else
                    widget.setText("tbSpinCount", 0)
                end
            end
        end
    end

    function btnCraft()
        local effList = copy(listPath)
        if paneCfgs.useSmallIcon then
            effList = copy(listSmollPath)
        end
        local select = widget.getListSelected(effList)
        if select then
            local craftNumber = tonumber(widget.getText("tbSpinCount"))
            if player.isAdmin() then
                for i = 0, craftNumber do
                    if i ~= 0 then 
                        player.giveItem(widget.itemSlotItem("currentRecipeIcon"))
                    end
                    local number = tonumber(widget.getText("tbSpinCount"))
                    number = math.max(number - 1, currMin)
                    widget.setText("tbSpinCount", number)
                end
            else
                local data = widget.getData(effList.."."..select)
                if data then
                    local newCraft = {
                        time = craftNumber,
                        duration = data.recipe.duration or 0.0125,
                        input = data.recipe.input,
                        currencyInputs = data.recipe.currencyInputs,
                        output = data.recipe.output,
                        matchInputParameters = data.matchInputParameters
                    }
                    if paneCfgs.skipDuration then newCraft.duration = 0.0125 end
                    ArlmUI.messageSelf("ArlmUI_Crafting_Add", newCraft)
                end
            end            
        end
    end
    spinCount = {}
    function spinCount.up()
        if widget.itemSlotItem("currentRecipeIcon") then
            local number = tonumber(widget.getText("tbSpinCount"))
            local max = 1
            local min = 0
            if curRecipe then
                max = getMaxCraft(curRecipe)
                min = 1
            end
            number = math.max((number + 1) % (max + 1), min)
            widget.setText("tbSpinCount", number)
        end
    end

    function spinCount.down()
        if widget.itemSlotItem("currentRecipeIcon") then
            local number = tonumber(widget.getText("tbSpinCount"))
            local min = 0
            if curRecipe then
                min = 1
            end
            number = number - 1
            if number < min then
                number = min
                if curRecipe then
                    number = getMaxCraft(curRecipe)
                end
            end
            widget.setText("tbSpinCount", number)
        end
    end

    function getMaxCraft(recipe)
        local max = 1
        local canCraft = function()
            local yes = true
            for _, input in pairs(recipe.input) do 
                local ref = copy(input)
                ref.count = ref.count * max
                if not player.hasItem(ref, recipe.matchInputParameters) then
                    yes = false
                    break
                end
            end
            return yes
        end
        
        if player.isAdmin() then
            return 9999
        else
            while canCraft() and (max < 9999) do 
                max = max + 1
            end
            sb.logInfo("canCraft %s", max)
            return max
        end
    end
--

-- tooltip
    local removes = {
        "^%.",
        ".base",
        ".icon",
        ".buttonName",
        ".background",
        ".itemName",
        ".itemIcon",
        ".newIcon",
        ".moneyIcon",
        ".priceLabel",
        ".notcraftableoverlay"
    }
    local lastTooltipFrom = ""
    function createTooltip(mousePosition)
        local widgetName = widget.getChildAt(mousePosition)
        local tooltip
        --sb.setLogMap("2|createTooltip", "cursorPos %s, %s", mousePosition, vec2.mul(input.mousePosition(), 0.5))
        if widgetName then
            local index = copy(widgetName)
            for _, remove in ipairs(removes) do 
                index = string.gsub(index, remove, "")
            end
            if lastTooltipFrom ~= index then
                player.setProperty("d8TooltipUtilOpen", false)
            end
            local data = widget.getData(index)
            if data then 
                --sb.logInfo("index %s, data %s", index, data)
                if data.inputList then
                    tooltip = D8Tooltip:scriptedItemList(data.inputList, mousePosition, {
                        mimicRecipeTooltip = true,
                        matchInputParameters = data.matchInputParameters
                    })
                elseif data.tooltipText then 
                    tooltip = D8Tooltip:text(data.tooltipText) or data.tooltipText
                end
                if not data.inputList then
                    player.setProperty("d8TooltipUtilOpen", false)
                end
                player.setProperty("d8TooltipUtilCursorPos", mousePosition)
            else
                player.setProperty("d8TooltipUtilOpen", false)
            end
            lastTooltipFrom = index
        else
            player.setProperty("d8TooltipUtilOpen", false)
        end

        return tooltip
    end
--