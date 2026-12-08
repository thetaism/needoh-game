local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local PlayerDataService = require(script.Parent.PlayerDataService)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local toggleAutoSellEvent = Net:RemoteEvent("ToggleAutoSellEvent")
local notificationEvent = Net:RemoteEvent("NotificationEvent")

local AutoSellService = {}

function AutoSellService:ProcessReceipt(receiptInfo): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if receiptInfo.ProductId == Constants.PRODUCT_IDS.PASSES.AutoSell then
		replica:Set({ "Passes", "AutoSell" }, true)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function AutoSellService.Init(): ()
	toggleAutoSellEvent.OnServerEvent:Connect(function(player: Player, rarity: string)
		local replica = PlayerDataService:GetReplica(player)
		if not replica then
			return
		end

		if not replica.Data.Passes.AutoSell then
			print("player dont own the pass")
			return
		end

		local validRarities =
			{ Common = true, Uncommon = true, Rare = true, Epic = true, Legendary = true, Mythic = true }
		if not validRarities[rarity] then
			return
		end

		local currentSettings = replica.Data.AutoSellSettings
		local currentState = currentSettings[rarity] or false

		replica:Set({ "AutoSellSettings", rarity }, not currentState)
		if not currentState then
			notificationEvent:FireClient(player, "Auto-sell for " .. rarity .. " ENABLED!", "Green")
		else
			notificationEvent:FireClient(player, "Auto-sell for " .. rarity .. " DISABLED.")
		end
	end)
end

return AutoSellService
