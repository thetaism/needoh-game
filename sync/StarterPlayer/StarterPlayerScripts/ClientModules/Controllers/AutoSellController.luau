local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NotificationController = require(script.Parent.NotificationController)
local UIStateController = require(script.Parent.UIStateController)
local Replica = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local DISABLED_COLOR_SEQUENCE = ColorSequence.new(Color3.new(1, 0, 0), Color3.fromRGB(209, 0, 0))
local ENABLED_COLOR_SEQUENCE = ColorSequence.new(Color3.new(0, 1, 0.16), Color3.new(0, 0.819608, 0.247059))

local toggleAutoSellEvent = Net:RemoteEvent("ToggleAutoSellEvent")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local mainUI = playerGui:WaitForChild("MainUI")
local frames = mainUI:WaitForChild("Frames")

local autoSellFrame = frames:WaitForChild("AutoSell") :: Frame
local contents = autoSellFrame:WaitForChild("Contents") :: ScrollingFrame

local closeButton = autoSellFrame:FindFirstChild("Close") :: TextButton

local commonFrame = contents:WaitForChild("Common") :: Frame
local commonToggle = commonFrame:WaitForChild("Toggle") :: TextButton
local commonToggleLabel = commonToggle:WaitForChild("TextLabel") :: TextLabel

local uncommonFrame = contents:WaitForChild("Uncommon") :: Frame
local uncommonToggle = uncommonFrame:WaitForChild("Toggle") :: TextButton
local uncommonToggleLabel = uncommonToggle:WaitForChild("TextLabel") :: TextLabel

local rareFrame = contents:WaitForChild("Rare") :: Frame
local rareToggle = rareFrame:WaitForChild("Toggle") :: TextButton
local rareToggleLabel = rareToggle:WaitForChild("TextLabel") :: TextLabel

local epicFrame = contents:WaitForChild("Epic") :: Frame
local epicToggle = epicFrame:WaitForChild("Toggle") :: TextButton
local epicToggleLabel = epicToggle:WaitForChild("TextLabel") :: TextLabel

local legendaryFrame = contents:WaitForChild("Legendary") :: Frame
local legendaryToggle = legendaryFrame:WaitForChild("Toggle") :: TextButton
local legendaryToggleLabel = legendaryToggle:WaitForChild("TextLabel") :: TextLabel

local mythicFrame = contents:WaitForChild("Mythic") :: Frame
local mythicToggle = mythicFrame:WaitForChild("Toggle") :: TextButton
local mythicToggleLabel = mythicToggle:WaitForChild("TextLabel") :: TextLabel

local isEnabled = false
local currentReplica = nil

local toggleMap = {
	["Common"] = { Button = commonToggle, Label = commonToggleLabel },
	["Uncommon"] = { Button = uncommonToggle, Label = uncommonToggleLabel },
	["Rare"] = { Button = rareToggle, Label = rareToggleLabel },
	["Epic"] = { Button = epicToggle, Label = epicToggleLabel },
	["Legendary"] = { Button = legendaryToggle, Label = legendaryToggleLabel },
	["Mythic"] = { Button = mythicToggle, Label = mythicToggleLabel },
}

local AutoSellController = {}

function AutoSellController.Init()
	autoSellFrame.Visible = false
	Replica.OnNew(Constants.PLAYER_DATA_TOKEN, function(replica)
		if replica.Tags.UserId ~= localPlayer.UserId then
			return
		end

		currentReplica = replica
		local function updateToggles()
			local settings = replica.Data.AutoSellSettings or {}

			for rarity, uiElements in toggleMap do
				local isAutoSellOn = settings[rarity] == true
				local gradient: UIGradient = uiElements.Button:FindFirstChildWhichIsA("UIGradient") :: UIGradient

				if isAutoSellOn then
					uiElements.Label.Text = "ON"
					gradient.Color = ENABLED_COLOR_SEQUENCE
				else
					uiElements.Label.Text = "OFF"
					gradient.Color = DISABLED_COLOR_SEQUENCE
				end
			end
		end

		updateToggles()
		replica:OnChange(function(_, path)
			if path[1] == "AutoSellSettings" then
				updateToggles()
			end
		end)
	end)

	for rarity, uiElements in toggleMap do
		uiElements.Button.Activated:Connect(function()
			if not currentReplica then
				return
			end

			toggleAutoSellEvent:FireServer(rarity)
		end)
	end

	if closeButton then
		closeButton.Activated:Connect(function()
			AutoSellController:Close()
		end)
	end
end

function AutoSellController:Open()
	local ownsPass = currentReplica.Data.Passes.AutoSell == true

	if not ownsPass then
		MarketplaceService:PromptProductPurchase(localPlayer, Constants.PRODUCT_IDS.PASSES.AutoSell)
		return
	end

	if isEnabled then
		return
	end

	isEnabled = true

	UIStateController:SetState(false)

	autoSellFrame.Position = UDim2.fromScale(0.5, 1)
	autoSellFrame.Visible = true

	TweenService:Create(autoSellFrame, Constants.BOUNCY_TWEEN_INFO, { Position = UDim2.fromScale(0.5, 0.5) }):Play()
end

function AutoSellController:Close()
	if not isEnabled then
		return
	end
	isEnabled = false

	UIStateController:SetState(true)
	autoSellFrame.Visible = false
end

return AutoSellController
