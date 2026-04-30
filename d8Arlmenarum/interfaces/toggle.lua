-- Mean to be loaded after the main script(s)... should only be added either with a patch or if the mod require the framework
require "/d8Arlmenarum/System/vanilla/util/interface/logMap.lua"
require "/d8Arlmenarum/interfaces/config.lua"
local _init = init
local _update = update
local _uninit = uninit
local _dismissed = dismissed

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
    if not status.statusProperty("Arlmenarum_UI_showHUD") then if hasLogMapQueuer() then logMap.func:queue(0.15, "ArlmUI | Toggler " .. boundPaneName, "showHud %s, shouldBeOpen %s, dismiss %s", (ArlmUI_playerProperty.paneHandler.shouldOpen or {})[boundPaneName], (ArlmUI_playerProperty.paneHandler.shouldOpen or {})[boundPaneName], (ArlmUI_playerProperty.paneHandler.dismissScriptPane or {})[boundPaneName]) end return false end
    if not (ArlmUI_playerProperty.paneHandler.shouldOpen or {})[boundPaneName] then if hasLogMapQueuer() then logMap.func:queue(0.15, "ArlmUI | Toggler " .. boundPaneName, "showHud %s, shouldBeOpen %s, dismiss %s", (ArlmUI_playerProperty.paneHandler.shouldOpen or {})[boundPaneName], (ArlmUI_playerProperty.paneHandler.shouldOpen or {})[boundPaneName], (ArlmUI_playerProperty.paneHandler.dismissScriptPane or {})[boundPaneName]) end return false end
    if (ArlmUI_playerProperty.paneHandler.dismissScriptPane or {})[boundPaneName] then pane.dismiss() if hasLogMapQueuer() then logMap.func:queue(0.15, "ArlmUI | Toggler " .. boundPaneName, "showHud %s, shouldBeOpen %s, dismiss %s", (ArlmUI_playerProperty.paneHandler.shouldOpen or {})[boundPaneName], (ArlmUI_playerProperty.paneHandler.shouldOpen or {})[boundPaneName], (ArlmUI_playerProperty.paneHandler.dismissScriptPane or {})[boundPaneName]) end end
    
    if hasLogMapQueuer() then logMap.func:queue(0.15, "ArlmUI | Toggler " .. boundPaneName, "showHud %s, shouldBeOpen %s, dismiss %s", (ArlmUI_playerProperty.paneHandler.shouldOpen or {})[boundPaneName], (ArlmUI_playerProperty.paneHandler.shouldOpen or {})[boundPaneName], (ArlmUI_playerProperty.paneHandler.dismissScriptPane or {})[boundPaneName]) end
    
    return true
end
hasToggler = true
arlm_ui_toggler = {}
ArlmUI_playerProperty = {}
function init()
    arlm_ui_toggler.init()
    if _init then _init() end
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
    
    ArlmUI_playerProperty = player.getProperty("Arlmenarum_UI") or {}
    ArlmUI_playerProperty.paneHandler.dismissScriptPane[boundPaneName] = false
    player.setProperty("Arlmenarum_UI", ArlmUI_playerProperty)

    world.sendEntityMessage(player.id(), "arlm_UI_openPaneCheck", boundPaneName)
    --sb.logInfo("%s : hide %s",boundPaneName, config.getParameter("hideBoundPane"))
    if config.getParameter("hideBoundPane") then
        world.sendEntityMessage(player.id(), "arlm_UI_hideBoundPane", boundPaneName)
    end
    if hasLogMapQueuer() then logMap.func:queue(0.5, "ArlmUI | Toggler " .. boundPaneName, "Loaded and arlmUI_Installed %s", arlmUI_Installed) else sb.logInfo("hasLogMapQueuer %s", hasLogMapQueuer()) end
end

function arlm_ui_toggler.update(dt)
    if arlmUI_Installed then
        local _shouldBeOpen = shouldBeOpen()
        if not _shouldBeOpen then pane.dismiss() end
        -- postInit handling
            if not (ArlmUI_playerProperty.paneHandler or {paneHandler = {}}).postInitDone then 
                world.sendEntityMessage(player.id(), "arlm_UI_openPaneCheck", boundPaneName)
            end
        --
    end
    if hasLogMapQueuer() then logMap.func:update(dt) end
    --sb.logInfo("Toggler %s Update", boundPaneName)
end

function arlm_ui_toggler.dismissed()
    if arlmUI_Installed then
        ArlmUI.setClosed(boundPaneName)
        ArlmUI.checkPlayerProperty()
        ArlmUI_playerProperty.paneHandler.shouldOpen[boundPaneName] = false
        player.setProperty("Arlmenarum_UI", ArlmUI_playerProperty)
        if config.getParameter("hideBoundPane") then
            world.sendEntityMessage(player.id(), "arlm_UI_showBoundPane", boundPaneName)
        end
    end
end

function arlm_ui_toggler.uninit()
end