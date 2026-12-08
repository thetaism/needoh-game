local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ReplicaServer = require(ServerStorage.ReplicaServer)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local PlayerAddition = require(ReplicatedStorage.SharedModules.Libraries.PlayerAddition)
local ServerBoostService = require(script.Parent.ServerBoostService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local notificationEvent = Net:RemoteEvent("NotificationEvent")

local serverFriendCache = {}

local LuckService = {}

function LuckService:GetSpinLuck(player: Player): number
	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return 1
	end

	local luckEndTime = replica.Data.SpinLuckEndTime or 0
	local currentTime = os.time()

	if currentTime < luckEndTime then
		return replica.Data.SpinLuckMultiplier or 2
	end

	return 1
end

function LuckService:SetSpinLuck(player: Player, multiplier: number)
	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return
	end

	replica:Set({ "SpinLuckMultiplier" }, multiplier)
	notificationEvent:FireClient(player, string.format("x%d spin luck applied.", multiplier), "Green")
end

function LuckService:UpdateClientLuck(player: Player)
	if not player:IsDescendantOf(game) then
		return
	end
	local friendBoost = self:GetFriendBoost(player)
	player:SetAttribute("FriendLuckBoost", friendBoost)
end

local function updateFriendCacheForJoiningPlayer(newPlayer: Player)
	serverFriendCache[newPlayer] = {}

	for _, existingPlayer in Players:GetPlayers() do
		if existingPlayer == newPlayer then
			continue
		end

		task.spawn(function()
			local success, isFriend = pcall(function()
				return newPlayer:IsFriendsWithAsync(existingPlayer.UserId)
			end)

			if success and isFriend then
				serverFriendCache[newPlayer][existingPlayer] = true
				if serverFriendCache[existingPlayer] then
					serverFriendCache[existingPlayer][newPlayer] = true

					LuckService:UpdateClientLuck(existingPlayer)
				end

				LuckService:UpdateClientLuck(newPlayer)
			end
		end)
	end

	LuckService:UpdateClientLuck(newPlayer)
end

function LuckService:GetFriendBoost(player: Player): number
	local playerFriends = serverFriendCache[player]
	if not playerFriends then
		return 0
	end

	local currentFriendCount = 0
	for friendPlayer in pairs(playerFriends) do
		if friendPlayer:IsDescendantOf(game) then
			currentFriendCount += 1
		end
	end

	local calculatedBoost = currentFriendCount * Constants.LUCK_BOOSTS.FRIEND_BOOST_PER_FRIEND
	return math.min(calculatedBoost, Constants.LUCK_BOOSTS.MAX_FRIEND_BOOST)
end

function LuckService:HasPlusStatus(player: Player): boolean
	return player.HasRobloxSubscription == true
end

function LuckService:HasVIP(player: Player): boolean
	local replica: ReplicaServer.Replica? = PlayerDataService:GetReplica(player)
	if not replica then
		return false
	end

	return replica.Data.Passes and replica.Data.Passes.Vip == true
end

function LuckService:ApplyTemporaryLuck(player: Player, boostId: string, duration: number)
	local replica = PlayerDataService:GetReplica(player)
	if not replica or not Constants.LUCK_BOOSTS[boostId] then
		return
	end

	local currentTime = os.time()
	local activeBoosts = replica.Data.ActiveLuckBoosts or {}
	local currentExpiration = activeBoosts[boostId] or 0

	local newExpiration = (currentExpiration > currentTime) and (currentExpiration + duration)
		or (currentTime + duration)
	replica:Set({ "ActiveLuckBoosts", boostId }, newExpiration)

	task.delay(newExpiration - currentTime, function()
		if player:IsDescendantOf(game) then
			local currentReplica = PlayerDataService:GetReplica(player)
			if currentReplica and (currentReplica.Data.ActiveLuckBoosts[boostId] or 0) <= os.time() then
				currentReplica:Set({ "ActiveLuckBoosts", boostId }, nil)
			end
		end
	end)
end
function LuckService:GetPlayerTotalLuckBoost(player: Player): number
	local totalBoost = 0
	local replica = PlayerDataService:GetReplica(player)

	if replica then
		totalBoost += (replica.Data.BaseLuck or 1)

		local rebirths = replica.Data.Rebirths or 0
		totalBoost += (rebirths * Constants.LUCK_BOOST_PER_REBIRTH)

		local passes = replica.Data.Passes
		if passes then
			if passes.UltraLucky then
				totalBoost += Constants.LUCK_BOOSTS.ULTRA_LUCKY_PASS
			elseif passes.Lucky then
				totalBoost += Constants.LUCK_BOOSTS.LUCKY_PASS
			end
		end

		local activeBoosts = replica.Data.ActiveLuckBoosts
		if activeBoosts then
			local currentTime = os.time()
			for boostId, expirationTime in pairs(activeBoosts) do
				if currentTime < expirationTime then
					totalBoost += (Constants.LUCK_BOOSTS[boostId] or 0)
				end
			end
		end
	end

	if ServerBoostService:IsLuckActive() then
		totalBoost += Constants.LUCK_BOOSTS.SERVER
	end

	if self:HasPlusStatus(player) then
		totalBoost += Constants.LUCK_BOOSTS.PLUS_BOOST
	end

	if self:HasVIP(player) then
		totalBoost += Constants.LUCK_BOOSTS.VIP_BOOST
	end

	totalBoost += self:GetFriendBoost(player)

	return totalBoost
end

function LuckService.Init(): ()
	PlayerAddition:BindPlayer(updateFriendCacheForJoiningPlayer)

	PlayerAddition:BindPlayerRemoving(function(leavingPlayer: Player)
		serverFriendCache[leavingPlayer] = nil

		for otherPlayer, friendTable in pairs(serverFriendCache) do
			if friendTable[leavingPlayer] then
				friendTable[leavingPlayer] = nil

				LuckService:UpdateClientLuck(otherPlayer)
			end
		end
	end)

	task.spawn(function()
		while task.wait(60) do
			local playersInServer = Players:GetPlayers()

			for i = 1, #playersInServer do
				local p1 = playersInServer[i]

				for j = i + 1, #playersInServer do
					local p2 = playersInServer[j]

					task.wait(0.2)

					if p1:IsDescendantOf(game) and p2:IsDescendantOf(game) then
						local success, isFriend = pcall(function()
							return p1:IsFriendsWithAsync(p2.UserId)
						end)

						if success then
							if not serverFriendCache[p1] or not serverFriendCache[p2] then
								continue
							end

							local currentlyFriends = serverFriendCache[p1][p2]

							if isFriend and not currentlyFriends then
								serverFriendCache[p1][p2] = true
								serverFriendCache[p2][p1] = true
								LuckService:UpdateClientLuck(p1)
								LuckService:UpdateClientLuck(p2)
							elseif not isFriend and currentlyFriends then
								serverFriendCache[p1][p2] = nil
								serverFriendCache[p2][p1] = nil
								LuckService:UpdateClientLuck(p1)
								LuckService:UpdateClientLuck(p2)
							end
						end
					end
				end
			end
		end
	end)
end

return LuckService
