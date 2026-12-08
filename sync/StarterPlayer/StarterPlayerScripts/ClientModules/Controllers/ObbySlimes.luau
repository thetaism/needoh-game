local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local module = {}

local player = Players.LocalPlayer

local TAG_NAME = "Slime"
local SOUND_IDS = {
	"rbxassetid://111277821575818",
	"rbxassetid://106120206330597",
	"rbxassetid://108241355353258",
	"rbxassetid://138672588090712",
}

local randomGenerator = Random.new()

local COMPRESSED_HEIGHT_SCALE = 0.7
local EXPANDED_PLANAR_SCALE = 1.085
local MAX_ROTATION_OFFSET = 8
local DETECTION_EXTRA_HEIGHT = 2.5
local DETECTION_DISTANCE = 6
local STICKY_DETECTION_TIME = 0.18
local SOUND_COOLDOWN_TIME = 0.35
local TARGET_EPSILON = 0.001
local ROTATION_EPSILON = 0.05
local SOUND_VOLUME = 2
local SOUND_PLAYBACK_SPEED = 1

local COMPRESS_TWEEN_TIME = 1.5
local RELEASE_TWEEN_TIME = 3
local ROTATION_TWEEN_TIME = 0.4
local RELEASE_ROTATION_TWEEN_TIME = 4

local COMPRESS_EASING_STYLE = Enum.EasingStyle.Elastic
local COMPRESS_EASING_DIRECTION = Enum.EasingDirection.Out
local RELEASE_EASING_STYLE = Enum.EasingStyle.Elastic
local RELEASE_EASING_DIRECTION = Enum.EasingDirection.Out
local ROTATION_EASING_STYLE = Enum.EasingStyle.Quart
local ROTATION_EASING_DIRECTION = Enum.EasingDirection.Out
local RELEASE_ROTATION_EASING_STYLE = Enum.EasingStyle.Elastic
local RELEASE_ROTATION_EASING_DIRECTION = Enum.EasingDirection.Out
local PLANAR_EASING_STYLE = Enum.EasingStyle.Elastic
local PLANAR_EASING_DIRECTION = Enum.EasingDirection.Out

local slimeStates = {}
local currentSlimePart = nil
local currentSlimeLastSeenAt = 0
local activeCharacter = nil
local initialized = false

local function getOrCreateState(part)
	local state = slimeStates[part]
	if state then
		return state
	end

	state = {
		part = part,
		baseCFrame = part.CFrame,
		baseSize = part.Size,
		currentHeightScale = 1,
		targetHeightScale = 1,
		currentPlanarScale = 1,
		targetPlanarScale = 1,
		currentRotX = 0,
		currentRotZ = 0,
		targetRotX = 0,
		targetRotZ = 0,
		heightValue = Instance.new("NumberValue"),
		planarValue = Instance.new("NumberValue"),
		rotXValue = Instance.new("NumberValue"),
		rotZValue = Instance.new("NumberValue"),
		heightTween = nil,
		planarTween = nil,
		rotXTween = nil,
		rotZTween = nil,
		lastSoundAt = -math.huge,
		lastSoundId = nil,
	}

	state.heightValue.Value = 1
	state.planarValue.Value = 1
	state.rotXValue.Value = 0
	state.rotZValue.Value = 0

	local function applyTransform()
		if not part.Parent then
			return
		end

		local heightScale = state.currentHeightScale
		local planarScale = state.currentPlanarScale
		local newHeight = math.max(0.05, state.baseSize.Y * heightScale)
		local newSize = Vector3.new(state.baseSize.X * planarScale, newHeight, state.baseSize.Z * planarScale)
		local bottomPivot = state.baseCFrame * CFrame.new(0, -state.baseSize.Y / 2, 0)
		local rotationOffset = CFrame.Angles(math.rad(state.currentRotX), 0, math.rad(state.currentRotZ))
		part.Size = newSize
		part.CFrame = bottomPivot * rotationOffset * CFrame.new(0, newHeight / 2, 0)
	end

	state.heightValue:GetPropertyChangedSignal("Value"):Connect(function()
		state.currentHeightScale = state.heightValue.Value
		applyTransform()
	end)

	state.planarValue:GetPropertyChangedSignal("Value"):Connect(function()
		state.currentPlanarScale = state.planarValue.Value
		applyTransform()
	end)

	state.rotXValue:GetPropertyChangedSignal("Value"):Connect(function()
		state.currentRotX = state.rotXValue.Value
		applyTransform()
	end)

	state.rotZValue:GetPropertyChangedSignal("Value"):Connect(function()
		state.currentRotZ = state.rotZValue.Value
		applyTransform()
	end)

	part.Destroying:Connect(function()
		if state.heightTween then
			state.heightTween:Cancel()
		end
		if state.planarTween then
			state.planarTween:Cancel()
		end
		if state.rotXTween then
			state.rotXTween:Cancel()
		end
		if state.rotZTween then
			state.rotZTween:Cancel()
		end
		state.heightValue:Destroy()
		state.planarValue:Destroy()
		state.rotXValue:Destroy()
		state.rotZValue:Destroy()
		slimeStates[part] = nil
		if currentSlimePart == part then
			currentSlimePart = nil
			currentSlimeLastSeenAt = 0
		end
	end)

	slimeStates[part] = state
	return state
end

local function tweenNumberValue(state, tweenName, valueObject, targetValue, tweenInfo)
	if state[tweenName] then
		state[tweenName]:Cancel()
	end

	state[tweenName] = TweenService:Create(valueObject, tweenInfo, { Value = targetValue })
	state[tweenName]:Play()
end

local function getRandomSoundId(previousSoundId)
	local soundCount = #SOUND_IDS
	if soundCount == 0 then
		return nil
	end

	local chosenIndex = randomGenerator:NextInteger(1, soundCount)
	local chosenSoundId = SOUND_IDS[chosenIndex]
	if soundCount == 1 or chosenSoundId ~= previousSoundId then
		return chosenSoundId
	end

	for _, soundId in ipairs(SOUND_IDS) do
		if soundId ~= previousSoundId then
			return soundId
		end
	end

	return chosenSoundId
end

local function playSlimeSound(part)
	local state = getOrCreateState(part)
	local now = time()
	if now - state.lastSoundAt < SOUND_COOLDOWN_TIME then
		return
	end

	local soundId = getRandomSoundId(state.lastSoundId)
	if not soundId then
		return
	end

	state.lastSoundAt = now
	state.lastSoundId = soundId

	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.Volume = SOUND_VOLUME
	sound.PlaybackSpeed = SOUND_PLAYBACK_SPEED
	sound.RollOffMaxDistance = 40
	sound.RollOffMinDistance = 5
	sound.Parent = part
	sound:Play()
	Debris:AddItem(sound, 4)
end

local function setSlimeTargets(part, heightScale, planarScale, rotX, rotZ, isRelease)
	local state = getOrCreateState(part)

	local heightTweenInfo
	local planarTweenInfo
	local rotationTweenInfo
	if isRelease then
		heightTweenInfo = TweenInfo.new(RELEASE_TWEEN_TIME, RELEASE_EASING_STYLE, RELEASE_EASING_DIRECTION)
		planarTweenInfo = TweenInfo.new(RELEASE_TWEEN_TIME, PLANAR_EASING_STYLE, PLANAR_EASING_DIRECTION)
		rotationTweenInfo = TweenInfo.new(RELEASE_ROTATION_TWEEN_TIME, RELEASE_ROTATION_EASING_STYLE, RELEASE_ROTATION_EASING_DIRECTION)
	else
		heightTweenInfo = TweenInfo.new(COMPRESS_TWEEN_TIME, COMPRESS_EASING_STYLE, COMPRESS_EASING_DIRECTION)
		planarTweenInfo = TweenInfo.new(COMPRESS_TWEEN_TIME, PLANAR_EASING_STYLE, PLANAR_EASING_DIRECTION)
		rotationTweenInfo = TweenInfo.new(ROTATION_TWEEN_TIME, ROTATION_EASING_STYLE, ROTATION_EASING_DIRECTION)
	end

	if math.abs(state.targetHeightScale - heightScale) > TARGET_EPSILON then
		state.targetHeightScale = heightScale
		tweenNumberValue(state, "heightTween", state.heightValue, heightScale, heightTweenInfo)
	end

	if math.abs(state.targetPlanarScale - planarScale) > TARGET_EPSILON then
		state.targetPlanarScale = planarScale
		tweenNumberValue(state, "planarTween", state.planarValue, planarScale, planarTweenInfo)
	end

	if math.abs(state.targetRotX - rotX) > ROTATION_EPSILON then
		state.targetRotX = rotX
		tweenNumberValue(state, "rotXTween", state.rotXValue, rotX, rotationTweenInfo)
	end

	if math.abs(state.targetRotZ - rotZ) > ROTATION_EPSILON then
		state.targetRotZ = rotZ
		tweenNumberValue(state, "rotZTween", state.rotZValue, rotZ, rotationTweenInfo)
	end
end

local function releaseSlime(part)
	if not part then
		return
	end

	setSlimeTargets(part, 1, 1, 0, 0, true)
end

local function getCharacterParts()
	if not activeCharacter or not activeCharacter.Parent then
		return nil, nil
	end

	local humanoid = activeCharacter:FindFirstChildOfClass("Humanoid")
	local rootPart = activeCharacter:FindFirstChild("HumanoidRootPart")
	if not humanoid or not rootPart then
		return nil, nil
	end

	if humanoid.Health <= 0 then
		return nil, nil
	end

	return humanoid, rootPart
end

local function addProbePoint(probePoints, part)
	if part and part:IsA("BasePart") then
		probePoints[#probePoints + 1] = part.Position
	end
end

local function getProbePoints(character, rootPart)
	local probePoints = {}
	addProbePoint(probePoints, character:FindFirstChild("LeftFoot"))
	addProbePoint(probePoints, character:FindFirstChild("RightFoot"))
	addProbePoint(probePoints, character:FindFirstChild("LeftLowerLeg"))
	addProbePoint(probePoints, character:FindFirstChild("RightLowerLeg"))
	addProbePoint(probePoints, rootPart)

	if #probePoints == 0 then
		probePoints[1] = rootPart.Position
	end

	return probePoints
end

local function getStandingSlime(rootPart, character)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { character }
	rayParams.RespectCanCollide = false

	local hitsByPart = {}
	for _, probePoint in ipairs(getProbePoints(character, rootPart)) do
		local origin = probePoint + Vector3.new(0, DETECTION_EXTRA_HEIGHT, 0)
		local direction = Vector3.new(0, -(DETECTION_EXTRA_HEIGHT + DETECTION_DISTANCE), 0)
		local result = workspace:Raycast(origin, direction, rayParams)
		if result and result.Instance and result.Instance:IsA("BasePart") and CollectionService:HasTag(result.Instance, TAG_NAME) then
			local hitData = hitsByPart[result.Instance]
			if not hitData then
				hitData = {
					count = 0,
					positionSum = Vector3.zero,
				}
				hitsByPart[result.Instance] = hitData
			end

			hitData.count += 1
			hitData.positionSum += result.Position
		end
	end

	local bestPart = nil
	local bestCount = 0
	local bestAveragePosition = nil
	for part, hitData in pairs(hitsByPart) do
		if hitData.count > bestCount then
			bestPart = part
			bestCount = hitData.count
			bestAveragePosition = hitData.positionSum / hitData.count
		end
	end

	return bestPart, bestAveragePosition
end

local function toNormalizedOffset(part, worldPosition)
	local state = getOrCreateState(part)
	local localPosition = state.baseCFrame:PointToObjectSpace(worldPosition)
	local halfX = math.max(state.baseSize.X / 2, 0.001)
	local halfZ = math.max(state.baseSize.Z / 2, 0.001)
	local offsetX = math.clamp(localPosition.X / halfX, -1, 1)
	local offsetZ = math.clamp(localPosition.Z / halfZ, -1, 1)
	return offsetX, offsetZ
end

local function updateActiveSlime()
	local humanoid, rootPart = getCharacterParts()
	if not humanoid or not rootPart then
		if currentSlimePart then
			releaseSlime(currentSlimePart)
			currentSlimePart = nil
			currentSlimeLastSeenAt = 0
		end
		return
	end

	local now = time()
	local detectedSlimePart = nil
	if humanoid.FloorMaterial ~= Enum.Material.Air then
		detectedSlimePart = getStandingSlime(rootPart, activeCharacter)
	end

	if detectedSlimePart then
		currentSlimeLastSeenAt = now
		if detectedSlimePart ~= currentSlimePart then
			if currentSlimePart then
				releaseSlime(currentSlimePart)
			end

			currentSlimePart = detectedSlimePart
			playSlimeSound(detectedSlimePart)
		end
	elseif currentSlimePart and now - currentSlimeLastSeenAt <= STICKY_DETECTION_TIME then
		detectedSlimePart = currentSlimePart
	else
		if currentSlimePart then
			releaseSlime(currentSlimePart)
			currentSlimePart = nil
			currentSlimeLastSeenAt = 0
		end
		return
	end

	if not detectedSlimePart then
		return
	end

	local offsetX, offsetZ = toNormalizedOffset(detectedSlimePart, rootPart.Position)
	local rotX = offsetZ * MAX_ROTATION_OFFSET
	local rotZ = -offsetX * MAX_ROTATION_OFFSET
	setSlimeTargets(detectedSlimePart, COMPRESSED_HEIGHT_SCALE, EXPANDED_PLANAR_SCALE, rotX, rotZ, false)
end

local function onCharacterAdded(character)
	activeCharacter = character
	if currentSlimePart then
		releaseSlime(currentSlimePart)
		currentSlimePart = nil
		currentSlimeLastSeenAt = 0
	end
end

function module.Init()
	if initialized then
		return
	end
	initialized = true

	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end

	for _, slimePart in CollectionService:GetTagged(TAG_NAME) do
		if slimePart:IsA("BasePart") then
			getOrCreateState(slimePart)
		end
	end

	CollectionService:GetInstanceAddedSignal(TAG_NAME):Connect(function(instance)
		if instance:IsA("BasePart") then
			getOrCreateState(instance)
		end
	end)

	CollectionService:GetInstanceRemovedSignal(TAG_NAME):Connect(function(instance)
		if instance == currentSlimePart then
			releaseSlime(currentSlimePart)
			currentSlimePart = nil
			currentSlimeLastSeenAt = 0
		end
	end)

	--RunService.RenderStepped:Connect(updateActiveSlime)
end

return module
