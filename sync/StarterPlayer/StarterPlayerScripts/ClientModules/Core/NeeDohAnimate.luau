local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local SoundController = require("../Controllers/SoundController")

local DISTANCE = 100

local FLOAT_SPEED = 1
local FLOAT_HEIGHT = 0.5

local SWAY_SPEED = 1
local YAW_ANGLE = 10
local PITCH_ANGLE = 5
local ROLL_ANGLE = 5

local SQUASH_INTERVAL = 7
local SQUASH_DURATION = 1.5
local SQUASH_SPEED = 14
local SQUASH_MAX = 0.3

local neeDohPlacedEvent: RemoteEvent = Net:RemoteEvent("NeeDohPlacedEvent")
local neeDohRemovedEvent: RemoteEvent = Net:RemoteEvent("NeeDohRemovedEvent")
local squishNeeDohEvent: RemoteEvent = Net:RemoteEvent("SquishNeeDohEvent")

local camera = workspace.CurrentCamera
local localPlayer = Players.LocalPlayer
local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()

local currentTime = 0
local activeNeeDohs = {}
local neeDohParts = {}

local NeeDohAnimate = {}

local function trackModel(instance: Instance)
	local primaryPart = if instance:IsA("Model")
		then (instance.PrimaryPart or instance:FindFirstChildWhichIsA("BasePart"))
		else instance

	if not primaryPart or not primaryPart:IsA("BasePart") then
		return
	end

	if activeNeeDohs[instance] then
		return
	end

	instance.Archivable = true
	local backupClone = instance:Clone()
	backupClone.Parent = nil

	local partsList = {}

	if instance:IsA("BasePart") then
		table.insert(partsList, {
			Instance = instance,
			OriginalSize = instance.Size,
		})
	end

	for _, desc in instance:GetDescendants() do
		if desc:IsA("BasePart") then
			table.insert(partsList, {
				Instance = desc,
				OriginalSize = desc.Size,
			})
		end
	end

	activeNeeDohs[instance] = {
		PrimaryPart = primaryPart,
		StartCFrame = (instance :: BasePart | Model):GetPivot(),
		PhaseShift = math.random() * 10,
		Parts = partsList,
		Ready = false,
		WasSquashing = false,
		Backup = backupClone,
	}
end

local function update(dt: number): ()
	currentTime = currentTime + dt
	for i, v in activeNeeDohs do
		if not i or not i.Parent then
			if v.Backup then
				v.Backup:Destroy()
			end
			activeNeeDohs[i] = nil
			continue
		end

		if (i:GetPivot().Position - camera.CFrame.Position).Magnitude > DISTANCE then
			continue
		end

		local timeWithOffset = currentTime + v.PhaseShift

		local verticalOffset = math.sin(timeWithOffset * FLOAT_SPEED) * FLOAT_HEIGHT
		local yaw = math.sin(timeWithOffset * SWAY_SPEED) * math.rad(YAW_ANGLE)
		local pitch = math.cos(timeWithOffset * FLOAT_SPEED) * math.rad(PITCH_ANGLE)
		local roll = math.sin(timeWithOffset * SWAY_SPEED + (math.pi / 2)) * math.rad(ROLL_ANGLE)

		local animatedCFrame = v.StartCFrame * CFrame.new(0, verticalOffset, 0) * CFrame.Angles(pitch, yaw, roll)
		i:PivotTo(animatedCFrame)

		if v.Ready then
			local squashTime = timeWithOffset % SQUASH_INTERVAL

			if squashTime < SQUASH_DURATION then
				v.WasSquashing = true

				local progress = squashTime / SQUASH_DURATION
				local fadeOut = 1 - progress

				local deformation = math.sin(squashTime * SQUASH_SPEED) * SQUASH_MAX * fadeOut

				local scaleX = 1 - (deformation * 0.5)
				local scaleY = 1 + deformation
				local scaleZ = 1 - (deformation * 0.5)

				for _, w in v.Parts do
					w.Instance.Size = w.OriginalSize * Vector3.new(scaleX, scaleY, scaleZ)
				end
			elseif v.WasSquashing then
				v.WasSquashing = false
				for _, w in v.Parts do
					w.Instance.Size = w.OriginalSize
				end
			end
		end
	end
end

function NeeDohAnimate.Init(): ()
	RunService.PostSimulation:Connect(update)

	local function onTaggedAdded(instance: Instance)
		trackModel(instance)
		if activeNeeDohs[instance] then
			activeNeeDohs[instance].Ready = true
		end
	end

	local function onTaggedRemoved(instance: Instance)
		if activeNeeDohs[instance] then
			if activeNeeDohs[instance].Backup then
				activeNeeDohs[instance].Backup:Destroy()
			end
			activeNeeDohs[instance] = nil
		end
	end

	for _, instance in CollectionService:GetTagged("FloatingNeeDoh") do
		onTaggedAdded(instance)
	end
	CollectionService:GetInstanceAddedSignal("FloatingNeeDoh"):Connect(onTaggedAdded)
	CollectionService:GetInstanceRemovedSignal("FloatingNeeDoh"):Connect(onTaggedRemoved)

	neeDohPlacedEvent.OnClientEvent:Connect(function(model: Model)
		if model and (model:IsA("Model") or model:IsA("BasePart")) then
			trackModel(model)
		end

		local originalScale: number = model:GetScale()

		local scaleValue = Instance.new("NumberValue")
		scaleValue.Value = 0.0001

		scaleValue:GetPropertyChangedSignal("Value"):Connect(function()
			model:ScaleTo(scaleValue.Value)
		end)

		SoundController:PlaySpatialSound("Squish" .. math.random(1, 4), model)

		local tween = TweenService:Create(scaleValue, TweenInfo.new(1, Enum.EasingStyle.Elastic), {
			Value = originalScale,
		})

		tween:Play()

		tween.Completed:Connect(function()
			if activeNeeDohs[model] then
				activeNeeDohs[model].Ready = true
			end
			scaleValue:Destroy()
		end)
	end)

	neeDohRemovedEvent.OnClientEvent:Connect(function(model: Model)
		if not model or not activeNeeDohs[model] then
			return
		end

		local data = activeNeeDohs[model]
		local fakeModel = data.Backup
		local lastCFrame = model:GetPivot()
		local lastScale = model:GetScale()

		activeNeeDohs[model] = nil

		if fakeModel then
			fakeModel.Name ..= "FAKE"
			fakeModel:PivotTo(lastCFrame)
			fakeModel:ScaleTo(lastScale)
			fakeModel.Parent = workspace.Temporary

			local scaleValue = Instance.new("NumberValue")
			scaleValue.Value = lastScale

			scaleValue:GetPropertyChangedSignal("Value"):Connect(function()
				if fakeModel and fakeModel.Parent then
					if scaleValue.Value <= 0 then
						fakeModel:ScaleTo(0.0001)
					else
						fakeModel:ScaleTo(scaleValue.Value)
					end
				end
			end)
			
			SoundController:PlaySpatialSound("Squish" .. math.random(1, 4), fakeModel)

			local tweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			local tween = TweenService:Create(scaleValue, tweenInfo, {
				Value = 0.0001,
			})
			
			

			tween:Play()

			tween.Completed:Connect(function()
				scaleValue:Destroy()
				if fakeModel then
					fakeModel:Destroy()
				end
			end)
		end
	end)

	squishNeeDohEvent.OnClientEvent:Connect(function(part: Part)
		if not part or not part:IsA("BasePart") then
			return
		end

		if not neeDohParts[part] then
			neeDohParts[part] = part.Size

			part.Destroying:Connect(function()
				neeDohParts[part] = nil
			end)
		end


		local originalSize = neeDohParts[part]

		local squishInfo = TweenInfo.new(0.075, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, false)

		local squishTween = TweenService:Create(part, squishInfo, {
			Size = originalSize * Vector3.new(1.3, 0.5, 1.3),
		})

		squishTween:Play()
		squishTween.Completed:Wait()

		local squishTween2 = TweenService:Create(
			part,
			TweenInfo.new(0.75, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out, 0, false),
			{
				Size = originalSize,
			}
		)

		squishTween2:Play()
	end)
end

return NeeDohAnimate
