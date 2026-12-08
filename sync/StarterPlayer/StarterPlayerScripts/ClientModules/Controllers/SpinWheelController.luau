local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local QuickZone = require(ReplicatedStorage.SharedModules.Libraries.QuickZone)
local NotificationController = require(script.Parent.NotificationController)
local SoundController = require(script.Parent.SoundController)
local Constants = require(game.ReplicatedStorage.SharedModules.Data.Constants)
local Net = require(game.ReplicatedStorage.SharedModules.Libraries.Net)
local ReplicaClient = require(game.ReplicatedStorage.SharedModules.Libraries.ReplicaClient)
local UIStateController = require(script.Parent.UIStateController)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local SPIN_FRAME_CANDIDATE_NAMES = { "Spin", "OldSpin" }

local function requireChildOfClass(parent: Instance, childName: string, className: string)
	local child = parent:FindFirstChild(childName) or parent:WaitForChild(childName)
	assert(
		child and child:IsA(className),
		string.format("[SpinWheelController] Expected %s.%s to be a %s", parent:GetFullName(), childName, className)
	)
	return child
end

local function resolveSpinFrame(framesContainer: Instance): Frame
	for _, frameName in ipairs(SPIN_FRAME_CANDIDATE_NAMES) do
		local frame = framesContainer:FindFirstChild(frameName)
		if frame and frame:IsA("Frame") then
			return frame
		end
	end

	error("Couldnot find Frames.Spin or Frames.OldSpin", 2)
end

local mainUi = playerGui:WaitForChild("MainUI")
local frames = requireChildOfClass(mainUi, "Frames", "Frame") :: Frame
local spinWheelMenuFrame = resolveSpinFrame(frames) :: Frame
local oldSpinFrame = frames:FindFirstChild("OldSpin")
local buttonsFrame = requireChildOfClass(spinWheelMenuFrame, "Buttons", "Frame") :: Frame
local wheelFrame = requireChildOfClass(spinWheelMenuFrame, "Wheel", "Frame") :: Frame
local buy1Spin = requireChildOfClass(buttonsFrame, "Buy1", "TextButton") :: TextButton
local buy3Spin = requireChildOfClass(buttonsFrame, "Buy3", "TextButton") :: TextButton
local buy10Spin = requireChildOfClass(buttonsFrame, "Buy10", "TextButton") :: TextButton
local closeButton = requireChildOfClass(spinWheelMenuFrame, "Close", "TextButton") :: TextButton
local spinButton = requireChildOfClass(buttonsFrame, "Spin", "TextButton") :: TextButton
local spinButtonText = requireChildOfClass(spinButton, "TextLabel", "TextLabel") :: TextLabel
local spinInfo = requireChildOfClass(buttonsFrame, "FreeInfo", "TextLabel") :: TextLabel

local spinWheelImage = requireChildOfClass(wheelFrame, "Main", "ImageLabel") :: ImageLabel
local arrow = requireChildOfClass(spinWheelMenuFrame, "Arrow", "ImageLabel") :: ImageLabel

local topSpinButtonFrame = requireChildOfClass(mainUi, "SpinButton", "Frame") :: Frame
local topSpinButton = requireChildOfClass(topSpinButtonFrame, "Button", "GuiButton") :: GuiButton
local topSpinButtonOpenFrame = topSpinButton:FindFirstChild("OpenFrame")
local topSpinTimer = requireChildOfClass(topSpinButtonFrame, "Timer", "ImageLabel") :: ImageLabel
local topSpinTimerLabel = requireChildOfClass(topSpinTimer, "Label", "TextLabel") :: TextLabel
local topSpinAttention = requireChildOfClass(topSpinButtonFrame, "Sec", "Frame") :: Frame

local spinWheelModel = workspace.SpinWheel
local nextSpinText = spinWheelModel
	:WaitForChild("Part")
	:WaitForChild("BillboardGui")
	:WaitForChild("Frame")
	:WaitForChild("NextSpinText") :: TextLabel
local nextSpinTextInner = nextSpinText:WaitForChild("NextSpinTextInner") :: TextLabel
local wheelPart = spinWheelModel.SpinWheel.WheelPart

local claimFreeSpinEvent = Net:RemoteEvent("ClaimFreeSpinEvent")
local requestSpinEvent = Net:RemoteEvent("RequestSpinEvent")
local spinResultEvent = Net:RemoteEvent("SpinResultEvent")

local isEnabled = false
local replica = nil
local currentSpins = 0
local nextFreeSpinTime = 0
local isSpinning = false

local idleConnection = nil
local baseWheelCFrame = wheelPart.CFrame

local circleModel = workspace.SpinWheelHitbox.Model.circle.Body
local entered = false

local spinWheelZone = QuickZone.Zone.fromParts(workspace.SpinWheelHitbox:GetChildren())
local spinWheelGroup = QuickZone.Group.localPlayer()
local spinWheelObserver = QuickZone.Observer.new({
	updateRate = 60,
	precision = 1,
})
spinWheelObserver:subscribe(spinWheelGroup)
spinWheelObserver:attach(spinWheelZone)

local SpinWheelController = {}

local function stopIdleRotation()
	if idleConnection then
		idleConnection:Disconnect()
		idleConnection = nil
	end
end

local function startIdleRotation()
	stopIdleRotation()
	local speed = 10

	idleConnection = RunService.RenderStepped:Connect(function(deltaTime)
		spinWheelImage.Rotation = (spinWheelImage.Rotation - (speed * deltaTime)) % 360
		topSpinButton.Rotation = (topSpinButton.Rotation - (speed * 2 * deltaTime)) % 360
	end)
end

local function formatFullCountdown(timeRemaining: number): string
	timeRemaining = math.max(0, math.floor(timeRemaining))
	local hours = math.floor(timeRemaining / 3600)
	local minutes = math.floor((timeRemaining % 3600) / 60)
	local seconds = math.floor(timeRemaining % 60)
	return string.format("%02d:%02d:%02d", hours, minutes, seconds)
end

local function formatCompactCountdown(timeRemaining: number): string
	timeRemaining = math.max(0, math.floor(timeRemaining))
	local hours = math.floor(timeRemaining / 3600)
	local minutes = math.floor((timeRemaining % 3600) / 60)
	local seconds = math.floor(timeRemaining % 60)
	if hours > 0 then
		return string.format("%02d:%02d", hours, minutes)
	end
	return string.format("%02d:%02d", minutes, seconds)
end

local function updateUI()
	if isSpinning then
		spinButtonText.Text = "Spinning..."
	elseif currentSpins > 0 then
		spinButtonText.Text = "Spin (" .. currentSpins .. ")"
	else
		spinButtonText.Text = "Spin"
	end

	local currentTime = os.time()
	local timeRemaining = nextFreeSpinTime - currentTime

	if timeRemaining > 0 then
		local countdownText = formatFullCountdown(timeRemaining)
		spinInfo.Text = "Next Free Spin in: " .. countdownText
		nextSpinText.Text = "Next Free Spin in: " .. countdownText
		nextSpinTextInner.Text = "Next Free Spin in: " .. countdownText
		topSpinTimer.Visible = true
		topSpinTimerLabel.Text = formatCompactCountdown(timeRemaining)
		topSpinAttention.Visible = false
	else
		spinInfo.Text = "Free Spin Available!"
		nextSpinText.Text = "Free Spin Available!"
		nextSpinTextInner.Text = "Free Spin Available!"
		topSpinTimer.Visible = false
		topSpinTimerLabel.Text = "00:00"
		topSpinAttention.Visible = true
	end
end

local function animateSpinWheel(rewardIndex: number, rewardMessage: string, fastSpin: boolean)
	isSpinning = true
	stopIdleRotation()

	closeButton.Visible = false

	local rewardsCount = #Constants.SPIN_WHEEL_REWARDS
	local sliceAngle = 360 / rewardsCount

	local targetAngleToReachZero = (rewardIndex - 1) * sliceAngle + (sliceAngle / 2)
	local randomOffset = (math.random() - 0.5) * (sliceAngle * 0.7)
	local finalTargetAngle = -targetAngleToReachZero + randomOffset

	local originalRotation = spinWheelImage.Rotation
	local fullSpins = 3
	if fastSpin then
		fullSpins = 2
	end

	local spinTime = 5
	if fastSpin then
		spinTime = 1.5
	end

	local currentMod = originalRotation % 360
	local targetMod = finalTargetAngle % 360

	local difference = targetMod - currentMod

	if difference > 0 then
		difference -= 360
	end

	local finalRotation = originalRotation + difference - (fullSpins * 360)

	local tweenInfo = TweenInfo.new(spinTime, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	local tween = TweenService:Create(spinWheelImage, tweenInfo, { Rotation = finalRotation })
	tween:Play()

	tween.Completed:Wait()
	NotificationController:Notify(rewardMessage, "Green")
	closeButton.Visible = true
	isSpinning = false
	updateUI()
	startIdleRotation()
end

function SpinWheelController:Open()
	isEnabled = true
	spinWheelMenuFrame.Visible = true
	UIStateController:SetState(false)

	spinWheelMenuFrame.Position = UDim2.fromScale(0.5, 1)
	TweenService:Create(spinWheelMenuFrame, Constants.BOUNCY_TWEEN_INFO, { Position = UDim2.fromScale(0.5, 0.5) })
		:Play()
end

function SpinWheelController.Init(): ()
	spinWheelMenuFrame.Visible = false
	if oldSpinFrame and oldSpinFrame ~= spinWheelMenuFrame then
		oldSpinFrame.Visible = false
	end

	if topSpinButtonOpenFrame and topSpinButtonOpenFrame:IsA("ObjectValue") then
		topSpinButtonOpenFrame.Value = spinWheelMenuFrame
	end
	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(playerReplica)
		if playerReplica.Tags.UserId == localPlayer.UserId then
			replica = playerReplica

			currentSpins = replica.Data.Spins or 0
			nextFreeSpinTime = (replica.Data.LastFreeSpinClaim or 0) + Constants.DAY_IN_SECONDS
			updateUI()

			replica:OnChange(function(action, path, value)
				if action == "Set" then
					if path[1] == "Spins" then
						currentSpins = value
						updateUI()
					elseif path[1] == "LastFreeSpinClaim" then
						nextFreeSpinTime = value + Constants.DAY_IN_SECONDS
						updateUI()
					end
				end
			end)
		end
	end)

	task.spawn(function()
		while task.wait(1) do
			updateUI()
		end
	end)

	buy1Spin.Activated:Connect(function()
		MarketplaceService:PromptProductPurchase(localPlayer, Constants.PRODUCT_IDS.SPINS.ONE_SPIN)
	end)

	buy3Spin.Activated:Connect(function()
		MarketplaceService:PromptProductPurchase(localPlayer, Constants.PRODUCT_IDS.SPINS.THREE_SPINS)
	end)

	buy10Spin.Activated:Connect(function()
		MarketplaceService:PromptProductPurchase(localPlayer, Constants.PRODUCT_IDS.SPINS.TEN_SPINS)
	end)

	spinButton.Activated:Connect(function()
		if isSpinning or currentSpins <= 0 then
			NotificationController:Notify("Not enough spins or already spinning!", "Red")
			return
		end

		isSpinning = true
		updateUI()

		requestSpinEvent:FireServer()
	end)

	spinResultEvent.OnClientEvent:Connect(function(rewardIndex, rewardMessage, fastSpin)
		if rewardIndex and rewardMessage then
			animateSpinWheel(rewardIndex, rewardMessage, fastSpin)
		else
			isSpinning = false
			updateUI()
		end
	end)

	spinWheelMenuFrame:GetPropertyChangedSignal("Visible"):Connect(function()
		if spinWheelMenuFrame.Visible and replica then
			local lastClaim = replica.Data.LastFreeSpinClaim or 0
			local timeSinceClaim = os.time() - lastClaim

			if timeSinceClaim >= Constants.DAY_IN_SECONDS then
				claimFreeSpinEvent:FireServer()
			end
		end
	end)

	closeButton.Activated:Connect(function()
		isEnabled = false
		spinWheelMenuFrame.Visible = false
		UIStateController:SetState(true)
	end)

	local lastTickSegment = nil

	spinWheelImage:GetPropertyChangedSignal("Rotation"):Connect(function()
		wheelPart.CFrame = baseWheelCFrame * CFrame.Angles(math.rad(spinWheelImage.Rotation), 0, 0)

		local currentSegment = math.floor(math.abs(spinWheelImage.Rotation) / 60)

		if currentSegment ~= lastTickSegment then
			lastTickSegment = currentSegment

			arrow.Rotation = 30
			TweenService:Create(arrow, TweenInfo.new(1, Enum.EasingStyle.Elastic), { Rotation = 0 }):Play()
			if isEnabled then
				SoundController:PlaySound("SpinSFX")
			end
		end
	end)

	topSpinButton.Activated:Connect(function()
		SpinWheelController:Open()
	end)

	startIdleRotation()

	RunService:BindToRenderStep("CircleRotateSpinWheel", Enum.RenderPriority.Last.Value + 1, function(dt: number)
		if entered then
			circleModel:PivotTo(circleModel:GetPivot() * CFrame.fromOrientation(0, math.rad(300) * dt, 0))
		else
			circleModel:PivotTo(circleModel:GetPivot() * CFrame.fromOrientation(0, math.rad(100) * dt, 0))
		end
	end)

	spinWheelObserver:observeLocalPlayer(function(zone)
		if UIStateController.Enabled then
			entered = true
			SpinWheelController:Open()
		end
		return function()
			if entered then
				entered = false
				isEnabled = false
				spinWheelMenuFrame.Visible = false
				UIStateController:SetState(true)
			end
		end
	end)
end

return SpinWheelController
