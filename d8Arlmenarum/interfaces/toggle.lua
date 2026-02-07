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
    if not status.statusProperty("Arlmenarum_UI_showHUD") then if hasLogMapQueuer() then logMap.func:queue(0.15, "ArlmUI | Toggler " .. boundPaneName, "showHud %s, shouldBeOpen %s, dismiss %s", (player.getProperty("Arlmenarum_UI_shouldBeOpen") or {})[boundPaneName], (player.getProperty("Arlmenarum_UI_shouldBeOpen") or {})[boundPaneName], (player.getProperty("Arlmenarum_UI_dismissScriptPane") or {})[boundPaneName]) end return false end
    if not (player.getProperty("Arlmenarum_UI_shouldBeOpen") or {})[boundPaneName] then if hasLogMapQueuer() then logMap.func:queue(0.15, "ArlmUI | Toggler " .. boundPaneName, "showHud %s, shouldBeOpen %s, dismiss %s", (player.getProperty("Arlmenarum_UI_shouldBeOpen") or {})[boundPaneName], (player.getProperty("Arlmenarum_UI_shouldBeOpen") or {})[boundPaneName], (player.getProperty("Arlmenarum_UI_dismissScriptPane") or {})[boundPaneName]) end return false end
    if (player.getProperty("Arlmenarum_UI_dismissScriptPane") or {})[boundPaneName] then pane.dismiss() if hasLogMapQueuer() then logMap.func:queue(0.15, "ArlmUI | Toggler " .. boundPaneName, "showHud %s, shouldBeOpen %s, dismiss %s", (player.getProperty("Arlmenarum_UI_shouldBeOpen") or {})[boundPaneName], (player.getProperty("Arlmenarum_UI_shouldBeOpen") or {})[boundPaneName], (player.getProperty("Arlmenarum_UI_dismissScriptPane") or {})[boundPaneName]) end end
    
    if hasLogMapQueuer() then logMap.func:queue(0.15, "ArlmUI | Toggler " .. boundPaneName, "showHud %s, shouldBeOpen %s, dismiss %s", (player.getProperty("Arlmenarum_UI_shouldBeOpen") or {})[boundPaneName], (player.getProperty("Arlmenarum_UI_shouldBeOpen") or {})[boundPaneName], (player.getProperty("Arlmenarum_UI_dismissScriptPane") or {})[boundPaneName]) end
    
    return true
end
hasToggler = true
arlm_ui_toggler = {}
function init()
    arlm_ui_toggler.init()
    if _init then _init() end
end

function update(dt)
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
    arlmUI_Installed = root.assetJson("/interface.config")["arlmUI_Installed"]
    
    local temp = player.getProperty("Arlmenarum_UI_dismissScriptPane") or {}
    temp[boundPaneName] = false
    player.setProperty("Arlmenarum_UI_dismissScriptPane", temp)
    world.sendEntityMessage(player.id(), "arlm_UI_openPaneCheck", boundPaneName)
    sb.logInfo("%s : hide %s",boundPaneName, config.getParameter("hideBoundPane"))
    if config.getParameter("hideBoundPane") then
        world.sendEntityMessage(player.id(), "arlm_UI_hideBoundPane", boundPaneName)
    end
    --if hasLogMapQueuer() then logMap.func:queue(0.5, "ArlmUI | Toggler " .. boundPaneName, "Loaded and arlmUI_Installed %s", arlmUI_Installed) end
end

function arlm_ui_toggler.update(dt)
    if arlmUI_Installed then
        local _shouldBeOpen = shouldBeOpen()
        if not _shouldBeOpen then pane.dismiss() end
    end
    if hasLogMapQueuer() then logMap.func:update(dt) end
    --sb.logInfo("Toggler %s Update", boundPaneName)
end

function arlm_ui_toggler.dismissed()
    if arlmUI_Installed then
        local temp = player.getProperty("Arlmenarum_UI_shouldBeOpen") or {}
        temp[boundPaneName] = false
        player.setProperty("Arlmenarum_UI_shouldBeOpen", temp)

        ArlmUI.setClosed(boundPaneName)
        if config.getParameter("hideBoundPane") then
            world.sendEntityMessage(player.id(), "arlm_UI_showBoundPane", boundPaneName)
        end
    end
end

function arlm_ui_toggler.uninit()
    
end