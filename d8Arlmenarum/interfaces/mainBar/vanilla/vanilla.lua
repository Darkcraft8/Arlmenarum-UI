-- sadly we can't hide the mainBar (quickbar) through lua, this mean that we have to recreate it while hiding the real one
-- this recreation button are hardcoded to mimic the vanilla one...
require "/scripts/rect.lua"
require "/scripts/poly.lua"
require "/d8Arlmenarum/util/mainBar/requirement.lua"
require "/d8Arlmenarum/util/mainBar/btnFunc.lua"
require "/d8Arlmenarum/System/vanilla/util/interface/logMap.lua"
local barCfg = {}
local btnList = {}
local cursorTooltip = {}
local canvas
local clickEvent
local warping

init = function()
    ArlmUI.init()
    boundPaneName = config.getParameter("boundPaneName")
    playerModes = root.assetJson("/playermodes.config")
    interfaceCfg = root.assetJson("/interface.config")
    instance_worlds = root.assetJson("/instance_worlds.config")
    barCfg = interfaceCfg.mainBar
    
    btnList = config.getParameter("btnList")
    tooltips = config.getParameter("btnTooltip")

    btnList.beamUp.pos = btnList.deploy.pos
    btnList.beamUp.poly = btnList.deploy.poly

    cursorTooltip = interfaceCfg.cursorTooltip
    canvas = widget.bindCanvas("canvas")
end

update = function(dt)
    ArlmUI.update(dt)
    local shouldDismiss = not (ArlmUI.getProperty("paneHandler").shouldOpen[boundPaneName])
    if shouldDismiss then pane.dismiss() return end
    clickEvent = nil
    populate()
    if confirmUpdate() then
        if not warping then
            warping = true
        end
    end
    logMap.func:update(dt)
end

clickEventFunc = function(position, mouseButton, isButtonDown)
    if clickEvent and isButtonDown then
        local clickType = "left"
        if mouseButton == 1 then
            clickType = "right"
        elseif mouseButton == 2 then
            clickType = "middle"
        end
        if clickEvent[clickType] then
            if clickEvent[clickType]["action"] == "warp" then
                if mustConfirmExit then
                    confirmBeamUp(clickEvent[clickType], clickEvent[clickType])
                else
                    if not warping then
                        warping = true
                        player.warp(clickEvent[clickType]["dest"], clickEvent[clickType]["anim"], clickEvent[clickType]["deploy"])
                    end
                end
            elseif clickEvent[clickType]["action"] == "sound" then
                pane.playSound(clickEvent[clickType]["sound"])
            elseif clickEvent[clickType]["action"] == "registeredPane" then
                if clickEvent[clickType]["pane"] then registeredPaneAction(clickEvent[clickType]["pane"]) end
            elseif clickEvent[clickType]["action"] == "scriptPane" then
                if clickEvent[clickType]["pane"] then
                    scriptPaneAction(clickEvent[clickType])
                end
            end
        end
    end
end

uninit = function()
    canvas:clear()
    pane.dismiss()
end
dismissed = function()
    --sb.logInfo("boundPaneName %s, shouldOpen %s, openScriptPane %s, dismissScriptPane %s", boundPaneName, shared.ArlmUI.playerProperty.paneHandler.shouldOpen[boundPaneName], shared.ArlmUI.playerProperty.paneHandler.openScriptPane[boundPaneName], shared.ArlmUI.playerProperty.paneHandler.dismissScriptPane[boundPaneName])
    
    ArlmUI.setClosed(boundPaneName)
    ArlmUI.checkPlayerProperty()
    local n = {
        paneHandler = {
            shouldOpen = {}
        }
    }
    n.paneHandler.shouldOpen[boundPaneName] = false
    ArlmUI.setProperty(n)
    --player.setProperty("Arlmenarum_UI", ArlmUI_playerProperty)
    if config.getParameter("hideBoundPane") then
        world.sendEntityMessage(player.id(), "arlm_UI_showBoundPane", boundPaneName)
    end
end
-- tooltip --
createTooltip = function(mousePosition)
    return tooltipText
end

populate = function(startIndex)
    canvas:clear()
    tooltipText = nil
    tooltipTextOverride = nil
    local curBtnIndex = 0
    local drawnBtn = 0
    --sb.logInfo("%s", btnList.beamUp)
    for var, val in pairs(btnList) do
        local skip
        if val.pos then
            if drawnBtn >= 9 then break end
            --sb.logInfo("var %s", var)
            --sb.logInfo("drawnBtn %s", drawnBtn)
            if curBtnIndex >= (startIndex or 0) then
                --sb.logInfo("%s, %s", var, player.worldId(), string.find(player.worldId(), "ClientShipWorld"))
                if var == "deploy" then if not string.find(player.worldId(), "ClientShipWorld") then skip = true end end
                if var == "beam" then if not string.find(player.worldId(), "ClientShipWorld") then skip = true end end
                if var == "beamUp" then if string.find(player.worldId(), "ClientShipWorld") then skip = true end end
                if var == "beamUp" then
                    --sb.logInfo("worldId %s", string.find(player.worldId(), "ClientShipWorld"))
                    --sb.logInfo("skip %s", skip)
                end
                if not skip then
                    local effPosition = canvas:size()
                    local effPoly = copy(val.poly)

                    effPosition[1] = effPosition[1] - (btnList.size[1])
                    effPosition[2] = effPosition[2] - (btnList.size[2] + 0.5)
                    effPosition = vec2.add(effPosition, {2, 4})
                    effPoly = poly.translate(effPoly, effPosition)

                    effPosition[1] = effPosition[1] + val.pos[1]
                    effPosition[2] = effPosition[2] + val.pos[2]
                    if var == "beam" then
                        --sb.logInfo("val %s", val)
                    end
                    local image = val.base
                    local paneIsOpen = false
                    local btnIsDisabled = false
                    if val.type then
                        if string.lower(val.type) == "registeredpane" then
                            if interface.bindRegisteredPane(val.pane)["isDisplayed"]() then
                                image = val.open
                                paneIsOpen = true
                            end
                        elseif string.lower(val.type) == "scriptpane" then
                            if ArlmUI.getProperty("paneHandler").shouldOpen[val.identifier or val.pane] then
                                image = val.open
                                paneIsOpen = true
                            end
                        end
                    end


                    for _, requirement in pairs(val.require or {}) do
                        --sb.logInfo("%s", _ENV)
                        --sb.logInfo("%s", requirement)
                        local requireResult = false
                        if _ENV[requirement] then
                            --sb.logInfo("%s", _ENV[requirement])
                            --sb.logInfo("%s", _ENV[requirement](val))
                            requireResult = _ENV[requirement](val.deploy)
                            if not requireResult then
                                image = val.disabled or "/interface/beamno.png"
                                btnIsDisabled = true
                            end
                        end
                        logMap.func:queue(0.25, "0 : mainBar " .. var, "require %s : %s", requirement, requireResult)
                    end
                    --sb.logInfo("%s, %s", var, btnIsDisabled)

                    if var == "arlmenarumConfig" then
                        if not string.find(player.worldId(), "ClientShipWorld") then
                            effPosition[2] = effPosition[2] + 20
                            effPoly = poly.translate(effPoly, {0, 20})
                        end
                    end

                    local renderVanillaTooltip = function(tooltipTextOverride)
                        local effPosition = canvas:mousePosition()
                        local offset = tooltips.cfg.offset
                        effPosition[1] = effPosition[1] + offset[1]
                        effPosition[2] = effPosition[2] + offset[2]
                        local fontSize = tooltips.cfg.fontSize
                        local image = tooltips.cfg.background
                        local imageSize = root.imageSize(image)
                        effPosition[1] = effPosition[1] - (imageSize[1] - 1)
                        effPosition[2] = effPosition[2] - (imageSize[2] + 4)
                        local textPositioning = {
                            position = {},
                            horizontalAnchor = "mid", -- left, mid, right
                            verticalAnchor = "mid", -- top, mid, bottom
                            wrapWidth = nil -- wrap width in pixels or nil
                        }
                        if not tooltipTextOverride then
                            tooltipText = tooltips.text[var]
                        else
                            tooltipText = tooltipTextOverride
                        end
                        textPositioning.position = {
                            effPosition[1] + (imageSize[1] / 2),
                            effPosition[2] + (imageSize[2] / 2)
                        }
                    end

                    if rect.contains(poly.boundBox(effPoly), canvas:mousePosition()) then
                        local renderTooltip = true

                        --val.type
                        if val.type then
                            if not btnIsDisabled then
                                if string.lower(val.type) == "registeredpane" or string.lower(val.type) == "scriptpane" then
                                    if paneIsOpen then
                                        image = val.openHover
                                    else
                                        image = val.hover
                                    end
                                else
                                    image = val.hover
                                end 
                                clickEvent = {
                                    left = {
                                        action = val.type,
                                        pane = val.pane,
                                        dest = val.dest,
                                        anim = val.anim,
                                        deploy = val.deploy,
                                        identifier = val.identifier 
                                    }
                                }
                            else
                                clickEvent = {
                                    left = {
                                        action = "sound",
                                        sound = "/sfx/interface/clickon_error.ogg"
                                    }
                                }
                                tooltipTextOverride = tooltips.text["disabled"]
                            end
                        end
                        
                        if renderTooltip then renderVanillaTooltip(tooltipTextOverride) end
                    end
                    canvas:drawImage(image, effPosition)
                    drawnBtn = drawnBtn + 1
                end
            end
            curBtnIndex = curBtnIndex + 1
        end
    end    
end


oldOverDetect = function()
    if var ~= "deploy" and var ~= "beam" then
        image = val.hover
    end

    if var == "inventory" then
        clickEvent = {
            left = {
                action = "displayRegisteredPane",
                pane = "Inventory"
            }
        }
        if interface.bindRegisteredPane("Inventory")["isDisplayed"]() then
            image = val.openHover
            clickEvent = {
                left = {
                    action = "dismissRegisteredPane",
                    pane = "Inventory"
                }
            }
        end
    elseif var == "craft" then
        clickEvent = {
            left = {
                action = "displayRegisteredPane",
                pane = "CraftingPlain"
            }
        }
        if interface.bindRegisteredPane("CraftingPlain")["isDisplayed"]() then
            image = val.openHover
            clickEvent = {
                left = {
                    action = "dismissRegisteredPane",
                    pane = "CraftingPlain"
                }
            }
        end
    elseif var == "codex" then
        clickEvent = {
            left = {
                action = "displayRegisteredPane",
                pane = "Codex"
            }
        }
        if interface.bindRegisteredPane("Codex")["isDisplayed"]() then
            image = val.openHover
            clickEvent = {
                left = {
                    action = "dismissRegisteredPane",
                    pane = "Codex"
                }
            }
        end
    elseif var == "collections" then
        clickEvent = {
            left = {
                action = "displayRegisteredPane",
                pane = "Collections"
            }
        }
        if interface.bindRegisteredPane("Collections")["isDisplayed"]() then
            image = val.openHover
            clickEvent = {
                left = {
                    action = "dismissRegisteredPane",
                    pane = "Collections"
                }
            }
        end
    elseif var == "mmUpgrade" then
        clickEvent = {
            left = {
                action = "displayRegisteredPane",
                pane = "MmUpgrade"
            }
        }
        if interface.bindRegisteredPane("MmUpgrade")["isDisplayed"]() then
            image = val.openHover
            clickEvent = {
                left = {
                    action = "dismissRegisteredPane",
                    pane = "MmUpgrade"
                }
            }
        end
    elseif var == "deploy" then
        if player.canDeploy() and canBeamDown() then
            image = val.hover
            clickEvent = {
                left = {
                    action = "warp",
                    dest = "orbitedWorld",
                    anim = "deploy",
                    deploy = true
                }
            }
        else
            clickEvent = {
                left = {
                    action = "sound",
                    sound = "/sfx/interface/clickon_error.ogg"
                }
            }
            tooltipTextOverride = cursorTooltip["disabled"]
        end
    elseif var == "beamUp" then
        clickEvent = {
            left = {
                action = "warp",
                dest = "ownShip",
                anim = "beam"
            }
        }
    elseif var == "beam" then
        if canBeamDown() then
            image = val.hover
            clickEvent = {
                left = {
                    action = "warp",
                    dest = "orbitedWorld",
                    anim = "beam"
                }
            }
        else
            clickEvent = {
                left = {
                    action = "sound",
                    sound = "/sfx/interface/clickon_error.ogg"
                }
            }
            image = "/interface/beamno.png"
            tooltipTextOverride = cursorTooltip["disabled"]
        end
    elseif var == "questLog" then
        clickEvent = {
            left = {
                action = "displayRegisteredPane",
                pane = "QuestLog"
            }
        }
        if interface.bindRegisteredPane("QuestLog")["isDisplayed"]() then
            image = val.openHover
            clickEvent = {
                left = {
                    action = "dismissRegisteredPane",
                    pane = "QuestLog"
                }
            }
        end
    elseif var == "arlmenarumConfig" then
        clickEvent = {
            left = {
                action = "displayScriptPane",
                pane = "arlmenarumConfig"
            }
        }
        clickEvent = {
            left = {
                action = "displayRegisteredPane",
                pane = "Ai"
            }
        }
        if interface.bindRegisteredPane("Ai")["isDisplayed"]() then
            image = val.openHover
            clickEvent = {
                left = {
                    action = "dismissScriptPane",
                    pane = "arlmenarumConfig"
                }
            }
            clickEvent = {
                left = {
                    action = "dismissRegisteredPane",
                    pane = "Ai"
                }
            }
        end
    end
end