local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NotificationController = require(script.Parent.NotificationController)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local UIStateController = require("./UIStateController")
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local PlayerAddition = require(ReplicatedStorage.SharedModules.Libraries.PlayerAddition)

local giftRequestEvent = Net:RemoteEvent("GiftRequestEvent")
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local giftMenuFrame = playerGui:WaitForChild("MainUI"):WaitForChild("Frames"):WaitForChild("Gift")
local contents = giftMenuFrame:WaitForChild("Contents")
local usernameBox = giftMenuFrame:WaitForChild("UsernameBox")
local giantGiftButton = giftMenuFrame:WaitForChild("Buy3")
local buyText = giantGiftButton:WaitForChild("Price")
local closeButton = giftMenuFrame:WaitForChild("Close")
local playerTemplate = contents:WaitForChild("Template")

local GiftController = {}

local targetedProductId = nil
local selectedUserId = nil

--[[local function setSelectedPlayer(player: Player?): ()
	local username = selectedPlayer:FindFirstChild("UsernameLabel")
	local displayName = selectedPlayer:FindFirstChild("DisplayNameLabel")
	local headshot = selectedPlayer:FindFirstChild("Headshot")
	if player then
		username.Text = player.Name
		displayName.Text = player.DisplayName
		headshot.Image =
			Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
	else
		username.Text = "..."
		displayName.Text = "..."
		headshot.Image = ""
	end
end]]

local function refreshPlayerList()
	for _, v in contents:GetChildren() do
		if v:IsA("TextButton") and v ~= playerTemplate then
			v:Destroy()
		end
	end

	for _, player in Players:GetPlayers() do
		if player == localPlayer then
			continue
		end

		local buttonClone = playerTemplate:Clone()
		buttonClone.Visible = true
		local username = buttonClone:FindFirstChild("UsernameLabel")
		local displayName = buttonClone:FindFirstChild("DisplayNameLabel")
		local headshot = buttonClone:FindFirstChild("Headshot")
		username.Text = "@" .. player.Name
		displayName.Text = player.DisplayName
		headshot.Image =
			Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
		buttonClone.Name = player.Name
		buttonClone.Parent = contents

		buttonClone.Activated:Connect(function()
			usernameBox.Text = ""
			selectedUserId = player.UserId
			for _, btn in contents:GetChildren() do
				if btn:IsA("GuiButton") then
					btn.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
				end
			end
			buttonClone.BackgroundColor3 = Color3.fromRGB(150, 255, 150)
		end)
	end
end

function GiftController:Open(productId: number)
	targetedProductId = productId

	local info = MarketplaceService:GetProductInfoAsync(targetedProductId, Enum.InfoType.Product)
	buyText.Text = "Gift - " .. info.UserBasePriceInRobux

	selectedUserId = nil
	usernameBox.Text = ""

	refreshPlayerList()

	UIStateController:SetState(false)
	giftMenuFrame.Visible = true

	giftMenuFrame.Position = UDim2.fromScale(0.5, 1)
	TweenService:Create(giftMenuFrame, Constants.BOUNCY_TWEEN_INFO, { Position = UDim2.fromScale(0.5, 0.5) }):Play()
end

function GiftController:Close()
	targetedProductId = nil
	selectedUserId = nil
	giftMenuFrame.Visible = false
	UIStateController:SetState(true)
end

function GiftController.Init()
	giftMenuFrame.Visible = false
	playerTemplate.Visible = false

	usernameBox:GetPropertyChangedSignal("Text"):Connect(function()
		if usernameBox.Text == "" or usernameBox.Text:match("^%s*$") then
			selectedUserId = nil
			for _, v in contents:GetChildren() do
				if v:IsA("Frame") and v ~= playerTemplate then
					v.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
				end
			end
		end
	end)

	giantGiftButton.Activated:Connect(function()
		if not targetedProductId then
			return
		end

		local finalRecipientId = selectedUserId
		giantGiftButton.Interactable = false

		if not finalRecipientId then
			local typedName = usernameBox.Text
			if typedName == "" or typedName:match("^%s*$") then
				NotificationController:Notify("Please select a player or type a username!", "Red")
				giantGiftButton.Interactable = true
				return
			end

			if typedName:lower() == localPlayer.Name:lower() then
				NotificationController:Notify("You cannot gift yourself!", "Red")
				giantGiftButton.Interactable = true
				return
			end

			local targetMatch = nil
			for _, p in Players:GetPlayers() do
				if p.Name:lower() == typedName:lower() then
					targetMatch = p
					break
				end
			end

			if targetMatch then
				finalRecipientId = targetMatch.UserId
			else
				local success, fetchedId = pcall(function()
					return Players:GetUserIdFromNameAsync(typedName)
				end)
				if success and fetchedId then
					finalRecipientId = fetchedId
				end
			end
		end

		if finalRecipientId then
			giftRequestEvent:FireServer(finalRecipientId, targetedProductId)
			GiftController:Close()
		else
			NotificationController:Notify("Could not find username.", "Red")
		end

		giantGiftButton.Interactable = true
	end)

	closeButton.Activated:Connect(function()
		GiftController:Close()
	end)

	PlayerAddition:BindPlayer(function(_: Player)
		if giftMenuFrame.Visible then
			refreshPlayerList()
		end
	end)

	PlayerAddition:BindPlayerRemoving(function(_: Player, _: Enum.PlayerExitReason)
		if giftMenuFrame.Visible then
			refreshPlayerList()
		end
	end)
end

return GiftController
