ArlmUI = {}
local co
local boundPane = {}
local function prepareBoundPanes()
    local scriptConfig = ArlmUI.getConfig()
    --sb.logInfo("[Arlmenarum | UI]: Bindings vanilla pane")
    -- binding pane
        for paneName, _ in pairs(scriptConfig.boundPane or {}) do
            boundPane[paneName] = interface.bindRegisteredPane(paneName)
        end
    --
end
function ArlmUI.init()
    prepareBoundPanes()
end

function ArlmUI.update(dt)
    if co then
        if coroutine.status(co) ~= "dead" then
            coroutine.resume(co)
        end
    end
end

function ArlmUI.getConfig(reset)
    local configFile = root.getConfiguration("arlmenarumUI")
    local cfgFile = root.assetJson("/arlmenarumUI.config")
    if (not configFile) or reset then
        configFile = {}
        root.setConfiguration("arlmenarumUI", {})
        player.setProperty("Arlmenarum_UI_openedScriptPane", {})
    end

    for paneName, defaultValue in pairs(root.assetJson("/arlmenarumUI.config").customBoundPane) do
        if not configFile.customBoundPane then configFile.customBoundPane = {} end
        if not configFile.customBoundPane[paneName] then configFile.customBoundPane[paneName] = defaultValue end
        updateCfg = true
    end

    for paneName, defaultValue in pairs(root.assetJson("/arlmenarumUI.config").customPane) do
        if not configFile.customPane then configFile.customPane = {} end
        if not configFile.customPane[paneName] then configFile.customPane[paneName] = defaultValue end
        updateCfg = true
    end

    if updateCfg then
        root.setConfiguration("arlmenarumUI", configFile)
    end

    return sb.jsonMerge(cfgFile, configFile)
end

function ArlmUI.getPane(paneName, defaultValue, returnPath)
    local arlmUICFG = ArlmUI.getConfig()
    local paneCfg = (arlmUICFG.customPane[paneName] or arlmUICFG.customBoundPane[paneName] or defaultValue)
    
    if paneCfg ~= "vanilla" then

        if returnPath or type(paneCfg) ~= "string" then
            return paneCfg
        else
            if not root.assetData(paneCfg) then
                paneCfg = defaultValue
                if paneCfg == "vanilla" then
                    return paneCfg
                end
            end
            
            return root.assetJson(paneCfg)
        end
    else
        return paneCfg
    end
end

function ArlmUI.openPane(paneName, defaultValue)
    local paneCfg = ArlmUI.getPane(paneName, defaultValue)
    if not paneCfg then return end
    local temp = player.getProperty("Arlmenarum_UI_shouldBeOpen") or {} -- allow pane to close themselves with a toggle...
    temp[paneName] = true
    player.setProperty("Arlmenarum_UI_shouldBeOpen", temp)
    
    if paneCfg ~= "vanilla" then
        paneCfg.boundPaneName = paneName
        if not (player.getProperty("Arlmenarum_UI_openedScriptPane") or {})[paneName] then
            player.interact("scriptPane", paneCfg)
        end
    else
        if boundPane[paneName] then
            if not boundPane[paneName]["isDisplayed"]() then
                interface.displayRegisteredPane(paneName)
            end
        end
    end

    return true
end

function ArlmUI.closePane(paneName, defaultValue)
    local paneCfg = ArlmUI.getPane(paneName, defaultValue)
    if not paneCfg then return end
    local temp = player.getProperty("Arlmenarum_UI_shouldBeOpen") or {} -- allow pane to close themselves with a toggle...
    temp[paneName] = false
    player.setProperty("Arlmenarum_UI_shouldBeOpen", temp)
    if paneCfg ~= "vanilla" then
        if boundPane[paneName] then
            if boundPane[paneName]["isDisplayed"]() then
                boundPane[paneName]["dismiss"]()
            end
        end
    end

    return true
end


function ArlmUI.togglePane(paneName, defaultValue, addToggler)
    local paneCfg = ArlmUI.getPane(paneName, defaultValue)
    if not paneCfg then return end
    if paneCfg ~= "vanilla" then
        local temp = player.getProperty("Arlmenarum_UI_shouldBeOpen") or {}
        if not temp[paneName] then
            if addToggler then
                temp[paneName] = true
                player.setProperty("Arlmenarum_UI_shouldBeOpen", temp)
                if paneCfg ~= "vanilla" then
                    paneCfg.boundPaneName = paneName
                    local togglerPath = "/d8Arlmenarum/interfaces/mainBar/toggle.lua"
                    local add = true
                    for _, scriptPath in ipairs(paneCfg.scripts) do 
                        if togglerPath == scriptPath then
                            add = false
                        end
                    end
                    if add then table.insert(paneCfg.scripts, togglerPath) end
                    player.interact("scriptPane", paneCfg)
                else
                    if not boundPane[paneName]["isDisplayed"]() then
                        interface.displayRegisteredPane(paneName)
                    end
                end
                
            else
                ArlmUI.openPane(paneName, defaultValue)
            end
        else
            temp[paneName] = false
            player.setProperty("Arlmenarum_UI_shouldBeOpen", temp)
        end
    else
        if boundPane[paneName]["isDisplayed"]() then
            boundPane[paneName]["dismiss"]()
        else
            interface.displayRegisteredPane(paneName)
        end
    end
end

function ArlmUI.isOpen(paneName)
    if ArlmUI.getPane(paneName) ~= "vanilla" then
        return (player.getProperty("Arlmenarum_UI_shouldBeOpen") or {})[paneName], (player.getProperty("Arlmenarum_UI_openedScriptPane") or {})[paneName]
    elseif boundPane[paneName] then
        return boundPane[paneName]["isDisplayed"]()
    end
end

function ArlmUI.messageSelf(...)
    if world then
        return world.sendEntityMessage(player.id(), ...)
    else
        sb.logWarn("World Table Not Available")
    end
end

local localizationFile
function ArlmUI.localize(stringValue)
    if not localizationFile then localizationFile = root.assetJson("/arlmenarum_lang.config") end
    local stringText = stringValue
    for lang, langString in pairs(root.assetJson("/arlmenarum_lang.config")) do
        stringText = string.gsub(stringText, "<"..lang..">", langString)
    end
    return stringText
end