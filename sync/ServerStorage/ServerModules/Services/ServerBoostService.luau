local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local BOOST_DURATION = 1200

local updateServerLuckDurationEvent = Net:RemoteEvent("UpdateServerLuckDurationEvent")

local ServerBoostService = {}

function ServerBoostService:ActivateServerLuck(buyer: Player)
	local currentEndTime = ReplicatedStorage:GetAttribute("ServerLuckEndTime") or 0
	local now = os.time()
	local newEndTime = math.max(currentEndTime, now) + BOOST_DURATION
	ReplicatedStorage:SetAttribute("ServerLuckEndTime", newEndTime)

	local notificationEvent = Net:RemoteEvent("NotificationEvent")
	notificationEvent:FireAllClients(buyer.DisplayName .. " bought 2x LUCK for the whole server!", "Green")
end

function ServerBoostService:IsLuckActive(): boolean
	local endTime = ReplicatedStorage:GetAttribute("ServerLuckEndTime") or 0
	return os.time() < endTime
end

function ServerBoostService:ProcessReceipt(receiptInfo): Enum.ProductPurchaseDecision
	if receiptInfo.ProductId == Constants.PRODUCT_IDS.PRODUCTS.SERVER_LUCK then
		local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		if player then
			ServerBoostService:ActivateServerLuck(player)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function ServerBoostService.Init(): ()
	ReplicatedStorage:GetAttributeChangedSignal("ServerLuckEndTime"):Connect(function()
		local endTime = ReplicatedStorage:GetAttribute("ServerLuckEndTime")
		if not endTime then
			return
		end
	end)
end

return ServerBoostService
