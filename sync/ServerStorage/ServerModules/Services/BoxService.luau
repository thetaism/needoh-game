local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local LuckService = require(script.Parent.LuckService)
local SellService = require(script.Parent.SellService)
local ReplicaServer = require(ServerStorage.ReplicaServer)
local BoxIndex = require(ReplicatedStorage.SharedModules.Data.BoxIndex)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Types = require(ReplicatedStorage.SharedModules.Data.Types)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local PlayerDataService = require("./PlayerDataService")

local openBoxEvent = Net:RemoteEvent("OpenBoxEvent")
local deleteBoxEvent = Net:RemoteEvent("DeleteBoxEvent")
local notificationEvent = Net:RemoteEvent("NotificationEvent")
local globalChatEvent = Net:RemoteEvent("GlobalChatEvent")

local BoxService = {}

local function getRarestDropId(drops)
	local rarestDrop = drops[1]
	for _, drop in drops do
		if drop.BaseWeight < rarestDrop.BaseWeight then
			rarestDrop = drop
		end
	end
	return rarestDrop.Id
end

local function rollForLoot(
	drops: { { Id: string, BaseWeight: number, Rarity: string, LuckScale: number } },
	totalLuckBoost: number
)
	if not drops or #drops == 0 then
		return nil
	end

	local totalWeight = 0
	local adjustedWeights = {}

	for index, drop in drops do
		local luckMultiplier = 1 + (totalLuckBoost * (drop.LuckScale or 0))
		local weight = drop.BaseWeight * luckMultiplier
		weight = math.max(0, weight)

		adjustedWeights[index] = weight
		totalWeight += weight
	end

	local randomRoll = math.random() * totalWeight
	local currentWeight = 0

	for index, drop in drops do
		currentWeight += adjustedWeights[index]
		if randomRoll <= currentWeight then
			return drop.Id
		end
	end

	return drops[#drops].Id
end

local function onBoxOpenRequest(player: Player, boxId: string)
	local boxData = BoxIndex[boxId]

	if not boxData then
		return
	end

	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return
	end

	local consumed = PlayerDataService:ConsumeBox(player, boxId, 1)
	if not consumed then
		return
	end

	local currentPity = replica.Data.PityCounters[boxId] or 0
	local pityThreshold = boxData.PityThreshold or 50
	local rarestItemId = getRarestDropId(boxData.Drops)

	local wonNeeDohId
	local totalLuckBoost = LuckService:GetPlayerTotalLuckBoost(player)

	if currentPity + 1 >= pityThreshold then
		wonNeeDohId = rarestItemId
		replica:Set({ "PityCounters", boxId }, 0)
	else
		wonNeeDohId = rollForLoot(boxData.Drops, totalLuckBoost)

		if wonNeeDohId == rarestItemId then
			replica:Set({ "PityCounters", boxId }, 0)
		else
			replica:Set({ "PityCounters", boxId }, currentPity + 1)
		end
	end

	if not wonNeeDohId then
		return
	end

	local neeDohData = NeeDohIndex[wonNeeDohId]
	if not neeDohData then
		warn("Reward not found" .. tostring(wonNeeDohId))
		return
	end

	local rarity = neeDohData.Rarity or "Common"

	if rarity == "Mythic" or rarity == "Rare" or rarity == "Legendary" or rarity == "Epic" then
		local hexColor = Constants.RARITY_CHAT_COLORS[rarity] or "#FFFFFF"
		local message = string.format(
			'<b>%s</b> just unboxed a <font color="%s">%s!</font>',
			player.Name,
			hexColor,
			neeDohData.DisplayName or wonNeeDohId
		)
		globalChatEvent:FireAllClients(message)
	end

	local autoSellSettings = replica.Data.AutoSellSettings or {}
	local isAutoSellEnabled = autoSellSettings[rarity] == true

	if isAutoSellEnabled then
		local earnedCash = SellService:AutoSell(player, wonNeeDohId)
		openBoxEvent:FireClient(player, boxId, wonNeeDohId, true, earnedCash)
	else
		PlayerDataService:AddNeeDoh(player, wonNeeDohId)
		openBoxEvent:FireClient(player, boxId, wonNeeDohId)
	end
end

function BoxService.Init(): ()
	openBoxEvent.OnServerEvent:Connect(onBoxOpenRequest)

	deleteBoxEvent.OnServerEvent:Connect(function(player: Player, boxId: string)
		local boxData = BoxIndex[boxId]
		if not boxData then
			return
		end

		local replica = PlayerDataService:GetReplica(player)
		if not replica then
			return
		end

		replica:Set({ "Boxes", boxId }, 0)
		notificationEvent:FireClient(player, "Deleted all of " .. boxData.DisplayName .. ".", "Normal")
	end)
end

return BoxService
