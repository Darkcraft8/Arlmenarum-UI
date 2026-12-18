require "/scripts/util.lua"
require "/scripts/vec2.lua"
require "/shared/darkcraft8/canvas/logic.lua"

local customBar = {
    targetId = nil,
    backImg = "/assetmissing.png",
    fillImg = "/assetmissing.png",
    offset = {0, 0}
}
 
function init()
    canvas:setCanvas(interface.bindCanvas("arlm_customBar"))
    local specialDamageCfg = root.assetJson("/interface.config:monsterHealth")
    local anchorPos = canvas:anchor(config.getParameter("anchor", "center"))
    customBar.targetId = config.getParameter("targetId", player.id())
    customBar.backImg = config.getParameter("backImg", "/interface/monsterHealth.png")
    customBar.fillImg = config.getParameter("fillImg", "/interface/monsterHealth.png")
    
    local size = root.imageSize(customBar.backImg)
    customBar.offset = config.getParameter("offset", {0,0})
    customBar.offset = vec2.add(customBar.offset, anchorPos)
    if config.getParameter("centered", false) then
        customBar.offset = vec2.add(customBar.offset, {-(size[1] / 2), 0})
    end
    customBar.targetId = player.id()
end

function update(dt)
    if not customBar.targetId then return end
    if not world.entityExists(customBar.targetId) then destroyHealthBar() return end
    canvas:clear()
    canvas:drawImage(customBar.backImg, customBar.offset, 1, {255, 255, 255}, centered)
    local fillImg = customBar.fillImg
    local fillSize = root.imageSize(fillImg)
    local health = world.entityHealth(customBar.targetId)
    local healthPerc = 0
    if health[1] ~= 0 then healthPerc = (health[1] / health[2]) end
    canvas:drawImage(fillImg .. "?crop;0;0;" .. math.floor(fillSize[1] * healthPerc) ..";"..fillSize[2], customBar.offset, 1, {255, 255, 255}, centered)
end

function destroyHealthBar()
    uninit()
end

function uninit()
    canvas:clear()
    pane.dismiss()
end