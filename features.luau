--!nonstrict
-- features
local features = {}
local actives; running = {}; handlers = {}
local seasonrun = false; presentsrun = false; emptysince = nil

local find = {
	player = game:GetService("Players").LocalPlayer,
	patch = game:GetService("PathfindingService"),
	
	--
}

function handlers.season(...)
	if seasonrun then
		return
	end
	
	seasonrun = true
	print(1)
	
	task.spawn(function()
		while actives.season == true do
			local success, err = pcall(function()
				local player = find.player
				local RS = game:GetService("ReplicatedStorage")
				local pass = RS:WaitForChild("HalloweenPass", 3)
				assert(pass, "HalloweenPass not found")
				local remotes = pass:WaitForChild("Remotes", 3)
				assert(remotes, "Remotes not found")
				local remote = remotes:WaitForChild("ClaimAll", 3)
				assert(remote, "ClaimAll not found")
				
				remote:InvokeServer()
			end)
			
			if not success then
				warn("season error:", err)
			end
			
			task.wait(math.random(9, 17))
		end
		
		seasonrun = false
	end)
end

function handlers.presents(...)
	if presentsrun then
		return print("presents already running")
	end

	local function findPresents()
		local result = {}
		local folder = workspace:FindFirstChild("SantaGifts")

		if not folder then
			warn("santaGifts not found")
			return result
		end

		for _, object in ipairs(folder:GetChildren()) do
			if object.Name:match("^Present") then
				local primary = object:FindFirstChild("Primary", true)
				local prompt = primary and primary:FindFirstChildWhichIsA("ProximityPrompt",true)

				if primary and primary:IsA("BasePart") and prompt then
					table.insert(result, {object = object, prompt = prompt, position = primary.Position})
				end
			end
		end

		return result
	end

	presentsrun = true
	print("presents running")

	task.spawn(function()
		local player = find.player
		if not player then
			presentsrun = false
			return warn("player not found")
		end

		local character = player.Character or player.CharacterAdded:Wait()
		if not character then
			presentsrun = false
			return warn("character not found")
		end

		local humanoid = character:WaitForChild("Humanoid")
		if not humanoid then
			presentsrun = false
			return warn("humanoid not found")
		end

		local root = character:WaitForChild("HumanoidRootPart")
		if not root then
			presentsrun = false
			return warn("root not found")
		end

		local origin = root.CFrame

		local collected = 0


		local function active()
			return actives.presents and find.player.Character == character and humanoid and humanoid.Health > 0 and root.Parent
		end

		local success, err = pcall(function()
			while active() and collected < 30 do
				local nearest
				local nearestDistance = math.huge
				local presents = findPresents()

				if #presents == 0 then
					humanoid:Move(Vector3.zero, false)

					if (root.Position - origin.Position).Magnitude > 3 then
						local path = find.patch:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = true})

						local ok = pcall(function()
							path:ComputeAsync(root.Position, origin.Position)
						end)

						if ok and path.Status == Enum.PathStatus.Success then
							for _, waypoint in ipairs(path:GetWaypoints()) do
								if not active() then
									break
								end

								if waypoint.Action == Enum.PathWaypointAction.Jump then
									humanoid.Jump = true
								end

								humanoid:MoveTo(waypoint.Position)

								if not humanoid.MoveToFinished:Wait() then
									break
								end
							end
						end
					end

					task.wait(10)
					continue
				end

				emptysince = nil

				for _, present in ipairs(findPresents()) do
					if present.object.Parent and present.prompt.Parent then
						local distance = (present.position - root.Position).Magnitude

						if distance < nearestDistance then
							nearest = present
							nearestDistance = distance
						end
					end
				end

				if not nearest then
					humanoid:Move(Vector3.zero, false)
					task.wait(1)
					continue
				end

				local prompt = nearest.prompt
				local position = prompt.Parent:IsA("Attachment") and prompt.Parent.WorldPosition or prompt.Parent.Position

				local direction = root.Position - position
				direction = Vector3.new(direction.X, 0, direction.Z)

				local target = position

				if direction.Magnitude > 0.1 then
					target += direction.Unit * 1.5
				end

				local path =  find.patch:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = true})
				local ok = pcall(function()
					path:ComputeAsync(root.Position, target)
				end)

				if not ok or path.Status ~= Enum.PathStatus.Success then
					task.wait(0.5)
					continue
				end

				for _, waypoint in ipairs(path:GetWaypoints()) do
					if not active() then
						break
					end

					if waypoint.Action == Enum.PathWaypointAction.Jump then
						humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
					end

					humanoid:MoveTo(waypoint.Position)

					if humanoid.MoveToFinished:Wait() == false then
						break
					end
				end

				if not active() then
					break
				end

				if prompt.Parent then
					local promptPosition = prompt.Parent:IsA("Attachment") and prompt.Parent.WorldPosition or prompt.Parent.Position

					if (root.Position - promptPosition).Magnitude <= prompt.MaxActivationDistance then
						prompt:InputHoldBegin()
						task.wait(math.max(prompt.HoldDuration, 2) + 0.4)
						prompt:InputHoldEnd()

						task.wait(0.5)

						if not nearest.object.Parent then
							collected += 1
						end
					end
				end
			end
		end)

		if root.Parent and humanoid.Health > 0 then
			local path = find.patch:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = true})

			local ok = pcall(function()
				path:ComputeAsync(root.Position, origin.Position)
			end)

			if ok and path.Status == Enum.PathStatus.Success then
				for _, waypoint in ipairs(path:GetWaypoints()) do
					if not root.Parent or humanoid.Health <= 0 then
						break
					end

					if waypoint.Action == Enum.PathWaypointAction.Jump then
						humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
					end

					humanoid:MoveTo(waypoint.Position)

					if not humanoid.MoveToFinished:Wait() then
						break
					end
				end
			end

			humanoid:Move(Vector3.zero, false)
			humanoid:MoveTo(root.Position)

			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end

		humanoid:Move(Vector3.zero, false)

		if not success then
			warn("presents: ", err)
		end

		print("presents finished:", collected)
		presentsrun = false
	end)
end

local function start(key)
	if running[key] or not handlers[key] then
		return
	end
	running[key] = true
	
	task.spawn(function()
		while actives[key] do
			local ok, err = pcall(handlers[key])
			if not ok then
				warn("features." .. key .. ": " .. tostring(err))
			end
			task.wait(1)
		end
		running[key] = nil
	end)
end

function features.set(key, state)
	actives[key] = state
	if state then
		start(key)
	end
end

function features.init(activesTable)
	actives = activesTable
	for key, state in pairs(actives) do
		if state == true then
			start(key)
		end
	end
end

return features
