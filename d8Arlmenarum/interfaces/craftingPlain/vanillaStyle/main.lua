require("/d8Arlmenarum/interfaces/craftingPlain/base.lua")
require "/shared/darkcraft8/d8ToolTipUtil/tooltips.lua"
require "/d8Arlmenarum/System/vanilla/util/interface/layout.lua"
require "/d8Arlmenarum/System/vanilla/util/recipe.lua"

require "/scripts/vec2.lua"
require "/scripts/poly.lua"
--[[
    The Proximity Crafting Pane or Proximity Recipe Queueur,
    A overly engineered pane that allow player to queue recipe so they can work on other things...
      it should only dismiss/uninit when the player ins't loaded so that it doesn't need to load again all the recipes in the game,
      the pane recipe list get checked only when it currently displayed/shown to preserve performance.

    Currently Known Issues :
    - Sometime the pane will refuse to scan object after they where unloaded
    - Depending on an unknown factor, the pane may chose to not register valid crafting station
    - Profession Crafting Station From RPG Growth get registered even when the player isn't the correct profession
]]
local additionLimit = 20
local additionCount = 0
local coPopulateList
local paneCfgs = { 
    useSmallIcon = false,
    skipDuration = false,
    useNearbyStation = false -- Buggy
}
local itemConfigStorage = {}
local itemRecipeList = {}
local recipeOutput = {}
local curRecipe
local globalyRequiresBlueprint = true
local listPath = "recipe.list"
local listSmollPath = "recipe.listSmoll"
local sourceListPath = "sources.list"
local catListPath = "category.list"
local playerConfig = {}
local objectQueryTimer = 0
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

local itemIsCurrency = function(item)
    local itemName = arlm_recipeFunc.itemName(item)
    if not itemConfigStorage[itemName] then itemConfigStorage[itemName] = root.itemConfig(itemName) end
    return itemConfigStorage[itemName].parameters.currency or itemConfigStorage[itemName].config.currency
end
local function getshortdescription(item)
    local itemName = item 
    if type(itemName) == "table" then
        itemName = arlm_recipeFunc.itemName(item)
    end
    if not itemName then pcall(sb.logError, "coudln't find shortdescription for %s", item) return "AssetMissing" end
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
    id = id .. "I" .. tostring(util.tableSize(recipe.input or {}))
    if util.tableSize(recipe.input or {}) > 0 then
        id = id .. (getshortdescription(recipe.input[1]) or arlm_recipeFunc.itemName(recipe.input[1]))
    end
    id = id .. "IC" .. tostring(util.tableSize(recipe.currencyInputs or {}))
    id = id .. "O" .. (getshortdescription(recipe.output) or arlm_recipeFunc.itemName(recipe.output))
    return id
end
local filterHaveMaterials = false
local materialTimer = 0
local originalPosition = {
    source = {},
    recipe = {}
}
local admin = false

local paneName
local cinematics = true
local firstInit = false

local _update = update
local prevSearch = ""
local inQueue = {}
local curRecipeIdentifier = "Null"
local queued = false
local queueTimer = 0.25
local prevInQueue = {}
local upRecipeIndex = 0
local prevEffList = ""
local hideList = {}
local plainCraft = {}
local isNegativeCord = function(vector2D)
    if vector2D[1] < 0 then return true end
    if vector2D[2] < 0 then return true end
    return false
end
local initTimer = 2
local stateWidgetText = "Initialising"

local nextSourceData
local adminMode = false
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
        --target = {0, 0}
        if not vec2.eq(pane.getPosition(), target) then
            pane.setPosition(vec2.approach(pane.getPosition(), target, dt * (60 * 64)))
        else
            exitAchieved = true
        end
    end
--

craftingStationDatabase = {}
function init() -- happen before displayed
    -- might need to optimize craftingStationDatabase into separate json files...
    
    if not shared.ArlmUI then -- in case i move this elsewhere and make arlm:UI into a hotswap only mod, or if you use a fork of osb that doesn't support "lua smuggling"
        craftingStationDatabase = root.assetJson("/d8Arlmenarum/interfaces/craftingPlain/vanillaStyle/craftingStationDatabase.json")
    else
        craftingStationDatabase = shared.ArlmUI.craftingStationDatabase
    end

    if config.getParameter("useNearbyStation") then paneCfgs.useNearbyStation = true end
    if paneCfgs.useNearbyStation then
        pane.setTitle(ArlmUI.localize("<d8Arlmenarum_UI_ProxTitleCraft_ObjectFetching>"), ArlmUI.localize("<d8Arlmenarum_UI_ProxSubtitleCraft_ObjectFetching>"))
    else
        pane.setTitle(ArlmUI.localize("<d8Arlmenarum_UI_ProxTitleCraft>"), ArlmUI.localize("<d8Arlmenarum_UI_ProxSubtitleCraft>"))
    end
    adminMode = player.isAdmin()
    widget.setText("state", stateWidgetText)
    --ArlmUI_playerProperty = player.getProperty("Arlmenarum_UI") or {}
    D8Tooltip:init()
    paneName = config.getParameter("boundPaneName", "ReplaceMe")
    world.sendEntityMessage(player.id(), "arlm_UI_openPaneCheck", paneName)
    
    local n = {
        paneHandler = {
            openScriptPane = {},
            dismissScriptPane = {}
        }
    }
    n.paneHandler.openScriptPane[paneName] = true
    n.paneHandler.dismissScriptPane[paneName] = false
    ArlmUI.setProperty(n)
    
	if config.getParameter("hideBoundPane") then
        world.sendEntityMessage(player.id(), "arlm_UI_hideBoundPane", paneName)
    end

    filterHaveMaterials = widget.getChecked("btnFilterHaveMaterials")
    paneCfgs.useSmallIcon = widget.getChecked("btnUseSmollIcon")
    
    globalyRequiresBlueprint = config.getParameter("requiresBlueprint", true)
    paneCfgs.skipDuration = config.getParameter("disableTimer", false)
    playerConfig = root.assetJson("/player.config")

    scannedObject = scannedObject or {}
    objectSourceWidget = objectSourceWidget or {}
    objectAnalisesStorage = objectAnalisesStorage or {}
    objectSource = objectSource or {}

    paneSize = paneSize or pane.getSize()
    panePose = panePose or pane.getPosition()
    if isNegativeCord(panePose) then panePose = {0,0} end
    addUpdState("running", function(dt)
        if initTimer > 0 then initTimer = initTimer - 1 else
            if paneCfgs.useNearbyStation then objectQuery(dt) end
        end
        for index, cfg in pairs(objectSourceWidget) do
            if player.uniqueId() ~= cfg.entityId then 
            if not world.entityExists(cfg.entityId) then
                removeSource(cfg)
            else -- dist based removal... somewhat buggy
                if not true then -- simple bool toggle to disable when not working on it
                --[[
                    Current issue(s) :
                    - for some reason sometime the object is added two time if the player move around too quickly
                ]]
                local objects = objectsInInteractionRange()
                local remove = true
                for _, e in pairs(objects or {}) do 
                    if e == cfg.entityId then
                    remove = false
                    end
                end

                if remove then
                    if not adminMode then
                    removeSource(cfg)
                    end
                end
                end
            end
            end
        end

        if nextSourceData then
            if coroutine.status(nextSourceData) ~= "dead" then
            local status, error = coroutine.resume(nextSourceData)
            if error then 
                local success = pcall(sb.logError, "%s, %s, %s, %s, %s", (status), pcall(sb.print, error))
                if success then stateWidgetText = sb.print(error) else stateWidgetText = "Unprintable Error" end
            end
            return
            end
        end
        if coPopulateList then 
            if coroutine.status(coPopulateList) ~= "dead" then
            local status, error = coroutine.resume(coPopulateList)
            if error then 
                pcall(sb.logError, "%s, %s", (status), sb.print(error))
                stateWidgetText = sb.print(error)
            end
            return
            end
        end
        
        if not doExit then
            local effList = copy(listPath)
            if paneCfgs.useSmallIcon then
            effList = copy(listSmollPath)
            end
            adminMode = player.isAdmin() or overrideAdmin
            --sb.setLogMap("1| crafting pane", "(curSearch ~= prevSearch) %s, (adminMode ~= admin) %s", (curSearch ~= prevSearch), (adminMode ~= admin))
            if materialTimer <= 0 then
            local hiddenOffset = 0
            if (not adminMode) or ( (curSearch ~= prevSearch) or (adminMode ~= admin)) then
                if (adminMode ~= admin) then
                populateSource()
                populateList(nil, effList)
                end

                if (adminMode ~= admin) or (curSearch ~= prevSearch) or (effList ~= prevEffList) or (prevFilterHaveMaterials ~= filterHaveMaterials) then
                upRecipeIndex = 0
                hideList = {}
                prevEffList = copy(effList)
                prevFilterHaveMaterials = copy(filterHaveMaterials)
                end
                
                local listContent = recipeWidgetList or {}
                local maxExec = 20
                if util.tableSize(listContent) > 0 then
                for curIndex = 1, util.tableSize(listContent) do
                    if curIndex >= (maxExec) then break end
                    if upRecipeIndex == 0 then arlm_recipeFunc.resetPreviousItemCount() end
                    --sb.logInfo("upRecipeIndex %s", 1 + upRecipeIndex)
                    sb.setLogMap("1| craftPane currently checking", "recipe n°%s out of %s", tostring(1 + upRecipeIndex), util.tableSize(listContent))
                    local recipeWidget = listContent[1 + upRecipeIndex]
                    if not dataTempStorage[recipeWidget] then dataTempStorage[recipeWidget] = widget.getData(recipeWidget) end
                    local data = dataTempStorage[recipeWidget]
                    local canCraft = true
                    if not adminMode then
                    local _recipe = {
                        input = itemRecipeList[data.identifier].input, 
                        currencyInput = itemRecipeList[data.identifier].currencyInputs, 
                        matchInputParameters = itemRecipeList[data.identifier].matchInputParameters
                    }
                    local canCraftNum = (arlm_recipeFunc.canCraft(_recipe, true, adminMode) or 0)
                    if not (canCraftNum > 0) then
                        canCraft = false
                    end
                    end

                    local hasSearch = true
                    if curSearch ~= "" then
                    local removeColorCode = function(text)
                        local pattern = "%b^;"
                        while string.find(text, pattern) do 
                        text = string.gsub(text, pattern, "")
                        end
                        return text
                    end
                    local item = recipeOutput[data.identifier]--widget.itemSlotItem(recipeWidget..".itemIcon")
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
                    if not data.identifier then
                    local _recipe = {
                        input = itemRecipeList[data.identifier].input, 
                        currencyInput = itemRecipeList[data.identifier].currencyInputs, 
                        matchInputParameters = itemRecipeList[data.identifier].matchInputParameters,
                        output = recipeOutput[data.identifier]
                    }
                    sb.logInfo("making id during update for %s", _recipe) 
                    data.identifier = makeIdentifier(_recipe) 
                    end
                    local identifier = data.identifier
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
                    upRecipeIndex = ((upRecipeIndex or 0) + 1) % (util.tableSize(listContent))
                end
                end
                layout:resize(effList, hideList, recipeWidgetList, true)
                admin = adminMode
                prevSearch = copy(curSearch)
            end
            materialTimer = 0.05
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
    )
    populateSource()
end

function displayed() -- happen only when first displayed
    widget.setChecked("btnFilterHaveMaterials", root.getConfigurationPath("crafting.filterHaveMaterials"))
    local useSmallIcon = root.getConfigurationPath("crafting.useSmallIcon")
    if useSmallIcon == nil then
        useSmallIcon = paneCfgs.useSmallIcon
    end
    widget.setChecked("btnUseSmollIcon", useSmallIcon)
    filterHaveMaterials = widget.getChecked("btnFilterHaveMaterials")
    paneCfgs.useSmallIcon = widget.getChecked("btnUseSmollIcon")
    
    paneSize = pane.getSize()
    panePose = pane.getPosition()

    scannedObject = scannedObject or {}
    objectSourceWidget = objectSourceWidget or {}
    objectAnalisesStorage = objectAnalisesStorage or {}
    objectSource = objectSource or {}

    if cinematics then pane.setPosition({panePose[1], (panePose[2] + paneSize[2] + 50) * (-1)}) end
    catSimpleInfo = root.assetJson("/d8Arlmenarum/interfaces/craftingPlain/vanillaStyle/catSimpleInfo.json") or {}
    prepareCrafting()
    tempCo = coroutine.create(updateList)
    --ArlmUI_playerProperty.
    local playerSave = player.getProperty("ArlmUI_Crafting")

    if root.getConfigurationPath then
        if root.getConfigurationPath("arlmenarumUI.craftingPlain") then
            --paneCfgs = root.getConfigurationPath("arlmenarumUI.craftingPlain")
        end
    end

    if adminMode then widget.setText("tbSpinCount", "x" .. 1) end
end

function updateList()
        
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
		
        if util.tableSize(plainCraftingCFG.paneLayout.categories.buttons) > 0 then
            --craftingStationDatabase.plain.category = {}
            local count = {0, 100}
            for _, catCfg in ipairs(plainCraftingCFG.paneLayout.categories.buttons) do
                local simpleInfo = catSimpleInfo[catCfg.data.filter[1]] or {}
                local newCategory = {
                    shortdescription = simpleInfo.shortdescription or catCfg.data.filter[1] or "",
                    icon = simpleInfo.icon or "/objects/generic/perfectlygenericitem/perfectlygenericitemicon.png",
                    plain = true,
                    filter = catCfg.data.filter or {},
                    requiresBlueprint = true
                }
                if plainCraftingCFG.requiresBlueprint ~= nil then
                    newCategory.requiresBlueprint = plainCraftingCFG.requiresBlueprint
                    craftingStationDatabase.plain.category[1].requiresBlueprint = plainCraftingCFG.requiresBlueprint
                end
                if catCfg.requiresBlueprint ~= nil then newCategory.requiresBlueprint = catCfg.requiresBlueprint end                    table.insert(craftingStationDatabase.plain.category, newCategory)
				for _, filter in pairs(catCfg.data.filter or {}) do
					table.insert(craftingStationDatabase.plain.category[1].filter, filter)
				end

                if count[1] < count[2] then
                    count[1] = count[1] + 1
                else
                    count[1] = 0
                    coroutine.yield()
                end
            end
        else
            if plainCraftingCFG.requiresBlueprint ~= nil then
                craftingStationDatabase.plain.category[1].requiresBlueprint = plainCraftingCFG.requiresBlueprint
            end
        end
    --
    -- All Crafting
        if craftingStationDatabase.all.populateAtRuntime and craftingStationDatabase.all.plain then -- will cause the script to crash if too many recipe group exist, only exist to debug groups and such
            local recipeList = root.assetJson("/d8Arlmenarum/System/oSB/data/recipeList.config:byGroup")
            local count = {0, 100}
            for group, recipe in pairs(recipeList or {}) do
                local simpleInfo = catSimpleInfo[group] or {}
                local newCategory = {
                    shortdescription = group .. "\n| " .. (simpleInfo.shortdescription or group or ""),
                    icon = simpleInfo.icon or "/objects/generic/perfectlygenericitem/perfectlygenericitemicon.png",
                    plain = true,
                    filter = {group},
                    requiresBlueprint = false
                }
                        
                table.insert(craftingStationDatabase.all.category, newCategory)
                table.sort(craftingStationDatabase.all.category,function(a, b)
                    return a.filter[1] < b.filter[1]
                end)
                table.insert(craftingStationDatabase.all.filter, group)
                if count[1] < count[2] then
                    count[1] = count[1] + 1
                else
                    count[1] = 0
                    coroutine.yield()
                end
            end
        end
    --
end

--[[
    local shared.ArlmUI.playerProperty.timer = 0
    function ArlmUI_checkPlayerProperty(dt)
        if shared.ArlmUI.playerProperty.timer > 0 then
            shared.ArlmUI.playerProperty.timer = shared.ArlmUI.playerProperty.timer - dt
        else
            --shared.ArlmUI.playerProperty = player.getProperty("Arlmenarum_UI") or {}
            shared.ArlmUI.playerProperty.timer = 0.1
        end
    end
]]
updateState = "init"
updateStates = {
    init = function(dt)
        if tempCo then
            if coroutine.status(tempCo) ~= "dead" then
                local status, error = coroutine.resume(tempCo)
                if error then 
                    pcall(sb.logError, "%s, %s", (status), sb.print(error))
                    stateWidgetText = sb.print(error)
                end
                if coroutine.status(tempCo) == "dead" then
                    tempCo = nil
                end
            end
            return
        end
        updateState = "running"
    end
}

function addUpdState(stateName, funcData) updateStates[stateName] = funcData end
function shouldClose()
    
end
function update(dt)
    if ArlmUI.getProperty("paneHandler") then
        local dismissRequested = ArlmUI.getProperty("paneHandler").dismissScriptPane[paneName]
        if dismissRequested then pane.dismiss() return end
    end
    ArlmUI.initProperty()
    -- postInit handling
        if not (ArlmUI.getProperty("paneHandler") or {paneHandler = {}}).postInitDone then
            local n = {
                paneHandler = {
                    openScriptPane = {},
                    dismissScriptPane = {}
                }
            }
            n.paneHandler.openScriptPane[paneName] = true
            n.paneHandler.dismissScriptPane[paneName] = false
            ArlmUI.setProperty(n)
        end
    --
    if _update then _update(dt) end
    D8Tooltip:update(dt)
    if not ArlmUI.getProperty("paneHandler") then pane.dismiss() return end
    --sb.logInfo("paneHandler %s", ArlmUI.getProperty("paneHandler"))
    local shouldBeOpen = ArlmUI.getProperty("paneHandler").shouldOpen[paneName]
    local openScriptPane = ArlmUI.getProperty("paneHandler").openScriptPane[paneName]
    --sb.setLogMap("boundPaneName", "%s, shouldBeOpen %s", paneName, shouldBeOpen)
    if doExit ~= (not shouldBeOpen) then
        if not shouldBeOpen then
            panePose = pane.getPosition()
        end
    end
    doExit = not shouldBeOpen
    widget.setText("state", stateWidgetText)
    if cinematics then
        if doExit then 
            if not exitAchieved then
                exit(dt)
                entryAchieved = false
            else
                --uninit()
            end
        elseif not entryAchieved then
            entry(dt)
            exitAchieved = false
        end
    else
        if doExit then
            if not exitAchieved then
                pane.setPosition({-1000, -1000})
                --uninit()
                entryAchieved = false
                exitAchieved = true
            end
        elseif not entryAchieved then
            entryAchieved = true
            exitAchieved = false
            pane.setPosition(panePose)
        end
    end
    if updateStates[updateState] then updateStates[updateState](dt) else 
        sb.setLogMap("-404 : ArlmUI Prox Craft", "updateState %s doesn't exist", updateState)
    end

end

function dismissed()
    --sb.logInfo("dismiss crafting pane %s", ArlmUI_playerProperty.paneHandler.dismissScriptPane[paneName])
    if root.setConfigurationPath then
        if not root.getConfiguration("arlmenarumUI") then root.setConfiguration("arlmenarumUI", {}) end
        --root.setConfigurationPath("arlmenarumUI.craftingPlain", paneCfgs or {})
    end
    if root.assetJson("/arlmenarumUI.config")["customBoundPane"][config.getParameter("boundPane")] then
        interface.bindRegisteredPane(config.getParameter("boundPane"))["dismiss"]()
    end
    
    local n = {
        paneHandler = {
            shouldOpen = {}
        }
    }
    n.paneHandler.shouldOpen[paneName] = false
    ArlmUI.setProperty(n)
    --player.setProperty("Arlmenarum_UI", ArlmUI_playerProperty)

    ArlmUI.setClosed(paneName)
    if config.getParameter("hideBoundPane") then
        world.sendEntityMessage(player.id(), "arlm_UI_showBoundPane", paneName)
    end
end

function uninit()
    sb.logInfo("uninit called")
    if ArlmUI.getProperty("paneHandler").dismissScriptPane[paneName] or (not ArlmUI.getProperty("paneHandler").shouldOpen[paneName]) then
        pane.dismiss()
    end
    D8Tooltip:uninit()
    pane.dismiss()
end
local lastSourceSelected
function populateSource()
    if widget.getListSelected(sourceListPath) then
        lastSourceSelected = widget.getData(sourceListPath.."."..widget.getListSelected(sourceListPath))
    end
    local firstAdded = nil
    local sourceList = {}
    local requirement = function(cfg)
        if not cfg then return false end
        if player.isAdmin() then return true end
        if cfg.species then
            if type(cfg.species) == "string" then
                if world.entitySpecies(player.id()) ~= cfg.species then return false end
            else
                local add = true
                for _, species in pairs(cfg.species) do 
                    if world.entitySpecies(player.id()) ~= species then add = false break end
                end
                if not add then return false end
            end
        end
        if cfg.blueprint then
            for _, b in pairs(cfg.blueprint) do 
                if not player.blueprintKnown(b) then return false end
            end
        end
        if cfg.collections then
            for _, b in pairs(cfg.collections) do 
                if not (player.collectables(c.name) or {})[c.item] then return false end
            end
        end
        if cfg.questActive then
            for _, q in pairs(cfg.questActive) do 
                if not player.hasQuest(q) then return false end
            end
        end
        if cfg.questCompleted then
            for _, q in pairs(cfg.questCompleted) do 
                if not player.hasCompletedQuest(q) then return false end
            end
        end
        return true
    end
    for catName, catCfg in pairs(sourceList or {}) do
        if catCfg.plain then 
            local add = true
            if catCfg.require then
                -- Unlock
                    add = requirement(catCfg.require)
                --
            end
            if add then plainCraft[catName] = catCfg end
        end
    end
        
    for id, cfg in pairs(craftingStationDatabase or {}) do 
        if cfg.plain then
            local add = true
            if cfg.require then
                -- Unlock
                    add = requirement(cfg.require)
                --
            end
            if add then 
                cfg.catName = id
                table.insert(sourceList, cfg)
            end
        end
    end
    table.sort(sourceList, function(a, b)
        return (a.priority or 0) > (b.priority or 0)
    end)
    widget.clearListItems(sourceListPath) -- catCfg.items
    for _, _cfg in pairs(sourceList or {}) do 
        local catName = _cfg.catName
        local id = addSource(catName, _cfg, true)
        if lastSourceSelected then
            if lastSourceSelected.catName == catName then
                firstAdded = id
            end
        end
        if not firstAdded then firstAdded = id end
    end

    for catName, catCfg in pairs(objectSource or {}) do
        --addSource(catName, catCfg)
    end
    if firstAdded then
        widget.setListSelected(sourceListPath, firstAdded)
    end
end

function addSource(catName, catCfg, isPlain)
    local id = widget.addListItem(sourceListPath)
    local path = sourceListPath .. "." .. id
    widget.setImage(path .. ".icon", catCfg.icon or "/assetmissing.png")
    catCfg.tooltipText = (catCfg.shortdescription or "")
    if catCfg.description ~= nil and catCfg.description ~= "" then 
        catCfg.tooltipText = catCfg.tooltipText .. "\n" .. (catCfg.description or "")
    end
    if isPlain then
        catCfg.catName = catName
    end
    
    widget.setData(path, catCfg)
    if not isPlain then 
        local objectParam = world.getObjectParameter(catCfg.entityId, "")
        local path = objectParam.objectName .. objectParam.shortdescription .. objectParam.description .. (objectParam.owner or "")
        table.insert(objectSourceWidget, {path = path, entityId = catCfg.entityId, index = util.tableSize(objectSourceWidget) + 1, widgetId = id} )
    else 
        table.insert(objectSourceWidget, {path = path, entityId = player.uniqueId(), catName = catName, index = util.tableSize(objectSourceWidget) + 1, widgetId = id, items = catCfg.items} )
    end
    return id
end

function removeSource(cfg)
    local id = cfg.path
    --sb.logInfo("removing %s | %s", id, size_t)
    widget.removeListItem(sourceListPath, cfg.index - 1)
    scannedObject[id] = nil
    objectSource[id] = nil
    objectAnalisesStorage[id] = nil
    objectSourceWidget[cfg.index] = nil
    for i, v in pairs(objectSourceWidget or {}) do 
        if cfg.index < v.index then
            objectSourceWidget[i].index = v.index - 1
        end
    end
end
-- object feature
    --[[ Todo
        make the interactionRadius check for the player facing direction and if there is an obstruction
    ]]

    function objectQuery(dt)
        --sb.setLogMap("2 |objectQueryTimer", "%s", objectQueryTimer)
        
        if (objectQueryTimer > 0) and player.id() then objectQueryTimer = objectQueryTimer - dt else
            objectQueryTimer = 1.5
            local interactRadius = (playerConfig.interactRadius or 5) + 1
            local objectQuery = {}--objectsInInteractionRange(world.entityPosition(player.id()), interactRadius)--
			local curPos = world.entityPosition(player.id())
			if (not curPos) then return end
            objectQuery = world.objectQuery(curPos, interactRadius)
            local returnFilter = function(path, objectId)
                if not objectAnalisesStorage[path] then
                    objectAnalisesStorage[path] = (world.getObjectParameter(objectId, "interactData") or {}).filter
                    local upgradeStages = world.getObjectParameter(objectId, "upgradeStages")
                    local startingUpgradeStage = world.getObjectParameter(objectId, "startingUpgradeStage") or 1
                    if upgradeStages then
                        if (upgradeStages[startingUpgradeStage] or {}).interactData then
                            objectAnalisesStorage[path] = (upgradeStages[startingUpgradeStage] or {}).interactData.filter
                        elseif (world.getObjectParameter(objectId, "interactData") or {})[startingUpgradeStage] then
                            objectAnalisesStorage[path] = (world.getObjectParameter(objectId, "interactData") or {})[startingUpgradeStage]
                        else
                            objectAnalisesStorage[path] = (world.getObjectParameter(objectId, "interactData") or {})
                        end
                    end
                end
                return objectAnalisesStorage[path]
            end
            
            for _, objectId in ipairs(objectQuery or {}) do
                local addedSource = false
                local objectParam = world.getObjectParameter(objectId, "")
                local path = objectParam.objectName .. objectParam.shortdescription .. objectParam.description .. (objectParam.owner or "")
                --sb.logInfo("%s, %s", path, scannedObject[path])
                if not scannedObject[path] then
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
                                    icon = "/animations/chatting/menu.png:1?scalenearest=2",
                                    filter = {}
                                }
                            },
                            entityId = objectId
                        }
                        local addFilterToAll = function(filters)
                            for i = 1, util.tableSize(filters) do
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
                                    newSource.recipes[util.tableSize(newSource.recipes) + 1] = generateRecipe(item, category)
                                end
                            end
                            local storeInventory = world.getObjectParameter(objectId, "storeInventory")
                            addRecipes(storeInventory.deeds, "deeds")
                            addRecipes(storeInventory.furniture, "furniture")
                            
                            local rotationTime = world.getObjectParameter(objectId, "rotationTime")
                            local featureCycle = math.floor(os.time() / (rotationTime * util.tableSize(storeInventory.featured)))
                            math.randomseed(featureCycle)
                            shuffle(storeInventory.featured)
                            math.randomseed(util.seedTime())
                            local currentFeature = math.floor(os.time() / rotationTime) % util.tableSize(storeInventory.featured) + 1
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
                                        plain = cfg.data.plain,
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
                                        plain = cfg.data.plain,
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
                        for i = 1, util.tableSize(newSource.category) do 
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

                        if not (util.tableSize(newSource.category) > 1) then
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
						--sb.logInfo("%s : %s", path, sb.printJson({shortdescription = newSource.shortdescription, description = newSource.description, icon = newSource.icon}))
                        if interactData.printer or (objectParam.interactData or {}).printer or iConfig.printer then return end
                        objectSource[path] = newSource
                        --sb.logInfo("%s added as recipe source", path)
                    end
					
                    local objectFilters = craftingStationDatabase[objectParam.objectName]
                    if not objectFilters then
                        objectFilters = pcall(returnFilter, path, objectId)
                    end
                    --sb.setLogMap("2 |object ".. objectParam.objectName.. "" .. objectId, "%s, %s", objectFilters, objectParam.interactAction)
                    if (objectFilters or (objectParam.interactAction == "OpenCraftingInterface")) and not scannedObject[path] then
                        if not objectSource[path] then
                            pcall(toSourceWidget, objectId)
                            if objectSource[path] then
                                addedSource = {path, objectSource[path]}
                            end
                        end
                        --objectSourceWidget
                    end
                    scannedObject[path] = true
                end
                
                if addedSource then 
                    --populateSource()
                    local added = addSource(addedSource[1], addedSource[2])
                    --sb.logInfo("added new source with id : %s", added)
                end
            end
        end
    end

    objectsInInteractionRange = function(aimPos, radius)
        local playerConfig = root.assetJson("/player.config")
        local playId = player.id()
        local aimPos = aimPos or world.entityAimPosition(playId) or {0, 0}
        local interactRadius = ((radius or playerConfig.interactRadius or 5) + 1)
        local options = {
            withoutEntityId = playId,
            order = "nearest"
        }
        
        local nearbyObjects = world.objectQuery(aimPos, interactRadius, options)
        local objects = {}
        for i, e in pairs(nearbyObjects or {}) do
            local interactAction = world.getObjectParameter(e, "interactAction")
            if interactAction then
                local dist = world.magnitude(world.entityPosition(e) or {0, 0}, world.entityPosition(playId) or {0, 0})
                if dist <= interactRadius then
                    table.insert(objects, e)
                end
            end
        end
        if util.tableSize(objects) > 0 then
            return objects
        else
            return nil
        end
    end
--

-- source select
    function sauceSelected()
        local select = widget.getListSelected(sourceListPath)

        if select then 
            local data = widget.getData(sourceListPath.."."..select)
            nextSourceData = coroutine.create(prepareSource)
            local status, error = coroutine.resume(nextSourceData, data, select)
        end
        cleanDescriptor()
    end

    function prepareSource(_data, _select) -- coroutine
        local data, select = copy(_data), copy(_select)
        local categoryRecipes = {}
        widget.setVisible(catListPath, false)
        widget.setVisible(listPath, false)
        widget.setVisible(listSmollPath, false)
        stateWidgetText = "Sources : Preparing"
        coroutine.yield()
        --sb.logInfo("data %s", data)
        widget.clearListItems(catListPath)
        if debugMode then 
            sb.logInfo("sauceSelected filter %s, group %s", data.filter, data.group)

            sb.logInfo("categoryRecipes %s", categoryRecipes)
            sb.logInfo("data.shortdescription %s", data.shortdescription)
            sb.logInfo("data.categoryRecipes %s", data.categoryRecipes)
        end

        if util.tableSize(data.categoryRecipes or {}) > 0 then
            categoryRecipes = data.categoryRecipes
        elseif (data.filter or data.group) then
            categoryRecipes = prepareList(recipeList, data.filter or data.group)
        else
            categoryRecipes = recipeList
        end
            
        if debugMode then sb.logInfo("data %s", sb.printJson(data)) end
        
        if data.recipes then
            if data.addRecipes then 
                for _, recipe in ipairs(data.recipes or {}) do
                    table.insert(categoryRecipes, recipe)
                end
            else
                if debugMode then sb.logInfo("data.recipes num %s", util.tableSize(data.recipes)) end
                categoryRecipes = data.recipes
            end
        end

        local first = nil
        for _, catCfg in pairs(data.category or {}) do
            local id = widget.addListItem(catListPath)
            local path = catListPath .. "." .. id
            local tooltip = catCfg.shortdescription
            local icon = catCfg.icon or "/assetmissing.png"
            stateWidgetText = string.format("Sources : Populating\n%s : %s", _, catCfg.shortdescription)

            widget.setImage(path .. ".icon", icon)
            catCfg.tooltipText = (catCfg.shortdescription or "")
            if catCfg.description ~= nil and catCfg.description ~= "" then 
                catCfg.tooltipText = catCfg.tooltipText .. "\n" .. (catCfg.description or "")
            end
            catCfg.objectName = data.shortdescription
            catCfg.noCategoryFilters = data.noCategoryFilters
            catCfg.plain = data.plain
            catCfg.catName = data.catName
            catCfg._recipe = ((util.tableSize(catCfg._recipe or {}) > 0) and catCfg._recipe) or prepareList(catCfg.recipes or categoryRecipes, catCfg.filter or catCfg.group, catCfg.noCategoryFilters or false, data.items or catCfg.items)
            catCfg.admin = data.admin
            if debugMode then sb.logInfo("catCfg._recipe %s, categoryRecipes %s, catCfg.recipes %s", util.tableSize(catCfg._recipe), util.tableSize(categoryRecipes or {}), not (not catCfg.recipes)) end
            widget.setData(path, catCfg)
            if not first then first = id end
            util.wait(0.05)
        end
        widget.setListSelected(catListPath, first)
        widget.setVisible(catListPath, true)
        if (not data.categoryRecipes) then
            data.categoryRecipes = categoryRecipes
            widget.setData(sourceListPath.."."..select, data)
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
            local displayedRecipeList = data._recipe
            overrideAdmin = data.admin or false
            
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
    -- need to modifie this function, filterRecipes is now a coroutine
    function prepareList(recipes, filters, noCategoryFilters, items)
        local list = filterRecipes(recipes, filters, noCategoryFilters, items)
        -- if im not wrong the game does an "any" search when it come to filters meaning that only one filter need to be correct for the recipes to appear
        --sb.logInfo("list %s", util.tableSize(list))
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
    local recipePopDelay = 0.05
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
        recipeOutput = {}
        itemRecipeList = {}
        coPopulateList = coroutine.create(function(_recipeList, _listPath)
            sb.setLogMap("1 |Recipe Populate Co Status", "Starting")
            dataTempStorage = {}
            local recipeList, _listPath = _recipeList, _listPath
            local time = script.updateDt()
            local addedCount = 0
            local hiddenOffset = {0, 0}
            local listCfg = config.getParameter("gui")["recipe"]["children"]["list"]
            if paneCfgs.useSmallIcon then
                listCfg = config.getParameter("gui")["recipe"]["children"]["listSmoll"]
            end
            widget.setVisible(_listPath, false)
            hiddenOffset = vec2.add(listCfg.schema.spacing, listCfg.schema.memberSize)
            for _, recipe in ipairs(recipeList) do
                stateWidgetText = "Recipes : Populating"
                time = time + script.updateDt()
                local add = true
                if requiresBlueprint then
                    add = adminMode or (player.blueprintKnown(recipe.output))
                    --sb.logInfo("%s | added %s", arlm_recipeFunc.itemName(recipe.output), add)
                end
                local canCraft = true
                if not adminMode then 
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
                    local itemName = arlm_recipeFunc.itemName(recipe.output)
                    
                    if not itemConfigStorage[itemName] then
                        itemConfigStorage[itemName] = root.itemConfig(itemName)
                    end
                    local itemConfig = itemConfigStorage[itemName]
                    local shortdescription = (recipe.output.parameters or recipe.output[3] or {}).shortdescription or itemConfig.config.shortdescription
                    local price = (recipe.output.parameters or recipe.output[3] or {}).price
                    if not price then price = itemConfig.config.price end
                    if not shortdescription then pcall(sb.logError, recipe.output) end
                    widget.setText(path..".itemName", shortdescription)
                    widget.setItemSlotItem(path..".itemIcon", recipe.output or {name = "coalore", count = 1, parameters = { inventoryIcon = { {image = "/interface/x.png"} }, price = 404, shortdescription = "output missing" } })
                    widget.setText(path..".priceLabel", price or 0)
                    widget.setVisible(path..".notcraftableoverlay", not canCraft)
                    local identifier = makeIdentifier(recipe) .. tostring(id)
                    widget.setData(path, {
                        canCraft = canCraft,
                        hiddenOffset = hiddenOffset,
                        columns = listCfg.columns,
                        identifier = identifier
                    })
                    itemRecipeList[identifier] =recipe
                    recipeOutput[identifier] = {
                        name = itemName,
                        count = recipe.output.count or recipe.output[2] or 1,
                        parameters = (recipe.output.parameters or recipe.output[3] or {}),
                        config = itemConfig.config,
                        directory = itemConfig.directory
                    }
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
            widget.setVisible(_listPath, true)
            stateWidgetText = ""
            sb.setLogMap("1 |Recipe Populate Co Status", "Finished adding %s recipes in %ss", addedCount, time)
        end)
        local status, error = coroutine.resume(coPopulateList, _recipeList, _listPath)
        if error then pcall(sb.logError, "coPopulateList : %s, %s", (status), pcall(sb.print, error) or "Error Code Couldn't Be Printed") end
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
                local itemCfg = recipeOutput[data.identifier]
                local configParameters = function(paramName)
                    return (itemCfg.parameters or itemCfg[3] or {})[paramName] or itemCfg.config[paramName]
                end
                
                widget.setItemSlotItem("currentRecipeIcon", itemCfg)
                pcall(populateCraftDescription, "description", itemCfg)
                lastSelectedRecipe = sb.printJson(data.recipe)
                curRecipe = itemRecipeList[data.identifier]
                curRecipeIdentifier = data.identifier
                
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
        else
            cleanDescriptor()
        end
    end

    function cleanDescriptor()
        widget.setItemSlotItem("currentRecipeIcon")
        pcall(clearCraftDescription, "description")
    end
    function btnCraft()
        local effList = copy(listPath)
        if paneCfgs.useSmallIcon then
            effList = copy(listSmollPath)
        end
        local select = widget.getListSelected(effList)
        if select then
            local craftNumber = getSpinCount()
            local maxCraftNum = arlm_recipeFunc.canCraft(curRecipe, nil, adminMode)
            if craftNumber > maxCraftNum then
                craftNumber = maxCraftNum
                widget.setText("tbSpinCount", "x"..maxCraftNum)
            end
            local data = widget.getData(effList.."."..select)
            local defaultItemParam = root.assetJson("/items/defaultparameters.config")
            if data then
                local newCraft = {
                    time = craftNumber,
                    duration = math.max(itemRecipeList[data.identifier].duration or defaultItemParam.defaultCraftDuration, 0.0125),
                    input = itemRecipeList[data.identifier].input,
                    currencyInputs = itemRecipeList[data.identifier].currencyInputs,
                    output = recipeOutput[data.identifier],
                    matchInputParameters = itemRecipeList[data.identifier].matchInputParameters,
                    id = curRecipeIdentifier
                }
                if paneCfgs.skipDuration then newCraft.duration = 0.0125 end
                ArlmUI.messageSelf("ArlmUI_Crafting_Add", newCraft)
                inQueue[curRecipeIdentifier] = true
                local number = getSpinCount()
                if number > maxCraftNum then
                    widget.setText("tbSpinCount", "x"..maxCraftNum)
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
            local defaultItemParam = root.assetJson("/items/defaultparameters.config")
            if data then
                local newCraft = {
                    time = craftNumber,
                    duration = math.max(itemRecipeList[data.identifier].duration or defaultItemParam.defaultCraftDuration, 0.0125),
                    input = itemRecipeList[data.identifier].input,
                    currencyInputs = itemRecipeList[data.identifier].currencyInputs,
                    output = recipeOutput[data.identifier],
                    matchInputParameters = itemRecipeList[data.identifier].matchInputParameters,
                    id = curRecipeIdentifier
                }
                if paneCfgs.skipDuration then newCraft.duration = 0.0125 end
                ArlmUI.messageSelf("ArlmUI_Crafting_Remove", newCraft, craftNumber, true)
                inQueue[curRecipeIdentifier] = false
                local number = getSpinCount()
                local max = arlm_recipeFunc.canCraft(curRecipe, nil, adminMode)
                if number > max then
                    widget.setText("tbSpinCount", "x"..max)
                end
            end     
        end
    end

    spinCount = {}
    function spinCount.up()
        local number = getSpinCount()
        local max = 1
        local min = 0
        if curRecipe then
            max = arlm_recipeFunc.canCraft(curRecipe, nil, adminMode)
            if max > 0 then
                min = 1
            end
        end
        number = math.max((number + 1) % (max + 1), min)
        widget.setText("tbSpinCount", "x"..number)
    end

    function spinCount.down()
        local number = getSpinCount()
        local min = 0
        if curRecipe then
            min = 1
        end
        number = number - 1
        if number < min then
            number = min
            if curRecipe then
                number = arlm_recipeFunc.canCraft(curRecipe, nil, adminMode)
            end
        end
        widget.setText("tbSpinCount", "x"..number)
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
            if curRecipe then
                local max = arlm_recipeFunc.canCraft(curRecipe, nil, adminMode)
                --sb.logInfo("canCraft %s", max)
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
    local lastData = {}
    function createTooltip(mousePosition)
        local widgetName = widget.getChildAt(mousePosition)
        local tooltip
        --sb.setLogMap("2|createTooltip", "cursorPos %s, %s", mousePosition, vec2.mul(input.mousePosition(), 1 / interface.scale()))
        if widgetName then
            local data = nil
            local index = copy(widgetName)
            for _, remove in ipairs(removes) do 
                index = string.gsub(index, remove, "")
            end
            if lastTooltipFrom ~= index then
                D8Tooltip:scriptTipClosed()
                data = widget.getData(index)
            else
                data = lastData
            end
            if data then 
                --sb.logInfo("index %s, data %s", index, data)
                local recipe = (itemRecipeList[data.identifier] or {})
                if recipe.input then
                    local input, currencyInput = arlm_recipeFunc.inputDescriptor(recipe.input, recipe.currencyInputs)
                    tooltip = D8Tooltip:itemList({
                        input = input,
                        currencyInputs = currencyInput
                    }, {
                        mimicRecipeTooltip = true,
                        matchInputParameters = recipe.matchInputParameters
                    })
                elseif data.tooltipText then 
                    tooltip = D8Tooltip:text(data.tooltipText) or data.tooltipText
                end
                if not recipe.input then D8Tooltip:scriptTipClosed() end
                player.setProperty("d8TooltipUtilCursorPos", mousePosition)
            else
                D8Tooltip:scriptTipClosed()
            end
            lastTooltipFrom = index
            lastData = data
        end
        if not widgetName then D8Tooltip:scriptTipClosed() end

        return tooltip
    end
--