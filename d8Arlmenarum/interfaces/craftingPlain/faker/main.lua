-- Lua Based Recreation of the Crafting Pane

--- NOT FINISHED | WORK IN PROGRESS DO NOT USE !!! ---
-- Required
    require "/scripts/vec2.lua"
    require "/scripts/poly.lua"
    require "/scripts/util.lua"

    require "/d8Arlmenarum/System/vanilla/util/interface/itemDescriptor.lua"
    require "/shared/darkcraft8/d8ToolTipUtil/tooltips.lua"
    require "/d8Arlmenarum/System/vanilla/util/interface/layout.lua"
    require "/d8Arlmenarum/System/vanilla/util/recipe.lua"

-- Vanilla
    itemListPath = "scrollArea.itemList"

    craftingPane = {
        init = function()
            if not (config.getParameter("updageMaterials", false) and pane.sourceEntity()) then
                widget.setVisible("btnUpgrade", false)
            end
        end
    }

    btnUpgrade = function(a, b, c, d)
        sb.logInfo("btnUpgrade | %s, %s, %s, %s", a, b, c, d)
        consumeItems()
        world.sendEntityMessage(pane.sourceEntity(),"requestUpgrade")
        pane.dismiss()
    end

    spinCount = {
        up = function(a, b, c, d)
            sb.logInfo("spinCount.up | %s, %s, %s, %s", a, b, c, d)
        end,

        down = function(a, b, c, d)
            sb.logInfo("spinCount.down | %s, %s, %s, %s", a, b, c, d)
        end
    }

    tbSpinCount = function(a, b, c, d)
        sb.logInfo("tbSpinCount | %s, %s, %s, %s", a, b, c, d)
    end

    btnCraft = function(a, b, c, d)
        sb.logInfo("btnCraft | %s, %s, %s, %s", a, b, c, d)
    end

    btnStopCraft = function(a, b, c, d)
        sb.logInfo("btnStopCraft | %s, %s, %s, %s", a, b, c, d)
    end

    btnFilterHaveMaterials = function(a, b, c, d)
        sb.logInfo("btnFilterHaveMaterials | %s, %s, %s, %s", a, b, c, d)
    end

    itemList = function(a, b, c, d)
        sb.logInfo("itemList | %s, %s, %s, %s", a, b, c, d)
        local selected = widget.getListSelected(itemListPath)
        if selected then
            populateCraftDescription(layoutWidget, itemDescriptor)
        end
    end

    categories = function(index, data)
        sb.logInfo("categories | index : %s, data : %s", index, data)
    end

    rarities = function(a, b, c, d)
        sb.logInfo("rarities | %s, %s, %s, %s", a, b, c, d)
    end

    filter = function(a, b, c, d)
        sb.logInfo("filter | %s, %s, %s, %s", a, b, c, d)
    end

-- Event
    init = function()
        craftingPane.init()
    end
    
    displayed = function()

    end
    
    update = function(dt)

    end
    
    dismissed = function()

    end
    
    uninit = function()

    end

-- Custom
    consumeItems = function(inputs, currencyInputs)

    end