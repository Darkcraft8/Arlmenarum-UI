require "/scripts/util.lua"
--- NOT FINISHED | WORK IN PROGRESS DO NOT USE !!! ---
local default = nil
local paneConfig
local cfg = nil
function init()
    default = "/interface/windowconfig/crafting.config"
    --default = "/interface/windowconfig/craftingterraforge.config"
    paneLayoutOverride = config.getParameter("paneLayoutOverride", {})
    paneConfig = config.getParameter("config", default)
    cfg = prepare(paneConfig)
end

function update(dt)
    pane.dismiss()
    player.interact("scriptPane", cfg, pane.sourceEntity())
end

function prepare(_cfg) -- change
    if type(_cfg) == "string" then _cfg = root.assetJson(_cfg) end
    _cfg.paneLayout = util.mergeTable(_cfg.paneLayout, paneLayoutOverride)
    local cfg = copy(_cfg) or {}
    cfg.gui = copy(_cfg.paneLayout)
    cfg.gui.windowtitle.title = cfg.gui.windowtitle.title .." ^gray;[Lua Conversion by Darkcraft8 | WIP, Here be dragons!]^reset;" -- debug to quickly see if it the faker, will be disabled when ready
    cfg.paneLayout = nil
	if paneConfig == "/interface/windowconfig/crafting.config" then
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

        "null",
        "filterExit"
    }
    cfg.gui.filter.enterKey = "filterExit" -- change the enterKey callback to one that exist the textBox
    cfg.scripts = {
        "/d8Arlmenarum/interfaces/craftingPlain/faker/main.lua"
    }

    cfg.boundPaneName = config.getParameter("boundPaneName")
    cfg.preparingRecipeLbl = cfg.preparingRecipeLbl or config.getParameter("preparingRecipeLbl")
    cfg.populatingListLbl = cfg.populatingListLbl or config.getParameter("populatingListLbl")
    if cfg.boundPaneName then
        cfg.paneLayer = "hud"
        cfg.dismissable = false
        table.insert(cfg.scripts, "/d8Arlmenarum/interfaces/toggle.lua")
    end
    if _cfg.scripts then
        for _, scriptPath in pairs(_cfg.scripts) do 
            table.insert(cfg.scripts, scriptPath)
        end
    end
    --cfg.noCategoryFilters = true
    --cfg.recipes = cfg.recipes or {"woodenbed", "woodtable", "woodenchair", "woodsupport", "woodendoor", "woodengate", "woodenverticaldoor", "woodencrate1", "woodencrate2"}
    return cfg
end