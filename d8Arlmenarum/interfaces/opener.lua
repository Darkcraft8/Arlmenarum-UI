require "/d8Arlmenarum/interfaces/config.lua"

-- Used to open the configured pane... should make this use a config instead of one for each | "/d8Arlmenarum/interfaces/config/pane.config"
function init()
    local args = config.getParameter("openArgs")
    ArlmUI.checkPlayerProperty()
    ArlmUI.openPane(args[1], args[2])
    pane.dismiss()
end