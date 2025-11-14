require "/d8Arlmenarum/interfaces/teamBar/base.lua"
require "/scripts/util.lua"
require "/scripts/vec2.lua"
local worldPlayers = {}
local offset = 0
local timer = {
    --worldPlayers = 1
}
function init()
    if (not world.players) or (not team) then return end
    dTimer = copy(timer)
    for a, _ in pairs(timer) do 
        timer[a] = 0
    end
    worldPlayers = world.players()
end

function update(dt)
    if (not world.players) or (not team) then return end

    for n, t in pairs(timer) do 
        if t <= 0 then
            timer[n] = copy(dTimer[n])
            if timedFunction[n] then timedFunction[n](dt) end
        else
            timer[n] = t - dt
        end
    end
    
end

function playerUpButton()
    offset = offset - 1
    if offset < 0 then offset = 0 end
    timedFunction.worldPlayers()
end
function playerDownButton()
    offset = offset + 1
    timedFunction.worldPlayers()
end

function charSelector1()
    if (not team.isMemberOfTeam()) or team.isTeamLeader()  then
        local i = 1 + offset
        local _player = worldPlayers[i]
        if not _player then return end
        local name = world.entityName(_player)
        if name then team.invitePlayer(name) end
    end
end

function charSelector2()
    if (not team.isMemberOfTeam()) or team.isTeamLeader()  then
        local i = 2 + offset
        local _player = worldPlayers[i]
        if not _player then return end
        local name = world.entityName(_player)
        if name then team.invitePlayer(name) end
    end
end

function charSelector3()
    if (not team.isMemberOfTeam()) or team.isTeamLeader()  then
        local i = 3 + offset
        local _player = worldPlayers[i]
        if not _player then return end
        local name = world.entityName(_player)
        if name then team.invitePlayer(name) end
    end
end

function charSelector4()
    if (not team.isMemberOfTeam()) or team.isTeamLeader()  then
        local i = 4 + offset
        local _player = worldPlayers[i]
        if not _player then return end
        local name = world.entityName(_player)
        if name then team.invitePlayer(name) end
    end
end

timedFunction = {
    worldPlayers = function(dt)
        _worldPlayers = world.players() -- return id list of players in the world
        worldPlayers = {}
        for _, id in pairs(_worldPlayers) do
            if id ~= player.id() then
                table.insert(worldPlayers, id)
            end
        end
        worldPlayers = _worldPlayers
        local intCfg = root.assetJson("/interface.config")
        local teamText = config.getParameter("characterPlate", {})["team"]
        for i = 1, 4 do
            local _i = i + offset
            local _player = worldPlayers[_i]
            local widgetName = "charSelector" .. tostring(i)
            if _player then 
                local name, portrait = world.entityName(_player), world.entityPortrait(_player, "full") 
                -- setting portrait
                    widget.removeChild(widgetName, "portrait")
                    local cfg = {
                        type = "image",
                        drawables = portrait,
                        mouseTransparent = true,
                        position = { 19, 22 },
                        maxSize = { 46, 59 },
                        minSize = { 1, 1 },
                        centered = true,
                        zlevel = 0
                    }
                    widget.addChild(widgetName, cfg, "portrait")
                --
                -- setting "player" Widget, it the player name
                    widget.setText(widgetName..".player", name or "Couldn't be found")
                --
                -- 
                    local teamType = world.entityDamageTeam(_player).type
                    widget.setText(widgetName..".modeName", teamText[teamType] or teamType)
                --

            else
                -- resetting portrait
                    widget.removeChild(widgetName, "portrait")
                    local cfg = {
                        type = "image",
                        file = intCfg.portraitNullPlayerImageFull,
                        mouseTransparent = true,
                        position = { 19, 22 },
                        centered = true,
                        zlevel = 0
                    }
                    widget.addChild(widgetName, cfg, "portrait")
                --
                -- resetting "player" Widget
                    widget.setText(widgetName..".player", config.getParameter("characterPlate.noNameText", "No Player Found 404"))
                --
                    widget.setText(widgetName..".modeName", "Null")
                --
            end
        end
    end
}