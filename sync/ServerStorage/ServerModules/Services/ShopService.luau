local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerDataService = require(script.Parent.PlayerDataService)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local ShopService = {}
local notificationEvent = Net:RemoteEvent("NotificationEvent")

function ShopService:ProcessReceipt(receiptInfo): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	
	local replica = PlayerDataService:GetReplica(player)
	if not replica then return Enum.ProductPurchaseDecision.NotProcessedYet end
	
	local currentRebirths: number = replica.Data.Rebirths or 0

	for _, info in Constants.PRODUCT_IDS.CASH do
		if info.ProductId == receiptInfo.ProductId then
			PlayerDataService:GiveCash(player, info.Amount * (currentRebirths / 2 + 1))
			notificationEvent:FireClient(
				player,
				"$" .. Functions.FormatCash(info.Amount) .. " purchased successfully!",
				"Green"
			)

			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end

	for name, id in Constants.PRODUCT_IDS.PASSES do
		if id == receiptInfo.ProductId then
			local replica = PlayerDataService:GetReplica(player)
			if not replica then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end

			replica:Set({ "Passes", name }, true)
			notificationEvent:FireClient(player, "Pass successfully purchased! Enjoy!", "Green")

			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end

	for i, v in Constants.PRODUCT_IDS.BOXES.SIX_SEVEN_BOX do
		if receiptInfo.ProductId == v then
			PlayerDataService:GrantBox(player, "SixSevenBox", i)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end

	return Enum.ProductPurchaseDecision.NotProcessedYet
end

return ShopService
