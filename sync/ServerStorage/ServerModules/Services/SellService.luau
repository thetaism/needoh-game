local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local PlayerDataService = require(script.Parent.PlayerDataService) -- Adjust to your path
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local sellNeeDohEvent = Net:RemoteEvent("SellNeeDohEvent")
local notificationEvent = Net:RemoteEvent("NotificationEvent")

local SellService = {}

function SellService:GetPrice(neeDohId: string): number
	local neeDohData = NeeDohIndex[neeDohId]
	if not neeDohData then
		return 0
	end

	if neeDohData.Price then
		return neeDohData.Price
	end

	local rarity = neeDohData.Rarity or "Common"
	local priceMap = {
		["Common"] = 50,
		["Uncommon"] = 150,
		["Rare"] = 500,
		["Epic"] = 1500,
		["Legendary"] = 5000,
		["Mythic"] = 25000,
	}
	return priceMap[rarity] or 50
end

function SellService:SellFromInventory(player: Player, indicesToSell: { number })
	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return
	end

	local inventory = replica.Data.Inventory

	if type(indicesToSell) ~= "table" or #indicesToSell == 0 then
		return
	end

	table.sort(indicesToSell, function(a, b)
		return a > b
	end)

	local totalCashEarned = 0

	for _, index in indicesToSell do
		if type(index) ~= "number" or index < 1 or index > #inventory then
			continue
		end

		local neeDohId = inventory[index]
		if neeDohId then
			totalCashEarned += SellService:GetPrice(neeDohId)

			PlayerDataService:RemoveNeeDoh(player, index)
		end
	end

	if totalCashEarned > 0 then
		local currentCash = replica.Data.Cash or 0
		replica:Set({ "Cash" }, currentCash + totalCashEarned)
		notificationEvent:FireClient(
			player,
			"$" .. Functions.FormatCash(totalCashEarned) .. " earned from selling your inventory!",
			"Green"
		)
	end
end

function SellService:AutoSell(player: Player, neeDohId: string): number
	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return 0
	end

	local sellPrice = SellService:GetPrice(neeDohId)

	if sellPrice > 0 then
		local currentCash = replica.Data.Cash or 0
		replica:Set({ "Cash" }, currentCash + sellPrice)
	end

	return sellPrice
end

function SellService.Init(): ()
	sellNeeDohEvent.OnServerEvent:Connect(function(player: Player, indicesToSell: { number })
		SellService:SellFromInventory(player, indicesToSell)
	end)
end

return SellService
