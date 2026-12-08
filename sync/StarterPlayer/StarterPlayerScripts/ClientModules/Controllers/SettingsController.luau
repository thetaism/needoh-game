local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local SoundController = require(script.Parent.SoundController)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local UIStateController = require(script.Parent.UIStateController)
local Icon = require(ReplicatedStorage.SharedModules.Libraries.Icon)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)

local DISABLED_COLOR_SEQUENCE = ColorSequence.new(Color3.new(1, 0, 0), Color3.fromRGB(209, 0, 0))
local ENABLED_COLOR_SEQUENCE = ColorSequence.new(Color3.new(0, 1, 0.16), Color3.new(0, 0.819608, 0.247059))

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local mainUi = playerGui:WaitForChild("MainUI")
local frames = mainUi:WaitForChild("Frames")
local settingsFrame = frames:WaitForChild("Settings")
local closeButton = settingsFrame:WaitForChild("Close")

local canvas = settingsFrame:WaitForChild("Canvas")
local contents = canvas:WaitForChild("Contents")

local soundsToggle = contents:WaitForChild("Sounds"):WaitForChild("Frame"):WaitForChild("ToggleButton") :: TextButton
local soundsToggleText = contents
	:WaitForChild("Sounds")
	:WaitForChild("Frame")
	:WaitForChild("ToggleButton")
	:WaitForChild("TextLabel") :: TextLabel
local musicToggle = contents:WaitForChild("Music"):WaitForChild("Frame"):WaitForChild("ToggleButton") :: TextButton
local musicToggleText = contents
	:WaitForChild("Music")
	:WaitForChild("Frame")
	:WaitForChild("ToggleButton")
	:WaitForChild("TextLabel") :: TextLabel
local autoEquipBestToggle =
	contents:WaitForChild("AutoEquipBest"):WaitForChild("Frame"):WaitForChild("ToggleButton") :: TextButton
local autoEquipBestToggleText = contents
	:WaitForChild("AutoEquipBest")
	:WaitForChild("Frame")
	:WaitForChild("ToggleButton")
	:WaitForChild("TextLabel") :: TextLabel
local autoCollectToggle =
	contents:WaitForChild("AutoCollect"):WaitForChild("Frame"):WaitForChild("ToggleButton") :: TextButton
local autoCollectToggleText = contents
	:WaitForChild("AutoCollect")
	:WaitForChild("Frame")
	:WaitForChild("ToggleButton")
	:WaitForChild("TextLabel") :: TextLabel

local settingsIcon =
	Icon.new():align("Right"):setImage("rbxassetid://18801194936"):setImageScale(0.75):oneClick():setOrder(99)

local changeSettingsEvent = Net:RemoteEvent("ChangeSettingsEvent")

local SettingsController = {}

local currentSettings = {
	MuteSounds = false,
	MuteMusic = false,
	AutoEquipBest = false,
	AutoCollect = false,
}

local ownsAutoEquipBest = false
local ownsAutoCollect = false

function SettingsController:SetIconEnabled(state: boolean): ()
	settingsIcon:setEnabled(state)
end

local function updateToggleVisuals(button: TextButton, text: TextLabel, isMuted: boolean)
	if not isMuted then
		text.Text = "OFF"
		local gradient = button:WaitForChild("UIGradient")
		gradient.Color = DISABLED_COLOR_SEQUENCE
	else
		text.Text = "ON"
		local gradient = button:WaitForChild("UIGradient")
		gradient.Color = ENABLED_COLOR_SEQUENCE
	end
end

function SettingsController.Init(): ()
	settingsFrame.Visible = false

	UIStateController.StateChanged:Connect(function(state: boolean)
		SettingsController:SetIconEnabled(state)
	end)

	settingsIcon.toggled:Connect(function()
		settingsFrame.Visible = true
		UIStateController:SetState(false)

		settingsFrame.Position = UDim2.fromScale(0.5, 1)

		TweenService:Create(settingsFrame, Constants.BOUNCY_TWEEN_INFO, {
			Position = UDim2.fromScale(0.5, 0.5),
		}):Play()
	end)

	closeButton.Activated:Connect(function()
		settingsFrame.Visible = false
		UIStateController:SetState(true)
	end)

	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(playerReplica)
		if playerReplica.Tags.UserId == localPlayer.UserId then
			ownsAutoEquipBest = playerReplica.Data.Passes.AutoEquipBest or false
			ownsAutoCollect = playerReplica.Data.Passes.AutoCollect or false
			local settings = playerReplica.Data.Settings or {}

			currentSettings.MuteSounds = settings.MuteSounds or false
			currentSettings.MuteMusic = settings.MuteMusic or false
			currentSettings.AutoEquipBest = settings.AutoEquipBest or false
			currentSettings.AutoCollect = settings.AutoCollect or false

			updateToggleVisuals(soundsToggle, soundsToggleText, currentSettings.MuteSounds)
			updateToggleVisuals(musicToggle, musicToggleText, currentSettings.MuteMusic)
			updateToggleVisuals(autoEquipBestToggle, autoEquipBestToggleText, currentSettings.AutoEquipBest)
			updateToggleVisuals(autoCollectToggle, autoCollectToggleText, currentSettings.AutoCollect)

			playerReplica:OnChange(function(action, path, value)
				if action == "Set" and path[1] == "Settings" then
					local settingName = path[2]

					if settingName == "MuteSounds" then
						currentSettings.MuteSounds = value
						updateToggleVisuals(soundsToggle, soundsToggleText, value)
					elseif settingName == "MuteMusic" then
						currentSettings.MuteMusic = value
						updateToggleVisuals(musicToggle, musicToggleText, value)
					elseif settingName == "AutoEquipBest" then
						currentSettings.AutoEquipBest = value
						updateToggleVisuals(autoEquipBestToggle, autoEquipBestToggleText, currentSettings.AutoEquipBest)
					elseif settingName == "AutoCollect" then
						currentSettings.AutoCollect = value
						updateToggleVisuals(autoCollectToggle, autoCollectToggleText, currentSettings.AutoCollect)
					end
				elseif action == "Set" and path[1] == "Passes" and path[2] == "AutoEquipBest" then
					ownsAutoEquipBest = value
				elseif action == "Set" and path[1] == "Passes" and path[2] == "AutoCollect" then
					ownsAutoCollect = value
				end
			end)
		end
	end)

	soundsToggle.Activated:Connect(function()
		SoundController:PlaySound("UIClick")
		local targetState = not currentSettings.MuteSounds
		changeSettingsEvent:FireServer("MuteSounds", targetState)
	end)

	musicToggle.Activated:Connect(function()
		SoundController:PlaySound("UIClick")
		local targetState = not currentSettings.MuteMusic
		changeSettingsEvent:FireServer("MuteMusic", targetState)
	end)

	autoEquipBestToggle.Activated:Connect(function()
		SoundController:PlaySound("UIClick")

		if not ownsAutoEquipBest then
			MarketplaceService:PromptProductPurchase(localPlayer, Constants.PRODUCT_IDS.PASSES.AutoEquipBest)
			return
		end

		local targetState = not currentSettings.AutoEquipBest
		changeSettingsEvent:FireServer("AutoEquipBest", targetState)
	end)

	autoCollectToggle.Activated:Connect(function()
		SoundController:PlaySound("UIClick")

		if not ownsAutoCollect then
			MarketplaceService:PromptProductPurchase(localPlayer, Constants.PRODUCT_IDS.PASSES.AutoCollect)
			return
		end

		local targetState = not currentSettings.AutoCollect
		changeSettingsEvent:FireServer("AutoCollect", targetState)
	end)
end

return SettingsController
