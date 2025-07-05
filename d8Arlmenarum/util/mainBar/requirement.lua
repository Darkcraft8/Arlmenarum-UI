-- Requirement Functions that mimic how the vanilla mainBar check if it should disable or procced with a button

-- Warp to Orbited World
    canBeamDown = function()
        if not celestial then sb.logWarn("Celestial Table Not Found") return false end
        if celestial.shipLocation() then
            if not (celestial.shipLocation()[1] == "coordinate" or celestial.shipLocation()[1] == "object") or celestial.skyFlyingType() ~= "none" then
                return false                    
            end
        else
            return false
        end
        
        return true
    end
    
    canDeploy = function() return player.canDeploy() end
--

-- Warp to Ship
    canBeamUp = function(value)
        if player.isAdmin() then return true end
        if not playerModes then playerModes = root.assetJson("/playermodes.config") end
        if not instance_worlds then instance_worlds = root.assetJson("/instance_worlds.config") end
        modCfg = playerModes[player.mode()]
        local beamUp = nil
        if instance_worlds[world.type()] then
            beamUp = instance_worlds[world.type()]["beamUpRule"]
        end
        
        if modCfg.allowBeamUpUnderground then
            if beamUp == "Nowhere" then return false else return true end
        else
            if beamUp == "Nowhere" then
                return false
            elseif beamUp == "Anywhere" then
                return true
            elseif beamUp == "AnywhereWithWarning" then
                mustConfirmExit = true -- i leaves this up to developpers to code how the confirmation goes...
                return true, mustConfirmExit -- also get given as secondary output
            elseif beamUp == "Surface" or beamUp == nil and world.type() ~= "unknown" then
                local playerPos = world.entityMouthPosition(player.id())
                return (world.inSurfaceLayer(playerPos) and not world.tileIsOccupied(playerPos, false, false))
            else
                return true
            end
        end
    end
    -- or they could call these function
        confirmRoutine = nil
        confirmResult = false
        confirmBeamUp = function(configValue, confirmBeamUpCfg)  -- when asking for confirmation
            confirmBeamUpCfg = configValue
            confirmBeamUpPromise = player.confirm("/interface/windowconfig/beamupconfirmation.config")
            confirmRoutine = coroutine.create(function(confirmBeamUpCfg)
                if not confirmBeamUpPromise then return false end
                local confirmBeamUpCfg = confirmBeamUpCfg
                coroutine.yield()
                while not confirmBeamUpPromise:finished() do coroutine.yield() end
                if confirmBeamUpPromise:result() then
                    if not warping then
                        if confirmBeamUpCfg then player.warp(confirmBeamUpCfg["dest"], confirmBeamUpCfg["anim"], confirmBeamUpCfg["deploy"]) end
                        return true
                    end
                end
                confirmRoutine = nil
            end)
            coroutine.resume(confirmRoutine, confirmBeamUpCfg)
        end
        confirmUpdate = function() -- this one put inside of the update func
            if confirmRoutine then
                if coroutine.status(confirmRoutine) ~= "dead" then
                    local coroutineResult = coroutine.resume(confirmRoutine)
                    if coroutine.status(confirmRoutine) == "dead" then
                        if coroutineResult == true then
                            confirmResult = true
                        elseif coroutineResult == false then 
                            confirmResult = false
                        end
                        return confirmResult
                    end
                end
            end
        end
    --
--