function init() -- build a custom replacer for the vanilla mainBar part of the interface
    local vanilla_mainBarCfg = root.assetJson("/interface.config")["mainBarVanilla"]
    local paneCfg = {
        paneLayer = "hud",
        dismissable = false,
        gui = {
            panefeature = {
                type = "panefeature",
                anchor = "topRight",
                offset = {0, 0},
                positionLocked = true
            },
            background = {
                type = "background",
                fileBody = "/assetmissing.png?crop=0;0;1;1"
            }
        },
        scripts = {"/userInterface/vanilla/mainBar/vanilla.lua"},
        canvasClickCallbacks = {
            canvas = "clickEventFunc"
        },
        canvasKeyCallbacks = {
            canvas = "null"
        }
    }
    preparePane(paneCfg, vanilla_mainBarCfg)
    prepareBtn(paneCfg, root.assetJson("/interface.config"))

    paneCfg.boundPaneName = config.getParameter("boundPaneName", "mainBar")
    player.interact("scriptPane", paneCfg)
    pane.dismiss()
end

function preparePane(paneCfg, vanilla_mainBarCfg)
    paneCfg.gui.panefeature.offset = {
        -2,--vanilla_mainBarCfg.size[1],
        -4
    }
    --vanilla_mainBarCfg.size
    paneCfg.gui.background.fileBody = paneCfg.gui.background.fileBody .. "?scalenearest=" .. vanilla_mainBarCfg.size[1] .. ";" .. vanilla_mainBarCfg.size[2] --.. "?replace=fff0;fff2"
    paneCfg.gui["canvas"] = {
        zlevel = -1,
        type = "canvas",
        rect = {0, 0, vanilla_mainBarCfg.size[1], vanilla_mainBarCfg.size[2]},
        captureMouseEvents = true,
        captureKeyboardEvents = false
    }
end

function prepareBtn(paneCfg, vanilla)
    --sb.logInfo("Vanilla mainBar %s", vanilla.mainBarVanilla)
    --sb.logInfo("cursorTooltip %s", vanilla.cursorTooltip)
    paneCfg.btnList = vanilla.mainBarVanilla
    paneCfg.btnList.questLog.type = "registeredPane"
    paneCfg.btnList.questLog.pane = "QuestLog"

    paneCfg.btnList.inventory.type = "registeredPane"
    paneCfg.btnList.inventory.pane = "Inventory"

    paneCfg.btnList.craft.type = "registeredPane"
    paneCfg.btnList.craft.pane = "CraftingPlain"

    paneCfg.btnList.codex.type = "registeredPane"
    paneCfg.btnList.codex.pane = "Codex"

    paneCfg.btnList.collections.type = "registeredPane"
    paneCfg.btnList.collections.pane = "Collections"

    paneCfg.btnList.mmUpgrade.type = "registeredPane"
    paneCfg.btnList.mmUpgrade.pane = "MmUpgrade"

    paneCfg.btnList.deploy.type = "warp"
    paneCfg.btnList.deploy.dest = "orbitedWorld"
    paneCfg.btnList.deploy.anim = "deploy"
    paneCfg.btnList.deploy.deploy = true
    paneCfg.btnList.deploy.require = {
        "canDeploy", 
        "canBeamDown"
    }
    paneCfg.btnList.beamUp.type = "warp"
    paneCfg.btnList.beamUp.dest = "ownShip"
    paneCfg.btnList.beamUp.anim = "beam"
    paneCfg.btnList.beamUp.deploy = false
    paneCfg.btnList.beamUp.require = {
        "canBeamUp"
    }

    paneCfg.btnList.beam.type = "warp"
    paneCfg.btnList.beam.dest = "orbitedWorld"
    paneCfg.btnList.beam.anim = "beam"
    paneCfg.btnList.beam.deploy = false
    paneCfg.btnList.beam.require = { 
        "canBeamDown" 
    }

    paneCfg.btnTooltip = {
        cfg = {
            textStyle = vanilla.cursorTooltip.textStyle,
            fontSize = vanilla.cursorTooltip.fontSize, 
            offset = vanilla.cursorTooltip.offset,
            background = vanilla.cursorTooltip.background,
            color = vanilla.cursorTooltip.color
        },
        text = {

            deploy = vanilla.cursorTooltip.deployText,
            arlmenarumConfig = vanilla.cursorTooltip.arlmenarumConfigText, 
            craft = vanilla.cursorTooltip.craftingText, 
            mmUpgrade = vanilla.cursorTooltip.mmUpgradeText, 
            questLog = vanilla.cursorTooltip.questsText, 
            codex = vanilla.cursorTooltip.codexText, 
            disabled = vanilla.cursorTooltip.disabledText, 
            beam = vanilla.cursorTooltip.beamDownText, 
            collections = vanilla.cursorTooltip.collectionsText, 
            beamUp = vanilla.cursorTooltip.beamUpText, 
            inventory = vanilla.cursorTooltip.inventoryText,
            disabled = vanilla.cursorTooltip.disabledText
        }
    }
end