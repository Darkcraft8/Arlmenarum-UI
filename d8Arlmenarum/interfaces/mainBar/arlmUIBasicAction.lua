action.playerInteract = function(interactionType, config, playerIsSource)
    if playerIsSource then
        player.interact(interactionType, config, player.id())
    else
        player.interact(interactionType, config)
    end
end

action.toggleBoundPane = function(paneName)
    ArlmUI.toggleBoundPane(paneName)
end

action.togglePane = function(paneName, defaultValueOrPanePath)
    ArlmUI.togglePane(paneName, defaultValueOrPanePath, true)
end

action.beamUp = function()
    player.warp("ownShip", "beam", false)
end

action.beamDown = function()
    player.warp("orbitedWorld", "beam", false)
end

action.deploy = function()
    player.warp("orbitedWorld", "deploy", true)
end

action.exec = function(scriptPath)
    local cfg = {
        gui = {},
        scripts = {"/d8Arlmenarum/interfaces/mainBar/quickbarExec.lua"},
        scriptDelta = 1,
        script = scriptPath
    }
    player.interact("scriptPane", cfg)
end