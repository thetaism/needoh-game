local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local BoxIndex = require(ReplicatedStorage.SharedModules.Data.BoxIndex)
local PlayerDataService = require(ServerStorage.ServerModules.Services.PlayerDataService)
local LuckService = require(script.Parent.LuckService)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local notificationEvent = Net:RemoteEvent("NotificationEvent")
local claimFreeSpinEvent = Net:RemoteEvent("ClaimFreeSpinEvent")
local requestSpinEvent = Net:RemoteEvent("RequestSpinEvent")
local spinResultEvent = Net:RemoteEvent("SpinResultEvent")

local SpinWheelService = {}
local processingSpins = {}

local function formatSpinGrantMessage(amount: number): string
	local spinAmount = math.max(0, math.floor(tonumber(amount) or 0))
	local spinLabel = if spinAmount == 1 then "Spin" else "Spins"
	return string.format("+%d %s!", spinAmount, spinLabel)
end

local function getWeightedReward(player: Player)
	local rewards = Constants.SPIN_WHEEL_REWARDS
	local luckMultiplier = LuckService:GetSpinLuck(player)

	local totalWeight = 0
	local weightedPool = {}

	for index, reward in rewards do
		local weight = reward.Weight

		if weight <= 10 then
			weight *= luckMultiplier
		end

		totalWeight += weight
		table.insert(weightedPool, { Index = index, Weight = weight, Reward = reward })
	end

	local randomRoll = math.random() * totalWeight
	local currentWeight = 0

	for _, item in weightedPool do
		currentWeight += item.Weight
		if randomRoll <= currentWeight then
			return item.Index, item.Reward
		end
	end

	return 1, rewards[1]
end

function SpinWheelService:GrantSpins(player: Player, amount: number)
	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return
	end

	local spinAmount = math.max(0, math.floor(tonumber(amount) or 0))
	if spinAmount <= 0 then
		return
	end

	replica:Set({ "Spins" }, (replica.Data.Spins or 0) + spinAmount)
	notificationEvent:FireClient(player, formatSpinGrantMessage(spinAmount), "Gold")
end

function SpinWheelService:RequestSpin(player: Player)
	if processingSpins[player.UserId] then
		notificationEvent:FireClient(player, "Please wait before spinning again.", "Red")
		spinResultEvent:FireClient(player, nil)
		return
	end

	processingSpins[player.UserId] = true

	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		processingSpins[player.UserId] = nil
		spinResultEvent:FireClient(player, nil)
		return
	end

	local currentFastSpinEndTime = replica.Data.FastSpinEndTime or 0
	local hasTempFastSpin = os.time() < currentFastSpinEndTime
	local fastSpin = replica.Data.Passes.FastSpin or hasTempFastSpin

	local currentSpins = replica.Data.Spins or 0
	if currentSpins <= 0 then
		notificationEvent:FireClient(player, "You don't have any spins!", "Red")
		processingSpins[player.UserId] = nil
		spinResultEvent:FireClient(player, nil)
		return
	end

	replica:Set({ "Spins" }, currentSpins - 1)

	local chosenRewardIndex, chosenReward = getWeightedReward(player)

	local rewardMessage = "You won: "
	if chosenReward.Type == "Cash" then
		PlayerDataService:GiveCash(player, chosenReward.Amount)
		rewardMessage ..= "$" .. Functions.FormatCash(chosenReward.Amount) .. " Cash!"
	elseif chosenReward.Type == "Box" then
		PlayerDataService:GrantBox(player, chosenReward.Id, chosenReward.Amount)
		local box = BoxIndex[chosenReward.Id]
		rewardMessage ..= string.format("%d %s!", chosenReward.Amount, box.DisplayName)
	elseif chosenReward.Type == "NeeDoh" then
		PlayerDataService:AddNeeDoh(player, chosenReward.Id)
		local neeDoh = NeeDohIndex[chosenReward.Id]
		rewardMessage ..= string.format("%s NeeDoh!", neeDoh.DisplayName)
	elseif chosenReward.Type == "Spins" then
		replica:Set({ "Spins" }, replica.Data.Spins + chosenReward.Amount)
		rewardMessage ..= string.format("%s extra spin(s)!", chosenReward.Amount)
	end

	processingSpins[player.UserId] = nil
	spinResultEvent:FireClient(player, chosenRewardIndex, rewardMessage, fastSpin)
end

function SpinWheelService:ClaimFreeSpin(player: Player)
	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return
	end

	local lastClaim = replica.Data.LastFreeSpinClaim or 0
	local currentTime = os.time()

	if currentTime - lastClaim >= Constants.DAY_IN_SECONDS then
		self:GrantSpins(player, 1)
		replica:Set({ "LastFreeSpinClaim" }, currentTime)
		notificationEvent:FireClient(player, "You claimed your daily free spin!", "Green")
	end
end

function SpinWheelService:GrantTemporaryFastSpin(player: Player, durationInSeconds: number)
	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return
	end

	local currentEndTime = replica.Data.FastSpinEndTime or 0
	local now = os.time()

	local newEndTime = math.max(currentEndTime, now) + durationInSeconds

	replica:Set({ "FastSpinEndTime" }, newEndTime)

	local minutes = math.floor(durationInSeconds / 60)
	notificationEvent:FireClient(player, string.format("You received %d minutes of Fast Spin!", minutes), "Green")
end

function SpinWheelService:ProcessReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if receiptInfo.ProductId == Constants.PRODUCT_IDS.SPINS.ONE_SPIN then
		self:GrantSpins(player, 1)
	elseif receiptInfo.ProductId == Constants.PRODUCT_IDS.SPINS.THREE_SPINS then
		self:GrantSpins(player, 3)
		LuckService:SetSpinLuck(player, 2)
	elseif receiptInfo.ProductId == Constants.PRODUCT_IDS.SPINS.TEN_SPINS then
		self:GrantSpins(player, 10)
		LuckService:SetSpinLuck(player, 3)
	end

	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function SpinWheelService.Init(): ()
	PlayerDataService.PlayerReplicaAdded:Connect(function(_, replica)
		if replica.Data.LastFreeSpinClaim == nil or replica.Data.LastFreeSpinClaim == 0 then
			replica:Set({ "LastFreeSpinClaim" }, os.time())
		end
	end)

	requestSpinEvent.OnServerEvent:Connect(function(player: Player)
		SpinWheelService:RequestSpin(player)
	end)

	claimFreeSpinEvent.OnServerEvent:Connect(function(player: Player)
		SpinWheelService:ClaimFreeSpin(player)
	end)
end

return SpinWheelService
