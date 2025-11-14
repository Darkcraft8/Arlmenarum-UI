-- WIP REWRITE OF THE PANE HANDLER
--[[
    There Currently a bug that cause the mainBar and TeamBar to toggle between visible and hidden when the player reload
    Pane Replacement On The Fly (ex: Crafting Pane) doesn't work for now

--[[]]
require "/scripts/vec2.lua"
require "/scripts/util.lua"
require "/d8Arlmenarum/interfaces/config.lua"

require "/d8Arlmenarum/player/paneHandler/component/escape.lua"
require "/d8Arlmenarum/player/paneHandler/component/toggler.lua"
-- Local
    local postInitDone = false
    local initTimer = 2
    local cfg = {}
    local errorSent = {}
-- Global
    function updateScript(devMode)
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

    function init()
        sb.logInfo("[Arlmenarum | UI]: Initialisation of pane handler")
        if ArlmUI.init then ArlmUI.init() end
        cfg = root.assetJson("/d8Arlmenarum/player/paneHandler/config.json")
        devMode = cfg.devMode or false

        player.setProperty("ArlmUI_customEscapeOpen", false)
        interfaceCfg = root.assetJson("/interface.config")
        sb.logInfo("[Arlmenarum | UI]: Bindings vanilla pane")
        updateScript(devMode)
        
        sb.logInfo("\ninitFunc %s,\npostInitFunc %s,\nupdateFunc %s,\nuninitFunc %s", cfg.initFunc, cfg.postInitFunc, cfg.updateFunc, cfg.uninitFunc)
        for _, compPath in pairs(cfg["component"] or {}) do 
            pcall(require, compPath)
        end

        for _, funcPath in pairs(cfg["initFunc"] or {}) do 
            local callback = findCallback(funcPath)
            if callback then 
                local funcStatus, funcMessage = pcall(callback) 
                if not funcStatus then
                    if not errorSent[funcPath] then 
                        errorSent[funcPath] = true
                        sb.logError("%s", funcMessage) 
                    end
                end
            else 
                if not errorSent[funcPath] then 
                    errorSent[funcPath] = true
                    sb.logError("couldn't find callback %s", funcPath) 
                end
            end
        end
        
    end
    function postInit()
        for _, funcPath in pairs(cfg["postInitFunc"] or {}) do 
            local callback = findCallback(funcPath)
            if callback then 
                local funcStatus, funcMessage = pcall(callback) 
                if not funcStatus then
                    if not errorSent[funcPath] then 
                        errorSent[funcPath] = true
                        sb.logError("%s", funcMessage) 
                    end
                end
            else
                if not errorSent[funcPath] then 
                    errorSent[funcPath] = true
                    sb.logError("couldn't find callback %s", funcPath) 
                end
            end
        end
        postInitDone = true
    end

    function update(dt)
        if initTimer > 0 then initTimer = initTimer - 1 return end
        if not postInitDone then postInit() end

        for _, funcPath in pairs(cfg["updateFunc"] or {}) do 
            local callback = findCallback(funcPath)
            if callback then 
                local funcStatus, funcMessage = pcall(callback, dt) 
                if not funcStatus then 
                    if not errorSent[funcPath] then 
                        errorSent[funcPath] = true
                        sb.logError("%s", funcMessage) 
                    end
                end
            else
                if not errorSent[funcPath] then 
                    errorSent[funcPath] = true
                    sb.logError("couldn't find callback %s", funcPath) 
                end
            end
        end
        if ArlmUI.update then ArlmUI.update(dt) end
    end

    function uninit()
        for _, funcPath in pairs(cfg["uninitFunc"] or {}) do 
            local callback = findCallback(funcPath)
            if callback then 
                local funcStatus, funcMessage = pcall(callback) 
                if not funcStatus then 
                    if not errorSent[funcPath] then 
                        errorSent[funcPath] = true
                        sb.logError("%s", funcMessage) 
                    end
                end
            else
                if not errorSent[funcPath] then 
                    errorSent[funcPath] = true
                    sb.logError("couldn't find callback %s", funcPath) 
                end
            end
        end
    end
--