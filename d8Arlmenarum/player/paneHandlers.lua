-- Older Version : Hard to read and has a lot of hardcoding
-- Script PreInit Load
    -- Utils
        require "/scripts/vec2.lua"
        require "/scripts/util.lua"
        require "/d8Arlmenarum/interfaces/config.lua"
    -- Modules
        --require "/userInterface/mainBar/main.lua" Disabled because it now a pane
--

-- Local Value
    local reOpenCoroutine
    local visibilityTimer = 0
    local initTimer = 12
    local resetTimer = 0
    local boundPaneVisibilty = {}
    local _isDisplayed = {
        TeamBar = true
    }
    local hideFunc = {
        TeamBar = function(hide, paneName)
            local hideOffset = {-1000, -1000}
            sb.logInfo("TeamBar Hidding Func Called By %s : %s", paneName, hide)
            if not _TeamBarPosition then 
                local teambarCfg = root.assetJson"/interface/windowconfig/teambar.config"
                _TeamBarPosition = teambarCfg.paneLayout.panefeature.offset or {0, 0}
            end
            
            -- fix any weirdness
            interface.displayRegisteredPane("TeamBar") 
            scriptConfig.boundPane["TeamBar"]["show"](true)
            --
            if hide then
                scriptConfig.boundPane["TeamBar"]["setPosition"](hideOffset)
            else
                scriptConfig.boundPane["TeamBar"]["setPosition"](_TeamBarPosition) -- for some reason this doesn't get called in the system
            end
            _isDisplayed["TeamBar"] = not vec2.eq(scriptConfig.boundPane["TeamBar"]["getPosition"](), hideOffset)
            sb.logInfo("%s : %s", scriptConfig.boundPane["TeamBar"]["getPosition"](), _isDisplayed["TeamBar"])
        end
    }
    -- Escape menu logic... for quickaccess to the vanilla one when a custom one is present and selected
        local QQQTimer = 0.0 -- the name is a reference to the elder scroll
        local lastEscHeld
        local coEscape
        local leaveEscapeOpen = false -- for multiplayer
    --
    local defaultCfg = {
        visible = {
            EscapeDialog = true, -- this is the escape menu... every other script are paused when open in singleplayer -_-
            Inventory = true,
            Codex = true,
            Cockpit = true,
            Tech = true,
            Songbook = true,
            Ai = true,
            Popup = true,
            Confirmation = true,
            JoinRequest = true,
            Options = true, -- this is the option menu... same problems as the escape menu...
            QuestLog = true,
            ActionBar = true,
            TeamBar = true, -- if it dismissed/hidden players wont be able to see team invite
            StatusPane = true,
            Chat = true,
            WireInterface = true,
            PlanetText = true,
            RadioMessagePopup = true,
            CraftingPlain = true,
            QuestTracker = true,
            MmUpgrade = true,
            Collections = true
        },
        skip = {},
        boundPane = {
            EscapeDialog = false,
            Inventory = false,
            Codex = false,
            Cockpit = false,
            Tech = false,
            Songbook = false,
            Ai = false,
            Popup = false,
            Confirmation = false,
            JoinRequest = false,
            Options = false,
            QuestLog = false,
            ActionBar = false,
            TeamBar = false,
            StatusPane = false,
            Chat = false,
            WireInterface = false,
            PlanetText = false,
            RadioMessagePopup = false,
            CraftingPlain = false,
            QuestTracker = false,
            MmUpgrade = false,
            Collections = false
        }
    }
    
    local postInitTimer = 0.5
    local openPaneCheck = {}
--

-- _ENV Value
    scriptConfig = {}
    interfaceCfg = {}
--

-- Local Function
    local function updateScript(devMode)
        scriptConfig = ArlmUI.getConfig(devMode)
        -- binding pane
            for paneName, _ in pairs(scriptConfig.boundPane or {}) do
                local extraInfo = ""
                if paneName == "Chat" then
                    local chatConfig = root.assetJson("/interface/chat/chat.config")
                    if chatConfig["scripts"] then
                        scriptConfig.skip[paneName] = true
                        if chatConfig["scripts"][1] == "/interface/scripted/starcustomchat/base/starcustomchatgui.lua" then
                            extraInfo = "StarCustomChat by Degranon has been detected!"
                        else
                            extraInfo = "a unknown custom chat mod has been detected!"
                        end
                    end
                end
                if not scriptConfig.skip[paneName] then
                    scriptConfig.boundPane[paneName] = interface.bindRegisteredPane(paneName)
                    if scriptConfig.boundPane[paneName] then
                        --sb.logInfo("[Arlmenarum | UI]: Bound %s %s", paneName, extraInfo)
                    else
                        --sb.logInfo("[Arlmenarum | UI]: Couldn't Bind %s %s", paneName, extraInfo)
                    end
                    -- insert script loading here
                else
                    if extraInfo == "" then
                        extraInfo = "it set to be skip in the config file"
                    end
                    --sb.logInfo("[Arlmenarum | UI]: Didn't bind %s because %s", paneName, extraInfo)
                end
            end
        --
    end

    local function updateVisibility(dt)
        for a, b in pairs(_isDisplayed or {}) do 
            scriptConfig.visible[a] = b
        end
        toggleVanillaPaneVisibility(scriptConfig.visible)
    end
    
    local function openEsc(alt)
        if not alt then
            if ArlmUI.getPane("EscapeDialog") then
                coEscape = coroutine.create(function()
                    ArlmUI.openPane("EscapeDialog")
                end)
            else
                coEscape = coroutine.create(function()
                    leaveEscapeOpen = true
                    interface.displayRegisteredPane("EscapeDialog")
                end)
            end
        else
            coEscape = coroutine.create(function()
                if ArlmUI.getPane("EscapeDialog") then
                    leaveEscapeOpen = true
                    interface.displayRegisteredPane("EscapeDialog")
                else
                    ArlmUI.openPane("arlmenarumConfig", "/d8Arlmenarum/interfaces/config/vanillaStyle/pane.config")
                end
            end)
        end
    end
--

-- _ENV Function
    function init()
        sb.logInfo("[Arlmenarum | UI]: Initialisation of player script")
        player.setProperty("ArlmUI_customEscapeOpen", false)
        local devMode = false
        interfaceCfg = root.assetJson("/interface.config")
        sb.logInfo("[Arlmenarum | UI]: Bindings vanilla pane")
        updateScript(devMode)
        -- message
            --message.setHandler("arlm_UI", function(messageName, isLocal)
            
            --end)
            message.setHandler("arlm_UI_openPaneCheck", function(messageName, isLocal, paneName)
                if isLocal then openPaneCheck[paneName] = true end
            end)
            

            message.setHandler("arlm_UI_resetPane", function(messageName, isLocal, paneName) -- require the pane to use the mod toggle logic
                if isLocal then
                    sb.logInfo("[Arlmenarum | UI]: Reseting %s", paneName)
                    if not paneName then return end
                    local temp = player.getProperty("Arlmenarum_UI_shouldBeOpen")
                    if temp[paneName] then 
                        reOpenCoroutine = coroutine.create(function(paneName)
                            local paneName = paneName
                            coroutine.yield()
                            util.wait(0.1)
                            ArlmUI.openPane(paneName)
                        end)
                        coroutine.resume(reOpenCoroutine, paneName)
                    end
                    temp[paneName] = false
                    player.setProperty("Arlmenarum_UI_shouldBeOpen", temp)

                    local temp = player.getProperty("Arlmenarum_UI_openedScriptPane")
                    temp[paneName] = false
                    player.setProperty("Arlmenarum_UI_openedScriptPane", temp)

                    boundPaneVisibilty[paneName] = nil
                    if scriptConfig.boundPane[paneName] then
                        local isDisplayed = _isDisplayed[paneName] or scriptConfig.boundPane[paneName]["isDisplayed"]()
                        sb.logInfo("%s | %s | %s", boundPaneVisibilty[paneName], _isDisplayed[paneName], scriptConfig.boundPane[paneName]["isDisplayed"]())
                        if boundPaneVisibilty[paneName] ~= isDisplayed then
                            if hideFunc[paneName] then
                                hideFunc[paneName](true, "arlm_UI_resetPane")
                            else 
                                scriptConfig.boundPane[paneName]["hide"](true)
                            end
                            if boundPaneVisibilty[paneName] == nil then
                                if isDisplayed then
                                    ArlmUI.openPane(paneName)
                                end
                            else
                                ArlmUI.closePane(paneName)
                            end
                            if (ArlmUI.getPane(paneName) == "vanilla") then
                                if hideFunc[paneName] then
                                    hideFunc[paneName](false, "arlm_UI_resetPane")
                                else 
                                    scriptConfig.boundPane[paneName]["show"](true)
                                end
                            end
                        end
                        boundPaneVisibilty[paneName] = isDisplayed
                    elseif hideFunc[paneName] then
                        hideFunc[paneName](false, "arlm_UI_resetPane")
                    end
                    ArlmUI.dismissPane(paneName)
                    resetTimer = 0.1
                end
            end)

            message.setHandler("arlm_UI_openEscape", function(messageName, isLocal, openAlt)
                if isLocal then
                    openEsc(openAlt)
                end
            end)

            message.setHandler("arlm_UI_updateScript", function(messageName, isLocal, paneName)
                if isLocal then
                    updateScript(devMode)
                    checkOverride(paneName or scriptConfig["customBoundPane"], true)
                end
            end)
        --
        for a, b in pairs(_isDisplayed or {}) do 
            scriptConfig.visible[a] = b
        end
        toggleVanillaPaneVisibility(scriptConfig.visible)
        checkOverride(scriptConfig["customBoundPane"], true)
    end

    function postInit()
        --sb.logInfo("pane check result %s", sb.printJson(openPaneCheck, 1))
        player.setProperty("Arlmenarum_UI_openedScriptPane", openPaneCheck)
        postInitDone = true
    end

    function update(dt)
		if initTimer > 0 then initTimer = initTimer - 1 return end
        if not postInitDone then postInit() end
        
        -- Escape Logic
            local EscHeld = input.keyHeld("Esc")
            local hasCoEscape = false
            if coEscape then
                hasCoEscape = coroutine.status(coEscape)
            end
            if ((not EscHeld) or QQQTimer < 0) and lastEscHeld then
                if not coEscape then
                    if QQQTimer > 0 then
                        if ArlmUI.getPane("EscapeDialog") ~= "vanilla" then
                            coEscape = coroutine.create(function()
                                coroutine.yield() --util.wait(0.025)
                                ArlmUI.openPane("EscapeDialog")
                            end)
                        else
                            coEscape = coroutine.create(function()
                                coroutine.yield() --util.wait(0.025)
                                leaveEscapeOpen = true
                                interface.displayRegisteredPane("EscapeDialog")
                            end)
                        end
                    elseif not scriptConfig.boundPane["EscapeDialog"]["isDisplayed"]() then
                        lastEscHeld = false
                        coEscape = coroutine.create(function()
                            coroutine.yield() --util.wait(0.025)
                            if ArlmUI.getPane("EscapeDialog") ~= "vanilla" then
                                leaveEscapeOpen = true
                                interface.displayRegisteredPane("EscapeDialog")
                            else
                                ArlmUI.openPane("arlmenarumConfig", "/d8Arlmenarum/interfaces/config/vanillaStyle/pane.config")
                            end
                        end)
                    end
                end
            end

            if not EscHeld then 
                QQQTimer = 0.15
                if coEscape then
                    if coroutine.status(coEscape) == "dead" then
                        coEscape = nil
                    end
                end
            else
                if QQQTimer > 0 then QQQTimer = QQQTimer - dt end
            end
            local resume = false
            if coEscape then
                if hasCoEscape ~= "dead" then
                    resume = true
                end
            end
            sb.setLogMap("Arlm_UI Update", "Esc %s, lastEscHeld %s, resume %s, hasCoEscape %s, QQQTimer %s", EscHeld, lastEscHeld, resume, hasCoEscape, QQQTimer)
            if not coEscape and not leaveEscapeOpen then scriptConfig.boundPane["EscapeDialog"]["dismiss"]() end -- hidding vanilla behavior to open custom one
            if resume then
                QQQTimer = 1200
                coroutine.resume(coEscape)
            else
                lastEscHeld = input.keyHeld("Esc")
            end

            if leaveEscapeOpen then if not scriptConfig.boundPane["EscapeDialog"]["isDisplayed"]() then leaveEscapeOpen = false end end
        --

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

        -- paneReset message coroutine
            if reOpenCoroutine then
                if coroutine.status(reOpenCoroutine) ~= "dead" then
                    coroutine.resume(reOpenCoroutine)
                else
                    reOpenCoroutine = nil
                end
                return
            end
        --
        
        -- hudVisibility Logic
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
                    for id, bool in pairs(scriptConfig["openInInit"] or {}) do
						ArlmUI.openPane(id)
                    end
                end

				updateVisibility(dt)
            end
        --
    end

    function uninit()
        if scriptConfig.boundPane["TeamBar"] then scriptConfig.boundPane["TeamBar"]["setPosition"](_TeamBarPosition or {0, 0}) end
        status.setStatusProperty("Arlmenarum_UI_showHUD", false)
        
        --player.setProperty("Arlmenarum_UI_openedScriptPane", {})
        player.setProperty("Arlmenarum_UI_shouldBeOpen", {})
        player.setProperty("Arlmenarum_UI_dismissScriptPane", {})
    end

    function checkOverride(panes, updateRenderSkippingList)
        if not panes then return end
        if type(panes) == "string" then
            --sb.logInfo("scriptConfig[\"customBoundPane\"][%s] %s", panes, scriptConfig["customBoundPane"][panes] and scriptConfig["customBoundPane"][panes] ~= "vanilla")
            if updateRenderSkippingList then 
                boundPaneVisibilty = {}
                if scriptConfig.boundPane[panes] then
                    boundPaneVisibilty[panes] = _isDisplayed[panes] or scriptConfig.boundPane[panes]["isDisplayed"]()
                    if scriptConfig["customBoundPane"][panes] and scriptConfig["customBoundPane"][panes] ~= "vanilla" then
                        if hideFunc[panes] then 
                            hideFunc[panes](true, "checkOverride") 
                        else 
                            scriptConfig.boundPane[panes]["hide"](true) 
                        end
                        if boundPaneVisibilty[panes] and (not scriptConfig["openInInit"]) then
                            ArlmUI.togglePane(panes)
                        end
                    else 
                        if hideFunc[panes] then 
                            hideFunc[panes](false, "checkOverride") 
                        else 
                            scriptConfig.boundPane[panes]["show"](true) 
                        end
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
        elseif type(panes) == "table" then
            local list = {}
            if updateRenderSkippingList then
                boundPaneVisibilty = {}
            end
            for paneName, updateRenderSkippingListSingular in pairs(panes or {}) do
                if paneName ~= "EscapeDialog" then -- there is a special hidding behavior for the escape dialog (pause menu)
                    --sb.logInfo("scriptConfig[\"customBoundPane\"][%s] %s", paneName, scriptConfig["customBoundPane"][paneName] and scriptConfig["customBoundPane"][paneName] ~= "vanilla")
                    if updateRenderSkippingListSingular or updateRenderSkippingList then
                        if scriptConfig.boundPane[paneName] then
                            boundPaneVisibilty[paneName] = _isDisplayed[paneName] or scriptConfig.boundPane[paneName]["isDisplayed"]()
                            if scriptConfig["customBoundPane"][paneName] and scriptConfig["customBoundPane"][paneName] ~= "vanilla" then
                                if hideFunc[paneName] then 
                                    hideFunc[paneName](true, "checkOverride Table")
                                else
                                    scriptConfig.boundPane[paneName]["hide"](true)
                                end
                                if boundPaneVisibilty[paneName] and (not scriptConfig["openInInit"]) then
                                    ArlmUI.togglePane(paneName)
                                end
                            else 
                                if hideFunc[paneName] then 
                                    hideFunc[paneName](false, "checkOverride Table")
                                else
                                    scriptConfig.boundPane[paneName]["show"](true)
                                end
                                ArlmUI.closePane(paneName)
                            end
                        end          
                        if scriptConfig["customBoundPane"][paneName] and scriptConfig["customBoundPane"][paneName] ~= "vanilla" then
                            scriptConfig.skip[paneName] = true 
                        else 
                            scriptConfig.skip[paneName] = false
                        end
                    end
        
                    if scriptConfig["customBoundPane"][paneName] and scriptConfig["customBoundPane"][paneName] ~= "vanilla" then
                        list[paneName] = true 
                    else 
                        list[paneName] = false
                    end
                end
            end
            return list
        end
    end
   
    function toggleVanillaPaneVisibility(panes, bool)
        if not panes then return end
        if type(panes) == "string" then scriptConfig.boundPane[panes].visible(bool or boolean) return end
        for paneName, boolean in pairs(panes or {}) do
            local skip
            if scriptConfig.skip[paneName] then
                skip = scriptConfig.skip[paneName]
            end
            if not skip then
                if scriptConfig.boundPane[paneName] then
                    local isChat = (paneName == "Chat" and (not scriptConfig["customBoundPane"]["Chat"] or scriptConfig["customBoundPane"]["Chat"] == "vanilla"))
                    local isTeamBar = (paneName == "TeamBar") 
                    
                    --sb.logInfo("[Arlmenarum | UI]: should be visible %s: %s", paneName, boolean)
                    --if isTeamBar then sb.logInfo("%s %s", paneName, scriptConfig.boundPane[paneName]) end
                    if (not isChat) and (not isTeamBar) then
                        if bool ~= nil then
                            if not bool then
                                if scriptConfig.boundPane[paneName]["isDisplayed"]() then
                                    scriptConfig.boundPane[paneName]["hide"](true)
                                end
                            else
                                if not scriptConfig.boundPane[paneName]["isDisplayed"]() then
                                    scriptConfig.boundPane[paneName]["show"](true)
                                end
                            end
                        else
                            if not boolean then
                                if scriptConfig.boundPane[paneName]["isDisplayed"]() then
                                    scriptConfig.boundPane[paneName]["hide"](true)
                                end
                            else
                                if not scriptConfig.boundPane[paneName]["isDisplayed"]() then
                                    scriptConfig.boundPane[paneName]["show"](true)
                                end
                            end
                        end
                    elseif hideFunc[paneName] then -- Team bar is required for Invitation so we move it somewhere else to hide it while still allowing the invitation window to appear
                        
                        if bool ~= nil then
                            if not bool then
                                if _isDisplayed[paneName] then
                                    hideFunc[paneName](true, "visibility")
                                end
                            else
                                if not _isDisplayed[paneName] then
                                    hideFunc[paneName](false, "visibility")
                                end
                            end
                        else
                            --sb.logInfo("%s, %s : %s", paneName, _isDisplayed[paneName], boolean)
                            if not boolean then
                                --sb.logInfo("trying to hide %s", paneName)
                                if _isDisplayed[paneName] then
                                    hideFunc[paneName](true, "visibility")
                                end
                            else
                                --sb.logInfo("trying to show %s", paneName)
                                if not _isDisplayed[paneName] then
                                    hideFunc[paneName](false, "visibility")
                                end
                            end
                        end
                    end
                end
            else
                if scriptConfig.boundPane[paneName] and not scriptConfig["openInInit"][paneName] then
                    --sb.logInfo("paneName %s, %s", paneName, scriptConfig["openInInit"][paneName])
                    local isDisplayed = _isDisplayed[paneName] or scriptConfig.boundPane[paneName]["isDisplayed"]()
                    
                    if boundPaneVisibilty[paneName] ~= isDisplayed then
                        if hideFunc[paneName] then
                            hideFunc[paneName](true, "visibility")
                        else
                            scriptConfig.boundPane[paneName]["hide"](true)
                        end
                        if boundPaneVisibilty[paneName] == nil then
                            if isDisplayed then
                                ArlmUI.openPane(paneName)
                            end
                        else
                            if isDisplayed then
                                ArlmUI.openPane(paneName)
                            else
                                ArlmUI.closePane(paneName)
                            end
                        end
                        boundPaneVisibilty[paneName] = isDisplayed
                    end
                end
            end
        end
    end
--

