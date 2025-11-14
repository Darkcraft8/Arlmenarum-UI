require "/scripts/util.lua"
--- NOT FINISHED | WORK IN PROGRESS DO NOT USE !!! ---
function init()
    player.interact("scriptPane", prepare(), pane.sourceEntity())
    pane.dismiss()
end

function prepare() -- change
    local cfg = {}
    cfg.gui = copy(cfg.paneLayout)
    cfg.paneLayout = nil

    cfg.scriptWidgetCallbacks = {
        "close"
        "btnUpgrade",
        "spinCount.up",
        "spinCount.down",
        "tbSpinCount",
        "btnCraft",
        "btnStopCraft",
        "btnFilterHaveMaterials",
        "itemList",
        "categories",
        "rarities",
        "filter",

        "null"
    }

    return cfg
end