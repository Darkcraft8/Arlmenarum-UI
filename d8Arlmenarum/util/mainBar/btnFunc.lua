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
    end
--