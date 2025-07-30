require("/d8Arlmenarum/interfaces/craftingPlain/base.lua")
require "/shared/darkcraft8/d8ToolTipUtil/tooltips.lua"
require "/Arlmenarum/System/vanilla/util/interface/layout.lua"

require "/scripts/vec2.lua"
require "/scripts/poly.lua"

local additionLimit = 20
local additionCount = 0
local coPopulateList
local characterUuid
local paneCfgs = { 
    useSmallIcon = false,
    skipDuration = false,
    useNearbyStation = true -- Unfinished
}
local itemConfigStorage = {}
local curRecipe
local globalyRequiresBlueprint = true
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
local curSearch = ""
local textboxTimer = -404
local prevRecipeListCfg = {
    _recipeList = {},
    _listPath = nil,
    requiresBlueprint = true
}
local returnItemName = function(item)
    return item.item or item.name or item.itemName or item[1] or item
end
local itemIsCurrency = function(item)
    local itemName = returnItemName(item)
    if not itemConfigStorage[itemName] then itemConfigStorage[itemName] = root.itemConfig(itemName) end
    return itemConfigStorage[itemName].config.currency or itemConfigStorage[itemName].parameters.currency
end
local function getshortdescription(item)
    local itemName = item 
    if type(itemName) == "table" then
        itemName = returnItemName(item)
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
local makeIdentifier = function(recipe)
    local id = ""
    id = id .. "I" .. tostring(#(recipe.input or {}))
    if #(recipe.input or {}) > 0 then
        id = id .. (getshortdescription(recipe.input[1]) or returnItemName(recipe.input[1]))
    end
    id = id .. "IC" .. tostring(#(recipe.currencyInputs or {}))
    id = id .. "O" .. (getshortdescription(recipe.output) or returnItemName(recipe.output))
    return id
end
local filterHaveMaterials = false
local materialTimer = 0
local originalPosition = {
    source = {},
    recipe = {}
}
local admin = false

-- beautification func
    function entry(dt)
        target = {panePose[1], (panePose[2])}
        
        if not vec2.eq(pane.getPosition(), target) then
            pane.setPosition(vec2.approach(pane.getPosition(), target, dt * (60 * 64)))
        else
            entryAchieved = true
        end
    end

    function exit(dt)
        target = {panePose[1], (math.max(panePose[2], 0) + paneSize[2] + 50) * (-1)}
        if not vec2.eq(pane.getPosition(), target) then
            pane.setPosition(vec2.approach(pane.getPosition(), target, dt * (60 * 64)))
        else
            exitAchieved = true
        end
    end
--
local paneName
function init()
    D8Tooltip:init()

    paneName = config.getParameter("boundPaneName", "ReplaceMe")
    local temp = player.getProperty("Arlmenarum_UI_openedScriptPane") or {}
    temp[paneName] = true
    player.setProperty("Arlmenarum_UI_openedScriptPane", temp)

    widget.setChecked("btnFilterHaveMaterials", root.getConfigurationPath("crafting.filterHaveMaterials"))
    local useSmallIcon = root.getConfigurationPath("crafting.useSmallIcon")
    if useSmallIcon == nil then
        useSmallIcon = paneCfgs.useSmallIcon
    end
    widget.setChecked("btnUseSmollIcon", useSmallIcon)
    filterHaveMaterials = widget.getChecked("btnFilterHaveMaterials")
    paneCfgs.useSmallIcon = widget.getChecked("btnUseSmollIcon")
    
    globalyRequiresBlueprint = config.getParameter("requiresBlueprint", true)
    disableTimer = config.getParameter("disableTimer", false)
    
    paneSize = pane.getSize()
    panePose = pane.getPosition()
    if cinematics then pane.setPosition({panePose[1], (panePose[2] + paneSize[2] + 50) * (-1)}) end
    catSimpleInfo = root.assetJson("/d8Arlmenarum/interfaces/craftingPlain/vanillaStyle/catSimpleInfo.json") or {}
    local function updateList()
        
        -- Plain Crafting
            local plainCraftingCFG = root.assetJson("/interface/windowconfig/crafting.config")
			if plainCraftingCFG.paneLayout.windowtitle.title ~= "" then
				craftingStationDatabase.plain.shortdescription = plainCraftingCFG.paneLayout.windowtitle.title
			end
			if plainCraftingCFG.paneLayout.windowtitle.description ~= "" then
				craftingStationDatabase.plain.description = plainCraftingCFG.paneLayout.windowtitle.subtitle
			end
			if (plainCraftingCFG.paneLayout.windowtitle.icon ~= "") and (plainCraftingCFG.paneLayout.windowtitle.icon ~= "/assetmissing.png") then
				craftingStationDatabase.plain.icon = plainCraftingCFG.paneLayout.windowtitle.icon.file
			end
			
            if #plainCraftingCFG.paneLayout.categories.buttons > 0 then
                --craftingStationDatabase.plain.category = {}
                for _, catCfg in ipairs(plainCraftingCFG.paneLayout.categories.buttons) do
                    local simpleInfo = catSimpleInfo[catCfg.data.filter[1]] or {}
                    local newCategory = {
                        shortdescription = simpleInfo.shortdescription or catCfg.data.filter[1] or "",
                        icon = simpleInfo.icon or "/objects/generic/perfectlygenericitem/perfectlygenericitemicon.png",
                        filter = catCfg.data.filter or {}
                    }
                    
                    table.insert(craftingStationDatabase.plain.category, newCategory)
					for _, filter in pairs(catCfg.data.filter or {}) do
						table.insert(craftingStationDatabase.plain.category[1].filter, filter)
					end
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
    if player.isAdmin() then widget.setText("tbSpinCount", "x" .. 1) end
end
local _update = update
local prevSearch = ""
local inQueue = {}
local curRecipeIdentifier
local queued = false
local queueTimer = 0.25
local prevInQueue
local upRecipeIndex = 0
local prevEffList = ""
local hideList = {}
function update(dt)
    _update(dt)
    D8Tooltip:update(dt)
    
    local shouldBeOpen = player.getProperty("Arlmenarum_UI_shouldBeOpen")[paneName]
    if not player.getProperty("Arlmenarum_UI_openedScriptPane")[paneName] then pane.dismiss() end
    --sb.setLogMap("boundPaneName", "%s, shouldBeOpen %s", paneName, shouldBeOpen)
    if doExit ~= not shouldBeOpen then
        if not shouldBeOpen then
            panePose = pane.getPosition()
        end
    end
    doExit = not shouldBeOpen

    if cinematics then
        if doExit then 
            if not exitAchieved then
                exit(dt)
                entryAchieved = false
            end
        elseif not entryAchieved then
            entry(dt)
            exitAchieved = false
        end
    else
        if doExit then
            if not exitAchieved then
                pane.setPosition({-1000, -1000})
                entryAchieved = false
                exitAchieved = true
            end
        elseif not entryAchieved then
            entryAchieved = true
            exitAchieved = false
            pane.setPosition(panePose)
        end
    end
    --sb.setLogMap("paneCfgs", "%s", paneCfgs)
    if paneCfgs.useNearbyStation then objectQuery(dt) end
    if not doExit then
        local effList = copy(listPath)
        if paneCfgs.useSmallIcon then
            effList = copy(listSmollPath)
        end

        if coPopulateList then 
            if coroutine.status(coPopulateList) ~= "dead" then
                local status, error = coroutine.resume(coPopulateList)
                if error then pcall(sb.logError, "%s, %s", (status), sb.print(error)) end
            end
        end
        --sb.setLogMap("1| crafting pane", "(curSearch ~= prevSearch) %s, (player.isAdmin() ~= admin) %s", (curSearch ~= prevSearch), (player.isAdmin() ~= admin))
        if materialTimer <= 0 then
            local hiddenOffset = 0
            if (not player.isAdmin()) or ( (curSearch ~= prevSearch) or (player.isAdmin() ~= admin)) then
                if (player.isAdmin() ~= admin) then
                    populateList(nil, effList)
                end

                if (player.isAdmin() ~= admin) or (curSearch ~= prevSearch) or (effList ~= prevEffList) or (prevFilterHaveMaterials ~= filterHaveMaterials) then
                    upRecipeIndex = 0
                    hideList = {}
                    prevEffList = copy(effList)
                    prevFilterHaveMaterials = copy(filterHaveMaterials)
                end
                
                local listContent = recipeWidgetList or {}
                local maxExec = 20
                if #listContent > 0 then
                    for curIndex = 1, #listContent do
                        if curIndex >= (maxExec) then break end
                        --sb.logInfo("upRecipeIndex %s", 1 + upRecipeIndex)
                        sb.setLogMap("1| craftPane currently checking", "recipe n°%s out of %s", tostring(1 + upRecipeIndex), #listContent)
                        local recipeWidget = listContent[1 + upRecipeIndex]
                        if originalPosition.recipe[tostring(1 + upRecipeIndex)] then widget.setPosition(recipeWidget, originalPosition.recipe[tostring(1 + upRecipeIndex)]) end
                        local data = widget.getData(recipeWidget)
                        local canCraft = true
                        for _, input in pairs(data.inputList) do
                            local itemName = input 
                            if type(itemName) == "table" then itemName = returnItemName(input) end
                            if not itemConfigStorage[itemName] then itemConfigStorage[itemName] = root.itemConfig(itemName) end
                            if itemConfigStorage[itemName].parameters.currency or itemConfigStorage[itemName].config.currency then
                                currency = player.currency(itemName)
                                if not (player.isAdmin() or (currency >= (input.count or input[2]))) then
                                    canCraft = false
                                    break
                                end
                            else
                                if not (player.isAdmin() or player.hasItem(input, data.matchInputParameters)) then
                                    canCraft = false
                                    break
                                end
                            end
                        end
                        local pos = widget.getPosition(recipeWidget)
                        originalPosition.recipe[tostring(1 + upRecipeIndex)] = originalPosition.recipe[tostring(1 + upRecipeIndex)] or pos

                        local hasSearch = true
                        if curSearch ~= "" then
                            local removeColorCode = function(text)
                                local pattern = "%b^;"
                                while string.find(text, pattern) do 
                                    text = string.gsub(text, pattern, "")
                                end
                                return text
                            end
                            local item = widget.itemSlotItem(recipeWidget..".itemIcon")
                            local itemConfig = itemConfigStorage[item.name]
                            itemConfig.parameters = item.parameters
                            local configParameter = function(search)
                                if itemConfig.parameters[search] ~= nil then
                                    return itemConfig.parameters[search]
                                else
                                    return itemConfig.config[search]
                                end
                            end
                            --sb.logInfo("%s, %s", item.name, configParameter("shortdescription"))
                            if not (string.find(string.lower(item.name), removeColorCode(string.lower(curSearch))) or string.find(string.lower(removeColorCode(configParameter("shortdescription"))), removeColorCode(string.lower(curSearch)))) then
                                hasSearch = false
                            end
                        end

                        local identifier = makeIdentifier(data.recipe)
                        local checkQueue = function()
                            if (inQueue[identifier] == nil) or inQueue[identifier] then
                                local rpcDrawable = world.sendEntityMessage(player.id(), "ArlmUI_Crafting_Has", identifier)
                                if rpcDrawable then
                                    if rpcDrawable:finished() then
                                        queued = rpcDrawable:result()
                                        if queued then
                                            inQueue[identifier] = true
                                        else
                                            inQueue[identifier] = false
                                        end
                                    end
                                end
                                sb.setLogMap("1| is the following queued ?", "%s, %s, %s", identifier, queued, os.time())
                            end
                        end
                        checkQueue()

                        local hide = false
                        if filterHaveMaterials then
                            if not canCraft then hide = true end
                        end
                        if inQueue[identifier] then
                            hide = false
                            hideList[recipeWidget] = false
                        end -- we don't hide queued when it the material filter

                        if not hasSearch then
                            hide = true
                        end
                        

                        if hide then
                            hideList[recipeWidget] = true
                        else
                            hideList[recipeWidget] = false
                            widget.setVisible(recipeWidget..".notcraftableoverlay", not canCraft)

                            if inQueue[identifier] then
                                widget.setVisible(recipeWidget..".backgroundQueue", true)
                                widget.setVisible(recipeWidget..".background", false)
                                widget.setVisible(recipeWidget..".notcraftableoverlay", false)
                            else
                                widget.setVisible(recipeWidget..".backgroundQueue", false)
                                widget.setVisible(recipeWidget..".background", true)
                                widget.setVisible(recipeWidget..".notcraftableoverlay", not canCraft)
                            end
                        end
                        

                        data.canCraft = canCraft
                        widget.setData(recipeWidget, data)
                        upRecipeIndex = ((upRecipeIndex or 0) + 1) % (#listContent)
                    end
                end
                --[[
                for recipeIndex, recipeWidget in pairs(recipeWidgetList or {}) do
                    if originalPosition.recipe[tostring(recipeIndex)] then widget.setPosition(recipeWidget, originalPosition.recipe[tostring(recipeIndex)]) end
                    local data = widget.getData(recipeWidget)
                    local canCraft = true
                    for _, input in pairs(data.inputList) do
                        local itemName = input 
                        if type(itemName) == "table" then itemName = returnItemName(input) end
                        if not itemConfigStorage[itemName] then itemConfigStorage[itemName] = root.itemConfig(itemName) end
                        if itemConfigStorage[itemName].parameters.currency or itemConfigStorage[itemName].config.currency then
                            currency = player.currency(itemName)
                            if not (player.isAdmin() or (currency >= (input.count or input[2]))) then
                                canCraft = false
                                break
                            end
                        else
                            if not (player.isAdmin() or player.hasItem(input, data.matchInputParameters)) then
                                canCraft = false
                                break
                            end
                        end
                    end
                    local pos = widget.getPosition(recipeWidget)
                    originalPosition.recipe[tostring(recipeIndex)] = originalPosition.recipe[tostring(recipeIndex)] or pos

                    local hasSearch = true
                    if curSearch ~= "" then
                        local removeColorCode = function(text)
                            local pattern = "%b^;"
                            while string.find(text, pattern) do 
                                text = string.gsub(text, pattern, "")
                            end
                            return text
                        end
                        local item = widget.itemSlotItem(recipeWidget..".itemIcon")
                        local itemConfig = itemConfigStorage[item.name]
                        itemConfig.parameters = item.parameters
                        local configParameter = function(search)
                            if itemConfig.parameters[search] ~= nil then
                                return itemConfig.parameters[search]
                            else
                                return itemConfig.config[search]
                            end
                        end
                        --sb.logInfo("%s, %s", item.name, configParameter("shortdescription"))
                        if not (string.find(string.lower(item.name), removeColorCode(string.lower(curSearch))) or string.find(string.lower(removeColorCode(configParameter("shortdescription"))), removeColorCode(string.lower(curSearch)))) then
                            hasSearch = false
                        end
                    end

                    local hide = false
                    if filterHaveMaterials then
                        if not canCraft then
                            hide = true
                        end
                    end
                    if not hasSearch then
                        hide = true
                    end

                    if hide then
                        hideList[recipeWidget] = true
                    else
                        hideList[recipeWidget] = false
                        widget.setVisible(recipeWidget..".notcraftableoverlay", not canCraft)
                        local identifier = ""
                        identifier = identifier .. "I" .. tostring(#(data.recipe.input or {}))
                        if #(data.recipe.input or {}) > 0 then
                            identifier = identifier .. (getshortdescription(data.recipe.input[1]) or returnItemName(data.recipe.input[1]))
                        end
                        identifier = identifier .. "IC" .. tostring(#(data.recipe.currencyInputs or {}))
                        identifier = identifier .. "O" .. (getshortdescription(data.recipe.output) or returnItemName(data.recipe.output))
                        local checkQueue = function()
                            if (inQueue[identifier] == nil) or inQueue[identifier] then
                                local rpcDrawable = world.sendEntityMessage(player.id(), "ArlmUI_Crafting_Has", identifier)
                                if rpcDrawable then
                                    if rpcDrawable:finished() then
                                        queued = rpcDrawable:result()
                                        if queued then
                                            inQueue[identifier] = true
                                        else
                                            inQueue[identifier] = false
                                        end
                                    end
                                end
                                sb.setLogMap("1 queued", "%s, %s, %s", identifier, queued, os.time())
                            end
                        end
                        checkQueue()

                        if inQueue[identifier] then
                            widget.setVisible(recipeWidget..".backgroundQueue", true)
                            widget.setVisible(recipeWidget..".background", false)
                            widget.setVisible(recipeWidget..".notcraftableoverlay", false)
                        else
                            widget.setVisible(recipeWidget..".backgroundQueue", false)
                            widget.setVisible(recipeWidget..".background", true)
                            widget.setVisible(recipeWidget..".notcraftableoverlay", not canCraft)
                        end
                    end
                    

                    data.canCraft = canCraft
                    widget.setData(recipeWidget, data)
                end
                ]]
                layout:resize(effList, hideList, recipeWidgetList, true)
                admin = player.isAdmin()
                prevSearch = copy(curSearch)
            end
            --materialTimer = 0.5
        else
            materialTimer = materialTimer - dt
        end

        if textboxTimer > 0 then
            textboxTimer = textboxTimer - dt
        elseif textboxTimer > -404 then
            textboxTimer = -404
            curSearch = widget.getText("textbox")
        end

        local select = widget.getListSelected(effList)
        if select then
            if not admin then
                local checkQueue = function()
                    if (inQueue[curRecipeIdentifier] == nil) or inQueue[curRecipeIdentifier] then
                        local rpcDrawable = world.sendEntityMessage(player.id(), "ArlmUI_Crafting_Has", curRecipeIdentifier)
                        if rpcDrawable then
                            if rpcDrawable:finished() then
                                queued = rpcDrawable:result()
                                if queued then
                                    inQueue[curRecipeIdentifier] = true
                                else
                                    inQueue[curRecipeIdentifier] = false
                                end
                            end
                        end
                        sb.setLogMap("1 queued", "%s, %s, %s", curRecipeIdentifier, queued, os.time())
                    end
                end
                if (queueTimer or 0.25) > 0 then
                    queueTimer = (queueTimer or 0.25) - dt
                else
                    queueTimer = 0.25
                    --checkQueue()
                end
                checkQueue()
            end
            if (prevInQueue ~= inQueue[curRecipeIdentifier]) or inQueue[curRecipeIdentifier] then
                if inQueue[curRecipeIdentifier] then
                    if type(queued) == "table" then
                        widget.setVisible("btnCraft", false)
                        widget.setVisible("btnStopCraft", true)
                        widget.setText("tbSpinCount", "x"..queued.time)
                        widget.setItemSlotProgress("currentRecipeIcon", math.max(1 - queued.progress, 0))
                    end
                else
                    widget.setVisible("btnCraft", true)
                    widget.setVisible("btnStopCraft", false)
                    widget.setItemSlotProgress("currentRecipeIcon", 1)
                end
                prevInQueue = copy(inQueue[curRecipeIdentifier])
            end
        end
    end
end

function uninit()
    if (not player.getProperty("Arlmenarum_UI_openedScriptPane")[paneName]) or doExit then
        if root.setConfigurationPath then
            if not root.getConfiguration("arlmenarumUI") then root.setConfiguration("arlmenarumUI", {}) end
            --root.setConfigurationPath("arlmenarumUI.craftingPlain", paneCfgs or {})
        end
        if root.assetJson("/arlmenarumUI.config")["customBoundPane"][config.getParameter("boundPane")] then
            interface.bindRegisteredPane(config.getParameter("boundPane"))["dismiss"]()
        end
        local temp = player.getProperty("Arlmenarum_UI_openedScriptPane") or {}
        temp[paneName] = false
        player.setProperty("Arlmenarum_UI_openedScriptPane", temp)

        local temp = player.getProperty("Arlmenarum_UI_shouldBeOpen") or {}
        temp[paneName] = false
        player.setProperty("Arlmenarum_UI_shouldBeOpen", temp)
        pane.dismiss()
    end
    D8Tooltip:uninit()
end

local plainCraft = {}
function populateSource()
    local firstAdded = nil
    local sourceList = {}
    for catName, catCfg in pairs(sourceList or {}) do
        if catCfg.plain then plainCraft[catName] = catCfg end
    end
        
    for id, cfg in pairs(craftingStationDatabase) do 
        if cfg.plain then
            cfg.catName = id
            table.insert(sourceList, cfg)
        end
    end
    table.sort(sourceList, function(a, b)
        return (a.priority or 0) > (b.priority or 0)
    end)
    widget.clearListItems(sourceListPath)
    for _, catCfg in pairs(sourceList or {}) do 
        local catName = catCfg.catName
        local id = widget.addListItem(sourceListPath)
        local path = sourceListPath .. "." .. id
        widget.setImage(path .. ".icon", catCfg.icon or "/assetmissing.png")
        catCfg.tooltipText = (catCfg.shortdescription or "")
        if catCfg.description ~= nil and catCfg.description ~= "" then 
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
        if catCfg.description ~= nil and catCfg.description ~= "" then 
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
        --sb.setLogMap("2 |objectQueryTimer", "%s", objectQueryTimer)
        
        if objectQueryTimer > 0 then objectQueryTimer = objectQueryTimer - dt else
            objectQueryTimer = 1.5
            local objectQuery = world.objectQuery(world.entityPosition(player.id()), playerConfig.interactRadius)
            local returnFilter = function(objectId)
                if not objectAnalisesStorage[tostring(objectId)] then
                    objectAnalisesStorage[tostring(objectId)] = (world.getObjectParameter(objectId, "interactData") or {}).filter
                    local upgradeStages = world.getObjectParameter(objectId, "upgradeStages")
                    local startingUpgradeStage = world.getObjectParameter(objectId, "startingUpgradeStage") or 1
                    if upgradeStages then
                        if (upgradeStages[startingUpgradeStage] or {}).interactData then
                            objectAnalisesStorage[tostring(objectId)] = (upgradeStages[startingUpgradeStage] or {}).interactData.filter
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
                if not scannedObject[objectParam.objectName .. objectParam.shortdescription .. objectParam.description] then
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
                                    filter = {}
                                }
                            }
                        }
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
                        local interactData = (objectParam.interactData or {})
                        local upgradeStages = world.getObjectParameter(objectId, "upgradeStages")
                        local startingUpgradeStage = world.getObjectParameter(objectId, "startingUpgradeStage") or 1
                        local scripts = world.getObjectParameter(objectId, "scripts")
                        --sb.logInfo("objectParam %s(%s) : %s", objectId, world.entityName(objectId), sb.printJson(objectParam, 1))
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
                        
                        if (iConfig or {}).paneLayout then
                            if iConfig.paneLayout.windowtitle then
                                newSource.shortdescription = iConfig.paneLayout.windowtitle.title
                                newSource.description = iConfig.paneLayout.windowtitle.subtitle
                            end
                        end

                        if (iConfig or {}).paneLayout then
                            if iConfig.paneLayout.windowtitle then
                                newSource.icon = (iConfig.paneLayout.windowtitle.icon or {}).file
                            end
                        end
                        if not newSource.icon then
                            newSource.icon = objectParam.inventoryIcon or "/interface/crafting/craftingicon.png"
                        end
                        
                        newSource.filter = interactData.filter or (objectParam.interactData or {}).filter or (iConfig or {}).filter
                        newSource.category[1].filter = {}
                        newSource.noCategoryFilters = interactData.noCategoryFilters or (iConfig or {}).noCategoryFilters
                        if interactData.recipes then
                            newSource.recipes = interactData.recipes
                        end
                        addFilterToAll(newSource.filter)
                        if string.find(sb.printJson(scripts), "frogfurnishing.lua") then
                            -- use frog furnishing script... using a gutted version of it interactAction
                            local buyFactor = world.getObjectParameter(objectId, "buyFactor", root.assetJson("/merchant.config").defaultBuyFactor)
                            local generateRecipe = function(itemName, category)
                                return {
                                    input = { {"money", math.floor(buyFactor * (root.itemConfig(itemName).config.price or root.assetJson("/merchant.config").defaultItemPrice))} },
                                    output = itemName,
                                    groups = { category }
                                }
                            end
                            local addRecipes = function(items, category)
                                if not newSource.recipes then newSource.recipes = {} end
                                for i, item in ipairs(items) do
                                    newSource.recipes[#newSource.recipes + 1] = generateRecipe(item, category)
                                end
                            end
                            local storeInventory = world.getObjectParameter(objectId, "storeInventory")
                            addRecipes(storeInventory.deeds, "deeds")
                            addRecipes(storeInventory.furniture, "furniture")
                            
                            local rotationTime = world.getObjectParameter(objectId, "rotationTime")
                            local featureCycle = math.floor(os.time() / (rotationTime * #storeInventory.featured))
                            math.randomseed(featureCycle)
                            shuffle(storeInventory.featured)
                            math.randomseed(util.seedTime())
                            local currentFeature = math.floor(os.time() / rotationTime) % #storeInventory.featured + 1
                            addRecipes(storeInventory.featured[currentFeature], "featured")

                        end
                        
                        if (iConfig or {}).paneLayout then
                            if iConfig.paneLayout.categories then
                                for _, cfg in ipairs(iConfig.paneLayout.categories.buttons) do 
                                    local info = catSimpleInfo[cfg.data.filter[1]] or {}
                                    addFilterToAll(cfg.data.filter)
                                    local newCat = {
                                        shortdescription = info.shortdescription or cfg.data.filter[1],
                                        icon = info.icon or "/objects/generic/perfectlygenericitem/perfectlygenericitemicon.png",
                                        filter = cfg.data.filter
                                    }
                                    table.insert(newSource.category, newCat)
                                end
                            end
                        end
                        local _requiresBlueprint = interactData.requiresBlueprint
                        if _requiresBlueprint == nil then
                            _requiresBlueprint = (iConfig or {}).requiresBlueprint
                            if _requiresBlueprint == nil then
                                _requiresBlueprint = true
                            end
                        end
                        if interactData.paneLayoutOverride then
                            if interactData.paneLayoutOverride.windowtitle.title then
                                newSource.shortdescription = interactData.paneLayoutOverride.windowtitle.title
                            end
                            if interactData.paneLayoutOverride.windowtitle.subtitle then
                                newSource.description = interactData.paneLayoutOverride.windowtitle.subtitle
                            end
                            if interactData.paneLayoutOverride.windowtitle.icon then
                                newSource.icon = interactData.paneLayoutOverride.windowtitle.icon.file
                            end

                            if interactData.paneLayoutOverride.categories then
                                for _, cfg in ipairs(interactData.paneLayoutOverride.categories.buttons or {}) do 
                                    local info = catSimpleInfo[cfg.data.filter[1]] or {}
                                    addFilterToAll(cfg.data.filter)
                                    local newCat = {
                                        shortdescription = info.shortdescription or cfg.data.filter[1],
                                        icon = info.icon or "/objects/generic/perfectlygenericitem/perfectlygenericitemicon.png",
                                        filter = cfg.data.filter
                                    }
                                    table.insert(newSource.category, newCat)
                                end
                                
                            end
                            if interactData.paneLayoutOverride.requiresBlueprint then
                                _requiresBlueprint = interactData.paneLayoutOverride.requiresBlueprint
                            end
                        end
                        
                        --sb.logInfo("interactData %s, iConfig %s", sb.printJson(interactData), sb.printJson(iConfig))
                        for i = 1, #newSource.category do 
                            newSource.category[i].parentId = objectId
                            newSource.category[i].requiresBlueprint = _requiresBlueprint
                            if newSource.category[i].requiresBlueprint == nil then
                                newSource.category[i].requiresBlueprint = true
                            end
                            if not requiresBlueprint then
                                --newSource.category[i].requiresBlueprint = false
                            end
                        end
                        newSource.description = "^gray;" .. newSource.description

                        if not (#newSource.category > 1) then
                            newSource.noCategoryFilters = true
                        end
						
						if (newSource.shortdescription == "") or (newSource.shortdescription == " ") then
                            newSource.shortdescription = objectParam.shortdescription
                        end
                        if (newSource.description == "") or (newSource.description == "^gray; ") then
                            newSource.description = objectParam.description
                        end
						if (newSource.icon == "/assetmissing.png") or (newSource.icon == "") then 
							newSource.icon = world.getObjectParameter(objectId, "inventoryIcon")
						end
						if not string.find(newSource.icon, "/") then 
                            itemConfigStorage[objectParam.objectName] = itemConfigStorage[objectParam.objectName] or root.itemConfig(objectParam.objectName)
							newSource.icon = itemConfigStorage[objectParam.objectName].directory .. newSource.icon
						end
						--sb.logInfo("%s : %s", objectParam.objectName .. objectParam.shortdescription .. objectParam.description, sb.printJson({shortdescription = newSource.shortdescription, description = newSource.description, icon = newSource.icon}))
                        if interactData.printer or (objectParam.interactData or {}).printer or iConfig.printer then return end
                        objectSource[objectParam.objectName .. objectParam.shortdescription .. objectParam.description] = newSource
                        --sb.logInfo("%s added as recipe source", objectParam.objectName .. objectParam.shortdescription .. objectParam.description)
                    end
					
                    local objectFilters = craftingStationDatabase[objectParam.objectName] or returnFilter(objectId)
                    if (objectParam.createdBy or objectParam.madeBy) or (not craftingStationDatabase[objectParam.objectName]) then
                        objectFilters = pcall(returnFilter, objectId)
                    end
                    --sb.setLogMap("2 |object ".. objectParam.objectName.. "" .. objectId, "%s, %s", objectFilters, objectParam.interactAction)
                    if (objectFilters or objectParam.interactAction == "OpenCraftingInterface") and not scannedObject[objectParam.objectName .. objectParam.shortdescription .. objectParam.description] then
                        objectInRange[tostring(objectId)] = true

                        if not objectSource[objectParam.objectName .. objectParam.shortdescription .. objectParam.description] then
                            pcall(toSourceWidget, objectId)
                            addedSource = true
                        end
                        --objectSourceWidget
                    end
                    scannedObject[objectParam.objectName .. objectParam.shortdescription .. objectParam.description] = true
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
            --sb.logInfo("sauceSelected filter %s, group %s", data.filter, data.group)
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
                    --sb.logInfo("data.recipes %s", #data.recipes)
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
                if catCfg.description ~= nil and catCfg.description ~= "" then 
                    catCfg.tooltipText = catCfg.tooltipText .. "\n" .. (catCfg.description or "")
                end
                catCfg.noCategoryFilters = data.noCategoryFilters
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
            local databaseName = catListPath..".".. (data.parentId or "") .. sb.printJson(data.filter or data.group)
            if not recipeListStorage[databaseName] then
                --sb.logInfo("catSelected filter %s, group %s", data.filter, data.group)
                recipeListStorage[databaseName] = prepareList(categoryRecipes, data.filter or data.group, data.noCategoryFilters)
            end
            local displayedRecipeList = recipeListStorage[databaseName]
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
    local getSpinCount = function()
        local tbSpinCount = widget.getText("tbSpinCount")
        tbSpinCount = string.gsub(tbSpinCount, "x", "")
        return tonumber(tbSpinCount)
    end
    function prepareList(recipes, filters, noCategoryFilters)
        local list = filter(recipes, filters, noCategoryFilters)
        -- if im not wrong the game does an "any" search when it come to filters meaning that only one filter need to be correct for the recipes to appear
        --sb.logInfo("list %s", #list)
        if not list then
            --sb.logInfo("filter returned nil!!!")
            return {}
        end
        table.sort(list, function(a, b)
            local ashortdescription, bshortdescription = string.lower(getshortdescription(a.output or a.output)), string.lower(getshortdescription(b.output or b.output))
            return ashortdescription < bshortdescription
        end)

        return list
    end
    local lastSelectedRecipe
    local recipePopDelay = 0
    function populateList(_recipeList, _listPath, requiresBlueprint)
        local _recipeList, requiresBlueprint = (_recipeList or prevRecipeListCfg._recipeList), requiresBlueprint
        --sb.logInfo("requiresBlueprint %s", requiresBlueprint)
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
                    --sb.logInfo("%s | added %s", returnItemName(recipe.output), add)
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
                    local itemName = returnItemName(recipe.output)
                    
                    if not itemConfigStorage[itemName] then
                        itemConfigStorage[itemName] = root.itemConfig(itemName)
                    end
                    local itemConfig = itemConfigStorage[itemName]
                    local shortdescription = (recipe.output.parameters or recipe.output[3] or {}).shortdescription or itemConfig.config.shortdescription
                    local price = (recipe.output.parameters or recipe.output[3] or {}).price
                    if not price then price = itemConfig.config.price end
                    if not shortdescription then pcall(sb.logError, recipe.output) end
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
                            parameters = (recipe.output.parameters or recipe.output[3] or {}),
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
            layout:reset(_listPath)
            upRecipeIndex = 0
            hideList = {}
            sb.setLogMap("1 |Recipe Populate Co Status", "Finished adding %s recipes in %ss", addedCount, time)
        end)
        local status, error = coroutine.resume(coPopulateList, _recipeList, _listPath)
        if error then pcall(sb.logError, "%s, %s", (status), pcall(sb.print, error) or "Error Code Couldn't Be Printed") end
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
                    return (itemCfg.parameters or itemCfg[3] or {})[paramName] or itemCfg.config[paramName]
                end
                
                widget.setItemSlotItem("currentRecipeIcon", itemCfg)
                populateCraftDescription("description", itemCfg)
                lastSelectedRecipe = sb.printJson(data.recipe)
                curRecipe = data.recipe
                
                curRecipeIdentifier = makeIdentifier(data.recipe)
                
                --sb.logInfo("curRecipeIdentifier %s", curRecipeIdentifier)
                queued = false
                local rpcDrawable = world.sendEntityMessage(player.id(), "ArlmUI_Crafting_Has", curRecipeIdentifier)
                if rpcDrawable then
                    if rpcDrawable:finished() then
                        queued = rpcDrawable:result()
                        if queued then
                            inQueue[curRecipeIdentifier] = true
                        else
                            inQueue[curRecipeIdentifier] = false
                        end
                    end
                end
                sb.setLogMap("1| is the following queued ?", "%s, %s, %s", curRecipeIdentifier, queued, os.time())
                if data.canCraft then
                    widget.setText("tbSpinCount", "x" .. 1)
                else
                    widget.setText("tbSpinCount", "x" .. 0)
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
            local craftNumber = getSpinCount()
            if craftNumber > getMaxCraft(curRecipe) then
                craftNumber = getMaxCraft(curRecipe)
                widget.setText("tbSpinCount", "x"..getMaxCraft(curRecipe))
            end
            local data = widget.getData(effList.."."..select)
            if data then
                local newCraft = {
                    time = craftNumber,
                    duration = data.recipe.duration or 0.0125,
                    input = data.recipe.input,
                    currencyInputs = data.recipe.currencyInputs,
                    output = data.recipe.output,
                    matchInputParameters = data.matchInputParameters,
                    id = curRecipeIdentifier
                }
                if paneCfgs.skipDuration then newCraft.duration = 0.0125 end
                ArlmUI.messageSelf("ArlmUI_Crafting_Add", newCraft)
                inQueue[curRecipeIdentifier] = true
                local number = getSpinCount()
                local max = getMaxCraft(curRecipe)
                if number > max then
                    widget.setText("tbSpinCount", "x"..max)
                end
            end     
        end
    end

    function btnStopCraft()
        local effList = copy(listPath)
        if paneCfgs.useSmallIcon then
            effList = copy(listSmollPath)
        end
        local select = widget.getListSelected(effList)
        if select then
            local craftNumber = getSpinCount()
            local data = widget.getData(effList.."."..select)
            if data then
                local newCraft = {
                    time = craftNumber,
                    duration = data.recipe.duration or 0.0125,
                    input = data.recipe.input,
                    currencyInputs = data.recipe.currencyInputs,
                    output = data.recipe.output,
                    matchInputParameters = data.matchInputParameters,
                    id = curRecipeIdentifier
                }
                if paneCfgs.skipDuration then newCraft.duration = 0.0125 end
                ArlmUI.messageSelf("ArlmUI_Crafting_Remove", newCraft, craftNumber, true)
                inQueue[curRecipeIdentifier] = false
                local number = getSpinCount()
                local max = getMaxCraft(curRecipe)
                if number > max then
                    widget.setText("tbSpinCount", "x"..max)
                end
            end     
        end
    end

    spinCount = {}
    function spinCount.up()
        if widget.itemSlotItem("currentRecipeIcon") then
            local number = getSpinCount()
            local max = 1
            local min = 0
            if curRecipe then
                max = getMaxCraft(curRecipe)
                if max > 0 then
                    min = 1
                end
            end
            number = math.max((number + 1) % (max + 1), min)
            widget.setText("tbSpinCount", "x"..number)
        end
    end

    function spinCount.down()
        if widget.itemSlotItem("currentRecipeIcon") then
            local number = getSpinCount()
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
            widget.setText("tbSpinCount", "x"..number)
        end
    end

    function getMaxCraft(recipe)
        local maxCraft = function()
            local maxAmount = 9999
            --sb.logInfo("recipe.input %s", recipe.input)
            for _, input in pairs(recipe.input) do
                if input[1] then
                    input = {
                        name = input[1],
                        count = input[2] or 1,
                        parameters = input[3] or {}
                    }
                end
                --sb.logInfo("recipe.input %s", input)
                local ref = copy(input)
                if type(ref) == "string" then
                    ref = {
                        name = recipe.input[1],
                        count = 1,
                        parameters = recipe.input[3] or {}
                    }
                    input = {
                        name = recipe.input[1],
                        count = recipe.input[2] or 1,
                        parameters = recipe.input[3] or {}
                    }
                end
                ref.count = 1
                if (input.count or 0) > 0 then
                    if itemIsCurrency(ref) then
                        local itemName = returnItemName(ref)
                        local currencyAmount = player.currency(itemName)
                        maxAmount = math.min(maxAmount, math.floor(currencyAmount / input.count))
                    else
                        local itemAmount = player.hasCountOfItem(ref, recipe.matchInputParameters)
                        maxAmount = math.min(maxAmount, math.floor(itemAmount / input.count))
                    end
                end
            end
            return maxAmount
        end
        
        if player.isAdmin() then
            return 9999
        else
            --sb.logInfo("canCraft %s", maxCraft())
            return maxCraft()
        end
    end
--

-- button
    function checkedButton(name)
        --sb.logInfo("%s", name)
        if name == "btnFilterHaveMaterials" then
            filterHaveMaterials = widget.getChecked("btnFilterHaveMaterials")
            root.setConfigurationPath("crafting.filterHaveMaterials", filterHaveMaterials)
            materialTimer = 0
        elseif name == "btnUseSmollIcon" then
            paneCfgs.useSmallIcon = widget.getChecked("btnUseSmollIcon")
            root.setConfigurationPath("crafting.useSmallIcon", widget.getChecked("btnUseSmollIcon"))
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
            --sb.logInfo("useSmallIcon %s", paneCfgs.useSmallIcon)
        end
    end
--

-- TextBox
    function textboxFinish(name)
        if name == "textbox" then
            curSearch = widget.getText("textbox")
            textboxTimer = -404
        elseif name == "tbSpinCount" then
            if not string.find(widget.getText("tbSpinCount"), "x") then
                widget.setText("tbSpinCount", "x" .. widget.getText("tbSpinCount"))
            end
            if widget.itemSlotItem("currentRecipeIcon") then
                if curRecipe then
                    --sb.logInfo("getMaxCraft %s", getMaxCraft(curRecipe))
                    local max = getMaxCraft(curRecipe)
                    if max > 0 then
                        --sb.logInfo("getSpinCount %s", getSpinCount())
                        if getSpinCount() == 0 then
                            widget.setText("tbSpinCount", "x" .. 1)
                        elseif getSpinCount() > max then
                            widget.setText("tbSpinCount", "x" .. max)
                        end
                    end
                end
            end
        end
        widget.blur(name)
    end
    
    function textboxUpdate(name)
        if name == "textbox" then
            textboxTimer = 5
        elseif name == "tbSpinCount" then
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
        --sb.setLogMap("2|createTooltip", "cursorPos %s, %s", mousePosition, vec2.mul(input.mousePosition(), 1 / interface.scale()))
        if widgetName then
            local index = copy(widgetName)
            for _, remove in ipairs(removes) do 
                index = string.gsub(index, remove, "")
            end
            if lastTooltipFrom ~= index then
                D8Tooltip:scriptTipClosed()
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
                if not data.inputList then D8Tooltip:scriptTipClosed() end
                player.setProperty("d8TooltipUtilCursorPos", mousePosition)
            else
                D8Tooltip:scriptTipClosed()
            end
            lastTooltipFrom = index
        end
        if not widgetName then D8Tooltip:scriptTipClosed() end

        return tooltip
    end
--