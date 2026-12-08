local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local ReplicaServer = require(ServerStorage.ReplicaServer)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local PlayerAddition = require(ReplicatedStorage.SharedModules.Libraries.PlayerAddition)
local PlayerDataService = require(ServerStorage.ServerModules.Services.PlayerDataService)

local MINIMUM_OFFLINE_TIME = 1

local offlineIncomeEvent = Net:RemoteEvent("OfflineIncomeEvent")
local purchaseSuccessEvent = Net:RemoteEvent("PurchaseSuccessEvent")
local notificationEvent = Net:RemoteEvent("NotificationEvent")

local pendingOfflineCache = {}

local OfflineIncomeService = {}

local function calculatePlotIncomePerSecond(replica): number
	local totalCPS = 0
	local currentRebirths = replica.Data.Rebirths or 0
	local rebirthMultiplier = 1 + (currentRebirths * Constants.INCOME_BOOST_PER_REBIRTH)

	for _, neeDohId in pairs(replica.Data.Plot) do
		if not neeDohId then
			continue
		end

		local neeDohData = NeeDohIndex[neeDohId]
		local baseCPS = neeDohData and (neeDohData.CashPerSecond or neeDohData.CashPerTick) or 0

		totalCPS += baseCPS
	end

	return totalCPS * rebirthMultiplier
end

function OfflineIncomeService:ProcessOfflineIncome(player: Player, replica: ReplicaServer.Replica): ()
	local currentTime = os.time()
	local lastSeen = replica.Data.LastSeen or 0
	local hasDoubleOfflinePass = replica.Data.Passes and replica.Data.Passes.DoubleOfflineIncome

	local secondsAway = 0
	local totalOfflineEarnings = 0

	if lastSeen > 0 then
		secondsAway = math.min(currentTime - lastSeen, Constants.MAX_OFFLINE_TIME_SECONDS)

		if secondsAway > MINIMUM_OFFLINE_TIME then
			local incomePerSecond = calculatePlotIncomePerSecond(replica)
			totalOfflineEarnings = math.floor(incomePerSecond * secondsAway)
		end
	end

	if totalOfflineEarnings > 0 then
		pendingOfflineCache[player] = totalOfflineEarnings

		if hasDoubleOfflinePass then
			replica:Set({ "Cash" }, (replica.Data.Cash or 0) + (totalOfflineEarnings * 2))
			offlineIncomeEvent:FireClient(
				player,
				totalOfflineEarnings * 2,
				(totalOfflineEarnings * 10 - totalOfflineEarnings) * 2
			)
		else
			replica:Set({ "Cash" }, (replica.Data.Cash or 0) + totalOfflineEarnings)
			offlineIncomeEvent:FireClient(
				player,
				totalOfflineEarnings,
				totalOfflineEarnings * 10 - totalOfflineEarnings
			)
		end
	else
		offlineIncomeEvent:FireClient(player, 0, 0)
	end

	replica:Set({ "LastSeen" }, currentTime)
end

function OfflineIncomeService:ProcessReceipt(receiptInfo): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if receiptInfo.ProductId == Constants.PRODUCT_IDS.PRODUCTS.TEN_TIMES_OFFLINE_INCOME then
		local originalAmount = pendingOfflineCache[player]

		if originalAmount and originalAmount > 0 then
			local replica = PlayerDataService:GetReplica(player)
			if replica then
				local hasDoublePass = replica.Data.Passes and replica.Data.Passes.DoubleOfflineIncome
				local passMultiplier = hasDoublePass and 2 or 1

				local amountAlreadyClaimed = originalAmount * passMultiplier

				local targetTotal = (originalAmount * 10) * passMultiplier
				local additionalAmountToGive = targetTotal - amountAlreadyClaimed

				replica:Set({ "Cash" }, (replica.Data.Cash or 0) + additionalAmountToGive)
				pendingOfflineCache[player] = nil

				purchaseSuccessEvent:FireClient(player, Constants.PRODUCT_IDS.PRODUCTS.TEN_TIMES_OFFLINE_INCOME)

				notificationEvent:FireClient(player, "Claimed x10 cash from offline earnings!", "Green")

				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function OfflineIncomeService.Init(): ()
	PlayerDataService.PlayerReplicaAdded:Connect(function(player, replica)
		OfflineIncomeService:ProcessOfflineIncome(player, replica)
	end)

	PlayerAddition:BindPlayerRemoving(function(player)
		pendingOfflineCache[player] = nil
	end)
end

function OfflineIncomeService.Start(): ()
	offlineIncomeEvent.OnServerEvent:Connect(function(player)
		pendingOfflineCache[player] = nil
	end)
end

return OfflineIncomeService
