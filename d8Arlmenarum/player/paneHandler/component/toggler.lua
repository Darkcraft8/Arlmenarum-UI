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
            timer = 2
        }
    },
    propertyPrepare = function()
        if not shared.ArlmUI.playerProperty then 
            shared.ArlmUI.playerProperty = {
                paneHandler = {
                    postInitDone = false,
                    openScriptPane = {},
                    shouldOpen = {},
                    dismissScriptPane = {}
                },
                timer = 0
            } 
        end
        if not shared.ArlmUI.playerProperty.paneHandler then
            shared.ArlmUI.playerProperty.paneHandler = {
                postInitDone = false,
                openScriptPane = shared.ArlmUI.playerProperty.paneHandler.openScriptPane or {},
                shouldOpen = shared.ArlmUI.playerProperty.paneHandler.shouldOpen or {},
                dismissScriptPane = shared.ArlmUI.playerProperty.paneHandler.dismissScriptPane or {}
            }
        else
            if not (shared.ArlmUI.playerProperty.paneHandler.postInitDone ~= nil) then shared.ArlmUI.playerProperty.paneHandler.postInitDone = false end
            if not (shared.ArlmUI.playerProperty.paneHandler.openScriptPane ~= nil) then shared.ArlmUI.playerProperty.paneHandler.openScriptPane = {} end
            if not (shared.ArlmUI.playerProperty.paneHandler.shouldOpen ~= nil) then shared.ArlmUI.playerProperty.paneHandler.shouldOpen = {} end
            if not (shared.ArlmUI.playerProperty.paneHandler.dismissScriptPane ~= nil) then shared.ArlmUI.playerProperty.paneHandler.dismissScriptPane = {} end
        end
    end,

    init = function()
        sb.logInfo("[Arlmenarum | UI] : Toggler Initialising")

        message.setHandler("arlm_UI_openPaneCheck", function(messageName, isLocal, paneName)
            if isLocal then
                toggler.data.postInit.paneOpen[paneName] = true 
            end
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

                if shared.ArlmUI.playerProperty.paneHandler.shouldOpen[paneName] or scriptConfig["openInInit"][paneName] then 
                    toggler.data.reOpenCoroutine = coroutine.create(function(paneName)
                        local paneName = paneName
                        sb.logInfo("reOpenCoroutine preparing for %s", paneName)
                        coroutine.yield()
                        util.wait(0.1)
                        sb.logInfo("reOpenCoroutine opening %s", paneName)
                        ArlmUI.openPane(paneName)
                    end)
                    coroutine.resume(toggler.data.reOpenCoroutine, paneName)
                end
                shared.ArlmUI.playerProperty.paneHandler.shouldOpen[paneName] = false
                shared.ArlmUI.playerProperty.paneHandler.openScriptPane[paneName] = false
                shared.ArlmUI.playerProperty.paneHandler.dismissScriptPane[paneName] = true
                

                toggler.data.shouldBeHidden[paneName] = nil
                local showCallback = toggler.show[paneName] or toggler.show["default"]
                if scriptConfig.boundPane[paneName] then
                    local isDisplayed = toggler.isDisplayed[paneName] or toggler.isDisplayed["default"]
                    local isOverriden = toggler.checkOverride(paneName)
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
        sb.logInfo("[Arlmenarum | UI] : Toggler Post-Initialising")
        --sb.logInfo("[Arlmenarum | UI] : Toggler Already Open Pane : %s", toggler.data.postInit.paneOpen)
        --sb.logInfo("shared %s", shared)
        --sb.logInfo("shared.ArlmUI %s", sb.printJson(shared.ArlmUI, 1))
        shared.ArlmUI.playerProperty.paneHandler.postInitDone = true

        for paneName, bool in pairs(scriptConfig["openInInit"]) do
            if (shared.ArlmUI.playerProperty.paneHandler.openScriptPane[paneName] or toggler.data.postInit.paneOpen[paneName]) and shared.ArlmUI.playerProperty.paneHandler.dismissScriptPane[paneName] then
                ArlmUI.setClosed(paneName)
            end
            if (not (shared.ArlmUI.playerProperty.paneHandler.openScriptPane[paneName] or toggler.data.postInit.paneOpen[paneName])) and bool then
                sb.logInfo("postInit openPane %s", paneName)
                ArlmUI.openPane(paneName)
            end
        end
        --toggler.checkOverride(scriptConfig["customBoundPane"], true)
    end,

    update = function(dt)
        shared = shared
        -- Debug bind to open default config
            local openConfigHeld = input.bindHeld("d8Arlm_ui","openDefaultConfigPane")
            if openConfigHeld then
                if not shared.ArlmUI.playerProperty.paneHandler.openScriptPane["arlmenarumConfig"] then
                    shared.ArlmUI.playerProperty.paneHandler.openScriptPane["arlmenarumConfig"] = true
                    --player.setProperty("Arlmenarum_UI", shared.ArlmUI.playerProperty)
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
            --[[
                if shared.ArlmUI.showHUD then
                    shared.ArlmUI.showHUD = false
                    local shouldBeClosed = {}
                    for paneName, paneBool in pairs(shared.ArlmUI.playerProperty.paneHandler.shouldOpen or {}) do 
                        shouldBeClosed[paneName] = true
                    end
                    shared.ArlmUI.playerProperty.paneHandler.openScriptPane = {}
                    shared.ArlmUI.playerProperty.paneHandler.shouldOpen = {}
                    shared.ArlmUI.playerProperty.paneHandler.dismissScriptPane = shouldBeClosed

                    --player.setProperty("Arlmenarum_UI", shared.ArlmUI.playerProperty)
                end
            --]]
        else
            --[[
                if not shared.ArlmUI.showHUD then
                    shared.ArlmUI.showHUD = true
                    for id, bool in pairs(scriptConfig["openInInit"] or {}) do
                        if bool then
                            if not shared.ArlmUI.playerProperty.paneHandler then propertyPrepare() end
                            if (not shared.ArlmUI.playerProperty.paneHandler.openScriptPane[id]) and bool then
                                --sb.logInfo("hudVisible openPane %s", id)
                                ArlmUI.openPane(id)
                            end
                        end
                    end
                end
            --]]
            
            --[[]]
                --sb.setLogMap("-1.toggler", "Timer %s", toggler.data.updateVisibility.timer or 0)
                if toggler.data.updateVisibility.timer > 0 then toggler.data.updateVisibility.timer = toggler.data.updateVisibility.timer - script.updateDt() else
                    toggler.data.updateVisibility.timer = 0.1
                    local checkVis, doneCheck
                    --sb.setLogMap("2.toggler", "lastVisibility %s", toggler.data.lastVisibility or "none")
                    local count = 0
                    local maxCount = 5
                    for paneName, boolean in pairs( scriptConfig.visible or {}) do
                        if toggler.data.lastVisibility == nil then
                            checkVis = true
                        end
                        if checkVis then
                            toggler.updateVisibility(paneName)
                            if count < maxCount then
                                count = count + 1
                            else
                                toggler.data.lastVisibility = paneName
                                doneCheck = true
                                break
                            end
                        end
                        if toggler.data.lastVisibility == paneName then
                            checkVis = true
                        end
                    end
                    if not doneCheck then toggler.data.lastVisibility = nil end
                end
            --]]
        end
    end,
    
    uninit = function()
        --toggler.show["TeamBar"](true)
        
        shared.ArlmUI.playerProperty.paneHandler.postInitDone = false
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
                sb.setLogMap("0.1.toggler TeamBar", "interface.displayRegisteredPane %s", not (not interface.displayRegisteredPane))
                
                --interface.displayRegisteredPane("TeamBar")()
            end
            --[[]]
        end,

        default = function(show, paneName)
            if not paneName then return end
            if scriptConfig.boundPane[paneName] then
                --sb.logInfo("boundPane : %s", paneName)
                if not toggler.data.prevPos then toggler.data.prevPos = {} end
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
                toggler.data.displayed[paneName] = scriptConfig.boundPane[paneName]["isDisplayed"]()
                --sb.setLogMap("0.isDisplayed", "%s bound pane isDisplayed %s : %s", paneName, scriptConfig.boundPane[paneName]["isDisplayed"](), toggler.data.displayed[paneName])
            else
                toggler.data.displayed[paneName] = ArlmUI.isOpen(paneName)
                --sb.setLogMap("0.isDisplayed", "%s script pane isDisplayed  %s", paneName, toggler.data.displayed[paneName])
            end
            return toggler.data.displayed[paneName]
        end
    },

    shouldSkipLogic = {
        Chat = true, -- because the chat is way more specific in how it act
        EscapeDialog = true, -- it handled by the escape component / it doesn't use the toggler
        default = false
    },

    checkOverride = function(panes, updateRenderSkippingList)
        if not panes then return end
        if type(panes) == "string" then
            if updateRenderSkippingList then
                local displayCallback = toggler.isDisplayed[panes] or toggler.isDisplayed["default"]
                local toggleCallback = toggler.show[panes] or toggler.show["default"]
                sb.logInfo("scriptConfig[\"customBoundPane\"][%s] %s : %s", panes, (scriptConfig["customBoundPane"][panes] or scriptConfig["customPane"][panes]), displayCallback(panes))
                if (scriptConfig["customBoundPane"][panes] and scriptConfig["customBoundPane"][panes] ~= "vanilla") or scriptConfig["customPane"][panes] then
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
            local isOpen = toggler.isDisplayed[panes] or toggler.isDisplayed["default"]
            isOpen = isOpen(panes)
            -- Vanilla Pane
                if scriptConfig.boundPane[panes] and (not scriptConfig.skip[panes]) then
                    local toggleCallback = toggler.show[panes] or toggler.show["default"]
                    local shouldSkipLogic = toggler.shouldSkipLogic[panes] or toggler.shouldSkipLogic["default"]
                    --sb.setLogMap("0.toggler", "shouldSkipLogic %s", shouldSkipLogic)
                    if not shouldSkipLogic then 
                        --sb.setLogMap("1.toggler", "%s | displayed %s, bool %s, shouldBeHidden %s", panes, isOpen, bool, toggler.data.shouldBeHidden[panes])
                        if bool then
                            if isOpen ~= bool then toggleCallback(bool, panes) end
                        else
                            if toggler.data.shouldBeHidden[panes] ~= nil then
                                toggleCallback(not toggler.data.shouldBeHidden[panes], panes)
                            end
                        end 
                    end
                end
            -- Modded Pane
                
                if (isOverriden ~= "Vanilla") and isOverriden then
                    --sb.setLogMap("3.toggler", "%s isOverriden %s", panes, isOverriden)
                    --sb.setLogMap("4.toggler", "%s isOpen %s : %s", panes, isOpen, (isOpen == (bool or toggler.data.shouldBeHidden[panes])))
                    
                    if bool ~= nil then
                        if bool then
                            ArlmUI.openPane(panes)
                        else
                            ArlmUI.closePane(panes)
                        end
                    else
                        --sb.setLogMap("5.toggler", "%s shouldBeHidden %s ~= %s : %s", panes, (toggler.data.shouldBeHidden[panes]), isOpen, (not toggler.data.shouldBeHidden[panes]) ~= isOpen)
                        local toggleCallback = toggler.show[panes] or toggler.show["default"]
                        if (ArlmUI.isOpen(panes)) ~= isOpen then
                            if isOpen then
                                ArlmUI.openPane(panes)
                            else
                                ArlmUI.closePane(panes)
                            end 
                        end
                    end
                    return
                end
            --
        else
            for paneName, boolean in pairs(panes or {}) do
                toggler.updateVisibility(paneName)
            end
        end
    end
}