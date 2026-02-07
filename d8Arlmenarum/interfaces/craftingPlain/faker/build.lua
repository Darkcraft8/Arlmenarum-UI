require "/scripts/util.lua"
--- NOT FINISHED | WORK IN PROGRESS DO NOT USE !!! ---
function init()
    local paneConfig = config.getParameter("config", "/interface/windowconfig/craftingfurniture.config")
    player.interact("scriptPane", prepare(root.assetJson(paneConfig)), pane.sourceEntity())
    pane.dismiss()
end

function prepare(_cfg) -- change
    local cfg = {}
    cfg.gui = copy(_cfg.paneLayout)
    cfg.paneLayout = nil

    cfg.scriptDelta = 1
    cfg.scriptWidgetCallbacks = {
        "close",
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
    cfg.scripts = {
        "/d8Arlmenarum/interfaces/craftingPlain/faker/main.lua"
    }
    if _cfg.scripts then
        for _, scriptPath in pairs(_cfg.scripts) do 
            table.insert(cfg.scripts, scriptPath)
        end
    end

    return cfg
end