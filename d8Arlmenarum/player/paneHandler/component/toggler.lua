local _TeamBarPosition
toggler = {
    data = {
        postInit = {
            paneOpen = {}
        },
        shouldBeHidden = {},
        displayed = {
            TeamBar = true
        },
        updateVisibility = {
            timer = 0
        }
    },

    init = function()
        sb.logInfo("toggler init Called")
        message.setHandler("arlm_UI_openPaneCheck", function(messageName, isLocal, paneName)
            if isLocal then toggler.data.postInit.paneOpen[paneName] = true end
        end)
        message.setHandler("arlm_UI_updateScript", function(messageName, isLocal, paneName)
            if isLocal then
                updateScript(devMode)
                toggler.checkOverride(paneName or scriptConfig["customBoundPane"], true)
            end
        end)
        message.setHandler("arlm_UI_resetPane", function(messageName, isLocal, paneName) -- require the pane to use the mod toggle logic
            if isLocal then
                sb.logInfo("[Arlmenarum | UI]: Reseting %s", paneName)
                if not paneName then return end

                local temp = player.getProperty("Arlmenarum_UI_shouldBeOpen")
                if temp[paneName] then 
                    toggler.data.reOpenCoroutine = coroutine.create(function(paneName)
                        local paneName = paneName
                        sb.logInfo("reOpenCoroutine preparing")
                        coroutine.yield()
                        util.wait(0.1, function() sb.logInfo("reOpenCoroutine waiting") end)
                        sb.logInfo("reOpenCoroutine opening Pane")
                        ArlmUI.openPane(paneName)
                    end)
                    coroutine.resume(toggler.data.reOpenCoroutine, paneName)
                end
                temp[paneName] = false
                player.setProperty("Arlmenarum_UI_shouldBeOpen", temp)

                local temp = player.getProperty("Arlmenarum_UI_openedScriptPane")
                temp[paneName] = false
                player.setProperty("Arlmenarum_UI_openedScriptPane", temp)

                toggler.data.shouldBeHidden[paneName] = nil
                local showCallback = toggler.show[paneName] or toggler.show["default"]
                if scriptConfig.boundPane[paneName] then
                    local isDisplayed = toggler.isDisplayed[paneName] or toggler.isDisplayed["default"]
                    local isOverriden = toggler.checkOverride(panes)
                    isDisplayed = isDisplayed(paneName)
                    if not (toggler.data.shouldBeHidden[paneName] == nil) then
                        showCallback(not isOverriden)
                    end
                end
                ArlmUI.dismissPane(paneName)
                resetTimer = 0.1
            end
        end)

        message.setHandler("arlm_UI_hideBoundPane", function(messageName, isLocal, paneName)
            if isLocal then toggler.data.shouldBeHidden[paneName] = true end
        end)

        message.setHandler("arlm_UI_showBoundPane", function(messageName, isLocal, paneName)
            if isLocal then toggler.data.shouldBeHidden[paneName] = false end
        end)
    end,

    postInit = function()
        sb.logInfo("toggler postInit Called")
        player.setProperty("Arlmenarum_UI_openedScriptPane", toggler.data.postInit.paneOpen)
        for paneName in pairs(scriptConfig["openInInit"]) do 
            ArlmUI.openPane(paneName)
        end
        --toggler.checkOverride(scriptConfig["customBoundPane"], true)
    end,

    update = function(dt)
        -- Debug bind to open default config
            local openConfigHeld = input.bindHeld("d8Arlm_ui","openDefaultConfigPane")
            if openConfigHeld then
                local bools = player.getProperty("Arlmenarum_UI_openedScriptPane")
                if not bools["arlmenarumConfig"] then
                    bools["arlmenarumConfig"] = true
                    player.setProperty("Arlmenarum_UI_openedScriptPane", bools)
                    player.interact("ScriptPane", "/d8Arlmenarum/interfaces/config/vanillaStyle/pane.config")
                end
            end
        --
        
        if toggler.data.reOpenCoroutine then
            if coroutine.status(toggler.data.reOpenCoroutine) ~= "dead" then
                coroutine.resume(toggler.data.reOpenCoroutine)
            else
                toggler.data.reOpenCoroutine = nil
            end
            return
        end

        if not interface.hudVisible() then
            status.setStatusProperty("Arlmenarum_UI_showHUD", false)
            local shouldBeClosed = {}
            for paneName, paneBool in pairs(player.getProperty("Arlmenarum_UI_shouldBeOpen") or {}) do 
                shouldBeClosed[paneName] = true
            end
            player.setProperty("Arlmenarum_UI_openedScriptPane", {})
            player.setProperty("Arlmenarum_UI_shouldBeOpen", {})
            player.setProperty("Arlmenarum_UI_dismissScriptPane", shouldBeClosed)
        else
			if not status.statusProperty("Arlmenarum_UI_showHUD") then
				status.setStatusProperty("Arlmenarum_UI_showHUD", true)
                for id in pairs(scriptConfig["openInInit"] or {}) do
					ArlmUI.openPane(id)
                end
            end
            --toggler.updateVisibility(scriptConfig.visible)
            --[[]]
                sb.setLogMap("-1.toggler", "Timer %s", toggler.data.updateVisibility.timer or 0)
                if toggler.data.updateVisibility.timer > 0 then toggler.data.updateVisibility.timer = toggler.data.updateVisibility.timer - script.updateDt() else
                    toggler.data.updateVisibility.timer = 0.25
                    local checkVis, doneCheck
                    sb.setLogMap("2.toggler", "lastVisibility %s", toggler.data.lastVisibility or "none")
                    for paneName, boolean in pairs( scriptConfig.visible or {}) do
                        if toggler.data.lastVisibility == nil then
                            checkVis = true
                        end
                        if checkVis then
                            toggler.updateVisibility(paneName)
                            toggler.data.lastVisibility = paneName
                            doneCheck = true
                            break
                        end
                        if toggler.data.lastVisibility == paneName then
                            checkVis = true
                        end
                    end
                    if not doneCheck then toggler.data.lastVisibility = nil end
                end
            
        end
    end,
    
    uninit = function()
        --toggler.show["TeamBar"](true)
    end,

    show = {
        TeamBar = function(show, paneName)
            --[[]]
            if not _TeamBarPosition then 
                local teambarCfg = root.assetJson"/interface/windowconfig/teambar.config"
                _TeamBarPosition = teambarCfg.paneLayout.panefeature.offset or {0, 0}
                sb.setLogMap("0.toggler TeamBar Position", "%s", _TeamBarPosition)
            end
            
            scriptConfig.boundPane["TeamBar"]["show"]()

            if not show then
                scriptConfig.boundPane["TeamBar"]["setPosition"]({-10000, -10000})
                toggler.data.displayed["TeamBar"] = false
                sb.setLogMap("0.toggler TeamBar", "TeamBar Hiding")
            else
                sb.setLogMap("0.toggler TeamBar Position prev", "%s", scriptConfig.boundPane["TeamBar"]["getPosition"]())
                scriptConfig.boundPane["TeamBar"]["setPosition"](_TeamBarPosition)
                sb.setLogMap("0.toggler TeamBar Position next", "%s", scriptConfig.boundPane["TeamBar"]["getPosition"]())
                toggler.data.displayed["TeamBar"] = true
                sb.setLogMap("0.toggler TeamBar", "TeamBar Showing")
            end
            --[[]]
        end,

        default = function(show, paneName)
            if not paneName then return end
            if scriptConfig.boundPane[paneName] then
                --sb.logInfo("boundPane : %s", paneName)
                if toggler.data.displayed[paneName] == show then return end
                if show then
                    scriptConfig.boundPane[paneName]["show"]()
                else
                    scriptConfig.boundPane[paneName]["hide"]()
                end
                toggler.data.displayed[paneName] = scriptConfig.boundPane[paneName]["isDisplayed"]()
            end
        end
    },

    isDisplayed = {
        TeamBar = function()
            if not vec2.eq(scriptConfig.boundPane["TeamBar"]["getPosition"](), {-10000, -10000}) then
                toggler.data.displayed["TeamBar"] = false
                return false
            else
                toggler.data.displayed["TeamBar"] = true
                return true
            end
        end,
        default = function(paneName)
            if not paneName then return end
            if scriptConfig.boundPane[paneName] then
                toggler.data.displayed[paneName] = scriptConfig.boundPane[paneName]["isDisplayed"]() or toggler.data.displayed[paneName]
            else
                toggler.data.displayed[paneName] = ArlmUI.isOpen(paneName)
            end
            return toggler.data.displayed[paneName]
        end
    },

    shouldSkipLogic = {
        Chat = true,
        EscapeDialog = true,
        default = false
    },

    checkOverride = function(panes, updateRenderSkippingList)
        if not panes then return end
        if type(panes) == "string" then
            --[[
                if updateRenderSkippingList then 
                    boundPaneVisibilty = {}
                    if scriptConfig.boundPane[panes] then
                        boundPaneVisibilty[panes] = _isDisplayed[panes] or scriptConfig.boundPane[panes]["isDisplayed"]()
                        if scriptConfig["customBoundPane"][panes] and scriptConfig["customBoundPane"][panes] ~= "vanilla" then
                            if hideFunc[panes] then hideFunc[panes](true) else scriptConfig.boundPane[panes]["hide"](true) end
                            if boundPaneVisibilty[panes] and (not scriptConfig["openInInit"]) then
                                ArlmUI.openPane(panes)
                            end
                        else 
                            if hideFunc[panes] then hideFunc[panes](false) else scriptConfig.boundPane[panes]["show"](true) end
                            ArlmUI.closePane(paneName)
                        end
                    end
                    if scriptConfig["customBoundPane"][panes] and scriptConfig["customBoundPane"][panes] ~= "vanilla" then
                        scriptConfig.skip[panes] = true 
                    else 
                        scriptConfig.skip[panes] = false
                    end
                end

                if scriptConfig["customBoundPane"][panes] and scriptConfig["customBoundPane"][panes] ~= "vanilla" then
                    return true 
                else 
                    return false
                end
            ]]
            if updateRenderSkippingList then
                local displayCallback = toggler.isDisplayed[panes] or toggler.isDisplayed["default"]
                local toggleCallback = toggler.show[panes] or toggler.show["default"]
                sb.logInfo("scriptConfig[\"customBoundPane\"][%s] %s : %s", panes, (scriptConfig["customBoundPane"][panes] or scriptConfig["customPane"][panes]), displayCallback(panes))
                if scriptConfig["customBoundPane"][panes] and scriptConfig["customBoundPane"][panes] ~= "vanilla" or scriptConfig["customPane"][panes] then
                    toggleCallback(false, panes)
                    if displayCallback(panes) and (not scriptConfig["openInInit"]) then
                        ArlmUI.openPane(panes)
                    end
                else
                    toggleCallback(true, panes)
                    ArlmUI.closePane(panes)
                end
            end
            
            if (scriptConfig["customBoundPane"][panes] and scriptConfig["customBoundPane"][panes] ~= "vanilla") or scriptConfig["customPane"][panes] then
                toggler.data.shouldBeHidden[panes] = true
                return scriptConfig["customBoundPane"][panes] or scriptConfig["customPane"][panes]
            else 
                toggler.data.shouldBeHidden[panes] = false
            end

            return toggler.data.shouldBeHidden[panes]
        elseif type(panes) == "table" then
            local list = {}
            for paneName, updateRenderSkippingListSingular in pairs(panes or {}) do
                if paneName ~= "EscapeDialog" then -- there is a special hidding behavior for the escape dialog (pause menu)
                    list[paneName] = toggler.checkOverride(paneName, updateRenderSkippingList)
                end
            end
            return list
        end
    end,

    updateVisibility = function(panes, bool)
        if not panes then return end
        if type(panes) == "string" then
            local isOverriden = toggler.checkOverride(panes)
            -- Vanilla Pane
                if scriptConfig.boundPane[panes] and (not scriptConfig.skip[panes]) then
                    local toggleCallback = toggler.show[panes] or toggler.show["default"]
                    local shouldSkipLogic = toggler.shouldSkipLogic[panes] or toggler.shouldSkipLogic["default"]
                    --sb.setLogMap("0.toggler", "shouldSkipLogic %s", shouldSkipLogic)
                    if not shouldSkipLogic then 
                        --sb.setLogMap("1.toggler", "displayed %s, bool %s, shouldBeHidden %s", toggler.data.displayed[panes], bool, toggler.data.shouldBeHidden[panes])
                        if bool then
                            if toggler.data.displayed[panes] ~= bool then toggleCallback(bool, panes) end
                        else
                            if toggler.data.displayed[panes] ~= toggler.data.shouldBeHidden[panes] then
                                if toggler.data.shouldBeHidden[panes] ~= nil then
                                    toggleCallback(not toggler.data.shouldBeHidden[panes], panes)
                                end
                            end
                        end 
                    end
                end
            -- Modded Pane
                
                if isOverriden ~= "Vanilla" then
                    sb.setLogMap("3.toggler", "isOverriden %s", isOverriden)
                    local isOpen = toggler.isDisplayed[panes] or toggler.isDisplayed["default"]
                    isOpen = isOpen(panes)
                    sb.setLogMap("4.toggler", "%s isOpen %s : %s", panes, isOpen, (isOpen == (bool or toggler.data.shouldBeHidden[panes])))
                    
                    if bool then
                        if bool then
                            ArlmUI.openPane(paneName)
                        else
                            ArlmUI.closePane(paneName)
                        end
                    else
                        if toggler.data.shouldBeHidden[panes] ~= isOpen then
                            ArlmUI.openPane(paneName)
                        else
                            ArlmUI.closePane(paneName)
                        end
                    end
                end
            --
        else
            for paneName, boolean in pairs(panes or {}) do
                toggler.updateVisibility(paneName)
            end
        end
    end
}