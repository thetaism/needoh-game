local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundController = require(script.Parent.SoundController)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local UIStateController = require(script.Parent.UIStateController)
local ReplicaClient = require(game.ReplicatedStorage.SharedModules.Libraries.ReplicaClient)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local mainUi = playerGui:WaitForChild("MainUI")
local frames = mainUi:WaitForChild("Frames")
local escMenuFrame = frames:WaitForChild("SeeYouTomorrow")
local button = escMenuFrame:WaitForChild("Button")

local moneyText = escMenuFrame:WaitForChild("Contents"):WaitForChild("Money"):WaitForChild("BottomLabel"):WaitForChild("Name")

local currentRebirths = 0
local EscMenuController = {}

function EscMenuController.Init(): ()
	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(playerReplica)
		if playerReplica.Tags.UserId == localPlayer.UserId then
			currentRebirths = playerReplica.Data.Rebirths or 0
			moneyText.Text = "$" .. Functions.FormatCash(1000000 * (currentRebirths + 1)) .. " Money!"
			playerReplica:OnChange(function(action, path, value)
				if path[1] == "Rebirths" then
					currentRebirths = value
					moneyText.Text = "$" .. Functions.FormatCash(1000000 * (currentRebirths+1)) .. " Money!"
				end
			end)
		end
	end)
	
	escMenuFrame.Visible = false
	GuiService.MenuOpened:Connect(function()
		if not UIStateController.Enabled then
			return
		end
		SoundController:PlaySound("UISound1")
		UIStateController:SetState(false)
		escMenuFrame.Visible = true
		escMenuFrame.Position = UDim2.fromScale(0.5, 1)
		TweenService:Create(escMenuFrame, Constants.BOUNCY_TWEEN_INFO, { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	end)

	button.Activated:Connect(function()
		UIStateController:SetState(true)
		escMenuFrame.Visible = false
	end)
	
	
end

return EscMenuController
