require "/d8Arlmenarum/interfaces/config.lua"
require "/shared/darkcraft8/d8ToolTipUtil/tooltips.lua"

function init()
    player.setProperty("ArlmUI_customEscapeOpen", true)
    populateBtn()
end

function update(dt)
    if not player.getProperty("ArlmUI_customEscapeOpen") then pane.dismiss() end
    ArlmUI.update(dt)
end

function sort(a, b)
    return (a.priority or 0) > (b.priority or 0)
end
local loadedScripts = {}
function populateBtn()
    widget.clearListItems("btnList.list")
    local buttons = config.getParameter("buttonsCfg")
    local btnList = {}
    for _, btn in pairs(buttons) do 
        table.insert(btnList, btn)
    end
    table.sort(btnList, sort)
    for _, button in ipairs(btnList) do 
        local id = widget.addListItem("btnList.list")
        local path = "btnList.list" .. "." .. id
        local tooltipText = button.tooltipText
        if button.icon then
            widget.setImage(path..".icon", button.icon)
            tooltipText = "^shadow;"..button.buttonText.."^reset;\n" .. tooltipText
        else
            widget.setText(path..".buttonName", "^shadow;"..button.buttonText.."^reset;")
        end
        widget.setData(path, {
            tooltipText = tooltipText,
            funcName = button.callback,
            args = button.args or {}
        })

        for _, scriptPath in ipairs(button.scripts or {}) do 
            if not loadedScripts[scriptPath] then
                require(scriptPath)
                loadedScripts[scriptPath] = true
            end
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

function uninit()
    player.setProperty("ArlmUI_customEscapeOpen", false)
    pane.dismiss()
end