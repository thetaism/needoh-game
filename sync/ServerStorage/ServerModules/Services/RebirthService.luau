local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local PlayerDataService = require(ServerStorage.ServerModules.Services.PlayerDataService)
local PlotService = require(ServerStorage.ServerModules.Services.PlotService)

local rebirthEvent = Net:RemoteEvent("RebirthEvent")
local notificationEvent = Net:RemoteEvent("NotificationEvent")

local RebirthService = {}

local function grantRebirthRewards(player: Player, replica: any, newRebirthNumber: number, sendNotifications: boolean)
	local rewardTable = Constants.REBIRTH_REWARDS[newRebirthNumber]
	if not rewardTable then
		return
	end

	for _, reward in rewardTable do
		if reward.Type == "NeeDoh" then
			PlayerDataService:AddNeeDoh(player, reward.Id)
			if sendNotifications then
				notificationEvent:FireClient(
					player,
					"+1 " .. NeeDohIndex[reward.Id].DisplayName .. " from rebirth.",
					"Green",
					7
				)
			end
		elseif reward.Type == "Cash" then
			replica:Set({ "Cash" }, reward.Amount)
			if sendNotifications then
				notificationEvent:FireClient(
					player,
					"+$" .. Functions.FormatCash(reward.Amount) .. " from rebirth.",
					"Green",
					7
				)
			end
		end
	end
end

function RebirthService:ProcessReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return
	end

	if receiptInfo.ProductId == Constants.PRODUCT_IDS.PRODUCTS.SKIP_REBIRTH then
		local currentRebirths = replica.Data.Rebirths or 0

		replica:Set({ "Cash" }, 0)

		local newRebirthNumber = currentRebirths + 1
		replica:Set({ "Rebirths" }, newRebirthNumber)

		notificationEvent:FireClient(player, "Skipping rebirth...", "Green")

		grantRebirthRewards(player, replica, newRebirthNumber, false)

		rebirthEvent:FireClient(player, replica.Data.Rebirths)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function RebirthService.Init(): ()
	rebirthEvent.OnServerEvent:Connect(function(player)
		local replica = PlayerDataService:GetReplica(player)
		if not replica then
			return
		end

		local currentRebirths = replica.Data.Rebirths or 0
		local cost = Functions.GetRebirthCost(currentRebirths)
		if (replica.Data.Cash or 0) >= cost then
			replica:Set({ "Cash" }, 0)

			local newRebirthNumber = currentRebirths + 1
			replica:Set({ "Rebirths" }, newRebirthNumber)

			grantRebirthRewards(player, replica, newRebirthNumber, true)

			rebirthEvent:FireClient(player, replica.Data.Rebirths)
		end
	end)
end

return RebirthService
