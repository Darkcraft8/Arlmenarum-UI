require "/scripts/util.lua"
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

function ArlmUI.initProperty()
    if shared.ArlmUI then -- oSB Based Env
        ArlmUI.property = shared.ArlmUI.playerProperty
    else -- not shared.ArlmUI Env
        ArlmUI.property = player.getProperty("Arlmenarum_UI")
    end
    if not ArlmUI.property then
        ArlmUI.property = {
            paneHandler = {
                postInitDone = false,
                openScriptPane = {},
                shouldOpen = {},
                dismissScriptPane = {}
            },
            timer = 0
        }
    end
end

function ArlmUI.getProperty(varName)
    if not varName then return end
    if not shared.ArlmUI then ArlmUI.initProperty() end
    if not ArlmUI.property then ArlmUI.initProperty() end

    return ArlmUI.property[varName]
end

function ArlmUI.setProperty(variables)
    if not variables then return end
    if not shared.ArlmUI then ArlmUI.initProperty() end
    if not ArlmUI.property then ArlmUI.initProperty() end

    ArlmUI.property = util.mergeTable(ArlmUI.property, variables)
    if not shared.ArlmUI then player.setProperty("Arlmenarum_UI", ArlmUI.property) else shared.ArlmUI.playerProperty = ArlmUI.property end
end

function ArlmUI.init()
    prepareBoundPanes()
    ArlmUI.initProperty()
end

function ArlmUI.update(dt)
    ArlmUI.checkPlayerProperty(dt)
    if pane then -- mostlikely used inside a pane, using pane specific segment
        local boundPaneName = config.getParameter("boundPaneName")
        if boundPaneName then
            -- postInit handling
                if not (ArlmUI.getProperty("paneHandler") or {paneHandler = {}}).postInitDone then
                    if not world.entityExists(player.id()) then return end
                    world.sendEntityMessage(player.id(), "arlm_UI_openPaneCheck", boundPaneName)
                end
            --
        end
    end
end

function ArlmUI.checkPlayerProperty(dt)
    if ((ArlmUI.getProperty("timer") or 0) > 0) and dt then
        ArlmUI.setProperty({timer = ArlmUI.getProperty("timer") - dt})
    else
        --shared.ArlmUI.playerProperty = player.getProperty("Arlmenarum_UI") or {}
        ArlmUI.setProperty({timer = 0.1})
    end
end

function ArlmUI.getConfig(reset)
    local configFile = root.getConfiguration("arlmenarumUI")
    local cfgFile = root.assetJson("/arlmenarumUI.config")
    if (not configFile) or reset then
        configFile = {}
        root.setConfiguration("arlmenarumUI", {})
    end
    --if not player.getProperty("Arlmenarum_UI") then player.setProperty("Arlmenarum_UI", {}) end
    if not ArlmUI.property then ArlmUI.initProperty() end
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
                sb.logInfo("couldn't find paneCfg %s Data, using defaultValue %s", paneCfg, defaultValue)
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

function ArlmUI.setClosed(paneName)
    local n = {
        paneHandler = {
            openScriptPane = {},
            dismissScriptPane = {}
        }
    }
    n.paneHandler.openScriptPane[paneName] = false
    n.paneHandler.dismissScriptPane[paneName] = true
    ArlmUI.setProperty(n)

    --shared.ArlmUI.playerProperty.paneHandler.openScriptPane[paneName] = false -- say if a pane is open
    --shared.ArlmUI.playerProperty.paneHandler.dismissScriptPane[paneName] = false -- say if a pane should dismiss itself

    --player.setProperty("Arlmenarum_UI", shared.ArlmUI.playerProperty)
end

function ArlmUI.dismissPane(paneName) -- should something like this in a script : if (shared.ArlmUI.playerProperty.paneHandler.dismissScriptPane or {})[boundPaneName] then pane.dismiss() end
    local n = {
        paneHandler = {
            dismissScriptPane = {}
        }
    }
    n.paneHandler.dismissScriptPane[paneName] = true
    ArlmUI.setProperty(n)

    --shared.ArlmUI.playerProperty.paneHandler.dismissScriptPane[paneName] = false -- say if a pane should dismiss itself

    --player.setProperty("Arlmenarum_UI", shared.ArlmUI.playerProperty)
end

function ArlmUI.openPane(paneName, defaultValue, force)
    local paneCfg = ArlmUI.getPane(paneName, defaultValue)
    if not paneCfg then return end
    
    if paneCfg ~= "vanilla" then
        
        local n = {
            paneHandler = {
                shouldOpen = {}
            }
        }
        n.paneHandler.shouldOpen[paneName] = true
        ArlmUI.setProperty(n)
        --shared.ArlmUI.playerProperty.paneHandler.shouldOpen[paneName] = true -- allow pane to close themselves with a toggle...
        --player.setProperty("Arlmenarum_UI", shared.ArlmUI.playerProperty)        

        paneCfg.boundPaneName = paneName
        sb.setLogMap("ArlmUI Config", "Pane %s is open %s", paneName, (ArlmUI.getProperty("paneHandler").openScriptPane or {})[paneName])
        if (not (ArlmUI.getProperty("paneHandler").openScriptPane or {})[paneName]) or force then
            player.interact("scriptPane", paneCfg)
            --shared.ArlmUI.playerProperty.paneHandler.openScriptPane[paneName] = true
        end
        --player.setProperty("Arlmenarum_UI", shared.ArlmUI.playerProperty)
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
    if not ArlmUI.getProperty("paneHandler").shouldOpen then return end
    
    local n = {
        paneHandler = {
            shouldOpen = {}
        }
    }
    n.paneHandler.shouldOpen[paneName] = false
    ArlmUI.setProperty(n) -- allow pane to close themselves with a toggle...
    --player.setProperty("Arlmenarum_UI", shared.ArlmUI.playerProperty)
    --ArlmUI.setClosed(paneName) -- cause problem with some pane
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
        sb.setLogMap("ArlmUI Config", "Pane %s is open %s", paneName, (ArlmUI.getProperty("paneHandler").openScriptPane or {})[paneName])
        if not ArlmUI.getProperty("paneHandler").shouldOpen[paneName] then
            if addToggler then
                if paneCfg ~= "vanilla" then
                    local n = {
                        paneHandler = {
                            shouldOpen = {}
                        }
                    }
                    n.paneHandler.shouldOpen[paneName] = true
                    ArlmUI.setProperty(n)
                    --player.setProperty("Arlmenarum_UI", shared.ArlmUI.playerProperty)
                    
                    paneCfg.boundPaneName = paneName
                    local togglerPath = "/d8Arlmenarum/interfaces/toggle.lua"
                    local add = true
                    if not paneCfg.scripts then paneCfg.scripts = {} end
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
            local n = {
                paneHandler = {
                    shouldOpen = {}
                }
            }
            n.paneHandler.shouldOpen[paneName] = false
            ArlmUI.setProperty(n)
            --player.setProperty("Arlmenarum_UI", shared.ArlmUI.playerProperty)
        end
    else
        if boundPane[paneName]["isDisplayed"]() then
            boundPane[paneName]["dismiss"]()
        else
            interface.displayRegisteredPane(paneName)
        end
    end
end

function ArlmUI.toggleBoundPane(paneName)
    if not paneName then return end
    if boundPane[paneName]["isDisplayed"]() then
        boundPane[paneName]["dismiss"]()
    else
        interface.displayRegisteredPane(paneName)
    end
end

function ArlmUI.isOpen(paneName)
    if ArlmUI.getPane(paneName) ~= "vanilla" then
        return (ArlmUI.getProperty("paneHandler").shouldOpen or {})[paneName], (ArlmUI.getProperty("paneHandler").openScriptPane or {})[paneName]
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
function ArlmUI.localize(stringValue) -- should be moved to the system mod, could be use in other mod
    if not localizationFile then localizationFile = root.assetJson("/arlmenarum_lang.config") end
    local stringText = stringValue
    for lang, langString in pairs(root.assetJson("/arlmenarum_lang.config")) do
        stringText = string.gsub(stringText, "<"..lang..">", langString)
    end
    return stringText
end

function findCallback(path)
    local pathSegment = {}
    if string.find(path, "[.:]") then
        while string.find(path, "[.:]") do
            local dotNumber = string.find(path, "[.:]")
            if dotNumber then
                table.insert(pathSegment, string.sub(path, 1, dotNumber - 1))
                path = string.sub(path, dotNumber + 1, string.len(path))
            end
        end
    end
    table.insert(pathSegment, path)
    local currentResult = nil
    for _, string in ipairs(pathSegment) do
        if not currentResult then 
            currentResult = _ENV[string]
        else
            currentResult = currentResult[string]
        end
    end
    if currentResult ~= nil then
        return currentResult
    else
        return defaultValue
    end
end