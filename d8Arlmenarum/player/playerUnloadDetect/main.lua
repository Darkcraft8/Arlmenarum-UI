-- using a pane for that
local currentState
function init()
    sb.logInfo("experimental Panehandler initialized")
    script.setUpdateDelta(1)
end

function displayed()
    sb.logInfo("experimental Panehandler displayed")
    sb.logInfo("[Arlmenarum UI] : Reseting Panes Boolean List After Player Character First Loading")
                                    
    status.setStatusProperty("Arlmenarum_UI_unloadDetectPane", true)
    player.setProperty("Arlmenarum_UI_openedScriptPane", {})
    player.setProperty("Arlmenarum_UI_shouldBeOpen", {})
    player.setProperty("Arlmenarum_UI_dismissScriptPane", {})
end

function update(dt)
    
end

function dismissed() -- this get called when the pane is dismissed/removed from the user interface... this include when the player go back to main menu...
    sb.logInfo("experimental Panehandler dismissed")

    status.setStatusProperty("Arlmenarum_UI_showHUD", false)
    status.setStatusProperty("Arlmenarum_UI_unloadDetectPane", false)
end

function uninit()

end