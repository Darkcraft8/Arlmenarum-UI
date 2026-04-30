require "/scripts/util.lua"
--- NOT FINISHED | WORK IN PROGRESS DO NOT USE !!! ---
local default = nil
function init()
    default = "/interface/windowconfig/crafting.config"
    default = "/interface/windowconfig/craftingterraforge.config"
    --default = "/D8Weaponry/interfaces/windowConfig/gunsmithing.config"
    local paneConfig = config.getParameter("config", default)
    player.interact("scriptPane", prepare(root.assetJson(paneConfig)), pane.sourceEntity())
    pane.dismiss()
end

function prepare(_cfg) -- change
    local cfg = copy(_cfg) or {}
    cfg.gui = copy(_cfg.paneLayout)
    cfg.gui.windowtitle.title = cfg.gui.windowtitle.title .."   ^grey;(Lua Version by Darkcraft8 | WIP)^reset;"
    cfg.paneLayout = nil
	if default == "/interface/windowconfig/crafting.config" then
		cfg.filter = {"plain"}
	end

    if cfg.gui.tbSpinCount then 
        cfg.gui.tbSpinCount.escapeKey = "tbSpinCountExit"
        cfg.gui.tbSpinCount.enterKey = "tbSpinCountExit"
    end

    cfg.gui.scrollArea.children.itemList.schema.listTemplate.itemIcon.showCount = false
    
    if cfg.gui.currentRecipeIcon then
        cfg.gui.currentRecipeIcon.showCount = false
    end

    cfg.scriptDelta = 1
    cfg.scriptWidgetCallbacks = {
        "close",
        "btnUpgrade",
        "spinCount.up",
        "spinCount.down",
        "tbSpinCount",
        "tbSpinCountExit",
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