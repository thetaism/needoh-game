local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local BoxIndex = require(ReplicatedStorage.SharedModules.Data.BoxIndex)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local PlayerDataService = require(ServerStorage.ServerModules.Services.PlayerDataService)

local giftRequestEvent = Net:RemoteEvent("GiftRequestEvent")
local notificationEvent = Net:RemoteEvent("NotificationEvent")

local GiftService = {}

local activeGiftingSessions = {}

local function getProductDetails(productId: number)
	for category, items in Constants.PRODUCT_IDS do
		if category == "CASH" then
			for _, info in items do
				if info.ProductId == productId then
					return category, info.Amount
				end
			end
		elseif category == "PRODUCTS" or category == "PASSES" then
			for name, id in items do
				if id == productId then
					return category, name
				end
			end
		end
	end
	for boxId, boxData in BoxIndex do
		if boxData.ProductId == productId then
			return "Boxes", boxId
		end
	end
	return nil, nil
end

function GiftService:RegisterGiftIntent(buyer: Player, recipientUserId: number, productId: number)
	if buyer.UserId == recipientUserId then
		return false
	end

	local recipient = Players:GetPlayerByUserId(recipientUserId)
	if not recipient then
		notificationEvent:FireClient(buyer, "Recipient is not in the server.", "Red")
		return false
	end

	local category, itemName = getProductDetails(productId)
	if not category then
		warn("No valid product ID found in Constants.PRODUCT_IDS.")
		return false
	end

	local replica = PlayerDataService:GetReplica(recipient)
	if not replica then
		notificationEvent:FireClient(buyer, "Recipient's data is still loading. Try again in a moment!", "Red")
		return false
	end

	if category == "PASSES" then
		if replica.Data.Passes and replica.Data.Passes[itemName] == true then
			notificationEvent:FireClient(buyer, recipient.DisplayName .. " already owns this pass!", "Red")
			return false
		end
	end

	activeGiftingSessions[buyer.UserId] = recipientUserId
	return true
end

function GiftService:ProcessReceipt(receiptInfo): Enum.ProductPurchaseDecision
	local buyerId = receiptInfo.PlayerId
	local productId = receiptInfo.ProductId

	local recipientId = activeGiftingSessions[buyerId]

	if not recipientId then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local targetUserId = recipientId
	local buyer = Players:GetPlayerByUserId(buyerId)
	local recipient = Players:GetPlayerByUserId(targetUserId)

	if not recipient then
		warn("Gift Receipt paused: Recipient left the server.")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local replica = PlayerDataService:GetReplica(recipient)
	if not replica then
		warn("Gift Receipt paused: Recipient data still loading.")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local category, itemName = getProductDetails(productId)
	local rewarded = false

	if category == "PASSES" then
		replica:Set({ "Passes", itemName }, true)
		rewarded = true
	elseif category == "CASH" then
		PlayerDataService:GiveCash(recipient, itemName)
		rewarded = true
	end

	if not rewarded then
		for boxId, boxData in BoxIndex do
			if boxData.ProductId == receiptInfo.ProductId then
				PlayerDataService:GrantBox(recipient, boxId, 10)
				break
			end
		end
	end

	if rewarded then
		activeGiftingSessions[buyerId] = nil
		if buyer then
			notificationEvent:FireClient(buyer, "Successfully gifted to " .. recipient.Name .. "!", "Green")
			notificationEvent:FireClient(recipient, "You have received a gift from " .. buyer.Name .. "!", "Green")
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function GiftService.Start()
	giftRequestEvent.OnServerEvent:Connect(function(player, recipientUserId, productId)
		local success = GiftService:RegisterGiftIntent(player, recipientUserId, productId)

		if success then
			MarketplaceService:PromptProductPurchase(player, productId)
		end
	end)
end

return GiftService
