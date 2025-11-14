function currentTeam()
    return team.currentTeam()
end

function removeFromTeam(playerUuid)
    if not team.isMemberOfTeam() then return end
    if not team.isTeamLeader() then return end

    team.removeFromTeam(playerUuid)
end

function makeLeader(playerUuid)
    if not team.isMemberOfTeam() then return end
    if not team.isTeamLeader() then return end

    team.makeLeader(playerUuid)
end

function invitePlayer(playerUuid)
    if not team.isMemberOfTeam() then return end
    if not team.isTeamLeader() then return end
    
    team.invitePlayer(playerUuid)
end

function exitTeam()    
    team.removeFromTeam(player.uniqueId())
end

function warpTo(playerUuid, deploy, ship)
    if not playerUuid then return end

    local anim = "beam"
    local dest = "Player:"
    if deploy then anim = "deploy" end
    if ship then dest = "ClientShipWorld:" end

    player.warp(dest .. playerUuid, anim, deploy)
end

function teamMembers()
    if not team.isMemberOfTeam() then return end
    return player.teamMembers()
end