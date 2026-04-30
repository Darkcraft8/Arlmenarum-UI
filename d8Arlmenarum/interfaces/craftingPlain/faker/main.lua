-- Lua Based Recreation of the Crafting Pane

--- NOT FINISHED | WORK IN PROGRESS DO NOT USE !!! ---
-- Required
	require "/scripts/vec2.lua"
	require "/scripts/poly.lua"
	require "/scripts/util.lua"

	require "/d8Arlmenarum/System/vanilla/util/interface/itemDescriptor.lua"
	require "/shared/darkcraft8/d8ToolTipUtil/tooltips.lua"
	require "/d8Arlmenarum/System/vanilla/util/interface/layout.lua"
	require "/d8Arlmenarum/System/vanilla/util/recipe.lua"
	require "/d8Arlmenarum/interfaces/craftingPlain/base.lua"
-- Locals
	local coRecipePrepare = nil
	local gui = {}
-- Vanilla
	itemListPath = "scrollArea.itemList"
	filters = {}
	recipes = {}
	selectedRecipes = nil
	requiresBlueprint = false
	filterHaveMaterials = false
	noCategories = false
	progress = {}
	--[[
		progress = {
			percent = 0,
			count = 0,
			duration = math.max(data.duration or 0.5, 0.025),
			input = data.input or {},
			currencyInput = data.currencyInput or {},
			matchInputParameters = data.matchInputParameters or false,
			output = data.output or {}
		}
	--]]
	craftingPane = {
		init = function()
			requiresBlueprint = config.getParameter("requiresBlueprint", false)
			widget.setVisible("currentRecipeIcon", false)

			if config.getParameter("gui.btnFilterHaveMaterials") then
				widget.setChecked("btnFilterHaveMaterials", root.getConfigurationPath("crafting.filterHaveMaterials"))
				filterHaveMaterials = widget.getChecked("btnFilterHaveMaterials")
			end

			if not (config.getParameter("updageMaterials", false) and pane.sourceEntity()) then
				widget.setVisible("btnUpgrade", false)
			end
			tbSpinCountExit()
			if prepareCrafting then -- alrmUI Stuff
				prepareRecipes(config.getParameter("recipes", nil), config.getParameter("filter", {}), config.getParameter("noCategoryFilters", false))
			else

			end
			local data = widget.getSelectedData("categories") or {}
			filters = data.filter or {}
			itemList()
		end,

		update = function(dt)
			updateRecipeList(dt)
			if progress.duration then
				if progress.count <= 0 then 
					progress = {}
					widget.setItemSlotProgress("currentRecipeIcon", 1)
					return
				end

				if progress.percent < 1 then progress.percent = progress.percent + (dt / progress.duration) widget.setItemSlotProgress("currentRecipeIcon", progress.percent) else
					local input, currencyInput = arlm_recipeFunc.inputDescriptor(progress.input, progress.currencyInput)
					consumeItems(input, currencyInput, progress.matchInputParameters)
					player.giveItem(progress.output)

					if progress.count > 1 then 
						progress.count = progress.count - 1
						spinCount.down()
					else
						progress = {}
						widget.setItemSlotProgress("currentRecipeIcon", 1)
						widget.setVisible("btnStopCraft", false)
						widget.setVisible("btnCraft", true)
					end
				end
			end
		end,

		uninit = function()
			widget.setItemSlotItem("currentRecipeIcon", nil)
			widget.setVisible("currentRecipeIcon", false)
			pcall(clearCraftDescription, "description")
		end
	}

	btnUpgrade = function(widgetName, data)
		sb.logInfo("btnUpgrade | %s, %s, %s, %s", a, b, c, d)
		consumeItems(data.input, data.currencyInput, data.matchInputParameters)
		world.sendEntityMessage(pane.sourceEntity(),"requestUpgrade")
		pane.dismiss()
	end
	
	local getSpinCount = function()
		local tbSpinCount = widget.getText("tbSpinCount")
		if not tbSpinCount then return 1 end
		tbSpinCount = string.gsub(tbSpinCount, "x", "")
		if tbSpinCount == "" then tbSpinCount = "0" end
		return tonumber(tbSpinCount)
	end
	spinCount = {
		up = function(widgetName)
			local number = getSpinCount()
			local max = 1
			local min = 0
			if curRecipe then
				max = arlm_recipeFunc.canCraft(curRecipe, nil, player.isAdmin())
				if max > 0 then
					min = 1
				end
			end
			number = math.max((number + 1) % (max + 1), min)
			widget.setText("tbSpinCount", "x"..number)
		end,

		down = function(widgetName)
			local number = getSpinCount()
			local min = 0
			if curRecipe then
				min = 1
			end
			number = number - 1
			if number < min then
				number = min
				if curRecipe then
					number = arlm_recipeFunc.canCraft(curRecipe, nil, player.isAdmin())
				end
			end
			widget.setText("tbSpinCount", "x"..number)
		end
	}
	tbSpinCountExit = function(widgetName)
		if not widget.getText("tbSpinCount") then 
			return
		end
		if not string.find(widget.getText("tbSpinCount") or "", "x") then
			widget.setText("tbSpinCount", "x" .. widget.getText("tbSpinCount"))
		end
		if curRecipe then
			local max = arlm_recipeFunc.canCraft(curRecipe, nil, player.isAdmin())
			--sb.logInfo("canCraft %s", max)
			if max > 0 then
				--sb.logInfo("getSpinCount %s", getSpinCount())
				if getSpinCount() <= 0 then
					widget.setText("tbSpinCount", "x" .. 1)
				elseif getSpinCount() > max then
					widget.setText("tbSpinCount", "x" .. max)
				end
			else
				widget.setText("tbSpinCount", "x0")
			end
		else
			widget.setText("tbSpinCount", "x0")
		end
		widget.blur("tbSpinCount")
	end
	tbSpinCount = function(widgetName) end

	btnCraft = function(widgetName, data)
		local data = recipeCfg[data.id] or {}
		progress = {
			percent = 0,
			count = getSpinCount(),
			duration = math.max(data.duration or 0.5, 0.025),
			input = data.input or {},
			currencyInput = data.currencyInput or {},
			matchInputParameters = data.matchInputParameters or false,
			output = data.output or {}
		}
		widget.setItemSlotProgress("currentRecipeIcon", 1)
		widget.setVisible("btnStopCraft", true)
		widget.setVisible("btnCraft", false)
	end

	btnStopCraft = function(widgetName, data)
		progress = {}
		widget.setItemSlotProgress("currentRecipeIcon", 1)
		widget.setVisible("btnStopCraft", false)
		widget.setVisible("btnCraft", true)
	end

	btnFilterHaveMaterials = function(widgetName)
		filterHaveMaterials = widget.getChecked("btnFilterHaveMaterials")
		root.setConfigurationPath("crafting.filterHaveMaterials", filterHaveMaterials)
		
		if filterHaveMaterials then
			local canCraft = arlm_recipeFunc.canCraftRecipes(recipes or {}, true, player.isAdmin()) or {}
			local hiddenList = {}
			for i, b in pairs(canCraft or {}) do table.insert(hiddenList, (b == 0) or false) end
			layout:resize(itemListPath, hiddenList, widgetList, true)
		end
		updateRecipeList(script.updateDt(), true)
	end

	itemList = function(widgetName)
		local selected = widget.getListSelected(itemListPath)
		local reset = function()	
			widget.setItemSlotItem("currentRecipeIcon", nil)
			widget.setVisible("currentRecipeIcon", false)
			pcall(clearCraftDescription, "description")
			curRecipe = nil
			widget.setData("btnCraft", {})
			widget.setButtonEnabled("btnCraft", false)

			widget.setButtonEnabled("spinCount.up", false)
			widget.setButtonEnabled("spinCount.down", false)
		end
		if selected then
			reset()
			local data = recipeCfg[selected] or {}
			local itemDescriptor = data.output
			if itemDescriptor then
				pcall(populateCraftDescription, "description", itemDescriptor)
				widget.setItemSlotItem("currentRecipeIcon", itemDescriptor)
				widget.setVisible("currentRecipeIcon", true)
				curRecipe = copy(data)
				-- craft btn stuff
					local _data = copy(data)
					_data.output = nil
					_data.calculateTotal = true
					_data.id = selected
					widget.setData("btnCraft", _data)
					widget.setData("btnStopCraft", _data)
					
					local text = gui.btnCraft.caption
					if itemDescriptor.count > 1 then
						local count = getSpinCount()
						widget.setText("btnCraft", text .. string.format(" x%s", curRecipe.output.count * count))
					else
						widget.setText("btnCraft", text)
					end
				--
				-- enabling button when able to craft
					local count = arlm_recipeFunc.canCraft(curRecipe, nil, player.isAdmin())
					if count > 0 then
						widget.setButtonEnabled("btnCraft", true)
						widget.setButtonEnabled("spinCount.up", true)
						widget.setButtonEnabled("spinCount.down", true)
					end
				--
				tbSpinCountExit()
			else reset() end
		else reset() end
	end

	categories = function(index, data)
		filters = data.filter or {}
		updateRecipeList(script.updateDt(), true)
	end

	rarities = function(a, b, c, d)
		sb.logInfo("rarities | %s, %s, %s, %s", a, b, c, d)
	end

	filter = function(a, b, c, d)
		sb.logInfo("filter | %s, %s, %s, %s", a, b, c, d)
	end

	close = function()
		pane.dismiss()
	end

-- Event
	init = function()
		gui = config.getParameter("gui")
		D8Tooltip:init()
		craftingPane.init()
	end
	
	displayed = function()

	end
	
	update = function(dt)
		craftingPane.update(dt)
		if coRecipePrepare then
			local s, r
			if (coroutine.status(coRecipePrepare) ~= "dead") then
				s, r = coroutine.resume(coRecipePrepare)
				if type(r) == "boolean" then
					if type(s) == "string" then sb.logInfo("status : %s", s) end
				else
					recipes = r
					populateList()
				end
			end
		end
		if curRecipe then
			local text = gui.btnCraft.caption
			if curRecipe.output.count > 1 then
				local count = getSpinCount()
				widget.setText("btnCraft", text .. string.format(" x%s", curRecipe.output.count * count))
			end
		end
	end
	
	dismissed = function()

	end
	
	uninit = function()
		craftingPane.uninit()
	end

-- Custom
	recipeCfg = {}
	consumeItems = function(input, currencyInput, matchInputParameters)
		for i, item in pairs(input or {}) do 
			player.consumeItem(item, true, matchInputParameters)
		end
		for currency, count in pairs(currencyInput or {}) do 
			player.consumeCurrency(currency, count)
		end
	end

	prepareRecipes = function(recipes, filters, noCategoryFilters)
		prepareCrafting()
		coRecipePrepare = coroutine.create(filterRecipes)
		table.sort(recipeList, function(a, b)
			local _aJson = a
			local _bJson = b
			if type(_aJson) == "string" then _aJson = root.assetJson(_aJson) end
			if type(_bJson) == "string" then _bJson = root.assetJson(_bJson) end

			local _a = arlm_recipeFunc.configParameter(_aJson.output, "shortdescription")
			local _b = arlm_recipeFunc.configParameter(_bJson.output, "shortdescription")

			local pattern = "%b^;"
			while string.find(_a, pattern) do 
				_a = string.gsub(_a, pattern, "")
			end
			while string.find(_b, pattern) do 
				_b = string.gsub(_b, pattern, "")
			end

			return _a < _b
		end)
		local r, e = coroutine.resume(coRecipePrepare, recipes or recipeList or {}, filters or {}, noCategoryFilters or false)
		--sb.logInfo("recipes : %s, filters : %s, noCategoryFilters : %s", recipes, filters, noCategoryFilters)
		if type(r) == "table" then recipes = r end
		populateList()
	end

	recipeUpTimer = 0
	updateRecipeList = function(dt, force)
		if (recipeUpTimer > 0) and (not force) then recipeUpTimer = recipeUpTimer - dt return else recipeUpTimer = 0.25 end
		local canCraft = arlm_recipeFunc.canCraftRecipes(recipes or {}, true, player.isAdmin()) or {}
		if not (canCraft and widgetList) then return end
		for i, path in pairs(widgetList or {}) do
			widget.setVisible(path..".notcraftableoverlay", (canCraft[i] == 0) or false)
			widget.setVisible(path..".newIcon", false)
		end
			
		local hiddenList = {}
		for i, b in pairs(recipes or {}) do
			-- has material
			local hasMaterial = true
			if filterHaveMaterials then 
				hasMaterial = (canCraft[i] >= 1) or false
				if (recipes[i].input == {}) and (recipes[i].currencyInput == {}) then hasMaterial = true end
			end
			-- know recipe
			local knowRecipe = true
			knowRecipe = player.blueprintKnown(b.output)
			if (not requiresBlueprint) then knowRecipe = true end
			
			-- any filter in group is present
			local inCategories = true
			if (#filters > 0) or noCategories then
				local hide = true
				for _, group in pairs(b.groups or {"_meta_nullA"}) do
					for _, group2 in pairs(filters or {"_meta_nullB"}) do
						if group == group2 then 
							hide = false
							break
						end
					end
					if not hide then break end
				end
				if hide then
					inCategories = false
				end
			end
			hiddenList[widgetList[i]] = not (hasMaterial and knowRecipe and inCategories)
	   end
	   layout:resize(itemListPath, hiddenList, widgetList, true)
	end

	populateList = function()
		widget.clearListItems(itemListPath)
		widgetList = {}
		recipeCfg = {}
		for i, recipe in pairs(recipes or {}) do 
			local id = widget.addListItem(itemListPath)
			local path = itemListPath .. "." .. id
			local input, currencyInput = arlm_recipeFunc.inputDescriptor(recipe.input, recipe.currencyInputs)

			local shortdesc = arlm_recipeFunc.configParameter(recipe.output, "shortdescription")
			if recipe.output.count > 1 then
				shortdesc = shortdesc .. string.format(" (x%s)", recipe.output.count)
			end
			widget.setText(path..".itemName", shortdesc)

			local price = currencyInput.money or 0
			if price > 0 then
				widget.setText(path..".priceLabel", price)
			else
				widget.setVisible(path..".priceLabel", false)
				widget.setVisible(path..".moneyIcon", false)
			end

			widget.setItemSlotItem(path..".itemIcon", recipe.output)
			recipeCfg[id] = {
				input = input, 
				currencyInput = currencyInput,
				output = recipe.output,
				matchInputParameters = recipe.matchInputParameters,
				duration = recipe.duration
			}
			widget.setData(path, {index = id})
			table.insert(widgetList, path)
		end
		layout:reset(itemListPath)
	end
	-- tooltip
		local removes = {
			"^%.",
			".base",
			".icon",
			".buttonName",
			".background",
			".itemName",
			".itemIcon",
			".newIcon",
			".moneyIcon",
			".priceLabel",
			".notcraftableoverlay"
		}
		local lastTooltipFrom = ""
		local lastData = {}
		function createTooltip(mousePosition)
			local widgetName = widget.getChildAt(mousePosition)
			local tooltip
			--sb.setLogMap("2|createTooltip", "cursorPos %s, %s", mousePosition, vec2.mul(input.mousePosition(), 1 / interface.scale()))
			if widgetName then
				local data = nil
				local index = copy(widgetName)
				for _, remove in ipairs(removes) do 
					index = string.gsub(index, remove, "")
				end
				if lastTooltipFrom ~= index then
					D8Tooltip:scriptTipClosed()
					data = recipeCfg[index] or recipeCfg[(widget.getData(index) or {}).index] or widget.getData(index)
				else
					data = lastData
				end
				if data then 
					--sb.logInfo("index %s, data %s", index, data)
					--local recipe = (itemRecipeList[data.identifier] or {})
					if data.input then
						local input, currencyInput = arlm_recipeFunc.inputDescriptor(data.input, data.currencyInput)
						if data.calculateTotal then
							local count = math.max(getSpinCount(), 1)
							local _input = {}
							local _currencyInput = {}
							for a, b in pairs(input or {}) do
								if input[a] then
									_input[a] = b
									_input[a].count = input[a].count * count
								end
							end
							for a, b in pairs(currencyInput or {}) do
								if currencyInput[a] then
									_currencyInput[a] = b * count
								end
							end
							input, currencyInput = _input, _currencyInput
						end
						tooltip = D8Tooltip:itemList({
							input = input,
							currencyInputs = currencyInput
						}, {
							mimicRecipeTooltip = true,
							matchInputParameters = data.matchInputParameters
						})
					elseif data.tooltipText then 
						tooltip = D8Tooltip:text(data.tooltipText) or data.tooltipText
					end
					if not data.input then D8Tooltip:scriptTipClosed() end
					player.setProperty("d8TooltipUtilCursorPos", mousePosition)
				else
					D8Tooltip:scriptTipClosed()
				end
				lastTooltipFrom = index
				lastData = data
			end
			if not widgetName then D8Tooltip:scriptTipClosed() end

			return tooltip
		end
	--