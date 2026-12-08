local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local Offers = require("../Core/Offers")
local AutoSellService = require(script.Parent.AutoSellService)
local BoxShopService = require(script.Parent.BoxShopService)
local GiftService = require(script.Parent.GiftService)
local LimitedItemService = require(script.Parent.LimitedItemService)
local OfflineIncomeService = require(script.Parent.OfflineIncomeService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local PlotService = require(script.Parent.PlotService)
local RebirthService = require(script.Parent.RebirthService)
local ServerBoostService = require(script.Parent.ServerBoostService)
local ShopService = require(script.Parent.ShopService)
local SpinWheelService = require(script.Parent.SpinWheelService)

local playUISoundEvent: RemoteEvent = Net:RemoteEvent("PlayUISoundEvent")

local receiptHandlers = {
	GiftService,
	LimitedItemService,
	Offers,
	OfflineIncomeService,
	BoxShopService,
	PlotService,
	ShopService,
	ServerBoostService,
	AutoSellService,
	SpinWheelService,
	RebirthService,
}

local PurchaseReceiptService = {}

function PurchaseReceiptService.Init(): ()
	MarketplaceService.ProcessReceipt = function(receiptInfo): Enum.ProductPurchaseDecision
		for _, service in receiptHandlers do
			local decision = service:ProcessReceipt(receiptInfo)

			if decision == Enum.ProductPurchaseDecision.PurchaseGranted then
				local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
				playUISoundEvent:FireClient(player, "ChaChing")
				PlayerDataService:AddRobuxSpent(player, receiptInfo.CurrencySpent)
				return decision
			end
		end

		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

return PurchaseReceiptService
