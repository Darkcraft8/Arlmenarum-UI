require "/scripts/rect.lua"
require "/scripts/poly.lua"
require "/userInterface/actionBar/util.lua"
-- This is Abandoned... won't be touching it to make a vanilla mimic
--[[ player.actionBarGroup()
    -- player.setActionBarGroup(unsigned barId)
    -- player.selectedActionBarSlot()
    -- player.setSelectedActionBarSlot(Variant<unsigned, EssentialItem> slot)
    -- player.actionBarSlotLink(int slot, String hand)
    -- player.setActionBarSlotLink(int slot, String hand, ItemSlot itemSlot)

    -- [
    --    [
    --        {
    --          "location" : 0,
    --          "type" : "mainBag" -- need to find a way to get in what backpack the item is in
    --        }, 
    --        null
    --    ]
    -- ]
]]
local inventoryCfg
local currentBarsCfg = {}
local inventory
local actionBar 
local actionBarConfig = {}
function init()
    actionBarConfig = root.assetJson("/interface/windowconfig/actionbar.config")
    inventoryCfg = root.assetJson("/player.config:inventory")
    actionBar = interface.bindRegisteredPane("ActionBar").toWidget()
    inventoryPane = interface.bindRegisteredPane("Inventory")
    inventory = player.save().inventory
    
    actionBar.setPosition("swapCustomBar", {0, 1000})
    actionBar.setPosition("pickupToActionBar", {0, 1000})
    actionBarUtil.init()
end

local updateTimer = 0

function update(dt)
    actionBarUtil.update()
    if not status.statusProperty("Arlmenarum_UI_showHUD") then uninit() return end
    if updateTimer > 0 then
        updateTimer = updateTimer - 1
    else
        widget.setChecked("pickupToActionBar", actionBar.getChecked("pickupToActionBar"))
        widget.setChecked("swapCustomBar", actionBar.getChecked("swapCustomBar"))
        
        updateItemSlotRender()
        updateTimer = 3
    end
end

function uninit()
    pane.dismiss()
end

function swapCustomBar()
    if player.actionBarGroup() < inventoryCfg.customBarGroups then
        player.setActionBarGroup(player.actionBarGroup() + 1)
    else
        player.setActionBarGroup(1)
    end
end

function pickupToActionBar()
    root.setConfigurationPath("inventory.pickupToActionBar", not actionBar.getChecked("pickupToActionBar"))
    actionBar.setChecked("pickupToActionBar", root.getConfigurationPath("inventory.pickupToActionBar"))
end

function customBarL(slotName)
    
    if string.find(slotName, "customBar") then
        if player.swapSlotItem() then
            inventory = player.save().inventory
            local swapSlotItem = player.swapSlotItem()
            local stringifiedSwapSlotItem = sb.printJson(swapSlotItem)
            
            local hand = "left"
            if string.find(slotName, "R") then hand = "alt" else hand = "primary" end
            player.setActionBarSlotLink(barIndex, hand, "swap")
            --[[for bagName, bagCfg in pairs(inventoryCfg.itemBags or {}) do
                local itemSlot = {
                    bagName = bagName,
                    slot = 0
                }
                if player.itemAllowedInBag(bagName, swapSlotItem) then
                    sb.logInfo("item Allowed In Bag : %s", bagName)
                    for i = 0, bagCfg.size do
                        sb.logInfo("%s", inventory.itemBags[bagName][i])
                        if inventory.itemBags[bagName][i] then
                            if stringifiedSwapSlotItem == sb.printJson(inventory.itemBags[bagName][i].content) then
                                itemSlot.slot = i
                                if inventoryPane["isDisplayed"]() then
                                    local barIndex = string.gsub(slotName, "customBar", "")
                                    barIndex = string.gsub(barIndex, "R", "")
                                    barIndex = string.gsub(barIndex, "L", "")
                                    local barIndex = tonumber(barIndex)
                                    local hand = "left"
                                    if string.find(slotName, "R") then hand = "alt" else hand = "primary" end
                                    sb.logInfo("%s, %s, %s", barIndex, hand, itemSlot)
                                    player.setActionBarSlotLink(barIndex, hand, itemSlot)
                                    return
                                end
                            end
                        end
                    end
                    return
                end
            end]]
        else
            local slotName = string.gsub(slotName, "customBar", "")
            slotName = string.gsub(slotName, "R", "")
            slotName = string.gsub(slotName, "L", "")
            local barIndex = tonumber(slotName)
            player.setSelectedActionBarSlot(barIndex)
        end
    elseif string.find(slotName, "essentialBar") then
        local essentialSlotName = {
            "beamaxe",
            "wiretool",
            "painttool",
            "inspectiontool"
        }
        local slotName = string.gsub(slotName, "essentialBar", "")
        local barIndex = tonumber(slotName)
        player.setSelectedActionBarSlot(essentialSlotName[barIndex])
    end
end

function customBarR(slotName)
    if inventoryPane["isDisplayed"]() then
        local barIndex = string.gsub(slotName, "customBar", "")
        barIndex = string.gsub(barIndex, "R", "")
        barIndex = string.gsub(barIndex, "L", "")
        local barIndex = tonumber(barIndex)
        local hand = "left"
        if string.find(slotName, "R") then hand = "alt" else hand = "primary" end
        player.setActionBarSlotLink(barIndex, hand, nil)
    end
end

function updateItemSlotRender()
    local customSelectPos, customSelectVisible = actionBar.getPosition("customSelect"), actionBar.active("customSelect")
    local essentialSelectPos, essentialSelectVisible = actionBar.getPosition("essentialSelect"), actionBar.active("essentialSelect")

    if customSelectVisible then
        widget.setPosition("customSelect", customSelectPos)
    elseif essentialSelectVisible then
        widget.setPosition("essentialSelect", essentialSelectPos)
    end
    if widget.active("customSelect") ~= customSelectVisible then widget.setVisible("customSelect", customSelectVisible) end
    if widget.active("essentialSelect") ~= essentialSelectVisible then widget.setVisible("essentialSelect", essentialSelectVisible) end

    for i = 1, inventoryCfg.customBarIndexes do 
        local left, leftOverlay, right, rightOverlay = string.format("customBar%sL", i), string.format("customBar%sLOverlay", i), string.format("customBar%sR", i), string.format("customBar%sROverlay", i)
        local leftItem, rightItem = actionBar.itemSlotItem(left), actionBar.itemSlotItem(right)
        local leftOverlayVisible, rightOverlayVisible = actionBar.active(leftOverlay), actionBar.active(rightOverlay)        

        widget.setItemSlotItem(left, leftItem)
        widget.setItemSlotItem(right, rightItem)
        local shiftLeftSlot = function(left, leftOverlay, right, rightOverlay, actionBar)
            if leftOverlayVisible and not rightOverlayVisible then
                widget.setVisible(left, false)
                local newPos = actionBar.getPosition(left)
                local diff = vec2.sub(actionBar.getPosition(left), actionBar.getPosition(right))
                diff = vec2.div(diff, 2)
                newPos = vec2.add(newPos, diff)
            
                widget.setPosition(right, newPos) 
            else
                widget.setPosition(right, actionBar.getPosition(right))
                widget.setVisible(left, true)
            end
        end
        local shiftRightSlot = function(left, leftOverlay, right, rightOverlay, actionBar)
            if rightOverlayVisible and not leftOverlayVisible then
                widget.setVisible(right, false)
                local newPos = actionBar.getPosition(left)
                local diff = vec2.sub(actionBar.getPosition(right), actionBar.getPosition(left))
                diff = vec2.div(diff, 2)
                newPos = vec2.add(newPos, diff)
                widget.setPosition(left, newPos)
            else
                widget.setPosition(left, actionBar.getPosition(left))
                widget.setVisible(right, true)
            end
        end
        widget.setVisible(leftOverlay, leftOverlayVisible)
        widget.setVisible(rightOverlay, rightOverlayVisible)

        if leftItem and not leftOverlayVisible then
            if leftItem.count > 1 then
                widget.setPosition(left .. "CountPosition", vec2.add(widget.getPosition(left), actionBarConfig.countMidAnchor))
                widget.setVisible(left .. "CountPosition", true)
                widget.setText(left .. "CountPosition", leftItem.count)
            end
        else
            widget.setVisible(left .. "CountPosition", false)
        end

        if rightItem and not rightOverlayVisible then
            if rightItem.count > 1 then
                widget.setPosition(right .. "CountPosition", vec2.add(widget.getPosition(right), actionBarConfig.countMidAnchor))
                widget.setVisible(right .. "CountPosition", true)
                widget.setText(right .. "CountPosition", rightItem.count)
            end
        else
            widget.setVisible(right .. "CountPosition", false)
        end

    end

    for i = 1, 4 do
        local slotName = string.format("essentialBar%s", i)
        widget.setItemSlotItem(slotName, actionBar.itemSlotItem(slotName))
    end    
end