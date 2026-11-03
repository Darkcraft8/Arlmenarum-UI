require "/scripts/util.lua"
require "/scripts/vec2.lua"
-- Requirement Functions that mimic how the vanilla mainBar check if it should disable or procced with a button
    
-- Warp to Orbited World
    local prevSystem, prevShipLoc, prevBDR, _isCloseToAsteroid = {}, {0, 0}, false, false
    local asteroidOffset = function(planet)
        local seed = sb.staticRandomI32(string.format("%s.%s.%s.%s", planet.location[1], planet.location[2], planet.location[3], planet.planet))
        local rand = sb.makeRandomSource(seed)
        local cockpitSettings = root.assetJson("/interface/cockpit/cockpit.config:cockpitViewSettings")
        local offset = (rand:randf() * cockpitSettings.asteroidBelt.distanceOffset - (cockpitSettings.asteroidBelt.distanceOffset / 2))
        
        return offset
    end
    local validBeamTarget = function(shipLocation, systemChildren, deploy)
        if (not shipLocation) or (not systemChildren) then return false end
        local getAsteroid = function()
            for i, p in pairs(systemChildren) do 
                local planetParam = celestial.planetParameters(p)
                if planetParam and planetParam.worldType == "Asteroids" then
                    return p
                end
            end
        end

        local closeToAsteroid = function(planet)
            local asteroidBeamDistance = root.assetJson("/systemworld.config:asteroidBeamDistance")
            local planetPos = celestial.planetPosition(planet)

            local mPL = vec2.mag(planetPos) + asteroidOffset(planet)
            local mSL = vec2.mag(celestial.shipSystemPosition())
            local distPlanetShip = math.abs(mPL - mSL)

            local inBeamDist = distPlanetShip < asteroidBeamDistance -- the engine does distPlanetShip > asteroidBeamDistance but we have to do the inverse...
            if not inBeamDist then return false end

            local visitableParameters = celestial.visitableParameters(planet)
            if visitableParameters then return true end
            
            return inBeamDist
        end

        if (celestial.skyFlyingType() == "none") then
            local asteroid = getAsteroid()
            if logMap then
                logMap.func:queue(1, "ArlmUI | Mainbar canBeamDown", "shipLocation %s", shipLocation)
                logMap.func:queue(1, "ArlmUI | Mainbar canBeamDown", "shipLocation[1] %s", shipLocation[1])
                logMap.func:queue(1, "ArlmUI | Mainbar canBeamDown", "shipLocation[1] == coordinate %s", shipLocation[1] == "coordinate")
                logMap.func:queue(1, "ArlmUI | Mainbar canBeamDown", "shipLocation[1] == object %s", shipLocation[1] == "object")
            end
            if (shipLocation[1] == "coordinate") then
                return true
            elseif (shipLocation[1] == "object") then
                local objParam = celestial.objectParameters(shipLocation[2])
                if not (deploy or (objParam.canBeamDown)) then return false end
                return true
            elseif asteroid then
                if not deploy then return false end
                local isCloseToAsteroid = closeToAsteroid(asteroid)
                if isCloseToAsteroid then
                    return isCloseToAsteroid, isCloseToAsteroid
                end
            end
        end
        
        return false
    end
    canBeamDown = function(deploy)
        if not celestial then sb.logWarn("Celestial Table Not Found") return false end
        if (celestial.skyFlyingType() ~= "none") then return false end
        local curSystem = celestial.currentSystem()
        local curShipLoc = celestial.shipLocation()
        
        if logMap then logMap.func:queue(1, "ArlmUI | Mainbar canBeamDown", "curSystem %s", curSystem) end
        if compare(prevSystem, curSystem or {}) and compare(prevShipLoc, curShipLoc or {}) then 
            if logMap then logMap.func:queue(1, "ArlmUI | Mainbar canBeamDown", "%s", prevBDR) end
            if deploy then
                return prevDDR
            else
                return prevBDR
            end
        end
        if not curSystem then return false end
        local curChild = celestial.children(curSystem)
        local canBeam, isCloseToAsteroid = validBeamTarget(curShipLoc, curChild, deploy)
        _isCloseToAsteroid = isCloseToAsteroid
        prevSystem, prevShipLoc, prevBDR, prevDDR = copy(curSystem), copy(curShipLoc), validBeamTarget(curShipLoc, curChild, false), validBeamTarget(curShipLoc, curChild, true)
        return canBeam, _isCloseToAsteroid
    end
    
    canDeploy = function()
        local canBeam, isCloseToAsteroid = canBeamDown(true)
        return player.canDeploy() and canBeam, isCloseToAsteroid
    end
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
            if beamUp == "Nowhere" then
                return false
            elseif beamUp == "Anywhere" then
                return true
            elseif beamUp == "AnywhereWithWarning" then
                mustConfirmExit = true -- i leaves this up to developpers to code how the confirmation goes...
                return true, mustConfirmExit -- also get given as secondary output
            else
                return true
            end
        else
            if beamUp == "Nowhere" then
                return false
            elseif beamUp == "Anywhere" then
                return true
            elseif beamUp == "AnywhereWithWarning" then
                mustConfirmExit = true -- i leaves this up to developpers to code how the confirmation goes...
                return true, mustConfirmExit -- also get given as secondary output
            elseif beamUp == "Surface" or beamUp == nil and ((world.type() ~= "unknown") and (world.type() ~= "asteroids")) then
                local playerPos = world.entityMouthPosition(player.id())
                if logMap then logMap.func:queue(1, "ArlmUI | Mainbar canBeamUp", "playerMouthPos %s, inSurfaceLayer %s, tile Ins't Occupied %s, type %s", playerPos, world.inSurfaceLayer(playerPos), not world.tileIsOccupied(playerPos, false, false), world.type()) end
                return (not world.underground(playerPos) and not world.tileIsOccupied(playerPos, false, false))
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