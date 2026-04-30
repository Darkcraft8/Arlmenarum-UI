local QQQTimer = 0.0 -- the name is a reference to the elder scrolls
local lastEscHeld
local coEscape
local leaveEscapeOpen = false -- boolean for multiplayer/pause-less environement
local function openEsc(alt)
    if not alt then
        if ArlmUI.getPane("EscapeDialog") then
            coEscape = coroutine.create(function()
                ArlmUI.openPane("EscapeDialog", nil, true)
            end)
        else
            coEscape = coroutine.create(function()
                leaveEscapeOpen = true
                interface.displayRegisteredPane("EscapeDialog")
            end)
        end
    else
        coEscape = coroutine.create(function()
            if ArlmUI.getPane("EscapeDialog") then
                leaveEscapeOpen = true
                interface.displayRegisteredPane("EscapeDialog")
            else
                ArlmUI.openPane("arlmenarumConfig", "/d8Arlmenarum/interfaces/config/vanillaStyle/pane.config")
            end
        end)
    end
end
escape = {
    init = function()
        message.setHandler("arlm_UI_openEscape", function(messageName, isLocal, openAlt)
            if isLocal then
                openEsc(openAlt)
            end
        end)
    end,
    update = function(dt)
        -- Escape Bind
            local EscHeld = input.keyHeld("Esc")
            local hasCoEscape = false
            if coEscape then
                hasCoEscape = coroutine.status(coEscape)
            end
            if ((not EscHeld) or QQQTimer < 0) and lastEscHeld then
                if not coEscape then
                    if QQQTimer > 0 then
                        if ArlmUI.getPane("EscapeDialog") ~= "vanilla" then
                            coEscape = coroutine.create(function()
                                coroutine.yield() --util.wait(0.025)
                                ArlmUI.openPane("EscapeDialog", nil, true)
                            end)
                        else
                            coEscape = coroutine.create(function()
                                coroutine.yield() --util.wait(0.025)
                                leaveEscapeOpen = true
                                interface.displayRegisteredPane("EscapeDialog")
                            end)
                        end
                    elseif not scriptConfig.boundPane["EscapeDialog"]["isDisplayed"]() then
                        lastEscHeld = false
                        coEscape = coroutine.create(function()
                            coroutine.yield() --util.wait(0.025)
                            if ArlmUI.getPane("EscapeDialog") ~= "vanilla" then
                                leaveEscapeOpen = true
                                interface.displayRegisteredPane("EscapeDialog")
                            else
                                ArlmUI.openPane("arlmenarumConfig", "/d8Arlmenarum/interfaces/config/vanillaStyle/pane.config")
                            end
                        end)
                    end
                end
            end

            if not EscHeld then 
                QQQTimer = 0.15
                if coEscape then
                    if coroutine.status(coEscape) == "dead" then
                        coEscape = nil
                    end
                end
            else
                if QQQTimer > 0 then QQQTimer = QQQTimer - dt end
            end
            local resume = false
            if coEscape then
                if hasCoEscape ~= "dead" then
                    resume = true
                end
            end
            sb.setLogMap("Arlm_UI Update", "Esc %s, lastEscHeld %s, resume %s, hasCoEscape %s, QQQTimer %s", EscHeld, lastEscHeld, resume, hasCoEscape, QQQTimer)
            if not coEscape and not leaveEscapeOpen then scriptConfig.boundPane["EscapeDialog"]["dismiss"]() end -- hidding vanilla behavior to open custom one
            if resume then
                QQQTimer = 1200
                coroutine.resume(coEscape)
            else
                lastEscHeld = input.keyHeld("Esc")
            end

            if leaveEscapeOpen then if not scriptConfig.boundPane["EscapeDialog"]["isDisplayed"]() then leaveEscapeOpen = false end end
        -- 
    end
}