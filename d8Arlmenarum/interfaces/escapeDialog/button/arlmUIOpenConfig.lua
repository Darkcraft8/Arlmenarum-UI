-- special function for visual
function openConfig(...)
    local EscapeDialogOpen, arlmenarumConfig = ArlmUI.getPane("EscapeDialogOpen", "/d8Arlmenarum/interfaces/escapeDialog/vanilla/gui.config", true), ArlmUI.getPane("arlmenarumConfig", "/d8Arlmenarum/interfaces/config/vanillaStyle/pane.config", true)
    if EscapeDialogOpen == "/d8Arlmenarum/interfaces/escapeDialog/vanilla/gui.config" and arlmenarumConfig == "/d8Arlmenarum/interfaces/config/vanillaStyle/pane.config" then
        local cfg = ArlmUI.getPane("arlmenarumConfig", "/d8Arlmenarum/interfaces/config/vanillaStyle/pane.config")
        cfg.gui.creditToggle.checked = widget.getChecked("creditToggle")
        cfg.boundPaneName = "arlmenarumConfig"

        player.interact("scriptPane", cfg)
    else
        ArlmUI.openPane(...)
    end
    pane.dismiss()
end