	local runService = game:GetService("RunService")

	local playerPets = workspace:WaitForChild("MainFolder_Workspace"):WaitForChild("PlayerPets")

	local circle = math.pi * 2

	-- === NEW: config sederhana ===
	local SIDE_SPREAD = 2                 -- jarak samping antar pet (studs)
	local ROTATE_OFFSET_DEG = 270           -- derajat miring (yaw), bisa +/-
	local rotY = math.rad(ROTATE_OFFSET_DEG) -- jangan sentuh; otomatis dari derajat

	local function getPosition(angle, radius)
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		return x, z
	end

	local function positionPets(character, folder, dt)
		for i, pet in pairs(folder:GetChildren()) do
			-- === NEW: cache jumlah dan radius ===
			local count = #folder:GetChildren()
			local radius = 4 + count

			-- untuk mode Attack (tetap orbit seperti aslinya)
			local angle = i * (circle / count)
			local x_circle, z_circle = getPosition(angle, radius)

			-- === NEW: untuk mode normal (selalu di belakang player)
			local x_side = (i - (count + 1)/2) * SIDE_SPREAD
			local z_back = radius

			local _, characterSize = character:GetBoundingBox()
			local _, petSize = pet:GetBoundingBox()

			local offsetY = - characterSize.Y/2 + petSize.Y/2
			local sin = (math.sin(15 * time() + 1.6)/.5)+1
			local cos = math.cos(7 * time() + 1)/4

			if pet:FindFirstChild("Attack").Value ~= nil then
				-- ==== MODE ATTACK: tetap seperti aslinya (pakai orbit) ====
				if pet:FindFirstChild("Walks") then
					local position = (pet:FindFirstChild("Attack").Value.PrimaryPart.CFrame * CFrame.new(x_circle, 0, z_circle)).p
					local lookAt = pet:FindFirstChild("Attack").Value.PrimaryPart.Position
					pet:SetPrimaryPartCFrame(
						pet.PrimaryPart.CFrame:Lerp(
							CFrame.new(position, lookAt)
								* CFrame.fromEulerAnglesXYZ(0, rotY, 0) -- NEW: offset yaw
								* CFrame.new(0, 1 + sin, 0)
								* CFrame.fromEulerAnglesXYZ(0, 0, cos),
							0.1)
					)
				else
					local position = (pet:FindFirstChild("Attack").Value.PrimaryPart.CFrame * CFrame.new(x_circle, 0, z_circle)).p
					local lookAt = pet:FindFirstChild("Attack").Value.PrimaryPart.Position
					pet:SetPrimaryPartCFrame(
						pet.PrimaryPart.CFrame:Lerp(
							CFrame.new(position, lookAt)
								* CFrame.fromEulerAnglesXYZ(0, rotY, 0) -- NEW
								* CFrame.new(0, 3 + math.sin(time()*7)/2, 0)
								* CFrame.fromEulerAnglesXYZ(cos, 0, 0),
							0.1)
					)
				end
			else
				-- ==== MODE NORMAL: selalu di BELAKANG player ====
				if character.Humanoid.MoveDirection.Magnitude > 0 then
					if pet:FindFirstChild("Walks") then
						pet:SetPrimaryPartCFrame(
							pet.PrimaryPart.CFrame:Lerp(
								character.PrimaryPart.CFrame
									* CFrame.new(x_side, offsetY + sin, 4)
									* CFrame.fromEulerAnglesXYZ(0, rotY, 0) -- NEW
									* CFrame.fromEulerAnglesXYZ(0, 0, cos),
								0.1)
						)
					else
						pet:SetPrimaryPartCFrame(
							pet.PrimaryPart.CFrame:Lerp(
								character.PrimaryPart.CFrame
									* CFrame.new(x_side, offsetY/2 + math.sin(time()*3) + 1, z_back)
									* CFrame.fromEulerAnglesXYZ(0, rotY, 0), -- NEW
								0.1)
						)
					end
				else
					if pet:FindFirstChild("Walks") then
						pet:SetPrimaryPartCFrame(
							pet.PrimaryPart.CFrame:Lerp(
								character.PrimaryPart.CFrame
									* CFrame.new(x_side, offsetY, z_back)
									* CFrame.fromEulerAnglesXYZ(0, rotY, 0), -- NEW
								0.1)
						)
					else
						pet:SetPrimaryPartCFrame(
							pet.PrimaryPart.CFrame:Lerp(
								character.PrimaryPart.CFrame
									* CFrame.new(x_side, offsetY/2 + math.sin(time()*3) + 1, z_back)
									* CFrame.fromEulerAnglesXYZ(0, rotY, 0), -- NEW
								0.1)
						)
					end
				end
			end
		end
	end

	runService.RenderStepped:Connect(function(dt)
		for _, PlrFolder in pairs(playerPets:GetChildren()) do
			local Player = game.Players:FindFirstChild(PlrFolder.Name) or nil
			if Player ~= nil then
				local character = Player.Character or nil
				if character ~= nil then
					positionPets(character, PlrFolder, dt)
				end
			end
		end
	end)
