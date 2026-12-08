local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local BoxIndex = require(ReplicatedStorage.SharedModules.Data.BoxIndex)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Types = require(ReplicatedStorage.SharedModules.Data.Types)
local PlayerAddition = require(ReplicatedStorage.SharedModules.Libraries.PlayerAddition)
local PlayerDataService = require(ServerStorage.ServerModules.Services.PlayerDataService)
local Replica = require(ServerStorage.ReplicaServer)

local purchaseBoxEvent = Net:RemoteEvent("PurchaseBoxEvent")
local toggleAutoBuyEvent = Net:RemoteEvent("ToggleAutoBuyEvent")
local notificationEvent = Net:RemoteEvent("NotificationEvent")
local restockedEvent = Net:RemoteEvent("RestockedEvent")
local playUISoundEvent = Net:RemoteEvent("PlayUISoundEvent")

local shopReplica: Replica.Replica = nil
local activeAutoBuys = {}

local BoxShopService = {}

BoxShopService.Tokens = {
	ShopState = Replica.Token(Constants.SHOP_STATE_TOKEN),
}

local function getPlayerBoxesBought(player: Player, boxId: string): number
	local userIdStr = tostring(player.UserId)
	local userBought = shopReplica.Data.BoxesBought[userIdStr]
	if not userBought then
		return 0
	end
	return userBought[boxId] or 0
end

local function addPlayerBoxesBought(player: Player, boxId: string, amount: number)
	local userIdStr = tostring(player.UserId)
	if not shopReplica.Data.BoxesBought[userIdStr] then
		shopReplica:Set({ "BoxesBought", userIdStr }, {})
	end
	
	local current = getPlayerBoxesBought(player, boxId)
	shopReplica:Set({ "BoxesBought", userIdStr, boxId }, current + amount)
end

local function processAutoBuyForPlayer(player: Player)
	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return
	end

	local playerAutoBuys = activeAutoBuys[player]
	if not playerAutoBuys then
		return
	end

	local playerCash = replica.Data.Cash or 0
	local playerRebirths = replica.Data.Rebirths or 0

	for boxId, isEnabled in pairs(playerAutoBuys) do
		if not isEnabled then
			continue
		end

		local boxData = BoxIndex[boxId]
		if not boxData or boxData.IsPaid then
			continue
		end

		local req = boxData.AutoBuyRebirthReq or boxData.RebirthReq or 0
		if playerRebirths < req then
			continue
		end

		local cost = boxData.Cost
		if cost <= 0 then
			continue
		end

		local maxAffordable = math.floor(playerCash / cost)
		if maxAffordable <= 0 then
			continue
		end

		local currentStock = math.huge
		if boxData.MaxStock ~= math.huge then
			currentStock = shopReplica.Data.Stocks[boxId] or 0
		end

		local maxAllowedByLimit = math.huge
		local currentBought = getPlayerBoxesBought(player, boxId)
		if boxData.BuyLimit then
			maxAllowedByLimit = math.max(0, boxData.BuyLimit - currentBought)
		end

		local amountToBuy = math.min(maxAffordable, currentStock, maxAllowedByLimit)

		if amountToBuy > 0 then
			playerCash -= (cost * amountToBuy)
			replica:Set({ "Cash" }, playerCash)

			addPlayerBoxesBought(player, boxId, amountToBuy)

			if boxData.MaxStock ~= math.huge then
				shopReplica:Set({ "Stocks", boxId }, currentStock - amountToBuy)
			end

			replica:Set({ "Gems" }, replica.Data.Gems + 20)
			notificationEvent:FireClient(player, "+20 Gems from Auto Buy.", "Green")
			PlayerDataService:GrantBox(player, boxId, amountToBuy)
			notificationEvent:FireClient(
				player,
				"+" .. amountToBuy .. " " .. boxData.DisplayName .. " from Auto Buy.",
				"Green"
			)
		end
	end
end

local function processGlobalAutoBuy()
	for player, _ in pairs(activeAutoBuys) do
		if player.Parent then
			processAutoBuyForPlayer(player)
		end
	end
end

local function restockShop(): ()
	local newStocks = {}
	for boxId, boxData in pairs(BoxIndex) do
		if boxData.MaxStock ~= math.huge then
			newStocks[boxId] = boxData.MaxStock
		end
	end

	shopReplica:Set({ "Stocks" }, newStocks)
	shopReplica:Set({ "NextRestock" }, os.time() + Constants.RESTOCK_INTERVAL)
	shopReplica:Set({ "BoxesBought" }, {})

	notificationEvent:FireAllClients("Shop restocked!", "Green")
	restockedEvent:FireAllClients()

	processGlobalAutoBuy()
end

local function startRestockLoop(): ()
	restockShop()
	task.spawn(function()
		while task.wait(1) do
			if os.time() >= shopReplica.Data.NextRestock then
				restockShop()
			end
		end
	end)
end

function BoxShopService:ProcessReceipt(receiptInfo): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if receiptInfo.ProductId == Constants.PRODUCT_IDS.PRODUCTS.RESTOCK then
		restockShop()
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local purchasedBoxId = nil
	for boxId, boxData in pairs(BoxIndex) do
		if boxData.ProductId == receiptInfo.ProductId then
			purchasedBoxId = boxId
			break
		end
	end

	if purchasedBoxId then
		addPlayerBoxesBought(player, purchasedBoxId, 10)

		PlayerDataService:GrantBox(player, purchasedBoxId, 10)
		notificationEvent:FireClient(player, "+10 " .. BoxIndex[purchasedBoxId].DisplayName .. "!", "Green")
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function BoxShopService.Init(): ()
	shopReplica = Replica.New({
		Token = BoxShopService.Tokens.ShopState,
		Data = {
			Stocks = {},
			NextRestock = 0,
			BoxesBought = {},
		},
	})

	shopReplica:Replicate()
	startRestockLoop()

	purchaseBoxEvent.OnServerEvent:Connect(function(player, boxId)
		local boxData: Types.Box = BoxIndex[boxId]
		if not boxData or boxData.IsPaid then
			return
		end

		local replica = PlayerDataService:GetReplica(player)
		if not replica then
			return
		end

		local playerRebirths = replica.Data.Rebirths or 0
		if playerRebirths < boxData.RebirthReq then
			return
		end

		local currentBought = getPlayerBoxesBought(player, boxId)
		if boxData.BuyLimit and currentBought >= boxData.BuyLimit then
			return
		end

		if boxData.MaxStock ~= math.huge then
			local currentStock = shopReplica.Data.Stocks[boxId] or 0
			if currentStock <= 0 then
				return
			end
		end

		if replica.Data.Cash < boxData.Cost then
			return
		end

		replica:Set({ "Cash" }, replica.Data.Cash - boxData.Cost)

		addPlayerBoxesBought(player, boxId, 1)

		if boxData.MaxStock ~= math.huge then
			shopReplica:Set({ "Stocks", boxId }, shopReplica.Data.Stocks[boxId] - 1)
		end

		PlayerDataService:GrantBox(player, boxId)
		playUISoundEvent:FireClient(player, "Spend")
		notificationEvent:FireClient(player, "+1 " .. boxData.DisplayName .. "!", "Green")
	end)

	toggleAutoBuyEvent.OnServerEvent:Connect(function(player, boxId, isEnabled)
		local boxData = BoxIndex[boxId]
		if not boxData then
			return
		end

		if isEnabled then
			local replica = PlayerDataService:GetReplica(player)
			if not replica then
				return
			end

			local playerRebirths = replica.Data.Rebirths or 0
			local req = boxData.AutoBuyRebirthReq or boxData.RebirthReq or 0

			if playerRebirths < req then
				return
			end
		end

		if not activeAutoBuys[player] then
			activeAutoBuys[player] = {}
		end

		if isEnabled then
			notificationEvent:FireClient(player, "Auto-buy ENABLED for " .. boxData.DisplayName .. ".")
			activeAutoBuys[player][boxId] = true
			processAutoBuyForPlayer(player)
		else
			notificationEvent:FireClient(player, "Auto-buy DISABLED for " .. boxData.DisplayName .. ".")
			activeAutoBuys[player][boxId] = nil
		end
	end)

	PlayerAddition:BindPlayerRemoving(function(player)
		activeAutoBuys[player] = nil
		
		local userIdStr = tostring(player.UserId)
		if shopReplica.Data.BoxesBought[userIdStr] then
			shopReplica:Set({ "BoxesBought", userIdStr }, nil)
		end
	end)
end

return BoxShopService