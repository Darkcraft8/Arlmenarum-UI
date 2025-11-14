require "/d8Arlmenarum/util/mainBar/requirement.lua" -- Contain some requirement that where made for the vanilla recreation

requirement.inShip = function() if string.find(player.worldId(), "ClientShipWorld") then return true end end
requirement.inOwnShip = function() if ("ClientShipWorld:"..player.uniqueId() == player.worldId()) then return true end end
requirement.notInOwnShip = function() if not ("ClientShipWorld:"..player.uniqueId() == player.worldId()) then return true end end

requirement.canBeamDown = function() return canBeamDown() end
requirement.canBeamUp = function() return canBeamUp() end
requirement.canDeploy = function() return canDeploy() end--player.canDeploy() end

requirement.hasItemInEssentialSlot = function(slotName) return player.essentialItem(slotName or "beamaxe") end
requirement.hasCompletedIntro = function(slotName) return player.introComplete() end

requirement.isAdmin = function() return player.isAdmin() end

requirement.hasCurrency = function(name, amount) 
    if player.currency(name) then
        return player.currency(name) > (amount or 0)
    else
        return false
    end
end

requirement.positiveStat = function(statName)
    return status.statPositive(statName)
end

requirement.negativeStat = function(statName)
    return not status.statPositive(statName)
end