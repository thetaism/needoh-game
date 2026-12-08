local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerDataService = require(script.Parent.PlayerDataService)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local PlayerAddition = require(ReplicatedStorage.SharedModules.Libraries.PlayerAddition)

local StockDataStore = DataStoreService:GetDataStore("GlobalItemStock")
local notificationEvent = Net:RemoteEvent("NotificationEvent")
local updateStockEvent = Net:RemoteEvent("UpdateStockEvent")

local LimitedItemService = {}

function LimitedItemService:ProcessReceipt(receiptInfo): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if receiptInfo.ProductId == Constants.PRODUCT_IDS.LIMITED_STOCK.STRAWBERRY_ELEPHANT.ProductId then
		local purchaseGranted = false
		local outOfStock = false
		local elephantStock = 0

		local success, errorMessage = pcall(function()
			StockDataStore:UpdateAsync(tostring(receiptInfo.ProductId), function(currentSales)
				currentSales = currentSales or 0

				if currentSales >= Constants.PRODUCT_IDS.LIMITED_STOCK.STRAWBERRY_ELEPHANT.Stock then
					outOfStock = true
					return currentSales
				else
					purchaseGranted = true
					elephantStock = currentSales + 1
					return elephantStock
				end
			end)
		end)

		if not success then
			warn("DataStore failed " .. tostring(errorMessage))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		if outOfStock then
			notificationEvent:FireClient(player, "This item just sold out!", "Red")

			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		if purchaseGranted then
			PlayerDataService:AddNeeDoh(player, "StrawberryElephant")
			notificationEvent:FireClient(player, "Successfully purchased Strawberry Elephant!", "Green")
			updateStockEvent:FireAllClients(
				receiptInfo.ProductId,
				Constants.PRODUCT_IDS.LIMITED_STOCK.STRAWBERRY_ELEPHANT.Stock - elephantStock
			)

			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end

	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function LimitedItemService.Init(): ()
	PlayerAddition:BindPlayer(function(player: Player)
		local success, currentSales = pcall(function()
			return StockDataStore:GetAsync(
				tostring(Constants.PRODUCT_IDS.LIMITED_STOCK.STRAWBERRY_ELEPHANT.ProductId .. "1")
			)
		end)

		if success and currentSales then
			updateStockEvent:FireClient(
				player,
				Constants.PRODUCT_IDS.LIMITED_STOCK.STRAWBERRY_ELEPHANT.ProductId,
				Constants.PRODUCT_IDS.LIMITED_STOCK.STRAWBERRY_ELEPHANT.Stock - currentSales
			)
		end
	end)
end

return LimitedItemService
