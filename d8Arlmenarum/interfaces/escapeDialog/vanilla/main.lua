require "/scripts/vec2.lua"
require "/scripts/util.lua"
require "/d8Arlmenarum/interfaces/escapeDialog/main.lua"

local _init = init
local _update = update

local creditHidden = true
local creditOffset = {-128, 0}
local creditOffsetStrength = 1
local creditSpeedMult = 3
local defaultCreditPos = {}
function init()
    if _init then _init() end
    if config.getParameter("creditParts", {})[1] then
        creditHidden = not widget.getChecked(config.getParameter("creditToggle", "creditToggle"))
    end
    if creditHidden then creditOffsetStrength = 1 else creditOffsetStrength = 0 end
    for _, partName in ipairs(config.getParameter("creditParts", {})) do 
        local pos = widget.getPosition(partName)
        if not pos then sb.logInfo("couldn't get %s position", partName) end
        defaultCreditPos[partName] = widget.getPosition(partName)
    end
    creditPos()
end

function update(dt)
    if _update then _update(dt) end
    
    if config.getParameter("creditParts", {})[1] then
        creditHidden = not widget.getChecked(config.getParameter("creditToggle", "creditToggle"))
    end
    creditPos(dt)
end

function creditPos(dt)
    if not dt then dt = script.updateDt() end
    if creditHidden then
        if creditOffsetStrength ~= 1 then
            creditOffsetStrength = util.clamp(creditOffsetStrength + (dt * creditSpeedMult), 0, 1)
        end
    else
        if creditOffsetStrength ~= 0 then
            creditOffsetStrength = util.clamp(creditOffsetStrength - (dt * creditSpeedMult), 0, 1)
        end
    end

    for widgetName, defaultPosition in pairs(defaultCreditPos) do
        local data = widget.getData(widgetName) or {}
        local offset = vec2.mul(creditOffset, creditOffsetStrength)
        widget.setPosition(widgetName, vec2.add(defaultPosition, offset))
        
        if data.mask and data.base then 
            local offset = {
                math.floor(creditOffset[1] * (util.clamp(creditOffsetStrength, 0, 1))),
                math.floor(creditOffset[2] * (util.clamp(creditOffsetStrength, 0, 1)))
            }
            local texture = data.base
            if offset[1] then
               texture = texture .. string.format("?addmask=%s;%s;%s", data.mask, offset[1], 0)
            end
            widget.setImage(widgetName, texture)
        end
        if data.hide then
            local bool = false
            if type(data.hide) == "number" then
                if creditOffsetStrength < data.hide then
                    bool = true
                end
            else
                if creditOffsetStrength == 0 then
                    bool = true
                end
            end
            widget.setVisible(widgetName, bool)
        end
    end
end