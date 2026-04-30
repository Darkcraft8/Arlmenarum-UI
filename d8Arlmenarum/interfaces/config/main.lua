require "/d8Arlmenarum/interfaces/config.lua"

function init()
    ArlmUI.init()
    paneConfig = ArlmUI.getConfig()["paneConfig"]
end

local initTimer = 2
function update(dt)
    if initTimer > 0 then initTimer = initTimer - 1 return end
    ArlmUI.update(dt)
end

function uninit()
    if initTimer <= 0 then
        ArlmUI.update()
        ArlmUI_playerProperty.paneHandler.openScriptPane["arlmenarumConfig"] = false
        player.setProperty("Arlmenarum_UI", ArlmUI_playerProperty)
    end
    pane.dismiss()
end

function setReplacementPane(paneName, newPath, resetAfterSelection)
    local configFile = root.getConfiguration("arlmenarumUI")
            
    if configFile.customBoundPane[paneName] ~= nil then
        configFile.customBoundPane[paneName] = newPath
    end
    if configFile.customPane[paneName] ~= nil then
        configFile.customPane[paneName] = newPath
    end

    root.setConfiguration("arlmenarumUI", configFile)
    ArlmUI.messageSelf("arlm_UI_updateScript", paneName)
    if resetAfterSelection then
        ArlmUI.messageSelf("arlm_UI_resetPane", paneName)
    end
end