require "/scripts/rect.lua"
require "/scripts/poly.lua"
require "/d8Arlmenarum/interfaces/config.lua"
require "/shared/darkcraft8/d8ToolTipUtil/tooltips.lua"

-- Local
    local arlmUICFG
    local list = {}
    local listName = "buttons.list"
    local buttonList = {}
    local configUpdateTimer = 0
    local disabled = {}
    local mousePos = {0, 0}
    local mouseInPane
    local wasInPane = false
    local interfaceCfg
    local boundPaneName
    local function prepareVanillaMainBarButtonTextures()
        interfaceCfg = root.assetJson("/interface.config")

        list.questLog.base = interfaceCfg.mainBar.questLog.base or "/assetmissing.png"
        list.questLog.hover = interfaceCfg.mainBar.questLog.hover or "/assetmissing.png"
        list.questLog.open = interfaceCfg.mainBar.questLog.open or "/assetmissing.png"
        list.questLog.openHover = interfaceCfg.mainBar.questLog.openHover or "/assetmissing.png"
        list.questLog.disabled = interfaceCfg.mainBar.questLog.disabled or "/assetmissing.png"

        list.questLog.shotDescription = interfaceCfg.cursorTooltip.questsText
        list.questLog.description = ""

        list.inventory.base = interfaceCfg.mainBar.inventory.base or "/assetmissing.png"
        list.inventory.hover = interfaceCfg.mainBar.inventory.hover or "/assetmissing.png"
        list.inventory.open = interfaceCfg.mainBar.inventory.open or "/assetmissing.png"
        list.inventory.openHover = interfaceCfg.mainBar.inventory.openHover or "/assetmissing.png"
        list.inventory.disabled = interfaceCfg.mainBar.inventory.disabled or "/assetmissing.png"

        list.inventory.shotDescription = interfaceCfg.cursorTooltip.inventoryText
        list.inventory.description = ""

        list.craft.base = interfaceCfg.mainBar.craft.base or "/assetmissing.png"
        list.craft.hover = interfaceCfg.mainBar.craft.hover or "/assetmissing.png"
        list.craft.open = interfaceCfg.mainBar.craft.open or "/assetmissing.png"
        list.craft.openHover = interfaceCfg.mainBar.craft.openHover or "/assetmissing.png"
        list.craft.disabled = interfaceCfg.mainBar.craft.disabled or "/assetmissing.png"

        list.craft.shotDescription = interfaceCfg.cursorTooltip.craftingText
        list.craft.description = ""

        list.codex.base = interfaceCfg.mainBar.codex.base or "/assetmissing.png"
        list.codex.hover = interfaceCfg.mainBar.codex.hover or "/assetmissing.png"
        list.codex.open = interfaceCfg.mainBar.codex.open or "/assetmissing.png"
        list.codex.openHover = interfaceCfg.mainBar.codex.openHover or "/assetmissing.png"
        list.codex.disabled = interfaceCfg.mainBar.codex.disabled or "/assetmissing.png"

        list.codex.shotDescription = interfaceCfg.cursorTooltip.codexText
        list.codex.description = ""

        list.collections.base = interfaceCfg.mainBar.collections.base or "/assetmissing.png"
        list.collections.hover = interfaceCfg.mainBar.collections.hover or "/assetmissing.png"
        list.collections.open = interfaceCfg.mainBar.collections.open or "/assetmissing.png"
        list.collections.openHover = interfaceCfg.mainBar.collections.openHover or "/assetmissing.png"
        list.collections.disabled = interfaceCfg.mainBar.collections.disabled or "/assetmissing.png"

        list.collections.shotDescription = interfaceCfg.cursorTooltip.collectionsText
        list.collections.description = ""

        list.deploy.base = interfaceCfg.mainBar.deploy.base or "/assetmissing.png"
        list.deploy.hover = interfaceCfg.mainBar.deploy.hover or "/assetmissing.png"
        list.deploy.open = interfaceCfg.mainBar.deploy.open
        list.deploy.openHover = interfaceCfg.mainBar.deploy.openHover or "/assetmissing.png"
        list.deploy.disabled = interfaceCfg.mainBar.deploy.disabled or "/assetmissing.png"

        list.deploy.shotDescription = interfaceCfg.cursorTooltip.deployText
        list.deploy.description = ""

        list.beamUp.base = interfaceCfg.mainBar.beamUp.base or "/assetmissing.png"
        list.beamUp.hover = interfaceCfg.mainBar.beamUp.hover or "/assetmissing.png"
        list.beamUp.open = interfaceCfg.mainBar.beamUp.open
        list.beamUp.openHover = interfaceCfg.mainBar.beamUp.openHover or "/assetmissing.png"
        list.beamUp.disabled = interfaceCfg.mainBar.beamUp.disabled or "/assetmissing.png"

        list.beamUp.shotDescription = interfaceCfg.cursorTooltip.beamUpText
        list.beamUp.description = ""

        list.beam.base = interfaceCfg.mainBar.beam.base or "/assetmissing.png"
        list.beam.hover = interfaceCfg.mainBar.beam.hover or "/assetmissing.png"
        list.beam.open = interfaceCfg.mainBar.beam.open
        list.beam.openHover = interfaceCfg.mainBar.beam.openHover or "/assetmissing.png"
        list.beam.disabled = interfaceCfg.mainBar.beam.disabled or "/assetmissing.png"

        list.beam.shotDescription = interfaceCfg.cursorTooltip.beamDownText
        list.beam.description = ""

        list.mmUpgrade.base = interfaceCfg.mainBar.mmUpgrade.base or "/assetmissing.png"
        list.mmUpgrade.hover = interfaceCfg.mainBar.mmUpgrade.hover or "/assetmissing.png"
        list.mmUpgrade.open = interfaceCfg.mainBar.mmUpgrade.open or "/assetmissing.png"
        list.mmUpgrade.openHover = interfaceCfg.mainBar.mmUpgrade.openHover or "/assetmissing.png"
        list.mmUpgrade.disabled = interfaceCfg.mainBar.mmUpgrade.disabled or "/assetmissing.png"

        list.mmUpgrade.shotDescription = interfaceCfg.cursorTooltip.mmUpgradeText
        list.mmUpgrade.description = ""

    end
    local function sortList(a, b)
        if a.priority and b.priority then
            if a.priority == b.priority then
                return (a.shortDescription or a.name) > (b.shortDescription or b.name)
            else
                return a.priority > b.priority
            end
        else
            return (a.priority or a.shortDescription or a.name) > (b.priority or b.shortDescription or b.name)
        end
    end
--

-- Global
    -- The Different Action... add script in "actionScript" to add actions without having to override the script ;p
    action = {}
    -- The Different Requirement... add script in "requirementScript" to add actions without having to override the script ;p
    requirement = {}

    function init()
        boundPaneName = config.getParameter("boundPaneName")
        --ArlmUI.checkPlayerProperty()
        ArlmUI:init()
        arlmUICFG = ArlmUI.getConfig()

        list = root.assetJson("/d8Arlmenarum/interfaces/mainBar/list.json")
        prepareVanillaMainBarButtonTextures()
        -- addQuickbar()
        for _, scriptPath in ipairs(config.getParameter("actionScript", {})) do
            require(scriptPath)
        end
        for _, scriptPath in ipairs(config.getParameter("requirementScript", {})) do
            require(scriptPath)
        end
        populateList()
    end

    function displayed()
        local n = {
            paneHandler = {
                shouldOpen = {},
                openScriptPane = {},
                dismissScriptPane = {}
            }
        }
        n.paneHandler.openScriptPane[boundPaneName] = true
        n.paneHandler.shouldOpen[boundPaneName] = true
        n.paneHandler.dismissScriptPane[boundPaneName] = false
        ArlmUI.setProperty(n)
    end

    function ArlmUI.getPane(paneName, defaultValue, returnPath) -- small override
        local paneCfg = (arlmUICFG.customPane[paneName] or arlmUICFG.customBoundPane[paneName] or defaultValue)
        if paneCfg ~= "vanilla" then 
            if returnPath or type(paneCfg) ~= "string" then
                return paneCfg
            else
                return root.assetJson(paneCfg)
            end
        else
            return paneCfg
        end
    end

    function update(dt)
        ArlmUI.update(dt)
        local shouldDismiss = not (ArlmUI.getProperty("paneHandler").shouldOpen[boundPaneName])
        if shouldDismiss then pane.dismiss() return end
        if buttonList then
            --sb.setLogMap("QuickBar Timer ", configUpdateTimer)
            local updateBtn = function()
                for _, id in ipairs(buttonList) do 
                    local enabled = true
                    local hovered = false
                    local button = listName .. "." .. id
                    local data = widget.getData(button)
                    if widget.getChildAt(mousePos) and mouseInPane then
                        local childName = widget.getChildAt(mousePos)
                        childName = string.gsub(childName, "%.buttons%.list%.", "")
                        childName = string.gsub(childName, "%.base", "")
                        childName = string.gsub(childName, "%.icon", "")
                        if childName == id then
                            hovered = true
                        end
                    end
                    if data.require then
                        local any = false
                        local inverse = data.requireInvert
                        
                        for _, requirementName in ipairs(data.require) do 
                            if requirementName then
                                if type(requirementName) == "string" then
                                    if requirement[requirementName] then
                                        if not requirement[requirementName]() then
                                            enabled = false
                                        else
                                            any = true
                                        end
                                    else
                                        enabled = false
                                    end
                                elseif type(requirementName) == "table" then
                                    if requirement[requirementName[1] or requirementName.command] then
                                        if not requirement[requirementName[1] or requirementName.command](table.unpack(requirementName[2] or requirementName.args)) then
                                            enabled = false
                                        else
                                            any = true
                                        end
                                    else
                                        enabled = false
                                    end
                                end
                            end
                        end
                        if data.requireCond == "any" then
                            enabled = any
                        end
                        if inverse then
                            enabled = not enabled
                        end
                    end

                    disabled[id] = not enabled
                    if data.paneName then
                        if enabled then
                            if ArlmUI.isOpen(data.paneName) then
                                if hovered then
                                    widget.setImage(button..".base", data.openHover)
                                else
                                    widget.setImage(button..".base", data.open)
                                end
                            else
                                if hovered then
                                    widget.setImage(button..".base", data.hover)
                                else
                                    widget.setImage(button..".base", data.base)
                                end
                            end
                        else
                            widget.setImage(button..".base", data.disabled)
                        end
                    else
                        if enabled then
                            if hovered then
                                widget.setImage(button..".base", data.hover)
                            else
                                widget.setImage(button..".base", data.base)
                            end
                        else
                            widget.setImage(button..".base", data.disabled)
                        end
                    end
                end
            end
            if configUpdateTimer > 0 then configUpdateTimer = configUpdateTimer - dt else
                arlmUICFG = ArlmUI.getConfig()
                configUpdateTimer = 2.5
            end
            
            if wasInPane ~= mouseInPane then
                updateBtn()
                wasInPane = mouseInPane
            elseif mouseInPane then
                updateBtn()
                mouseInPane = false
            end
        end
    end

    function uninit()
        pane.dismiss()
        --sb.logInfo("%s uninit", boundPaneName)
    end

    function dismissed()
        --[[]]
        --sb.logInfo("boundPaneName %s, shouldOpen %s, openScriptPane %s, dismissScriptPane %s", boundPaneName, shared.ArlmUI.playerProperty.paneHandler.shouldOpen[boundPaneName], shared.ArlmUI.playerProperty.paneHandler.openScriptPane[boundPaneName], shared.ArlmUI.playerProperty.paneHandler.dismissScriptPane[boundPaneName])

        ArlmUI.setClosed(boundPaneName)
        ArlmUI.checkPlayerProperty()
        
        local n = {
            paneHandler = {
                shouldOpen = {}
            }
        }
        n.paneHandler.shouldOpen[boundPaneName] = true
        ArlmUI.setProperty(n)
        --player.setProperty("Arlmenarum_UI", ArlmUI_playerProperty)
        if config.getParameter("hideBoundPane") then
            world.sendEntityMessage(player.id(), "arlm_UI_showBoundPane", boundPaneName)
        end
        --]]
    end

    function cursorOverride(mousePosition)
        mouseInPane = true
        mousePos = mousePosition
        return 
    end

    function createTooltip(mousePosition)
        local widgetName = widget.getChildAt(mousePosition)
        local tooltipText
        if widgetName then
            widgetName = string.gsub(widgetName, "%.buttons%.list%.", "")
            widgetName = string.gsub(widgetName, "%.base", "")
            widgetName = string.gsub(widgetName, "%.icon", "")
            local path = listName .. "." .. widgetName
            local data = widget.getData(path)
            if data then
                if data.shotDescription then
                    local tooltipTextString = data.shotDescription
                    if data.description then
                        tooltipTextString = tooltipTextString .. "\n" .. data.description
                    end
                    if disabled[widgetName] then
                        tooltipTextString = interfaceCfg.cursorTooltip.disabledText
                    end
                    tooltipText = D8Tooltip:text(tooltipTextString) or tooltipTextString
                end
            end
        end

        return tooltipText
    end

    -- List
        function populateList()
            widget.clearListItems(listName)
            buttonList = {}
            local IList = {}
            for name, cfg in pairs(list) do 
                cfg.name = name
                table.insert(IList, cfg)
            end
            table.sort(IList, sortList)
            for _, button in ipairs(IList) do 
                local add = true
                if button.showWhen then
                    for _, requirementName in ipairs(button.showWhen) do 
                        if type(requirementName) == "string" then
                            if requirement[requirementName] then
                                if not requirement[requirementName]() then
                                    add = false
                                end
                            else
                                add = false
                            end
                        elseif type(requirementName) == "table" then
                            if requirement[requirementName[1]] then
                                if not requirement[requirementName[1]](table.unpack(requirementName[2])) then
                                    add = false
                                end
                            else
                                add = false
                            end
                        end
                    end
                end
                if add then
                    local enabled = true
                    local hovered = false
                    local id = widget.addListItem(listName)
                    local path = listName .. "." .. id
                    widget.setImage(path..".base", button.base or "/assetmissing.png")
                    widget.setImage(path..".icon", button.icon or "/assetmissing.png")
                    widget.setData(path, button)
                    table.insert(buttonList, id)
                end
            end
        end

        function selected()
            local select = widget.getListSelected(listName)

            if select then
                if not disabled[select] then
                    local path = listName .. "." .. select
                    local data = widget.getData(path)
                    if action[data.action] then
                        --sb.logInfo("executing action %s with args %s", data.action, sb.printJson(data.args))
                        action[data.action](table.unpack(data.args))
                    end
                else
                    pane.playSound("/sfx/interface/clickon_error.ogg")
                end
                populateList()
            end
        end
    --
--

-- Quickbar Compact 
    function addQuickbar()
        if root.assetJson("/interface/scripted/mmupgrade/mmupgradegui.config").replaced then
            local quickbarList = root.assetJson("/quickbar/icons.json") or {}
            --sb.logInfo("%s", sb.printJson(quickbarList.items, 1))
            for buttonName, buttonParam in pairs(quickbarList.items or {}) do 
                if not buttonName ~= "metagui:settings" then
                    list[buttonName] = {}
                    list[buttonName]["priority"] = buttonParam.weight or 0
                    list[buttonName]["shotDescription"] = buttonParam.label or buttonName
                    list[buttonName]["description"] = buttonParam.subTitle 

                    list[buttonName]["base"] = "/d8Arlmenarum/interfaces/textures/quickbar.png"
                    list[buttonName]["hover"] = "/d8Arlmenarum/interfaces/textures/quickbarHover.png"
                    list[buttonName]["open"] = "/d8Arlmenarum/interfaces/textures/quickbar.png?brightness=50"
                    list[buttonName]["openHover"] = "/d8Arlmenarum/interfaces/textures/quickbarHover.png?brightness=50"
                    if buttonParam.icon then
                        list[buttonName]["icon"] = buttonParam.icon .. "?border;1=000f=0000"
                    end

                    if buttonParam.condition then
                        local condType = buttonParam.condition[1]
                        if condType == "any" then
                            list[buttonName]["requireCond"] = buttonParam.condition[1]
                        elseif condType == "statNegative" then
                            list[buttonName]["require"] = { "stat", }
                            
                        else
                            list[buttonName]["require"] = buttonParam.condition[2]
                        end
                    end

                    if buttonParam.action then
                        if type(buttonParam.action) == "table" then
                            if buttonParam.action[1] == "pane" then
                                list[buttonName]["action"] = "playerInteract"
                                list[buttonName]["args"] = {"ScriptPane", buttonParam.action[2]}
                            elseif buttonParam.action[1] == "exec" then
                                list[buttonName]["action"] = "exec"
                                list[buttonName]["args"] = {buttonParam.action[2]}
                            end
                        end
                    end
                end
            end
        end
    end
--