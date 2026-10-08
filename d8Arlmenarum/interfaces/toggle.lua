-- Mean to be loaded after the main script(s)... should only be added either with a patch or if the mod require the framework
require "/d8Arlmenarum/System/vanilla/util/interface/logMap.lua"
require "/d8Arlmenarum/interfaces/config.lua"
local _init = init
local _update = update
local _uninit = uninit
local _dismissed = dismissed
local _displayed = displayed

local arlmUI_Installed
local boundPaneName
local uuid
local hasLogMapQueuer = function()
    if logMap then
        if logMap.func and logMap.data then
            return true
        end
    end
    return false
end
local shouldBeOpen = function()
    if not (ArlmUI.getProperty("paneHandler").shouldOpen or {})[boundPaneName] then
        if hasLogMapQueuer() then
            logMap.func:queue(0.15, "ArlmUI | Toggler " .. boundPaneName, "shouldn't be open")
        end
        return false 
    end
    if (ArlmUI.getProperty("paneHandler").dismissScriptPane or {})[boundPaneName] then 
        if hasLogMapQueuer() then 
            logMap.func:queue(0.15, "ArlmUI | Toggler " .. boundPaneName, "marked for dismissal") 
        end
        return false
    end
    
    if hasLogMapQueuer() then 
        logMap.func:queue(0.15, "ArlmUI | Toggler " .. boundPaneName, "showHud %s, shouldBeOpen %s, dismiss %s", (ArlmUI.getProperty("paneHandler").shouldOpen or {})[boundPaneName], (ArlmUI.getProperty("paneHandler").shouldOpen or {})[boundPaneName], (ArlmUI.getProperty("paneHandler").dismissScriptPane or {})[boundPaneName]) 
    end
    
    return true
end
hasToggler = true
arlm_ui_toggler = {}
function init()
    arlm_ui_toggler.init()
    if _init then _init() end
end

function displayed()
    arlm_ui_toggler.displayed()
    if _displayed then _displayed() end
end

function update(dt)
    ArlmUI.update(dt)
    arlm_ui_toggler.update(dt)
    if _update then _update(dt) end
end

function dismissed()
    arlm_ui_toggler.dismissed()
    if _dismissed then _dismissed() end
end

function uninit()
    arlm_ui_toggler.uninit()
    if _uninit then _uninit() end
end

function arlm_ui_toggler.init()
    boundPaneName = config.getParameter("boundPaneName", "notFound")
    arlmUI_Installed = root.assetJson("/versioning.config")["arlmUI"] or root.assetJson("/interface.config")["arlmUI_Installed"]
    
    --shared.ArlmUI.playerProperty = player.getProperty("Arlmenarum_UI") or {}
    
    local n = {
        paneHandler = {
            openScriptPane = {},
            dismissScriptPane = {}
        }
    }
    n.paneHandler.openScriptPane[boundPaneName] = false
    n.paneHandler.dismissScriptPane[boundPaneName] = false
    ArlmUI.setProperty(n)
    --player.setProperty("Arlmenarum_UI", shared.ArlmUI.playerProperty)

    world.sendEntityMessage(player.id(), "arlm_UI_openPaneCheck", boundPaneName)
    --sb.logInfo("%s : hide %s",boundPaneName, config.getParameter("hideBoundPane"))
    if config.getParameter("hideBoundPane") then
        world.sendEntityMessage(player.id(), "arlm_UI_hideBoundPane", boundPaneName)
    end
    if hasLogMapQueuer() then 
        logMap.func:queue(0.2, "ArlmUI | Toggler " .. boundPaneName, "Loaded and arlmUI_Installed %s", arlmUI_Installed) else sb.logInfo("hasLogMapQueuer %s", hasLogMapQueuer()) 
    end
end
local waitTime = 0
function arlm_ui_toggler.update(dt)
    if hasLogMapQueuer() then logMap.func:update(dt) end
    local _shouldBeOpen = shouldBeOpen()
    if waitTime > 0 then waitTime = waitTime - dt return end
    if arlmUI_Installed then
        if hasLogMapQueuer() then 
            logMap.func:queue(0.2, "ArlmUI | Toggler " .. boundPaneName, "shouldBeOpen %s", _shouldBeOpen) 
        end
        if not _shouldBeOpen then pane.dismiss() end
        -- postInit handling
            if not (ArlmUI.getProperty("paneHandler") or {paneHandler = {}}).postInitDone then 
                --world.sendEntityMessage(player.id(), "arlm_UI_openPaneCheck", boundPaneName)
            end
        --
    end
    --sb.logInfo("Toggler %s Update", boundPaneName)
end

function arlm_ui_toggler.displayed()
    if arlmUI_Installed then
        local n = {
            paneHandler = {
                openScriptPane = {},
                dismissScriptPane = {}
            }
        }
        n.paneHandler.openScriptPane[boundPaneName] = true
        n.paneHandler.dismissScriptPane[boundPaneName] = false
        ArlmUI.setProperty(n)
    end
end

function arlm_ui_toggler.dismissed()
    if arlmUI_Installed then
        ArlmUI.setClosed(boundPaneName)
        local n = {
            paneHandler = {
                shouldOpen = {},
                dismissScriptPane = {}
            }
        }
        n.paneHandler.shouldOpen[boundPaneName] = false
        ArlmUI.setProperty(n)

        if config.getParameter("hideBoundPane") then
            world.sendEntityMessage(player.id(), "arlm_UI_showBoundPane", boundPaneName)
        end
    end
end

function arlm_ui_toggler.uninit()
end