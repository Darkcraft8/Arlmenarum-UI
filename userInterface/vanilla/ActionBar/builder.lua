require "/scripts/rect.lua"
require "/scripts/poly.lua"

local vanillaPath = "/interface/windowconfig/actionbar.config"
local paneCfg = {}
function init()
    local vanillaCfg = root.assetJson(vanillaPath)
    paneCfg = {
        actionBarSelectOffset = vanillaCfg.actionBarSelectOffset,
        countMidAnchor = vanillaCfg.countMidAnchor,
        linkCursor = vanillaCfg.linkCursor,
        sounds = vanillaCfg.sounds,
        gui = vanillaCfg.paneLayout,
        paneLayer = "hud",
        scripts = {"/userInterface/vanilla/ActionBar/main.lua"},
    }
    prepareCallbacks()
    --paneCfg.gui.panefeature.anchor = "CenterBottom"
    paneCfg.gui.panefeature.offset = {0, -30}
    paneCfg.gui.panefeature.mouseTransparent = true
    player.interact("scriptPane", paneCfg)
    pane.dismiss()
end

function prepareCallbacks()
    local addedCallback = {}
    paneCfg.scriptWidgetCallbacks = {}

    for name, cfg in pairs(paneCfg.gui or {}) do
        if (cfg.type == "itemslot" or cfg.type == "button") then
            if cfg.type == "itemslot" then
                if not cfg.callback then
                    paneCfg.gui[name]["callback"] = "customBarL"
                end
                paneCfg.gui[name]["showCount"] = false
                paneCfg.gui[name .. "CountPosition"] = {
                    type = "label",
                    position = vec2.add(paneCfg.gui[name].position, paneCfg.countMidAnchor),
                    hAnchor = "mid",
                    visible = false,
                    zlevel = 3
                }
            end
            if not addedCallback[cfg.callback or name] then
                table.insert(paneCfg.scriptWidgetCallbacks, cfg.callback or name)
                addedCallback[cfg.callback or name] = true
            end

            if cfg.rightClickCallback then
                if not addedCallback[cfg.rightClickCallback] then
                    table.insert(paneCfg.scriptWidgetCallbacks, cfg.rightClickCallback)
                    addedCallback[cfg.rightClickCallback] = true
                end
            elseif cfg.type == "itemslot" then
                paneCfg.gui[name]["rightClickCallback"] = "customBarR"
                if not addedCallback["customBarR"] then
                    table.insert(paneCfg.scriptWidgetCallbacks, "customBarR")
                    addedCallback["customBarR"] = true
                end
            end
        end
    end
end