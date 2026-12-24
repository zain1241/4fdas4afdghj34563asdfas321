--!nonstrict
-- menu
local menu = {}

local env = (getgenv and getgenv()) or _G
local loaded = rawget(env, "__modules_ui") or {}

local MODULE_NAMES = { "data" }
local modules = {}

for _, name in ipairs(MODULE_NAMES) do
	modules[name] = loaded[name] or require(script.Parent:WaitForChild(name))
end

local data = modules.data

local name, screengui; connections = {}
local TOGGLE_KEY = Enum.KeyCode.RightShift

local find = {
	player = game:GetService("Players").LocalPlayer,
	input = game:GetService("UserInputService"),
	
	--
	data = data,
}

function menu.frame(props)
	props = props or {}
	local frame = Instance.new(props.class or "Frame")
	
	local defaluts = {
		name = "Frame",
	}
	
	for key, value in pairs(props or {}) do
		local property = key
		if key == "class" then
			--
		elseif key == "corner" then
			if value then
				local uiCorner = Instance.new("UICorner")
				local function toUDim(v)
					if v == true then
						return UDim.new(0, 8)
					elseif type(v) == "number" then
						return UDim.new(0, v)
					end
					return v -- UDim
				end
				
				if type(value) == "table" then
					if value.all then
						uiCorner.CornerRadius = toUDim(value.all)
					end
					if value.tl then uiCorner.TopLeftRadius = toUDim(value.tl) end
					if value.tr then uiCorner.TopRightRadius = toUDim(value.tr) end
					if value.bl then uiCorner.BottomLeftRadius = toUDim(value.bl) end
					if value.br then uiCorner.BottomRightRadius = toUDim(value.br) end
				else
					uiCorner.CornerRadius = toUDim(value)
				end
				
				uiCorner.Parent = frame
			end
		elseif key == "ratio" then
			if value then
				local aspect = Instance.new("UIAspectRatioConstraint")
				
				if type(value) == "number" then
					aspect.AspectRatio = value
				elseif type(value) == "table" then
					aspect.AspectRatio = value.ratio or 1
					if value.type then aspect.AspectType = value.type end
					if value.axis then aspect.DominantAxis = value.axis end
				end
				
				aspect.Parent = frame
			end
		elseif key == "shadow" then
			if value then
				local shadow = Instance.new("UIShadow")
				local s = type(value) == "table" and value or {}
				
				local blur = s.blur or 12
				shadow.BlurRadius = type(blur) == "number" and UDim.new(0, blur) or blur
				shadow.Color = s.color or Color3.new(0, 0, 0)
				shadow.Transparency = s.transparency or 0.5
				shadow.Offset = s.offset or UDim2.fromOffset(0, 4)
				if s.spread then shadow.Spread = s.spread end
				if s.zindex then shadow.ZIndex = s.zindex end
				
				shadow.Parent = frame
			end
		elseif key == "list" then
			if value then
				local layout = Instance.new("UIListLayout")
				local l = type(value) == "table" and value or {}
				local gap = l.padding or 6
				
				layout.Padding = type(gap) == "number" and UDim.new(0, gap) or gap
				layout.SortOrder = Enum.SortOrder.LayoutOrder
				layout.FillDirection = l.direction or Enum.FillDirection.Vertical
				layout.HorizontalAlignment = l.horizontal or Enum.HorizontalAlignment.Center
				layout.VerticalAlignment = l.vertical or Enum.VerticalAlignment.Top
				layout.Wraps = l.wrap or false
				layout.Parent = frame
			end
		elseif key == "gradient" then
			if value then
				local gradient = Instance.new("UIGradient")
				
				local function sequence(items, keypoint, result)
					if #items == 1 then
						items = { items[1], items[1] }
					end
					local points = {}
					for i, item in ipairs(items) do
						if type(item) == "table" then
							points[i] = keypoint.new(item[1], item[2])
						else
							points[i] = keypoint.new((i - 1) / (#items - 1), item)
						end
					end
					return result.new(points)
				end
				
				if value.colors then
					gradient.Color = sequence(value.colors, ColorSequenceKeypoint, ColorSequence)
				end
				if value.transparency then
					gradient.Transparency = sequence(value.transparency, NumberSequenceKeypoint, NumberSequence)
				end
				gradient.Rotation = value.rotation or 0
				gradient.Offset = value.offset or Vector2.new(0, 0)
				
				gradient.Parent = frame
			end
		else
			if value == true and defaluts[property] ~= nil then
				value = defaluts[property]
			end
			
			if property == "Parent" then
				parent = value
			else
				frame[property] = value
			end
		end
	end
	
	frame.Parent = props.Parent or props.parent
	return frame
end

local function setupControls(gui, frame)
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	table.clear(connections)
	
	local dragging = false
	local dragStart, startPosition
	
	table.insert(connections, frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPosition = frame.Position
			
			local ended
			ended = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					ended:Disconnect()
				end
			end)
		end
	end))
	
	table.insert(connections, find.input.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPosition.X.Scale, startPosition.X.Offset + delta.X,
				startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
			)
		end
	end))
	
	table.insert(connections, find.input.InputBegan:Connect(function(input)
		if input.KeyCode == TOGGLE_KEY and not find.input:GetFocusedTextBox() then
			gui.Enabled = not gui.Enabled
			dragging = false
		end
	end))
end

function menu.client_menu(features)
	--
	local character = find.player.Character or find.player.CharacterAdded:Wait()
	if not character then
		return warn("character not found")
	end
	
	for attempt = 1,5 do
		screengui = Instance.new("ScreenGui")
		screengui.Name = "menu"
		screengui.Parent = find.player.PlayerGui
		screengui.DisplayOrder = 1000
		screengui.ResetOnSpawn = false
		if screengui then
			break
		end
		warn("waiting for screengui, attempt "..attempt)
		task.wait(3)
	end
	
	if not screengui then
		return warn("screengui not found")
	end
	
	menu.frame({
		Name = "frame",
		Size = UDim2.new(0.297,0,0.329,0),
		Position = find.data.client_menu["standart_position"],
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		AnchorPoint = Vector2.new(0.5,0.5),
		Parent = screengui,
		ClipsDescendants = true,
		ZIndex = 1,
		
		corner = UDim.new(0.04,0),
		ratio = {
			ratio = 1.831,
			type = Enum.AspectType.FitWithinMaxSize,
			axis = Enum.DominantAxis.Width,
		},
		shadow = {
			blur = UDim.new(0.1, 0),
			color = Color3.new(0,0,0),
			transparency = 0.8,
			offset = UDim2.fromOffset(0,0),
			spread = UDim2.fromOffset(0,0),
		},
		
		gradient = {
			colors = { Color3.fromRGB(14, 14, 15), Color3.fromRGB(25, 25, 27) },
			rotation = -90,
		},
	})
	
	function menu.navigation()
		menu.frame({
			Name = "navigation",
			Size = UDim2.new(0.232, 0,0.998, 0),
			Position = UDim2.new(0,0,0,0),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			AnchorPoint = Vector2.new(0,0),
			Parent = screengui.frame,
			ZIndex = 2,
			
			corner = { all = UDim.new(0, 0), tl = UDim.new(0.1, 0), bl = UDim.new(0.1, 0) },
			list = {
				padding = UDim.new(0, 0),
				direction = Enum.FillDirection.Vertical,
				horizontal = Enum.HorizontalAlignment.Center,
				vertical = Enum.VerticalAlignment.Top,
			},
			
			gradient = {
				colors = { Color3.fromRGB(14, 14, 15), Color3.fromRGB(29, 29, 31) },
				rotation = -75,
			},
		})
		
		--
		menu.frame({
			Name = "t1",
			Size = UDim2.new(1, 0,0.208, 0),
			Parent = screengui.frame.navigation,
			Transparency = 1,
			LayoutOrder = 0,
			ZIndex = 3,
			
			list = {
				padding = UDim.new(-0.2, 0),
				direction = Enum.FillDirection.Vertical,
				horizontal = Enum.HorizontalAlignment.Center,
				vertical = Enum.VerticalAlignment.Center,
			},
		})
		
		menu.frame({
			class = "TextLabel",
			Text = find.data.client_menu["name"],
			Size = UDim2.new(0.869, 0,0.279, 0),
			TextColor3 = Color3.fromRGB(255,255,255),
			Font = Enum.Font.SourceSansBold,
			TextScaled = true,
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 4,
			Parent = screengui.frame.navigation.t1,
		})
		
		menu.frame({
			class = "ImageLabel",
			Image = "rbxassetid://"..find.data.client_menu["image"],
			Size = UDim2.new(0.46, 0,0.858, 0),
			ScaleType = Enum.ScaleType.Fit,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			ZIndex = 4,
			Parent = screengui.frame.navigation.t1,
		})
		
		--
		menu.frame({
			Name = "t2",
			Size = UDim2.new(1, 0,0.598, 0),
			Parent = screengui.frame.navigation,
			Transparency = 1,
			LayoutOrder = 1,
			ZIndex = 3,

			list = {
				padding = UDim.new(0.02, 0),
				direction = Enum.FillDirection.Vertical,
				horizontal = Enum.HorizontalAlignment.Left,
				vertical = Enum.VerticalAlignment.Top,
			},
		})
		
		--
		menu.frame({
			Name = "t3",
			Size = UDim2.new(0.898, 0,0.177, 0),
			Parent = screengui.frame.navigation,
			Transparency = 1,
			LayoutOrder = 2,
			ZIndex = 3,

			list = {
				padding = UDim.new(0.04, 0),
				direction = Enum.FillDirection.Horizontal,
				horizontal = Enum.HorizontalAlignment.Left,
				vertical = Enum.VerticalAlignment.Bottom,
			},
		})
		
		menu.frame({
			class = "ImageLabel",
			Name = "avatar",
			Image = "rbxthumb://type=AvatarHeadShot&id=" .. find.player.UserId .. "&w=150&h=150",
			Size = UDim2.new(0.297, 0, 0.644, 0),
			ScaleType = Enum.ScaleType.Fit,
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			ZIndex = 5,
			Parent = screengui.frame.navigation.t3,
			
			corner = { all = UDim.new(1, 0)},
			ratio = true,
		})
		
		menu.frame({
			class = "TextLabel",
			Text = "#"..find.player.Name,
			Size = UDim2.new(0.533, 0, 0.268, 0),
			TextColor3 = Color3.fromRGB(255, 255, 255),
			FontFace = Font.new(
				"rbxasset://fonts/families/SourceSansPro.json",
				Enum.FontWeight.Bold,
				Enum.FontStyle.Italic
			),
			TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 5,
			Parent = screengui.frame.navigation.t3,
		})
		
		menu.buttons()
	end
	
	function menu.buttons()
		local holder = screengui.frame.navigation.t2
		local buttons = {}
		
		local function selectTab(tabName)
			menu.current = tabName
			menu.buttons_create(tabName)
			for name, item in pairs(buttons) do
				item.button.BackgroundTransparency = name == tabName and 0 or 1
			end
		end
		
		for order, tab in ipairs(find.data.menu) do
			local button = menu.frame({
				class = "TextButton",
				Name = tab.name,
				Text = "",
				AutoButtonColor = false,
				Size = UDim2.new(0.965, 0,0.126, 0),
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BorderSizePixel = 0,
				LayoutOrder = order,
				ZIndex = 4,
				Parent = holder,
				
				corner = { all = UDim.new(0, 0), tr = UDim.new(0.4, 0), br = UDim.new(0.4, 0) },
				list = {
					padding = UDim.new(-0.04, 0),
					direction = Enum.FillDirection.Horizontal,
					horizontal = Enum.HorizontalAlignment.Left,
					vertical = Enum.VerticalAlignment.Center,
				},
				
				gradient = {
					colors = {
						{ 0, Color3.fromRGB(34, 34, 36) },
						{ 0.5, Color3.fromRGB(48, 48, 52) },
						{ 1, Color3.fromRGB(34, 34, 36) },
					},
					rotation = 0,
				},
			})
			
			local icon = menu.frame({
				class = "ImageLabel",
				Image = "rbxassetid://" .. tab.image,
				Size = UDim2.new(0.33, 0, 0.79, 0),
				ScaleType = Enum.ScaleType.Fit,
				BackgroundTransparency = 1,
				LayoutOrder = 0,
				ZIndex = 5,
				Parent = button,
			})
			
			local label = menu.frame({
				class = "TextLabel",
				Text = tab.name,
				Size = UDim2.new(0.533, 0, 0.802, 0),
				TextColor3 = Color3.fromRGB(255, 255, 255),
				Font = Enum.Font.SourceSansSemibold,
				TextScaled = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				BackgroundTransparency = 1,
				LayoutOrder = 1,
				ZIndex = 5,
				Parent = button,
			})
			
			buttons[tab.name] = { button = button, icon = icon, label = label }
			
			button.Activated:Connect(function()
				selectTab(tab.name)
			end)
		end
		
		if find.data.menu[1] then
			selectTab(find.data.menu[1].name)
		end
	end
	
	function menu.buttons_create(category)
		local scrolling = screengui.frame.content.scrolling
		local actives = find.data.actives
		
		for _, child in ipairs(scrolling:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		
		for order, info in ipairs(find.data.list[category] or {}) do
			local button = menu.frame({
				class = "TextButton",
				Name = info.key,
				Text = "",
				AutoButtonColor = false,
				Size = UDim2.new(0.325, 0, 0.088, 0),
				BackgroundColor3 = Color3.fromRGB(34, 34, 36),
				BorderSizePixel = 0,
				LayoutOrder = order,
				ZIndex = 5,
				Parent = scrolling,
				
				corner = { all = UDim.new(0.4, 0) },
				ratio = {
					ratio = 5.257,
					type = Enum.AspectType.FitWithinMaxSize,
					axis = Enum.DominantAxis.Width,
				},
			})
			
			menu.frame({
				class = "TextLabel",
				Text = info.name,
				Size = UDim2.new(0.651, 0, 0.705, 0),
				Position = UDim2.new(0.063, 0, 0.141, 0),
				TextColor3 = Color3.fromRGB(255, 255, 255),
				Font = Enum.Font.SourceSansSemibold,
				TextScaled = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				BackgroundTransparency = 1,
				ZIndex = 6,
				Parent = button,
			})
			
			local status = menu.frame({
				class = "TextButton",
				Name = "button_status",
				Text = "",
				AutoButtonColor = false,
				Size = UDim2.new(0.143, 0, 0.76, 0),
				Position = UDim2.new(0.809, 0, 0.1, 0),
				BackgroundColor3 = Color3.fromRGB(23, 23, 24),
				BorderSizePixel = 0,
				ZIndex = 6,
				Parent = button,

				corner = { all = UDim.new(1, 0) },
			})
			
			local check = menu.frame({
				class = "ImageLabel",
				Image = "rbxassetid://"..find.data.client_menu["check_image"],
				Size = UDim2.new(0.8, 0, 0.8, 0),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ScaleType = Enum.ScaleType.Fit,
				BackgroundTransparency = 1,
				Visible = actives[info.key] == true,
				ZIndex = 7,
				Parent = status,
			})
			
			local function toggle()
				features.set(info.key, not actives[info.key])
				check.Visible = actives[info.key] == true

				if env.__NECTAR_SAVE then
					env.__NECTAR_SAVE()
				end
			end
			
			button.Activated:Connect(toggle)
			status.Activated:Connect(toggle)
		end
	end
	
	function menu.content()
		menu.frame({
			Name = "content",
			Size = UDim2.new(0.768, 0,0.998, 0),
			Position = UDim2.new(0.232, 0,0, 0),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			Transparency = 1,
			AnchorPoint = Vector2.new(0,0),
			Parent = screengui.frame,
			ZIndex = 2,
		})
		
		local scrolling = Instance.new("ScrollingFrame")
		scrolling.Name = "scrolling"
		scrolling.Size = UDim2.new(0.974, 0,0.961, 0)
		scrolling.Position = UDim2.new(0.014, 0,0.021, 0)
		scrolling.BackgroundTransparency = 1
		--scrolling.AutomaticSize = Enum.AutomaticSize.Y
		scrolling.CanvasSize = UDim2.new(0, 0, 0, 0)
		scrolling.ScrollBarImageTransparency = 0
		scrolling.Parent = screengui.frame.content
		scrolling.ScrollingDirection = Enum.ScrollingDirection.Y
		scrolling.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scrolling.ZIndex = 4
		
		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0.01, 0)
		layout.Parent = scrolling
		layout.VerticalAlignment = Enum.VerticalAlignment.Top
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.Wraps = true
		layout.Parent = screengui.frame.content.scrolling
	end
	
	menu.content()
	menu.navigation()
	
	setupControls(screengui, screengui.frame)
end

return menu
