local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local LuckService = require(script.Parent.LuckService)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local PlayerAddition = require(ReplicatedStorage.SharedModules.Libraries.PlayerAddition)
local PlayerDataService = require(ServerStorage.ServerModules.Services.PlayerDataService)

local claimDailyRewardEvent = Net:RemoteEvent("ClaimDailyRewardEvent")
local notificationEvent = Net:RemoteEvent("NotificationEvent")

local MAX_STREAK = 7

local DailyRewardsService = {}
local processingClaims = {}

function DailyRewardsService:CheckEligibility(player: Player)
	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return false, 0, 0
	end

	local rewardData = replica.Data.DailyRewards or { LastClaimed = 0, Streak = 0 }
	local currentTime = os.time()
	local timePassed = currentTime - rewardData.LastClaimed

	local isEligible = false
	local nextStreak = rewardData.Streak
	local timeLeft = 0

	if rewardData.LastClaimed == 0 then
		isEligible = true
		nextStreak = 1
	elseif timePassed >= Constants.DAY_IN_SECONDS then
		isEligible = true
		nextStreak = (rewardData.Streak % MAX_STREAK) + 1
	else
		isEligible = false
		timeLeft = Constants.DAY_IN_SECONDS - timePassed
	end

	return isEligible, timeLeft, nextStreak
end

function DailyRewardsService.Init()
	PlayerDataService.PlayerReplicaAdded:Connect(function(player, replica)
		if not replica.Data.DailyRewards then
			replica:Set({ "DailyRewards" }, {
				LastClaimed = 0,
				Streak = 0,
			})
		end
	end)

	PlayerAddition:BindPlayer(function(player: Player)
		player.Chatted:Connect(function(message)
			if not RunService:IsStudio() then
				return
			end

			local replica = PlayerDataService:GetReplica(player)
			if not replica then
				return
			end
			local rewardData = replica.Data.DailyRewards or { LastClaimed = 0, Streak = 0 }

			if message == "/skipday" then
				replica:Set({ "DailyRewards" }, {
					LastClaimed = rewardData.LastClaimed - Constants.DAY_IN_SECONDS,
					Streak = rewardData.Streak,
				})
			elseif message == "/skipmiss" then
				replica:Set({ "DailyRewards" }, {
					LastClaimed = rewardData.LastClaimed - (Constants.DAY_IN_SECONDS * 5),
					Streak = rewardData.Streak,
				})
			elseif message == "/resetdaily" then
				replica:Set({ "DailyRewards" }, {
					LastClaimed = 0,
					Streak = 0,
				})
			end
		end)
	end)
end

function DailyRewardsService.Start()
	claimDailyRewardEvent.OnServerEvent:Connect(function(player: Player)
		if processingClaims[player.UserId] then
			return
		end
		processingClaims[player.UserId] = true

		local replica = PlayerDataService:GetReplica(player)
		if not replica then
			processingClaims[player.UserId] = nil
			return
		end

		local isEligible, _, nextStreak = DailyRewardsService:CheckEligibility(player)

		if not isEligible then
			processingClaims[player.UserId] = nil
			return
		end

		local reward = Constants.DAILY_REWARDS[nextStreak]
		if not reward then
			processingClaims[player.UserId] = nil
			return
		end

		if reward.Type == "Cash" then
			PlayerDataService:GiveCash(player, reward.Amount)
		elseif reward.Type == "Gems" then
			replica:Set({ "Gems" }, (replica.Data.Gems or 0) + reward.Amount)
		elseif reward.Type == "Box" then
			PlayerDataService:GrantBox(player, reward.Id, reward.Amount)
		elseif reward.Type == "Luck" then
			LuckService:ApplyTemporaryLuck(player, "DAILY_LUCK_BOOST", reward.Duration)
		elseif reward.Type == "SuperLuck" then
			LuckService:ApplyTemporaryLuck(player, "DAILY_SUPER_LUCK_BOOST", reward.Duration)
		end

		replica:Set({ "DailyRewards" }, {
			LastClaimed = os.time(),
			Streak = nextStreak,
		})

		notificationEvent:FireClient(
			player,
			string.format("Reward successfully claimed! (Day %d Streak)", nextStreak),
			"Green"
		)

		processingClaims[player.UserId] = nil
	end)
end

return DailyRewardsService
