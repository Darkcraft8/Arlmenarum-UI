
require "/scripts/vec2.lua"
require "/scripts/util.lua"
require "/d8Arlmenarum/interfaces/config/main.lua"
require "/shared/darkcraft8/d8ToolTipUtil/tooltips.lua"
require "/d8Arlmenarum/interfaces/escapeDialog/requirement.lua"

local _init = init
local _update = update

-- yes im in-appologicaly reusing this function
    local creditHidden = true
    local creditOffset = {-128, 0}
    local creditOffsetStrength = 1
    local creditSpeedMult = 5
    local defaultCreditPos = {}

    local function creditPos(dt)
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
--

local searchUpdateTimer = -404
local currentPaneName
local prevOptionList
local prevOptionData

local coPopulate
local skipAction = false
local function populate(listWidget, list, selectFirst, selectCurrent)
    local listWidget, list = listWidget, list
    coroutine.yield()
    if not listWidget or not list then return end
    widget.clearListItems(listWidget)
    local maxAdditionPerExecution = 20
    local added = 0
    local firstAdded
    local currentSelected
    local configFile = root.getConfiguration("arlmenarumUI")
            
    for _, widgetParam in ipairs(list) do
        local id = widget.addListItem(listWidget)
        local path = listWidget .. "." .. id
        for widgetName, paramCfg in pairs(widgetParam) do 
            if widgetName ~= "data" then
                if paramCfg.type == "label" then
                    widget.setText(path.."."..widgetName , paramCfg.stringText)
                end
            else
                widget.setData(path, paramCfg)
                if selectCurrent then
                    if (configFile.customBoundPane[currentPaneName] == paramCfg.path) or (configFile.customPane[currentPaneName] == paramCfg.path) then
                        currentSelected = id
                    end
                end
            end
        end
        if not firstAdded then firstAdded = id end
    end
    skipAction = true
    if selectFirst then
        widget.setListSelected(listWidget, firstAdded)
    elseif selectCurrent and currentSelected then
        widget.setListSelected(listWidget, currentSelected)
    end
    skipAction = false
end

function init()
    if _init then _init() end
    widget.clearListItems("creditLayout.gameCredit.list")
    widget.clearListItems("btnList.list")
    populateCategory()
    
    if config.getParameter("creditParts", {})[1] then
        creditHidden = not widget.getChecked(config.getParameter("creditToggle", "creditToggle"))
    end
    if creditHidden then creditOffsetStrength = 1 else creditOffsetStrength = 0 end

    for _, partName in ipairs(config.getParameter("creditParts", {})) do 
        if vec2.eq(widget.getPosition(partName), {0, 0}) then
            defaultCreditPos[partName] = widget.getSize(partName)
        else
            defaultCreditPos[partName] = widget.getPosition(partName)
        end
    end
    creditPos()
end

function update(dt)
    if _update then _update(dt) end
    
    if config.getParameter("creditParts", {})[1] then
        creditHidden = not widget.getChecked(config.getParameter("creditToggle", "creditToggle"))
    end

    if coPopulate then
        if coroutine.status(coPopulate) ~= "dead" then
            coroutine.resume(coPopulate)
        end
    end
    if searchUpdateTimer > 0 then
        searchUpdateTimer = math.max(searchUpdateTimer - dt, 0)
    elseif searchUpdateTimer == 0 then
        searchUpdateTimer = -404
        searchString = widget.getText("creditLayout.textbox")
        populateCategory()
        --if prevOptionList then populateOption(currentPaneName) end
    end
    
    creditPos(dt)
end

function populateCategory() -- should only need to be called once
    --[[
        "paneConfig" : {
            "mainBar" : {
                "shortDescription" : "Quick Bar",
                "description" : "A list of widget that either open pane or do action.",
                "default" : "/userInterface/vanilla/mainBar/vanilla.config",
                "option" : [
                    "/userInterface/vanilla/mainBar/vanilla.config"
                ]
            },
            "CraftingPlain" : {
                "shortDescription" : "Hand Crafting",
                "description" : "Your old and trusty hand crafting pane... do you need it to be reworked a little ?",
                "default" : null,
                "option" : [ 
                    "vanilla", 
                    "/userInterface/vanilla/CraftingPlain/enhanced.config"
                ]
            }
        }
    ]]
    local list = {}
    local chatConfig = root.assetJson("/interface/chat/chat.config")
    local chatText
    if chatConfig["scripts"] then
        if chatConfig["scripts"][1] == "/interface/scripted/starcustomchat/base/starcustomchatgui.lua" then
            chatText = "StarCustomChat by Degranon has been detected! Category Won't Have Effect For Compatibility"
        else
            chatText = "a unknown custom chat mod has been detected! Category Won't Have Effect For Compatibility"
        end
    end
    for catName, catCfg in pairs(paneConfig) do
        local add = {
            buttonName = {
                type = "label",
                stringText = catCfg.shortDescription
            },
            data = {
                paneName = catName,
                tooltipText = catCfg.description,
                optionList = catCfg.option,
                action = catCfg.action or "list",
                resetAfterSelection = catCfg.resetAfterSelection,
                cfg = catCfg
            }
        }
        
        if catName == "Chat" then
            if chatText then
                add = {
                    buttonName = {
                        type = "label",
                        stringText = catCfg.shortDescription or ""
                    },
                    data = {
                        paneName = catName,
                        tooltipText = chatText,
                        optionList = catCfg.option,
                        action = catCfg.action or "list"
                    }
                }
            end
        end
        if catCfg.option then
            if (util.tableSize(catCfg.option) > 1) or catCfg.forceShow then
                if searchString then
                    if not (searchString == "") then
                        if string.find(string.lower(add.buttonName.stringText),  string.lower(searchString)) then
                            table.insert(list, add)
                        end
                    else
                        table.insert(list, add)
                    end
                else
                    table.insert(list, add)
                end
            end
        end
    end
    table.sort(list, function(a, b)
        return (a.priority or a.buttonName.stringText) < (b.priority or b.buttonName.stringText)
    end)
    coPopulate = coroutine.create(populate)
    coroutine.resume(coPopulate, "creditLayout.gameCredit.list", list, true)
    --populate(listWidget, list)
end
local loadedScript = {}
function categorySelected()
    local list = "creditLayout.gameCredit.list"
    local selected = widget.getListSelected(list)

    if selected then
        local data = widget.getData(list.."."..selected)
        if data.optionList then
            if not data.action then data.action = "list" end
            widget.setText("subTitleLbl", "")
            widget.setVisible("default", false)
            widget.setVisible("btnList", false)
            if data.action == "list" then
                populateOption(data.paneName, data.optionList, data)
            elseif data.action == "layout" then
                local cfg = data.cfg
                widget.setVisible(tostring(cfg.layout), true)
                if cfg.scripts then
                    for _, scriptPath in ipairs(cfg.scripts) do 
                        if not loadedScript[scriptPath] then
                            loadedScript[scriptPath] = true
                            require (scriptPath)
                        end
                    end
                end
                if cfg.initFunc then
                    if _ENV[cfg.initFunc] then
                        _ENV[cfg.initFunc](cfg)
                    end
                end
            else

            end
        end
    end
end

function populateOption(paneName, optionList, data) --
    widget.setVisible("btnList", true)
    widget.setData("default", {tooltipText = "Change the selected pane of the current category to default"})
    widget.setVisible("default", true)
    currentPaneName = paneName

    local list = {}
    widget.setText("subTitleLbl", ArlmUI.localize("<arlmUI_Config_ListsubTitle>"))
    for _, cfg in ipairs(optionList or prevOptionList) do 
        if shouldAdd(cfg) then
            local add = {
                buttonName = {
                    type = "label",
                    stringText = cfg.shortDescription or cfg.name or ""
                },
                data = {
                    resetAfterSelection = (data or prevOptionData).resetAfterSelection,
                    tooltipText = cfg.description,
                    path = cfg.path
                }
            }
            table.insert(list, add)
        end
    end
    
    table.sort(list, function(a, b)
        return (a.priority or a.buttonName.stringText) < (b.priority or b.buttonName.stringText)
    end)
    coPopulate = coroutine.create(populate)
    coroutine.resume(coPopulate, "btnList.list", list, false, true)
    prevOptionList = optionList
    prevOptionData = data
    --{"name" : "Vanilla", "path" : "/userInterface/vanilla/mainBar/vanilla.config"}
    --populate(btnList.list, optionList)
end

function default()
    if widget.active("btnList") then
        local list = "btnList.list"
        local selected = widget.getListSelected(list)
        local data = widget.getData(list.."."..selected)

        local modCfg = ArlmUI.getConfig()
        local defaultPath
        for _, cfg in ipairs(modCfg.paneConfig[currentPaneName].option) do
            if cfg.name == modCfg.paneConfig[currentPaneName].default then
                defaultPath = cfg.path
                break
            end
        end
        if not defaultPath then sb.logError("[Arlmenarum UI] Couldn't Find Default Pane for %s!!!", currentPaneName) return end
        setReplacementPane(currentPaneName, defaultPath, data.resetAfterSelection)
        populateOption(currentPaneName)
    end
end

function listSelected()
    if skipAction then return end
    local list = "btnList.list"
    local selected = widget.getListSelected(list)

    if selected then
        local data = widget.getData(list.."."..selected)
        if data.path then
            setReplacementPane(currentPaneName, data.path, data.resetAfterSelection)
        end
    end
end

-- widget.addChild(widget, btnCfg, name)

function back()
    coPopulate = coroutine.create(function()
        if ArlmUI.getPane("EscapeDialog", "/d8Arlmenarum/interfaces/escapeDialog/escapeDialog.opener", true) == "/d8Arlmenarum/interfaces/escapeDialog/escapeDialog.opener" then
            local cfg = ArlmUI.getPane("EscapeDialog", "/d8Arlmenarum/interfaces/escapeDialog/escapeDialog.opener")
            cfg.initCreditToggle = widget.getChecked(config.getParameter("creditToggle", "creditToggle"))
            cfg.paneName = "EscapeDialog"
            player.interact("scriptPane", cfg)
        else
            ArlmUI.openPane("EscapeDialog", "/d8Arlmenarum/interfaces/escapeDialog/escapeDialog.opener")
        end
        
        
        util.wait(0.01)
        pane.dismiss()
    end) 
end

function textboxFinish()
    widget.blur("creditLayout.textbox")
end
function textboxUpdate()
    searchUpdateTimer = 0.25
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
        elseif string.find(widgetName, ".creditLayout.gameCredit.list.") then
            local index = string.gsub(widgetName, ".creditLayout.gameCredit.list.", "")
            index = string.gsub(index, ".background", "")
            index = string.gsub(index, ".buttonName", "")
            
            local data = widget.getData("creditLayout.gameCredit.list." .. index)
            if data then tooltipText = D8Tooltip:text(data.tooltipText) or data.tooltipText end
        elseif widget.getData(string.gsub(widgetName, "%.", "")) then
            local data = widget.getData(string.gsub(widgetName, "%.", ""))
            if data then tooltipText = D8Tooltip:text(data.tooltipText) or data.tooltipText end
        end
    end

    return tooltipText
end

function shouldAdd(cfg)
    if not cfg.require then return true end
    local name = cfg.shortDescription or cfg.name or ""
    local shouldAddResult = true
    for _, r in pairs(cfg.require) do 
        local rResult = requirement[r.command](table.unpack(r.args))
        --sb.logInfo("%s : %s = %s", name, r.command, rResult)
        if r.invert then
            return not rResult
        elseif not rResult then
            return false
        end
    end
    return shouldAddResult
end

-- Layout | Need More Work To Be Done
    function layout_checkbox(buttonName)
        local data = widget.getData(widgetName)
        if data then
            if data.callback then
                if _ENV[data.callback] then
                    _ENV[data.callback](widgetName)
                end
            end
        end
    end

    function layout_textboxEnter(widgetName)
        local data = widget.getData(widgetName)
        if data then
            if data.enterKey then
                if _ENV[data.enterKey] then
                    _ENV[data.enterKey](widgetName)
                end
            end
        end
    end

    function layout_textboxExit(widgetName)
        local data = widget.getData(widgetName)
        if data then
            if data.escapeKey then
                if _ENV[data.escapeKey] then
                    _ENV[data.escapeKey](widgetName)
                end
            end
        end
    end

    function layout_textboxUpdate(widgetName)
        local data = widget.getData(widgetName)
        if data then
            if data.callback then
                if _ENV[data.callback] then
                    _ENV[data.callback](widgetName)
                end
            end
        end
    end

    function layout_button(widgetName)
        local data = widget.getData(widgetName)
        if data then
            if data.callback then
                if _ENV[data.callback] then
                    _ENV[data.callback](widgetName)
                end
            end
        end
    end
--