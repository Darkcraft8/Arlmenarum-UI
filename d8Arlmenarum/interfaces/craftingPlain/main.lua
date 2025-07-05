require "/d8Arlmenarum/interfaces/config.lua"
craftingStationDatabase = {}
recipeList = {}
inventoryChanged = false
function prepareCrafting()
    craftingStationDatabase = root.assetJson("/d8Arlmenarum/interfaces/craftingPlain/vanillaStyle/craftingStationDatabase.json")
    recipeList = root.assetsByExtension("recipe")
end

function filter(recipes, filters)
    local recipeList = {}
    if type(filters) == "string" then filters = {filters} end
    for _, recipe in ipairs(recipes) do -- Taken and modified from my recipeHandler in Arlmenarum System
        if type(recipe) == "string" then recipe = root.assetJson(recipe) end
        local add = false
        for _, filter in ipairs(filters or {}) do
            if string.find(sb.printJson(recipe.groups), filter) then add = true break end
        end
        
        if add then 
            --sb.logInfo("%s, %s, %s", sb.printJson(recipe.output), sb.printJson(recipe.groups), sb.printJson(filters))
            table.insert(recipeList, recipe)
        end
    end

    return recipeList
end
local inventoryTimer = 10
local lastInventory = ""
function update(dt)
    --[[ -- need to find a better way
        sb.setLogMap("Inv", "changed %s, timer %s", inventoryChanged, inventoryTimer)
        if (inventoryTimer or 0) > 0 then
            inventoryTimer = inventoryTimer - dt
            inventoryChanged = false
        else
            inventoryTimer = 10
            local curInv = sb.printJson(player.save().inventory.itemBags or {})
            if curInv ~= lastInventory then
                inventoryChanged = true
                lastInventory = curInv
            end
        end
    ]]
end
-- itemDescriptor

    --[[ Todo
        make the wearables (head, chest, legs, back ect) use their player/npc entity sprite like in vanilla instead of the item icon
    ]]

    local itemDescriptorType = {}
    function populateCraftDescription(layoutWidget, itemDescriptor)
        widget.removeAllChildren(layoutWidget, widgetName)
        local itemCfg = itemDescriptor
        if not itemDescriptor.config then
            itemCfg = root.itemConfig(itemDescriptor)
        end
        local configParameters = function(paramName)
            return (itemCfg.parameters or {})[paramName] or itemCfg.config[paramName]
        end

        local tooltipKind = configParameters("descriptorKind") or configParameters("tooltipKind")
        if not tooltipKind then tooltipKind = "base" end
        local path = ""
        if not string.find(tooltipKind, "/") then
            path = string.format("/interface/itemdescriptions/%s.itemdescription", tooltipKind)
        else
            path = tooltipKind
        end
        local cfg = root.assetJson(path)
        for widgetName, widgetCfg in pairs(cfg or {}) do 
            widget.addChild(layoutWidget, widgetCfg, widgetName)
            local widgetPath = layoutWidget.."."..widgetName
            if itemDescriptorType[widgetName] then
                itemDescriptorType[widgetName](widgetPath, itemDescriptor, widgetCfg)
                local tooltipFields = configParameters("tooltipFields") or {}
                
                if string.find(widgetName, "Label") then
                    if tooltipFields[widgetName] then
                        widget.setText(widgetPath, tooltipFields[widgetName])
                    end
                elseif string.find(widgetName, "Image") then
                    if tooltipFields[widgetName] then
                        local image = tooltipFields[widgetName]
                        if type(image) == "string" then
                            if not string.find(image, "/") then
                                image = descriptor.directory.. image
                            end
                            widget.setImage(widgetPath, image)
                        else
                            for imageIndex, imageCfg in ipairs(image) do  
                                local newImage = copy(widgetCfg)
                                newImage.position = {0, 0}
                                newImage.file = imageCfg.image
                                if not string.find(newImage.file, "/") then
                                    newImage.file = descriptor.directory.. newImage.file
                                end
                                widget.addChild(widgetPath, newImage, "image"..imageIndex)
                                if imageCfg.rotation then widget.setImageRotation(widgetPath..".image"..imageIndex, imageCfg.rotation or 0) end
                            end
                        end
                    end
                end
            end
        end
    end

    -- widget
        function itemDescriptorType.statusList(widgetPath, descriptor)
            local configParameters = function(paramName)
                return (descriptor.parameters or {})[paramName] or descriptor.config[paramName]
            end
            local leveledStatusEffects = configParameters("leveledStatusEffects")
            for _, statusEffect in ipairs(leveledStatusEffects or {}) do 
                local id = widget.addListItem(widgetPath)
                local path = widgetPath.."."..id 
                local level = configParameters("level")

                local image = "/interface/stats/" .. statusEffect.stat .. ".png"
                local input = statusEffect.baseMultiplier or statusEffect.amount
                local statusLabel = root.evalFunction(statusEffect.levelFunction, level)
                if statusEffect.baseMultiplier then statusLabel = tostring( (statusEffect.baseMultiplier) * 100) .. "%" end
                if statusEffect.effectiveMultiplier then statusLabel = tostring(((statusEffect.effectiveMultiplier)) * statusLabel) .. "%" end
                if statusEffect.amount then statusLabel = statusLabel * (statusEffect.amount or 1) end
                widget.setText(path..".statusLabel", tostring(statusLabel)) 
                widget.setImage(path..".statusImage", image)
            end
        end

        function itemDescriptorType.title(path, descriptor)
            local configParameters = function(paramName)
                return (descriptor.parameters or {})[paramName] or descriptor.config[paramName]
            end
            widget.setText(path, configParameters("shortdescription") or "")
        end

        function itemDescriptorType.subTitle(path, descriptor)
            local configParameters = function(paramName)
                return (descriptor.parameters or {})[paramName] or descriptor.config[paramName]
            end
            local category = root.assetJson("/items/categories.config")["labels"]
            local tooltipFields = configParameters("tooltipFields") or {}
            widget.setText(path, tooltipFields.subTitle or category[configParameters("category")] or configParameters("category") or "")
        end

        function itemDescriptorType.titleIcon(path, descriptor)
            widget.setItemSlotItem(path, descriptor)
        end

        function itemDescriptorType.priceLabel(path, descriptor)
            local configParameters = function(paramName)
                return (descriptor.parameters or {})[paramName] or descriptor.config[paramName]
            end
            widget.setText(path, configParameters("price") or 0)
        end

        function itemDescriptorType.descriptionLabel(path, descriptor)
            local configParameters = function(paramName)
                return (descriptor.parameters or {})[paramName] or descriptor.config[paramName]
            end
            widget.setText(path, configParameters("description") or "")
        end

        local rarityLabel = {
            common = "Common",
            uncommon = "Uncommon",
            rare = "Rare",
            legendary = "Legendary",
            essential = "Essential"
        }
        function itemDescriptorType.rarityLabel(path, descriptor)
            local configParameters = function(paramName)
                return (descriptor.parameters or {})[paramName] or descriptor.config[paramName]
            end
            
            widget.setText(path, rarityLabel[string.lower(configParameters("rarity"))] or "")
        end

        function itemDescriptorType.objectImage(path, descriptor, widgetCfg)
            local configParameters = function(paramName)
                return (descriptor.parameters or {})[paramName] or descriptor.config[paramName]
            end
            local image = configParameters("inventoryIcon")
            if type(image) == "string" then
                if not string.find(image, "/") then
                    image = descriptor.directory.. image
                end
                widget.setImage(path, image)
            else
                for imageIndex, imageCfg in ipairs(image or {}) do  
                    local newImage = copy(widgetCfg)
                    newImage.position = {0, 0}
                    newImage.file = imageCfg.image
                    if not string.find(newImage.file, "/") then
                        newImage.file = descriptor.directory.. newImage.file
                    end
                    widget.addChild(path, newImage, "image"..imageIndex)
                    if imageCfg.rotation then widget.setImageRotation(path..".image"..imageIndex, imageCfg.rotation or 0) end
                end
            end
        end

        function itemDescriptorType.largeImage(path, descriptor)
            local configParameters = function(paramName)
                return (descriptor.parameters or {})[paramName] or descriptor.config[paramName]
            end
            local image = configParameters("largeImage")
            if not string.find(image, "/") then
                image = descriptor.directory.. image
            end
            widget.setImage(path, image)
        end

        function itemDescriptorType.b(path, descriptor)

        end

    --

--