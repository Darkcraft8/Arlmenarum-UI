local default = {
    playerProperty = {
        paneHandler = {
            postInitDone = false,
            openScriptPane = {},
            shouldOpen = {},
            dismissScriptPane = {}
        },
        timer = 0
    },
    recipe = {}
}
shared = shared or {}
shared.ArlmUI = shared.ArlmUI or default
-- has access to world
function init() -- on server entering
    --sb.logInfo("universe client init") sb.logInfo("shared.ArlmUI %s", sb.printJson(shared.ArlmUI, 1))
    if not shared.ArlmUI then sb.logWarn('[Arlmenarum | UI] xStarbound "Patch Lua Smuggling" meaning that the anti-desynch approach used by ArlmUi cannot be used and as such a legacy support is enabled.') end
    shared = shared or {}
    shared.ArlmUI = shared.ArlmUI or default
    if root then shared.ArlmUI.recipe = root.assetJson("/d8Arlmenarum/System/oSB/data/recipeList.config") else
        sb.logWarn("root funcTable inavailable inside universeClient Script!!!")
    end
    
    sb.logInfo("ArlmUI Session Initialised")
end

function uninit() -- on server exit
    --sb.logInfo("universe client uninit") sb.logInfo("shared.ArlmUI %s", sb.printJson(shared.ArlmUI, 1))
    shared.ArlmUI = default
    sb.logInfo("ArlmUI Session Reseted")
end