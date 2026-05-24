-- WIP
interactionOverrideSys = {
    init = function(dt)

    end,
    update = function(dt)
        local interacted = false
        
        (aimPosition, position, interactRadius)
    end
}
interactionOverride = {}

objectsInInteractionRange = function(aimPos, radius)
    local playerConfig = root.assetJson("/player.config")
    local playId = player.id()
    local aimPos = aimPos or world.entityAimPosition(playId)
    local interactRadius = ((radius or playerConfig.interactRadius or 5) + 1)
    local options = {
        withoutEntityId = playId,
        order = "nearest"
    }
    
    local nearbyObjects = world.objectQuery(aimPos, interactRadius, options)
    local objects = {}
    for i, e in pairs(nearbyObjects or {}) do
        local interactAction = world.getObjectParameter(e, "interactAction")
        if interactAction then
            local dist = world.magnitude(world.entityPosition(e), world.entityPosition(playId))
            if dist <= interactRadius then
                table.insert(objects, e)
            end
        end
    end
    if #objects > 0 then
        return objects
    else
        return nil
    end
end