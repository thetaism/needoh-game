local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local ClientState = require(ReplicatedStorage.SharedModules.ClientState)
local NotificationController = require(script.Parent.NotificationController)
local OfflineIncomeController = require(script.Parent.OfflineIncomeController)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Icon = require(ReplicatedStorage.SharedModules.Libraries.Icon)
local UIStateController = require(script.Parent.UIStateController)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)

local claimDailyRewardEvent = Net:RemoteEvent("ClaimDailyRewardEvent")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local mainUi = playerGui:WaitForChild("MainUI") :: ScreenGui
local frames = mainUi:WaitForChild("Frames") :: Frame
local dailyRewardsFrame = frames:WaitForChild("DailyRewards") :: Frame
local closeButton = dailyRewardsFrame:WaitForChild("Close") :: TextButton

local dayButtons = {}

for i = 1, 7 do
	local btn = dailyRewardsFrame:WaitForChild("Day" .. i) :: TextButton
	dayButtons[i] = {
		Button = btn,
		ClaimAlert = btn:WaitForChild("ClaimAlert") :: Frame,
		Lock = btn:WaitForChild("Collected") :: Frame,
	}
end

local DAY_IN_SECONDS = 86400
local isEnabled = false
local currentReplica = nil

local dailyRewardsIcon =
	Icon.new():align("Right"):setImage("rbxassetid://114117050042852"):setImageScale(0.75):oneClick()

local DailyRewardsController = {}

local function startCountdownLoop()
	task.spawn(function()
		local timerLabel = dailyRewardsFrame:WaitForChild("TimerLabel") :: TextLabel

		while task.wait(1) do
			if not currentReplica then
				continue
			end

			local isEligible, _ = DailyRewardsController:IsEligibleToClaim()

			if isEligible then
				timerLabel.Text = "Your next reward is ready!"
			else
				local rewardData = currentReplica.Data.DailyRewards
				local timePassed = os.time() - rewardData.LastClaimed
				local timeLeft = math.max(0, DAY_IN_SECONDS - timePassed)

				if timeLeft > 0 then
					local hours = math.floor(timeLeft / 3600)
					local minutes = math.floor((timeLeft % 3600) / 60)
					local seconds = timeLeft % 60
					timerLabel.Text = string.format("Your next reward is in: %02d:%02d:%02d", hours, minutes, seconds)
				end
			end
		end
	end)
end

function DailyRewardsController:IsEligibleToClaim(): (boolean, number)
	if not currentReplica then
		return false, 0
	end
	local rewardData = currentReplica.Data.DailyRewards or { LastClaimed = 0, Streak = 0 }
	local timePassed = os.time() - rewardData.LastClaimed

	local isEligible = false
	local nextStreak = rewardData.Streak

	if rewardData.LastClaimed == 0 then
		isEligible = true
		nextStreak = 1
	elseif timePassed >= DAY_IN_SECONDS then
		isEligible = true
		nextStreak = (rewardData.Streak % 7) + 1
	else
		isEligible = false
	end

	return isEligible, nextStreak
end

local function updateButtonsVisuals()
	local isEligible, nextStreak = DailyRewardsController:IsEligibleToClaim()

	for dayIndex, uiElements in dayButtons do
		uiElements.Lock.Visible = true
		uiElements.ClaimAlert.Visible = false

		if isEligible and dayIndex == nextStreak then
			uiElements.Lock.Visible = false
			uiElements.ClaimAlert.Visible = true
		end
	end
end

function DailyRewardsController:Open(): ()
	dailyRewardsFrame.Visible = true
	UIStateController:SetState(false)
	isEnabled = true

	updateButtonsVisuals()

	dailyRewardsFrame.Position = UDim2.fromScale(0.5, 1)
	TweenService:Create(dailyRewardsFrame, Constants.BOUNCY_TWEEN_INFO, {
		Position = UDim2.fromScale(0.5, 0.5),
	}):Play()
end

function DailyRewardsController.Init(): ()
	dailyRewardsFrame.Visible = false

	local offlineIncomeProcessed = false

	closeButton.Activated:Connect(function()
		dailyRewardsFrame.Visible = false
		UIStateController:SetState(true)
		isEnabled = false
	end)

	OfflineIncomeController.Claimed:Connect(function()
		offlineIncomeProcessed = true

		if currentReplica then
			if DailyRewardsController:IsEligibleToClaim() then
				DailyRewardsController:Open()
			end
		end
	end)

	for _, uiElements in dayButtons do
		uiElements.Button.Activated:Connect(function()
			if not uiElements.ClaimAlert.Visible then
				NotificationController:Notify("You can't claim this reward!", "Red")
				return
			end

			claimDailyRewardEvent:FireServer()
		end)
	end

	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(replica: ReplicaClient.Replica)
		currentReplica = replica

		replica:OnChange(function(_: "Set" | "SetValues" | "TableInsert" | "TableRemove", path: { any })
			if path[1] == "DailyRewards" then
				updateButtonsVisuals()

				if not isEnabled and DailyRewardsController:IsEligibleToClaim() then
					DailyRewardsController:Open()
				end
			end
		end)

		updateButtonsVisuals()
		if offlineIncomeProcessed then
			if DailyRewardsController:IsEligibleToClaim() then
				DailyRewardsController:Open()
			end
		end
	end)

	startCountdownLoop()

	dailyRewardsIcon.toggled:Connect(function()
		DailyRewardsController:Open()
	end)

	UIStateController.StateChanged:Connect(function(state: boolean)
		dailyRewardsIcon:setEnabled(state)
	end)
end

return DailyRewardsController
