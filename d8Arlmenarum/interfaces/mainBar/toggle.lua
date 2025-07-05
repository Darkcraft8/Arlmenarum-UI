-- Mean to be loaded after the main script(s)... should only be added either with a patch or if the mod require the framework
local _init = init
local _update = update
local _uninit = uninit

local arlmUI_Installed
local boundPaneName
function init()
    boundPaneName = config.getParameter("boundPaneName")
    arlmUI_Installed = root.assetJson("/interface.config")["arlmUI_Installed"]
    --sb.logInfo("[ArlmUI] Loaded Toggler for %s", boundPaneName)
    _init()
end

function update(dt)
    if arlmUI_Installed then
        sb.setLogMap("ArlmUI | " .. boundPaneName, "arlmToggleTimer %s", arlmToggleTimer or 0)
        if (arlmToggleTimer or 0) <= 0 then
            if not status.statusProperty("Arlmenarum_UI_showHUD") then pane.dismiss() return end
            if not player.getProperty("Arlmenarum_UI_openedScriptPane")[boundPaneName] then pane.dismiss() return end
            arlmToggleTimer = 0.25
        else
            arlmToggleTimer = arlmToggleTimer - dt
        end
    end
    _update(dt)
end

function uninit()
    _uninit()
    if arlmUI_Installed then
        local temp = player.getProperty("Arlmenarum_UI_openedScriptPane")
        temp[boundPaneName] = false
        player.setProperty("Arlmenarum_UI_openedScriptPane", temp)
    end
end