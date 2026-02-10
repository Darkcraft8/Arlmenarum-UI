require "/d8Arlmenarum/interfaces/config.lua"
-- some function that you may want to use when a button is pressed
    registeredPaneAction = function(pane)
        ArlmUI.toggleBoundPane(pane) -- work with registered pane and scriptedPane..
        --[[
        if interface.bindRegisteredPane(pane)["isDisplayed"]() then
            interface.bindRegisteredPane(pane)["dismiss"]()
        else
            interface.displayRegisteredPane(pane)
        end
        ]]
    end
    
    scriptPaneAction = function(value)
        ArlmUI.togglePane(value.identifier, value.pane)

        --[[ -- Was turned into a ArlmUI Config/Util Function
            if not player.getProperty("Arlmenarum_UI_openedScriptPane") then player.setProperty("Arlmenarum_UI_openedScriptPane", {}) end
            local bools = player.getProperty("Arlmenarum_UI_openedScriptPane")
            local bool = bools[value.identifier or value.pane]
            if not bool then
                player.interact("scriptPane", value.pane)
            end
            bools[value.identifier or value.pane] = not bool
            player.setProperty("Arlmenarum_UI_openedScriptPane", bools)
        ]]
    end
--