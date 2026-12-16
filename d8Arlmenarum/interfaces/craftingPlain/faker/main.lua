-- Lua Based Recreation of the Crafting Pane
--[[ Quality of Life Features
 - the spinner can go up to 9999 even when the players don't have enough materials because...
 - the crafting btn has been update to show how many ingredient will be used in total and the total output of item
	it will disable itself if the players don't have enough ingredient
 - crafting progress is no longer stopped when looking at other recipes
]]

--- NOT FINISHED | WORK IN PROGRESS Here Be Dragons!!! ---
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
			
			local data = widget.getSelectedData("categories") or {}
			filters = data.filter or {}
		end,

		update = function(dt)
			updateRecipeList(dt)
			if progress.duration then
				if progress.count <= 0 then 
					progress = {}
					widget.setItemSlotProgress("currentRecipeIcon", 1)
					if selectedItemDescriptor then
						widget.setItemSlotItem("currentRecipeIcon", selectedItemDescriptor)
						selectedItemDescriptor = nil
					end
					return
				end

				if progress.percent < 1 then progress.percent = progress.percent + (dt / progress.duration) widget.setItemSlotProgress("currentRecipeIcon", progress.percent) else
					local input, currencyInput = arlm_recipeFunc.inputDescriptor(progress.input, progress.currencyInput)
					consumeItems(input, currencyInput, progress.matchInputParameters)
					player.giveItem(progress.output)

					if progress.count > 1 then 
						progress.count = progress.count - 1
						progress.percent = 0
						spinCount.down()
					else
						btnStopCraft()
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
			number = (number + 1) % 10000
			--[[
				if curRecipe then
					max = arlm_recipeFunc.canCraft(curRecipe, nil, player.isAdmin())
					if max > 0 then
						min = 1
					end
				end
				number = math.max((number + 1) % (max + 1), min)
			--]]
			widget.setText("tbSpinCount", "x"..number)
			tbSpinCountUpdate(widgetName)
		end,

		down = function(widgetName)
			local number = getSpinCount()
			local min = 0
			if curRecipe then
				min = 1
			end
			number = number - 1
			--[[
				if number < min then
					number = min
					if curRecipe then
						number = arlm_recipeFunc.canCraft(curRecipe, nil, player.isAdmin())
					end
				end
			]]
			if number < 1 then
				number = 9999
			end
			widget.setText("tbSpinCount", "x"..number)
			tbSpinCountUpdate(widgetName)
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
			--local max = arlm_recipeFunc.canCraft(curRecipe, nil, player.isAdmin())
			--sb.logInfo("canCraft %s", max)
			tbSpinCountUpdate(widgetName)
			--[[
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
			--]]
		else
			widget.setText("tbSpinCount", "x0")
		end
		widget.blur("tbSpinCount")
	end
	tbSpinCount = function(widgetName) end
	tbSpinCountUpdate = function(widgetName)
		local max = 0
		if curRecipe then max = arlm_recipeFunc.canCraft(curRecipe, nil, player.isAdmin()) end
		widget.setButtonEnabled("btnCraft", true)
		if getSpinCount() <= 0 then
			widget.setText("tbSpinCount", "x" .. 1)
		end
		if getSpinCount() > 9999 then
			widget.setText("tbSpinCount", "x" .. 1)
		end
		if getSpinCount() > max then
			widget.setButtonEnabled("btnCraft", false)
		end
		if max <= 0 then
			widget.setButtonEnabled("btnCraft", false)
		end
		return max
	end

	btnCraft = function(widgetName, data)
		local max = tbSpinCountUpdate()
		local count = getSpinCount()
		if (count > max) or (max <= 0) then return end
		local data = recipeCfg[data.id] or {}
		progress = {
			percent = 0,
			count = count,
			duration = math.max(data.duration or 0.5, 0.025),
			input = data.input or {},
			currencyInput = data.currencyInput or {},
			matchInputParameters = data.matchInputParameters or false,
			output = data.output or {}
		}
		widget.setItemSlotProgress("currentRecipeIcon", 1)
		widget.setVisible("btnStopCraft", true)
		widget.setVisible("btnCraft", false)
		
		widget.setButtonEnabled("spinCount.up", false)
		widget.setButtonEnabled("spinCount.down", false)
	end

	btnStopCraft = function(widgetName, data)
		progress = {}
		widget.setItemSlotProgress("currentRecipeIcon", 1)
		widget.setVisible("btnStopCraft", false)
		widget.setVisible("btnCraft", true)

		widget.setButtonEnabled("spinCount.up", true)
		widget.setButtonEnabled("spinCount.down", true)
		
		if selectedItemDescriptor then
			widget.setItemSlotItem("currentRecipeIcon", selectedItemDescriptor)
			selectedItemDescriptor = nil
		end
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
			if not progress.duration then
				widget.setItemSlotItem("currentRecipeIcon", nil)
				widget.setVisible("currentRecipeIcon", false)

				widget.setButtonEnabled("spinCount.up", true)
				widget.setButtonEnabled("spinCount.down", true)
			end
			pcall(clearCraftDescription, "description")
			curRecipe = nil
			widget.setData("btnCraft", {})
			widget.setButtonEnabled("btnCraft", false)
		end
		if selected then
			reset()
			local data = recipeCfg[selected] or {}
			local itemDescriptor = data.output
			if itemDescriptor then
				pcall(populateCraftDescription, "description", itemDescriptor)
				if not progress.duration then widget.setItemSlotItem("currentRecipeIcon", itemDescriptor) else selectedItemDescriptor = itemDescriptor end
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
						if not progress.duration then
							widget.setButtonEnabled("spinCount.up", true)
							widget.setButtonEnabled("spinCount.down", true)
						end
					end
				--
				tbSpinCountExit()
			else reset() end
		else reset() end
	end

	categories = function(index, data)
		filters = data.filter or {}
		if not widget.getSelectedData("categories") then filters = {} end
		updateRecipeList(script.updateDt(), true)
	end

	rarities = function(index, data)
		sb.logInfo("index %s, data %s", index, data)
		searchedRarity = data.rarity
	end

	filter = function(widgetName)
		searchedName = widget.getText(widgetName)
		if searchedName == "" then searchedName = nil end
	end
	filterExit = function(widgetName) widget.blur(widgetName) end

	close = function()
		pane.dismiss()
	end

-- Event
	init = function()
		sb.setLogMap("Lua Crafting Pane | State", "Init")
		state = "init"
		gui = config.getParameter("gui")
		D8Tooltip:init()
		craftingPane.init()
		widget.setVisible(itemListPath, false)
		
	end
	
	displayed = function()

	end
	update = function(dt)
		sb.setLogMap("Lua Crafting Pane | State", "%s", state)
		
		if states[state] then states[state](dt) else state = "init" end
	end
	
	dismissed = function()

	end
	
	uninit = function()
		craftingPane.uninit()
	end

-- Custom
	states = {}
	states.init = function(dt)
		if prepareCrafting then -- alrmUI Crafrting Func
			prepareRecipes(config.getParameter("recipes", nil), config.getParameter("filter", {}), config.getParameter("noCategoryFilters", false))
		else
			--Todo
		end 
	end
	states.prepareRecipes = function(dt)
		local s, r
		if (coroutine.status(coRecipePrepare) ~= "dead") then
			s, r = coroutine.resume(coRecipePrepare)
			if type(r) == "boolean" then
				if type(s) == "string" then sb.logInfo("status : %s", s) end
			else
				recipes = r
				local text = config.getParameter("populatingListLbl", "POPULATING LIST PLS WAIT")
				if type(text) ~= "string" then 
					sb.logInfo("populatingListLbl error : %s", text)
					widget.setText("prepareRecipes_lbl", "POPULATING LIST PLS WAIT")
				else
					widget.setText("prepareRecipes_lbl", text)
				end
				populateList()
			end
		end
	end
	states.populateList = function(dt)
		local s, r
		if coRecipeSort then
			if (coroutine.status(coRecipeSort) ~= "dead") then
				s, r = coroutine.resume(coRecipeSort)
				return
			end
		end
		if (coroutine.status(populateListCo) ~= "dead") then
			s, r = coroutine.resume(populateListCo)
			if type(r) == "boolean" then
				if type(s) == "string" then sb.logInfo("status : %s", s) end
			end
		else
			state = "ready"
			pane.removeWidget("prepareRecipes_lbl")
			itemList()
		end
	end
	states.ready = function(dt)
		craftingPane.update(dt)
		if curRecipe then
			local text = gui.btnCraft.caption
			if curRecipe.output.count > 1 then
				local count = getSpinCount()
				widget.setText("btnCraft", text .. string.format(" x%s", curRecipe.output.count * count))
			end
		end
	end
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
		local text = config.getParameter("preparingRecipeLbl", "PREPARING RECIPES PLS WAIT")
		if type(text) ~= "string" then 
			sb.logInfo("preparingRecipeLbl error : %s", text)
			text = "PREPARING RECIPES PLS WAIT"
		end
		local lblWidget = {
            type = "label",
            position = {100, 10},
            hAnchor = "mid",
            vAnchor = "mid",
			value = text,
            zlevel = 1
        }
		local pos = widget.getPosition("scrollArea")
		local size = vec2.mul(widget.getSize("scrollArea"), 0.5)
		lblWidget.position = vec2.add(pos, size)
        pane.addWidget(lblWidget, "prepareRecipes_lbl")
		--[[ checking for itemName in recipes table -- seem to be slower than just filtering the whole recipe database
		local itemRecipes = root.assetJson("/d8Arlmenarum/System/oSB/data/recipeList.config:byItem")
		local outRecipes = {}
		for i, n in pairs(recipes or recipeList or {}) do 
			if type(n) == "string" then
				if string.find(n, "/") then
					table.insert(outRecipes, n)
				else
					for _, p in pairs(itemRecipes[n] or {}) do 
						table.insert(outRecipes, p)
					end
				end
			else
				table.insert(outRecipes, n)
			end
		end
		--]]
		local r, e = coroutine.resume(coRecipePrepare, outRecipes or recipes or recipeList, filters or {}, noCategoryFilters or false)
		--sb.logInfo("recipes : %s, filters : %s, noCategoryFilters : %s", outRecipes, filters, noCategoryFilters)
		if type(r) == "table" then recipes = r populateList() end
		state = "prepareRecipes"
	end

	recipeUpTimer = 0.25
	recipeUpTime = 0
	recipeMaxProcessPerTick = 100
	updateRecipeList = function(dt, force)
		if (recipeUpTime > 0) and (not force) then recipeUpTime = recipeUpTime - dt return end

		if not updRecipeListCo then
			updRecipeListCo = coroutine.create(function()
				local canCraft = arlm_recipeFunc.canCraftRecipes(recipeCfg or {}, true, player.isAdmin()) or {}
				if not (canCraft and widgetList) then return end
				local processPerTick = 0
				for i, b in pairs(recipeCfg or {}) do
					widget.setVisible(b.path..".notcraftableoverlay", (canCraft[i] == 0) or false)
					widget.setVisible(b.path..".newIcon", false)
					processPerTick = processPerTick + 1
					if processPerTick > recipeMaxProcessPerTick then
						coroutine.yield()
						processPerTick = 0
					end
				end
				processPerTick = 0
				local hiddenList = {}
				for i, b in pairs(recipeCfg or {}) do
					-- has material
					--sb.logInfo("%s", b.path)
					local hasMaterial = true
					if filterHaveMaterials then 
						hasMaterial = (canCraft[i] >= 1) or false
						if (b.input == {}) and (b.currencyInput == {}) then hasMaterial = true end
					end
					-- know recipe
					local knowRecipe = true
					knowRecipe = player.blueprintKnown(b.output)
					if (not requiresBlueprint) or player.isAdmin() then knowRecipe = true end
					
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

					local hasRarity = true
					if searchedRarity then 
						local hide = true
						for _, rarity in pairs(searchedRarity or {}) do
							if string.lower(rarity) == string.lower(b.rarity) then 
								hide = false
								break
							end
						end
						if hide then
							hasRarity = false
						end
					end
					local nameFound = true
					if searchedName then
						nameFound = (string.find(string.lower(b.identifier), string.lower(searchedName)) or string.find(string.lower(b.shortdescription), string.lower(searchedName)))
					end
					hiddenList[b.path] = not (hasMaterial and knowRecipe and inCategories and hasRarity and nameFound)
					
					processPerTick = processPerTick + 1
					if processPerTick > recipeMaxProcessPerTick then
						coroutine.yield()
						processPerTick = 0
					end
				end
				layout:resize(itemListPath, hiddenList, widgetList, true)
				widget.setVisible(itemListPath, true)
				updRecipeListCo = nil
				recipeUpTime = copy(recipeUpTimer)
			end)
		else
			if coroutine.status(updRecipeListCo) ~= "dead" then
				local r, m = coroutine.resume(updRecipeListCo)
			end
		end
	end

	-- Custom Recipe Sorter goes : Rarity > Category > Value > Name
	rarityPriority = { -- it the order of addition to the table
		common = 0,
		uncommon = 1,
		rare = 2,
		legendary = 3,
		essential = 4,
	}
	recipeSort = function(recipes)
		local result = {}
		local sort = {
			rarity = {
				common = {},
				uncommon = {},
				rare = {},
				legendary = {},
				essential = {},
			},
			category = {},
			shortdescription = {}
		}
		for _, a in pairs(recipes) do -- separating by rarities
			table.insert(sort.rarity[string.lower(arlm_recipeFunc.configParameter(a.output, "rarity"))], a)
		end
		-- categories
			local added = {}
			for _, a in pairs(recipes) do -- separating the categories
				local cat = arlm_recipeFunc.configParameter(a.output, "category") or "ZZZZZZZZZZZZZZZZZZZZZZZZZZ"
				if not added[string.lower(cat)] then
					table.insert(sort.category, string.lower(cat))
					added[string.lower(cat)] = true
				end
			end
			table.sort(sort.category, function(a, b) -- sorting the categories by alphabetical order
				return a < b
			end)
			local temp = {}
			for i, c in pairs(sort.category) do temp[c] = (i * 1000000) end -- giving value for sorting
			sort.category = copy(temp)
		--
		-- shortdescription
			local added = {}
			for _, a in pairs(recipes) do -- separating the shortdescription
				local s = arlm_recipeFunc.configParameter(a.output, "shortdescription") or "ZZZZZZZZZZZZZZZZZZZZZZZZZZ"
				if not added[string.lower(s)] then
					table.insert(sort.shortdescription, string.lower(s))
					added[string.lower(s)] = true
				end
			end
			table.sort(sort.shortdescription, function(a, b) -- sorting the shortdescription by alphabetical order
				return a < b
			end)
			local temp = {}
			for i, c in pairs(sort.shortdescription) do temp[c] = (i * 1) end -- giving value for sorting
			sort.shortdescription = copy(temp)
		-- 
		-- price
			for r, _ in pairs(sort.rarity) do
				table.sort(sort.rarity[r], function(a, b) -- sort by the category and price
					local a_cat = string.lower(arlm_recipeFunc.configParameter(a.output, "category") or "ZZZZZZZZZZZZZZZZZZZZZZZZZZ")
					local b_cat = string.lower(arlm_recipeFunc.configParameter(b.output, "category") or "ZZZZZZZZZZZZZZZZZZZZZZZZZZ")

					local a_price = arlm_recipeFunc.configParameter(a.output, "price") or 0
					local b_price = arlm_recipeFunc.configParameter(b.output, "price") or 0
					
					local a_Sd = string.lower(arlm_recipeFunc.configParameter(a.output, "shortdescription") or "ZZZZZZZZZZZZZZZZZZZZZZZZZZ")
					local b_Sd = string.lower(arlm_recipeFunc.configParameter(b.output, "shortdescription") or "ZZZZZZZZZZZZZZZZZZZZZZZZZZ")

					local a_value = (sort.category[a_cat] + sort.shortdescription[a_Sd]) - (a_price * 10000)
					local b_value = (sort.category[b_cat] + sort.shortdescription[b_Sd]) - (b_price * 10000)
					return a_value < b_value
				end)
			end
		--
		local preFinal = {}
		for _, a in pairs(sort.rarity) do 
			table.insert(preFinal, {rarity = _, content = a})
		end
		table.sort(preFinal, function(a, b)
			return rarityPriority[a.rarity] > rarityPriority[b.rarity]
		end)

		for _, a in pairs(preFinal) do 
			for _, b in pairs(a.content) do 
				table.insert(result, b)
			end
		end
		return result
	end
	--

	populateList = function()
		populateListCo = coroutine.create(function()
			widget.clearListItems(itemListPath)
			widgetList = {}
			recipeCfg = {}
			widget.setVisible(itemListPath, false)
			recipes = recipeSort(recipes)
			for i, recipe in pairs(recipes or {}) do -- might modifie it to give specific name to recipes for tracking progress ?, might be out of scope for this pane that is supposed to be a lua based reintegration of the vanilla crafting pane with a few small extra QOL feature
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
				local item = root.itemConfig(recipe.output)
				recipeCfg[id] = {
					index = i,
					path = path,

					input = input, 
					currencyInput = currencyInput,
					output = recipe.output,
					matchInputParameters = recipe.matchInputParameters,
					duration = recipe.duration,
					groups = recipe.groups,

					rarity = arlm_recipeFunc.configParameter(recipe.output, "rarity"),
					shortdescription = arlm_recipeFunc.configParameter(recipe.output, "shortdescription"),
					identifier = arlm_recipeFunc.itemName(recipe.output)
				}
				widget.setData(path, {index = id})
				table.insert(widgetList, path)
				if (i / 200) >= 1 then
					coroutine.yield()
				end
			end
			layout:reset(itemListPath)
		end)
		state = "populateList"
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