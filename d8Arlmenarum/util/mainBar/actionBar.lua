-- Current ins't used ... supposed to be an way to find what slot and bag the item inside the swap slot come from
local swapSlotItemInvSlot = 0
local swapSlotItemInvBag = "mainBag"
local cursorInInv = false
local invCallback

local function isInvBag(widgetName)
    for bagName, param in pairs(invCfg.bagConfig) do 
        if string.find(widgetName, param.itemGrid) then
            local slotIndex = string.gsub(widgetName, "." .. param.itemGrid .. ".", "")
            return true, bagName, tonumber(slotIndex)
        end
    end
    return false, "", ""
end

local function inventorySlot()
    if invCallback and arlmUI_Canvas then
        if not player.swapSlotItem() then
            local mousePos = arlmUI_Canvas:mousePosition("arlmUITempCanvas")
            if mousePos then
                if invCallback.getChildAt(mousePos) and interface.bindRegisteredPane("Inventory").isDisplayed() then
                    --sb.logInfo("getChildAt %s = %s", mousePos, invCallback.getChildAt(mousePos))
                    local childName = invCallback.getChildAt(mousePos)
                    local isInBag, bagName, slotIndex = isInvBag(childName)
                    if isInBag then
                        --sb.logInfo("getChildAt %s = %s | %s, %s", sb.printJson(mousePos), childName, bagName, slotIndex)
                        --player.say(string.format("getChildAt %s = %s | %s, %s", sb.printJson(mousePos), childName, bagName, slotIndex))
                        cursorInInv = true
                        swapSlotItemInvSlot = slotIndex
                        swapSlotItemInvBag = bagName
                    end
                else
                    cursorInInv = false
                end
            end
        elseif not interface.bindRegisteredPane("Inventory").isDisplayed() then
            cursorInInv = false
        end
    end
end

actionBarUtil = {}
actionBarUtil.init = function()
    sb.logInfo("pane %s", pane)
    invCfg = root.assetJson "/interface/windowconfig/playerinventory.config"
    invCallback = interface.bindRegisteredPane("Inventory").toWidget()
    arlmUI_Canvas = interface.bindCanvas("arlmUITempCanvas")
    
end

actionBarUtil.update = function(dt)
    inventorySlot()
end



actionBarUtil.swapSlotExtraInf = function()
    return cursorInInv, swapSlotItemInvSlot, swapSlotItemInvBag
end

