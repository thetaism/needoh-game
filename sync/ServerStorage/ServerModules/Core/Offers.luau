local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local PlayerDataService = require(ServerStorage.ServerModules.Services.PlayerDataService)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Types = require(ReplicatedStorage.SharedModules.Data.Types)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local notificationEvent = Net:RemoteEvent("NotificationEvent")

local Offers = {}

function Offers:ProcessReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if receiptInfo.ProductId == Constants.PRODUCT_IDS.PRODUCTS.RANDOM_NEEDOH then
		local randomNeeDohId = Functions.GetRandomKeyValue(NeeDohIndex)
		local randomNeeDoh: Types.NeeDoh = NeeDohIndex[randomNeeDohId]

		PlayerDataService:AddNeeDoh(player, randomNeeDohId)
		notificationEvent:FireClient(player, "Lucky you! You've won a " .. randomNeeDoh.DisplayName .. "!", "Green")

		return Enum.ProductPurchaseDecision.PurchaseGranted
	elseif receiptInfo.ProductId == Constants.PRODUCT_IDS.PRODUCTS.STARTER_PACK then
		PlayerDataService:AddNeeDoh(player, "SixSeven")
		PlayerDataService:GiveCash(player, 1000000)
		PlayerDataService:GrantBox(player, "SakuraBox")

		notificationEvent:FireClient(player, "Starter pack purchased!", "Green")

		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Offers.Init(): () end

return Offers
