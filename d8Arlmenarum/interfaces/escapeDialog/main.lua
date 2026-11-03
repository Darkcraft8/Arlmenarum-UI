require "/d8Arlmenarum/interfaces/config.lua"
require "/shared/darkcraft8/d8ToolTipUtil/tooltips.lua"
require "/d8Arlmenarum/interfaces/escapeDialog/requirement.lua"

local widgetList = {}
function init()
    if shared.ArlmUI then
        shared.ArlmUI.ArlmUI_customEscapeOpen = true
    end
    if not ArlmUI then require "/d8Arlmenarum/interfaces/config.lua" end
    player.setProperty("ArlmUI_customEscapeOpen", true)
    populateBtn()
end

function update(dt)
    if shared.ArlmUI then
        if not shared.ArlmUI.ArlmUI_customEscapeOpen then pane.dismiss() end
    else
        if not player.getProperty("ArlmUI_customEscapeOpen") then pane.dismiss() end
    end
    ArlmUI.update(dt)

    local childAt = widget.getChildAt(self.mousePosition or {0, 0})
    for _, widgetPath in pairs(widgetList) do 
        local data = widget.getData(widgetPath)
        if data.gui then
            if data.gui.background then
                sb.setLogMap("0| ChildAt", "%s | %s, checking for %s : %s", childAt, self.mousePosition, widgetPath, string.find((childAt or ""), widgetPath))
                if data.gui.background.image then
                    if string.find((childAt or ""), widgetPath) then
                        widget.setImage(widgetPath..".background", data.gui.background.image.hover or "/assetmissing.png")
                    else
                        widget.setImage(widgetPath..".background", data.gui.background.image.unselected or "/assetmissing.png")
                    end
                end
            end
        end
    end
    self.mousePosition = {0, 0}
end

function dismissed()
    player.setProperty("ArlmUI_customEscapeOpen", false)
end

function sort(a, b)
    return (a.priority or 0) > (b.priority or 0)
end
local loadedScripts = {}
function populateBtn()
    widget.clearListItems("btnList.list")
    widgetList = {}
    local buttons = config.getParameter("buttonsCfg")
    local btnList = {}
    for _, btn in pairs(buttons) do 
        table.insert(btnList, btn)
    end
    table.sort(btnList, sort)
    for _, button in ipairs(btnList) do
        if shouldAdd(button) then
            local id = widget.addListItem("btnList.list")
            local path = "btnList.list" .. "." .. id
            local tooltipText = button.tooltipText or ""
            if button.icon then widget.setImage(path..".icon", button.icon) end
            widget.setText(path..".buttonName", "^shadow;"..(button.buttonText or "").."^reset;")

            if button.gui then
                if button.gui.icon then
                    if button.gui.icon.visible == false then
                        widget.setVisible(path..".icon", false)
                    else
                        if button.gui.icon.offset then
                            local pos = widget.getPosition(path..".icon")
                            pos[1] = pos[1] + button.gui.icon.offset[1]
                            pos[2] = pos[2] + button.gui.icon.offset[2]
                            widget.setPosition(path..".icon", pos)
                        end
                        if button.gui.icon.image then widget.setImage(path..".icon", button.gui.icon.image) end
                    end
                end

                if button.gui.buttonName then
                    if button.gui.buttonName.visible == false then
                        widget.setVisible(path..".buttonName", false)
                        tooltipText = "^shadow;"..(button.gui.buttonName.text or button.buttonText or "").."^reset;\n" .. (tooltipText or "")
                    else
                        if button.gui.buttonName.offset then
                            local pos = widget.getPosition(path..".buttonName")
                            pos[1] = pos[1] + button.gui.buttonName.offset[1]
                            pos[2] = pos[2] + button.gui.buttonName.offset[2]
                            widget.setPosition(path..".buttonName", pos)
                        end
                        if button.gui.buttonName.text then
                            widget.setText(path..".buttonName", "^shadow;"..(button.gui.buttonName.text or button.buttonText or "").."^reset;")
                        end
                    end
                end
                if button.gui.background then
                    if button.gui.background.image then
                        if button.gui.background.image.unselected then 
                            widget.setImage(path..".background", button.gui.background.image.unselected or "/assetmissing.png")
                        end
                    end
                end
            end

            widget.setData(path, {
                tooltipText = tooltipText,
                funcName = button.callback,
                args = button.args or {},
                gui = button.gui
            })

            for _, scriptPath in ipairs(button.scripts or {}) do 
                if not loadedScripts[scriptPath] then
                    require(scriptPath)
                    loadedScripts[scriptPath] = true
                end
            end
            table.insert(widgetList, path)
        end
    end
end

function listSelected()
    local selected = widget.getListSelected("btnList.list")

    if selected then
        local data = widget.getData("btnList.list." .. selected)
        if _ENV[data.funcName] then _ENV[data.funcName](data.args[1], data.args[2], data.args[3], data.args[4], data.args[5], data.args[6], data.args[7], data.args[8], data.args[9], data.args[10]) end
    end
end

function createTooltip(mousePosition)
    local widgetName = widget.getChildAt(mousePosition)
    local tooltipText
    if widgetName then
        if string.find(widgetName, ".btnList.list.") then
            local index = string.gsub(widgetName, ".btnList.list.", "")
            index = string.gsub(index, ".background", "")
            index = string.gsub(index, ".buttonName", "")
            
            local data = widget.getData("btnList.list." .. index)
            if data then tooltipText = D8Tooltip:text(data.tooltipText) or data.tooltipText end
        elseif widget.getData(string.gsub(widgetName, "%.", "")) then
            local data = widget.getData(string.gsub(widgetName, "%.", ""))
            if data then tooltipText = D8Tooltip:text(data.tooltipText) or data.tooltipText end
        end
    end

    return tooltipText
end

function cursorOverride(mousePosition)
    self.mousePosition = mousePosition
end

function uninit()
    player.setProperty("ArlmUI_customEscapeOpen", false)
    pane.dismiss()
end

function shouldAdd(button)
    if not button.require then return true end
    local name = ""
    if button.gui then
        name = ((button.gui.buttonName or {}).text or button.buttonText or "")
    else
        name = (button.buttonText or "")
    end
    local shouldAddResult = true
    for _, r in pairs(button.require) do 
        local rResult = requirement[r.command](table.unpack(r.args))
        --sb.logInfo("%s : %s = %s, invert result %s", name, r.command, rResult, r.invert)
        if r.invert and (rResult ~= nil) then
            if (not rResult) == false then
                return false
            end
        elseif not rResult then
            return false
        end
    end
    return shouldAddResult
end

function saveAndQuit()
    local message = ArlmUI.localize("<arlmUI_SaveAndQuitMessage>") or ""
    player.playCinematic("\n\n\n\n\n\n\n\n\n\n\n\n"..message.."\n\n\n\n\n\n\n\n\n\n\n\n")
    pane.dismiss()
end

