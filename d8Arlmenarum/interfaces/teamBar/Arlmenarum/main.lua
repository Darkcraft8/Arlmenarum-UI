require "/d8Arlmenarum/interfaces/teamBar/base.lua"
require "/d8Arlmenarum/System/oSB/util/interface/input.lua"
require "/d8Arlmenarum/System/vanilla/util/interface/logMap.lua"
require "/shared/darkcraft8/canvas/logic.lua"
require "/shared/darkcraft8/localScript/deployment/rendererUtil.lua"

--local _init = init
--local _update = update
--local _uninit = uninit

local ogSize, ogPos
local extra = 0
local scriptDelta = 1
local updateTimer = 0
local mouseClickCalled = 0

local barCfg = {}
local drawBarId = {}
local playerBarAlphaPerc = {}
local activeBtn = function(btnName, bool)
    canvasStorage.btn.btnTable[btnName]["visible"] = bool
    canvasStorage.btn.btnTable[btnName]["disabled"] = not bool
end
function init()
    logMap.func:queue(1, "ArlmUI | Team Bar", "Init %s", (not (not hasToggler)))
    ogSize, ogPos = pane.getSize(), pane.getPosition()
    scriptDelta = config.getParameter("scriptDelta", 1)
    --canvas:bindCanvas("arlmUI_TeamBar", interface.bindCanvas("arlmUI_TeamBar"))
    canvas:setCanvas(interface.bindCanvas("arlmUI_TeamBar", false))
    canvasStorage = util.mergeTable(canvasStorage, config.getParameter("canvasCfg", {}))
    barCfg = config.getParameter("barCfg", {})
    
    if _init then _init() end
    if arlm_ui_toggler.init then arlm_ui_toggler.init() end
    for func, _ in pairs(team) do 
        --sb.logInfo("team.%s", func)
    end
    if player.teamMembers then
        --sb.logInfo("player.teamMembers")
    end
end

function update(dt)
    local tabHeld = input.keyHeld("Tab")
    local curCurrentTeam = currentTeam()
    local curTeamMembers = teamMembers() or {}
    local mousePos = arlm_inputUtil:mousePos()
    if mouseClickCalled > 0 then mouseClickCalled = mouseClickCalled - dt end
    logMap.func:queue(0.0, "ArlmUI | Team Bar", "mousePos %s, tabHeld %s", mousePos, tabHeld)
    extra = (extra + 1) % 60
    logMap.func:update(dt)
    
    --pane.setPosition(vec2.sub(mousePos, {4, 4}))
    if updateTimer >= 0 then updateTimer = updateTimer - dt return end
    updateTimer = (1 / 60) * scriptDelta
    canvas:clear()
    canvas:buttonUpd(dt, true)
    if curCurrentTeam then
        activeBtn("leaveTeam", true)
        if not team.isTeamLeader() then
            activeBtn("manageTeam", false)
        else
            activeBtn("manageTeam", true)
        end
        if teamMembers() then sb.logInfo("curTeamMembers %s", teamMembers()) end
    else
        activeBtn("leaveTeam", false)
        activeBtn("manageTeam", true)
    end

    local player = {
        name = world.entityName(player.id()),
        uuid = player.uniqueId(),
        entity = player.id(),
        healthPercentage = status.resourcePercentage("health"),
        energyPercentage = status.resourcePercentage("energy")
    }
    table.insert(curTeamMembers, player)
    renderTeamOverheadBars(curTeamMembers, tabHeld)

    if _update then _update(dt) end
    if arlm_ui_toggler.update then arlm_ui_toggler.update(dt) end 
end

function uninit()
    logMap.func:queue(1, "ArlmUI | Team Bar", "UnInit")
    --sb.logInfo("ArlmUI | Team Bar : Dismissing Pane on Uninit")

    canvas:clear()
    for drawId in pairs(drawBarId or {}) do 
        for _drawId in pairs(drawBarId[drawId] or {}) do 
            --d8SharedRendererUtil.removeDrawable(_drawId)
        end
    end
    if _uninit then _uninit() end
    if arlm_ui_toggler.uninit then arlm_ui_toggler.uninit() end
    pane.dismiss()
end
local mouseEvent = {
    invitePlayer = function()
        player.interact("scriptPane", "/d8Arlmenarum/interfaces/invitePane/config.json")
    end,
    manageTeam = function()
        player.interact("scriptPane", "/d8Arlmenarum/interfaces/invitePane/config.json")
        --player.interact("scriptPane", "/d8Arlmenarum/interfaces/teamBar/Arlmenarum/managePane.config")
    end,
    leaveTeam = function()
        exitTeam()
    end
}
function mouseClick()
    if mouseClickCalled <= 0 then
        local btnName = canvasStorage.overredBtn.name
        logMap.func:queue(1, "ArlmUI | Team Bar", "mouseClick : btnName %s", btnName)
        sb.logInfo("ArlmUI | Team Bar: mouseClick : btnName %s", btnName)
        if mouseEvent[btnName] then mouseEvent[btnName]() end
        mouseClickCalled = 1
    end
end

function renderTeamOverheadBars(members, all)
    if not members then return end
    local camPos, screenSize = camera.position(), camera.screenSize()
    local pixelRatio, interfaceScale = camera.pixelRatio(), interface.scale()
    local scale = 1
    local alpha = 255
    for _, member in pairs(members or {}) do
        if member.name then 
            local drawId = "teamBar-"..(member.name)
            local pResult, pMessage = pcall(world.entityMouthPosition, member.entity)
            if pResult then
                local entityPos = world.entityMouthPosition(member.entity)
                local barVerticalOffset = 12
                local barRenderCfg = {}
                if not drawBarId[drawId] then drawBarId[drawId] = {} end
                if not playerBarAlphaPerc[member.name] then
                    playerBarAlphaPerc[member.name] = {}
                end
                for name, barConfig in pairs(barCfg or {}) do
                    local render = {
                        priority = barConfig.priority or 0,
                        name = name,
                        disappear = false,
                        back = barConfig.texture.base or "/interface/emptybar.png",
                        offset = barConfig.offset or {0, 0},
                        position = copy(entityPos or {0, 0}),
                        verticalOffset = copy(barVerticalOffset or 0) / scale
                    }
                    local fillTextureSize = root.imageSize(barConfig.texture.fill or "/interface/energybar.png")
                    local percent
                    if barConfig.resource == "health" then
                        percent = member.healthPercentage
                    elseif barConfig.resource == "energy" then
                        percent = member.energyPercentage
                    else
                        -- insert resource fetch here
                        --sb.logInfo("%s, %s : %s", player.id(), member.entity, player.id() == member.entity)
                        if player.id() == member.entity then -- is player, can use status funcs :D
                            percent = status.resource(barConfig.resource) / status.resourceMax(barConfig.resource) --might have issues if 
                        end
                    end
                    local alpha = playerBarAlphaPerc[member.name][render.name]
                    if not alpha then alpha = 0 end
                    
                    if barConfig.centered then
                        render.offset = vec2.sub(render.offset, {(math.max(fillTextureSize[1], root.imageSize(render.back)[1]) / 2), 0})
                    end
                    if percent then
                        if (alpha > 0) then
                            local fillCrop = "?crop;0;0;"..math.floor(fillTextureSize[1] * percent)..";"..fillTextureSize[2]
                            render.fill = (barConfig.texture.fill or "/interface/energybar.png") .. fillCrop
                            --sb.logInfo("%s : %s", render.name, render.fill)
                        else
                            render.back = "/assetmissing.png"
                            render.fill = "/assetmissing.png"
                        end
                        if not ((percent < (barConfig.appearPercent or 1)) or (barConfig.keepVisible or all)) then
                            render.disappear = true
                        end
                        
                        table.insert(barRenderCfg, render)
                    end
                end
                table.sort(barRenderCfg, function(a, b)
                    return a.priority > b.priority
                end)
                --sb.logInfo("#barRenderCfg %s", #barRenderCfg)
                for i = 1, #barRenderCfg do 
                    local _i = (#barRenderCfg - i) + 1
                    local render = barRenderCfg[_i]
                    if (playerBarAlphaPerc[member.name][render.name] or 0) > 0 then
                        for index, cfg in pairs(barRenderCfg or {}) do
                            if index < _i then
                                barRenderCfg[index]["verticalOffset"] = barRenderCfg[index]["verticalOffset"] + math.max(root.imageSize(render.fill)[2], root.imageSize(render.back)[2])
                            end
                        end
                    end
                end
                for _, render in pairs(barRenderCfg or {}) do
                    local _position = vec2.sub(render.position, world.entityMouthPosition(player.id()))
                    --[[ Convert World Pos To Interface Pos
                        _position = camera.worldToScreen(_position)
                        _position = vec2.div(_position, math.max(1, pixelRatio + interfaceScale))
                        sb.setLogMap("0.camera.pixelRatio", "%s", pixelRatio)
                        sb.setLogMap("0.interface.scale", "%s", interfaceScale)
                        sb.setLogMap("0.position bar Div", "%s", math.max(1, pixelRatio + interfaceScale))
                    --]]
                    
                    _position = vec2.add(_position, vec2.mul(vec2.mul(render.offset, scale), 0.125))
                    _position[2] = _position[2] + ((render.verticalOffset * scale) * 0.125)
                    if not playerBarAlphaPerc[member.name][render.name] then
                        playerBarAlphaPerc[member.name][render.name] = 0
                    elseif render.disappear then
                        playerBarAlphaPerc[member.name][render.name] = math.max(0, playerBarAlphaPerc[member.name][render.name] - 0.1)
                    else
                        playerBarAlphaPerc[member.name][render.name] = math.min(1, playerBarAlphaPerc[member.name][render.name] + 0.1)
                    end
                    local back = {
                        image = render.back,
                        position = _position or {0, 0},
                        scale = scale,
                        fullbright = false,
                        centered = false,
                        color = {255,255,255,alpha * playerBarAlphaPerc[member.name][render.name]}
                    }
                    local fill = {
                        image = render.fill,
                        position = _position or {0, 0},
                        scale = scale,
                        fullbright = true,
                        centered = false,
                        color = {255,255,255,alpha * playerBarAlphaPerc[member.name][render.name]}
                    }
                    if not drawBarId[drawId][drawId..render.name.."-back"] then
                        d8SharedRendererUtil.addDrawable(back, -1, drawId..render.name.."-back")
                        d8SharedRendererUtil.addDrawable(fill, 1, drawId..render.name.."-fill")
                        drawBarId[drawId][drawId..render.name.."-back"] = true
                        drawBarId[drawId][drawId..render.name.."-fill"] = true
                    else
                        d8SharedRendererUtil.updateDrawable(back, drawId..render.name.."-back")
                        d8SharedRendererUtil.updateDrawable(fill, drawId..render.name.."-fill")
                    end
                end
            elseif drawBarId[drawId] then
                for _drawId in pairs(drawBarId[drawId] or {}) do 
                    d8SharedRendererUtil.removeDrawable(_drawId)
                end
                drawBarId[drawId] = nil
            end
        else
            sb.logInfo("members %s", members)
        end
    end
end

--[[ Available Team Func
team.invitePlayer
team.removeFromTeam
team.makeLeader
team.isTeamLeader
team.currentTeam
team.isMemberOfTeam
player.teamMembers
--]]