require "/scripts/util.lua"
require "/scripts/vec2.lua"
require "/shared/darkcraft8/canvas/logic.lua"

local customBar = {
    targetId = nil,
    backgroundImg = "/assetmissing.png",
    offset = {0, 0}
}
function init()
    canvas:setCanvas(interface.bindCanvas("arlm_customBar"))
    local specialDamageCfg = root.assetJson("/interface.config:monsterHealth")
    local anchorPos = canvas:anchor(config.getParameter("anchor", "center"))
    customBar.targetId = player.id()
    customBar.backgroundImg = config.getParameter("backgroundImg", "/interface/monsterHealth.png")
    customBar.offset = config.getParameter("offset", {0,0})
    customBar.offset = vec2.add(customBar.offset, anchorPos)
    customBar.offset = vec2.add(customBar.offset, {-20, 0})
    customBar.centered = config.getParameter("centered", false)
    
end

function update(dt)
    canvas:clear()
    canvas:drawImage(customBar.backgroundImg, customBar.offset, 1, {255, 255, 255}, centered)
end

function uninit()
    canvas:clear()
    pane.dismiss()
end