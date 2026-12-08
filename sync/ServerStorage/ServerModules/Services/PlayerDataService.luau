local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoxIndex = require(ReplicatedStorage.SharedModules.Data.BoxIndex)
local Types = require(ReplicatedStorage.SharedModules.Data.Types)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Replica = require(ServerStorage.ReplicaServer)
local ProfileStore = require("../Libraries/ProfileStore")
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local PlayerAddition = require(ReplicatedStorage.SharedModules.Libraries.PlayerAddition)
local Signal = require(ReplicatedStorage.SharedModules.Libraries.Signal)

export type Profile = ProfileStore.Profile<Types.PlayerData>

local DATASTORE_NAME = "PlayerStore_v159"
local PROFILE_TEMPLATE: Types.PlayerData = {
	Inventory = {},
	Boxes = {},
	Plot = {},
	PlotCash = {},
	Cash = 100,
	Gems = 0,
	UnlockedSlots = {},
	Rebirths = 0,
	LastSeen = 0,
	Discovered = {},
	ClaimedDiscoveries = {},
	ClaimedSets = {},
	Passes = {
		FastSpin = false,
		Lucky = false,
		UltraLucky = false,
		DoubleOfflineIncome = false,
		DoubleCash = false,
		AutoSkip = false,
		Vip = false,
		AutoSell = false,
		AutoCollect = false,
		AutoEquipBest = false,
	},
	AutoSellSettings = {
		Common = false,
		Uncommon = false,
		Rare = false,
		Epic = false,
		Legendary = false,
		Mythic = false,
	},
	DailyRewards = {
		LastClaimed = 0,
		Streak = 0,
	},
	ActiveLuckBoosts = {},
	LastVipClaim = 0,
	Spins = 1,
	LastFreeSpinClaim = 0,
	SpinLuckMultiplier = 1,
	Settings = {
		MuteSounds = false,
		MuteMusic = false,
		AutoCollect = false,
		AutoEquipBest = false,
	},
	Playtime = 0,
	BoxesOpened = 0,
	RobuxSpent = 0,
	FastSpinEndTime = 0,
	TutorialStep = 1,
	TutorialCompleted = false,
	PityCounters = {},
	HasNotifiedJoinGroup = false,
}

local playerStore = ProfileStore.New(DATASTORE_NAME, PROFILE_TEMPLATE)
local playerReplicas: { [number]: Replica.Replica } = {}
local playerProfiles: { [number]: Profile } = {}

local claimDiscoveryEvent = Net:RemoteEvent("ClaimDiscoveryEvent")
local notificationEvent = Net:RemoteEvent("NotificationEvent")
local playUISoundEvent = Net:RemoteEvent("PlayUISoundEvent")

local PlayerDataService = {}

PlayerDataService.Tokens = {
	PlayerData = Replica.Token(Constants.PLAYER_DATA_TOKEN),
} :: {}

PlayerDataService.PlayerReplicaAdded = Signal()
PlayerDataService.NeeDohGranted = Signal()
PlayerDataService.NeeDohRemoved = Signal()

local function initializeData(player: Player): ()
	local profile = playerStore:StartSessionAsync(`User_{player.UserId}_v2`, {
		["Cancel"] = function()
			return player.Parent ~= Players
		end,
	})

	if not profile then
		player:Kick("Please rejoin.")
		return
	end

	if not player:IsDescendantOf(Players) then
		profile:EndSession()
		return
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()

	profile.OnSessionEnd:Connect(function()
		task.defer(function()
			playerProfiles[player.UserId] = nil

			local replica: Replica.Replica = playerReplicas[player.UserId]
			if replica then
				replica:Destroy()
				playerReplicas[player.UserId] = nil
			end

			if player:IsDescendantOf(Players) then
				player:Kick("Profile session ended.")
			end
		end)
	end)

	playerProfiles[player.UserId] = profile

	local playerReplica = Replica.New({
		Token = PlayerDataService.Tokens.PlayerData,
		Tags = { UserId = player.UserId },
		Data = profile.Data,
	})
	playerReplicas[player.UserId] = playerReplica

	if Replica.ReadyPlayers[player] then
		playerReplica:Subscribe(player)
	else
		local readyConnection
		readyConnection = Replica.NewReadyPlayer:Connect(function(readyPlayer: Player)
			if readyPlayer == player then
				readyConnection:Disconnect()

				if playerReplicas[player.UserId] == playerReplica then
					playerReplica:Subscribe(player)
				end
			end
		end)
	end

	PlayerDataService.PlayerReplicaAdded:Fire(player, playerReplica)
end

local function removeData(player: Player): ()
	local profile = playerProfiles[player.UserId]
	if profile then
		profile:EndSession()
		playerProfiles[player.UserId] = nil
	end

	local replica = playerReplicas[player.UserId]
	if replica then
		replica:Set({ "LastSeen" }, os.time())
		replica:Destroy()
		playerReplicas[player.UserId] = nil
	end
end

function PlayerDataService:GetProfile(player: Player): Profile?
	return playerProfiles[player.UserId]
end

function PlayerDataService:GetReplica(player: Player): Replica.Replica?
	return playerReplicas[player.UserId]
end

function PlayerDataService:RegisterDiscovery(player: Player, neeDohId: string)
	local replica = self:GetReplica(player)
	if not replica then
		return
	end
	if replica.Data.Discovered[neeDohId] then
		return
	end

	replica:Set({ "Discovered", neeDohId }, true)
end

function PlayerDataService:ClaimDiscovery(player: Player, neeDohId: string)
	local replica = self:GetReplica(player)
	if not replica or not replica.Data.Discovered[neeDohId] then
		return
	end
	if replica.Data.ClaimedDiscoveries and replica.Data.ClaimedDiscoveries[neeDohId] then
		return
	end

	replica:Set({ "ClaimedDiscoveries", neeDohId }, true)
	replica:Set(
		{ Constants.NEW_DISCOVERY_REWARD.Type },
		replica.Data[Constants.NEW_DISCOVERY_REWARD.Type] + Constants.NEW_DISCOVERY_REWARD.Amount
	)

	notificationEvent:FireClient(
		player,
		"+"
			.. Constants.NEW_DISCOVERY_REWARD.Amount
			.. " "
			.. Constants.NEW_DISCOVERY_REWARD.Type
			.. " claimed from "
			.. NeeDohIndex[neeDohId].DisplayName
			.. "!",
		"Green"
	)
	playUISoundEvent:FireClient(player, "CoinClink")
end

function PlayerDataService:AddNeeDoh(player: Player, neeDohId: string): ()
	local replica = playerReplicas[player.UserId]
	assert(replica, "Replica cannot be found.")

	local neeDoh = NeeDohIndex[neeDohId]
	if not neeDoh then
		return
	end

	replica:TableInsert({ "Inventory" }, neeDohId)
	self.NeeDohGranted:Fire(player, neeDohId)
	self:RegisterDiscovery(player, neeDohId)
end

function PlayerDataService:RemoveNeeDoh(player: Player, index: number)
	local replica = playerReplicas[player.UserId]
	if not replica then
		return
	end

	local inventory = replica.Data.Inventory
	if not inventory then
		return
	end

	local neeDohId = inventory[index]
	if not neeDohId then
		return
	end

	self.NeeDohRemoved:Fire(player, neeDohId)
	replica:TableRemove({ "Inventory" }, index)
end

function PlayerDataService:GrantBox(player: Player, boxId: string, amount: number?): ()
	local replica = playerReplicas[player.UserId]
	assert(replica, "Replica cannot be found.")
	assert(BoxIndex[boxId], "Not a valid Box.")

	local grantAmount = amount or 1
	local currentQuantity = replica.Data.Boxes[boxId] or 0

	replica:SetValues({ "Boxes" }, { [boxId] = currentQuantity + grantAmount })
end

function PlayerDataService:ConsumeBox(player: Player, boxId: string, amount: number?): boolean
	local replica = playerReplicas[player.UserId]
	assert(replica, "Replica cannot be found.")

	local consumeAmount = amount or 1
	local currentQuantity = replica.Data.Boxes[boxId] or 0

	if currentQuantity < consumeAmount then
		return false
	end

	replica:SetValues({ "Boxes" }, { [boxId] = currentQuantity - consumeAmount })
	replica:Set({ "BoxesOpened" }, (replica.Data.BoxesOpened or 0) + consumeAmount)
	return true
end

function PlayerDataService:AddRobuxSpent(player: Player, amount: number)
	local replica = self:GetReplica(player)
	if not replica then
		return
	end
	replica:Set({ "RobuxSpent" }, (replica.Data.RobuxSpent or 0) + amount)
end

function PlayerDataService:UnlockSlot(player: Player, slotName: string)
	local replica = self:GetReplica(player)
	if not replica then
		return
	end
	replica:Set({ "UnlockedSlots", slotName }, true)
end

function PlayerDataService:GiveCash(player: Player, amount: number)
	local replica = self:GetReplica(player)
	if not replica then
		return
	end
	replica:Set({ "Cash" }, (replica.Data.Cash or 0) + amount)
end

function PlayerDataService:DeductCash(player: Player, amount: number)
	local replica = self:GetReplica(player)
	if not replica then
		return
	end

	if replica.Data.Cash - amount < 0 then
		warn("Invalid deduction amount.")
		return
	end

	replica:Set({ "Cash" }, (replica.Data.Cash or 0) - amount)
end

function PlayerDataService.Init(): ()
	PlayerAddition:BindPlayer(initializeData)
	PlayerAddition:BindPlayerRemoving(removeData)
end

function PlayerDataService.Start(): ()
	claimDiscoveryEvent.OnServerEvent:Connect(function(player: Player, neeDohId: string)
		PlayerDataService:ClaimDiscovery(player, neeDohId)
	end)

	task.spawn(function()
		while true do
			task.wait(60)
			for _, player in Players:GetPlayers() do
				local replica = PlayerDataService:GetReplica(player)
				if replica then
					replica:Set({ "Playtime" }, (replica.Data.Playtime or 0) + 60)
				end
			end
		end
	end)
end

return PlayerDataService
