local RunService = game:GetService("RunService")
local petTemplate = script.Parent

-- ====== Tuning ======
-- Follow di belakang (relatif ke HRP):
local BACK_DISTANCE    = 4
local HEIGHT_BASE      = 2
local SIDE_MIN, SIDE_MAX = -1, 1

-- Smooth follow (reposition)
local POS_SMOOTH_RATE  = 8    -- posisi ngejar player
local ROT_SMOOTH_RATE  = 10    -- rotasi ngejar player

-- Smooth idle (melayang)
local IDLE_POS_SMOOTH_RATE = 2  -- kecepatan transisi idle animasi

-- Body movers stiffness/damping
local POS_P, POS_D     = 9e4, 1e3
local ROT_P, ROT_D     = 9e4, 1e3

-- Orientasi tambahan
local YAW_OFFSET_DEG   = 270
local PITCH_OFFSET_DEG = 0
local ROLL_OFFSET_DEG  = 0

-- Idle animasi
local IDLE_Y_AMP       = 0.4
local IDLE_X_AMP       = 0.25
local IDLE_FREQ        = 0.8
-- =====================

local function getPetPart(pet)
	if pet:IsA("Model") then
		if not pet.PrimaryPart then
			for _, d in ipairs(pet:GetDescendants()) do
				if d:IsA("BasePart") then
					pet.PrimaryPart = d
					break
				end
			end
		end
		return pet.PrimaryPart
	else
		return pet
	end
end

local function expAlpha(ratePerSecond, dt)
	return 1 - math.exp(-ratePerSecond * dt)
end

local function givepet(player)
	if not player then return end
	local character = player.Character
	if not character then return end

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	-- spawn pet
	local petClone = petTemplate:Clone()
	petClone.Parent = character

	local petPart = getPetPart(petClone)
	if not petPart then
		warn("Pet tidak punya BasePart/PrimaryPart.")
		return
	end

	local SIDE_OFFSET = math.random(SIDE_MIN * 100, SIDE_MAX * 100) / 100

	petPart.CanCollide = false
	petPart.Massless   = true
	petPart.Anchored   = false

	local bodyPos = Instance.new("BodyPosition")
	bodyPos.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
	bodyPos.P = POS_P
	bodyPos.D = POS_D
	bodyPos.Parent = petPart

	local bodyGyro = Instance.new("BodyGyro")
	bodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
	bodyGyro.P = ROT_P
	bodyGyro.D = ROT_D
	bodyGyro.Parent = petPart

	local smoothedPos = petPart.Position
	local smoothedCF  = petPart.CFrame
	local smoothedIdleOffset = Vector3.zero
	local t = 0

	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not character.Parent or not hrp.Parent or not petPart.Parent then
			if conn then conn:Disconnect() end
			return
		end

		t += dt

		-- arah lokal avatar
		local fwd   = hrp.CFrame.LookVector
		local right = hrp.CFrame.RightVector

		-- target "base" (tanpa idle)
		local baseTarget =
			hrp.Position
		- fwd   * BACK_DISTANCE
			+ Vector3.yAxis * HEIGHT_BASE
			+ right * SIDE_OFFSET

		-- hitung idle offset baru
		local rawIdle =
			Vector3.yAxis * (math.sin(2 * math.pi * IDLE_FREQ * t) * IDLE_Y_AMP) +
			right * (math.cos(2 * math.pi * IDLE_FREQ * 0.85 * t) * IDLE_X_AMP)

		-- smooth idle offset (lebih ringan, beda rate)
		local aIdle = expAlpha(IDLE_POS_SMOOTH_RATE, dt)
		smoothedIdleOffset = smoothedIdleOffset:Lerp(rawIdle, aIdle)

		-- total target pos
		local targetPos = baseTarget + smoothedIdleOffset

		-- smooth follow
		local aPos = expAlpha(POS_SMOOTH_RATE, dt)
		smoothedPos = smoothedPos:Lerp(targetPos, aPos)
		bodyPos.Position = smoothedPos

		-- rotasi
		local flatLook = Vector3.new(fwd.X, 0, fwd.Z)
		if flatLook.Magnitude < 1e-3 then flatLook = Vector3.zAxis else flatLook = flatLook.Unit end
		local up = Vector3.yAxis
		local targetCF =
			CFrame.lookAt(smoothedPos, smoothedPos + flatLook, up) *
			CFrame.Angles(math.rad(PITCH_OFFSET_DEG), math.rad(YAW_OFFSET_DEG), math.rad(ROLL_OFFSET_DEG))

		local aRot = expAlpha(ROT_SMOOTH_RATE, dt)
		smoothedCF = smoothedCF:Lerp(targetCF, aRot)
		bodyGyro.CFrame = smoothedCF
	end)

	character.AncestryChanged:Connect(function(_, parent)
		if not parent and conn then conn:Disconnect() end
	end)
end

game.Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		givepet(player)
	end)
end)
