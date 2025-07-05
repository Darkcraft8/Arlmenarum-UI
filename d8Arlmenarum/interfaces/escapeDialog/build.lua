require "/d8Arlmenarum/interfaces/config.lua"
require "/shared/darkcraft8/d8ToolTipUtil/tooltips.lua"

function init()
    local paneCfg = ArlmUI.getPane("EscapeDialogOpen", "/d8Arlmenarum/interfaces/escapeDialog/vanilla/gui.config")
    local arlmUICFG = ArlmUI.getConfig()

    if paneCfg.gui.gameCredit then
        local curYPos = 0
        for index, stringText in ipairs(arlmUICFG.gameCredit or {}) do
            local stringText = ArlmUI.localize(stringText)
            local stringSize = D8Tooltip:getStringSize(stringText, paneCfg.gui.gameCredit.wrapWidth, 7.5, "customName")
            curYPos = curYPos + stringSize[2]
            paneCfg.gui.gameCredit.children[index] = {
                type = "label",
                position = {2, -(curYPos)},
                hAnchor = "left",
                vAnchor = "bottom",
                fontSize = 6,
                wrapWidth = paneCfg.gui.gameCredit.wrapWidth,
                value = stringText
            }
        end
    end

    paneCfg.buttonsCfg = arlmUICFG.escapeBtn
    for buttonName, paramList in pairs(paneCfg.buttonsCfg or {}) do
        for paramName, paramValue in pairs(paramList) do
            if type(paramValue) == "string" then
                paneCfg.buttonsCfg[buttonName][paramName] = ArlmUI.localize(paramValue)
            end
        end
    end

    if arlmUICFG.addQuickbarButtonToEsc then
        addQuickbar(paneCfg)
    end

    if config.getParameter("initCreditToggle") ~= nil then
        paneCfg.gui.creditToggle.checked = config.getParameter("initCreditToggle")
    end

    player.interact("scriptPane", paneCfg)
    pane.dismiss()
end

function addQuickbar(paneCfg)
    if root.assetJson("/interface/scripted/mmupgrade/mmupgradegui.config").replaced then
        local quickbarList = root.assetJson("/quickbar/icons.json") or {}

        for buttonName, buttonParam in pairs(quickbarList.items or {}) do 
            paneCfg.buttonsCfg[buttonName] = {}
            paneCfg.buttonsCfg[buttonName]["priority"] = buttonParam.weight or 0
            paneCfg.buttonsCfg[buttonName]["buttonText"] = buttonParam.label or buttonName
            paneCfg.buttonsCfg[buttonName]["tooltipText"] = string.format("--[ %s ]--", buttonParam.subTitle or "Quickbar Button")
            if buttonParam.icon then
                paneCfg.buttonsCfg[buttonName]["icon"] = buttonParam.icon
            end
            if buttonParam.action then
                if type(buttonParam.action) == "table" then
                    if buttonParam.action[1] == "pane" then
                        paneCfg.buttonsCfg[buttonName]["callback"] = "doInteraction"
                        paneCfg.buttonsCfg[buttonName]["scripts"] = {"/d8Arlmenarum/interfaces/escapeDialog/button/doInteraction.lua"}
                        paneCfg.buttonsCfg[buttonName]["args"] = {"ScriptPane", buttonParam.action[2]}
                    end
                end
            end
        end
    end
end