local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BoxIndex = require(ReplicatedStorage.SharedModules.Data.BoxIndex)
local GiftController = require(script.Parent.GiftController)
local NotificationController = require(script.Parent.NotificationController)
local SoundController = require(script.Parent.SoundController)
local UIStateController = require(script.Parent.UIStateController)

local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)

local updateStockEvent = Net:RemoteEvent("UpdateStockEvent")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local mainUi = playerGui:WaitForChild("MainUI")

local leftButtons = mainUi:WaitForChild("LeftButtons")
local shopButton = leftButtons:WaitForChild("Shop")

local frames = mainUi:WaitForChild("Frames")
local shopMenuFrame = frames:WaitForChild("Shop")
local closeButton = shopMenuFrame:WaitForChild("Close")
local contents = shopMenuFrame:WaitForChild("Contents")
local items = contents:WaitForChild("SixSevenBox"):WaitForChild("Items")

local money = contents:WaitForChild("Money")
local gamepasses1 = contents:WaitForChild("Gamepasses1")
local gamepasses2 = contents:WaitForChild("Gamepasses2")
local vip = contents:WaitForChild("VIP")
local doubleServerLuck = contents:WaitForChild("DoubleServerLuck")

local pityCounterText =
	contents:WaitForChild("SixSevenBox"):WaitForChild("Frame"):WaitForChild("Bar"):WaitForChild("Price")
local pityCounterBar =
	contents:WaitForChild("SixSevenBox"):WaitForChild("Frame"):WaitForChild("Bar"):WaitForChild("Progress")

local buttonsForPurchase = {
	money:WaitForChild("Cash1"),
	money:WaitForChild("Cash2"),
	money:WaitForChild("Cash3"),
	money:WaitForChild("Cash4"),
	gamepasses1:WaitForChild("FastSpin"):WaitForChild("Buttons"):WaitForChild("Buy"):WaitForChild("Buy3"),
	gamepasses1:WaitForChild("Lucky"):WaitForChild("Buttons"):WaitForChild("Buy"):WaitForChild("Buy3"),
	gamepasses1:WaitForChild("UltraLucky"):WaitForChild("Buttons"):WaitForChild("Buy"):WaitForChild("Buy3"),
	gamepasses2:WaitForChild("AutoSkip"):WaitForChild("Buttons"):WaitForChild("Buy"):WaitForChild("Buy3"),
	gamepasses2:WaitForChild("X2Cash"):WaitForChild("Buttons"):WaitForChild("Buy"):WaitForChild("Buy3"),
	gamepasses2:WaitForChild("X2Offline"):WaitForChild("Buttons"):WaitForChild("Buy"):WaitForChild("Buy3"),
	vip:WaitForChild("Buttons"):WaitForChild("Buy"):WaitForChild("Buy3"),
	doubleServerLuck:WaitForChild("Buy3"),
	contents:WaitForChild("SixSevenBox"):WaitForChild("Frame1"):WaitForChild("Buy1"),
	contents:WaitForChild("SixSevenBox"):WaitForChild("Frame1"):WaitForChild("Buy3"),
	contents:WaitForChild("SixSevenBox"):WaitForChild("Frame1"):WaitForChild("Buy5"),
}

local buttonsForGift = {
	gamepasses1:WaitForChild("FastSpin"):WaitForChild("Buttons"):WaitForChild("Gift"):WaitForChild("Buy3"),
	gamepasses1:WaitForChild("Lucky"):WaitForChild("Buttons"):WaitForChild("Gift"):WaitForChild("Buy3"),
	gamepasses1:WaitForChild("UltraLucky"):WaitForChild("Buttons"):WaitForChild("Gift"):WaitForChild("Buy3"),
	gamepasses2:WaitForChild("AutoSkip"):WaitForChild("Buttons"):WaitForChild("Gift"):WaitForChild("Buy3"),
	gamepasses2:WaitForChild("X2Cash"):WaitForChild("Buttons"):WaitForChild("Gift"):WaitForChild("Buy3"),
	gamepasses2:WaitForChild("X2Offline"):WaitForChild("Buttons"):WaitForChild("Gift"):WaitForChild("Buy3"),
	vip:WaitForChild("Buttons"):WaitForChild("Gift"):WaitForChild("Buy3"),
}

local isEnabled = false
local ownedPasses = {}

local ShopController = {}

local function updatePityForSixSevenBox(replica): ()
	if not replica then
		return
	end
	local currentPity = replica.Data.PityCounters["SixSevenBox"] or 0
	pityCounterText.Text = currentPity .. "/" .. BoxIndex.SixSevenBox.PityThreshold
	pityCounterBar.Size = UDim2.fromScale(currentPity / BoxIndex.SixSevenBox.PityThreshold, pityCounterBar.Size.Y.Scale)
end

function ShopController.Init(): ()
	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(replica)
		if replica.Tags.UserId == localPlayer.UserId then
			ownedPasses = replica.Data.Passes or {}
			updatePityForSixSevenBox(replica)
			replica:OnChange(function(action, path, param1)
				if action == "Set" and path[1] == "Passes" then
					ownedPasses[path[2]] = param1
				elseif path[1] == "PityCounters" then
					updatePityForSixSevenBox(replica)
				end
			end)
		end
	end)

	shopMenuFrame.Visible = false

	shopButton.Activated:Connect(function()
		isEnabled = true
		UIStateController:SetState(false)
		shopMenuFrame.Visible = true
		shopMenuFrame.Position = UDim2.fromScale(0.5, 1)

		TweenService:Create(shopMenuFrame, Constants.BOUNCY_TWEEN_INFO, {
			Position = UDim2.fromScale(0.5, 0.5),
		}):Play()

		SoundController:PlaySound("StoreChime")
	end)

	closeButton.Activated:Connect(function()
		isEnabled = false
		UIStateController:SetState(true)
		shopMenuFrame.Visible = false
	end)

	for _, button in buttonsForPurchase do
		local productId = button:GetAttribute("Id")
		local name = button:GetAttribute("Name")

		button.Activated:Connect(function()
			if name then
				if ownedPasses[name] == true then
					NotificationController:Notify("You already own this pass!", "Red")
					return
				end
			end
			MarketplaceService:PromptProductPurchase(localPlayer, productId)
		end)
	end

	for _, button in buttonsForGift do
		local productId = button:GetAttribute("Id")

		button.Activated:Connect(function()
			isEnabled = false
			UIStateController:SetState(true)
			shopMenuFrame.Visible = false

			GiftController:Open(productId)
		end)
	end

	for i, v in BoxIndex.SixSevenBox.Drops do
		local template = (items:FindFirstChild("ItemTemplate") :: Frame):Clone()
		template.Parent = items
		template.Visible = true

		local imageOfTheNeeDohThatIsAButtonForSomeReasonPleaseDontPmo = template:FindFirstChild("Item")
		imageOfTheNeeDohThatIsAButtonForSomeReasonPleaseDontPmo.Image = NeeDohIndex[v.Id].PortraitId

		local percentage = template:FindFirstChild("Percentage")
		percentage.Text = v.BaseWeight .. "%"
	end
end

return ShopController
