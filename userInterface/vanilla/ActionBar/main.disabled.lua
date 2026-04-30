require "/scripts/rect.lua"
require "/scripts/poly.lua"
local inventoryCfg
local currentBarsCfg = {}
local inventory
local actionBar 
local actionBarConfig = {}
function init()
    inventoryCfg = root.assetJson("/player.config:inventory")
    actionBarConfig = root.assetJson("/interface/windowconfig/actionbar.config")
    actionBar = interface.bindRegisteredPane("ActionBar").toWidget()
end

local updateTimer = 0
function update(dt)
    if not status.statusProperty("Arlmenarum_UI_showHUD") then uninit() return end
    if updateTimer > 0 then
        updateTimer = updateTimer - 1
    else        
        updateItemSlotRender()
        updateTimer = 3
    end
end

function uninit()
    pane.dismiss()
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

        --widget.setItemSlotItem(left, leftItem)
        --widget.setItemSlotItem(right, rightItem)
        if leftOverlayVisible then
            actionBar.setVisible(left, false)
            local newPos = copy(actionBarConfig.paneLayout[left].position)
            local diff = vec2.sub(actionBarConfig.paneLayout[left].position, actionBarConfig.paneLayout[right].position)
            diff = vec2.div(diff, 2)
            newPos = vec2.add(newPos, diff)

            actionBar.setPosition(right, newPos)
            actionBar.setVisible(leftOverlay, false)
        else
            actionBar.setPosition(right, actionBarConfig.paneLayout[right].position)
            actionBar.setVisible(left, true)
        end
        if rightOverlayVisible then
            actionBar.setVisible(right, false)
            local newPos = copy(actionBarConfig.paneLayout[left].position)
            local diff = vec2.sub(actionBarConfig.paneLayout[right].position, actionBarConfig.paneLayout[left].position)
            diff = vec2.div(diff, 2)
            newPos = vec2.add(newPos, diff)
            actionBar.setPosition(left, newPos)
            actionBar.setVisible(rightOverlay, false)
        else
            actionBar.setPosition(left, actionBarConfig.paneLayout[left].position)
            actionBar.setVisible(right, true)
        end
        --widget.setVisible(leftOverlay, leftOverlayVisible)
        --widget.setVisible(rightOverlay, rightOverlayVisible)
    end

    for i = 1, 4 do
        local slotName = string.format("essentialBar%s", i)
        --widget.setItemSlotItem(slotName, actionBar.itemSlotItem(slotName))
    end    
end