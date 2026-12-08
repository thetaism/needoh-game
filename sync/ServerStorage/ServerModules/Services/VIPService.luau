local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local PlayerDataService = require(ServerStorage.ServerModules.Services.PlayerDataService)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local notificationEvent = Net:RemoteEvent("NotificationEvent")

local SECONDS_PER_DAY = 86400

local VIPBoxService = {}

function VIPBoxService:CanClaimDailyBox(_: Player, replica): boolean
	local hasVip = replica.Data.Passes and replica.Data.Passes.Vip
	if not hasVip then
		return false
	end

	local currentTime = os.time()
	local lastClaim = replica.Data.LastVipClaim or 0

	return (currentTime - lastClaim) >= SECONDS_PER_DAY
end

function VIPBoxService:AwardRandomBox(player: Player, replica)
	replica:Set({ "LastVipClaim" }, os.time())

	local randomBoxId = Constants.VIP_RANDOM_BOXES[math.random(1, #Constants.VIP_RANDOM_BOXES)]
	PlayerDataService:GrantBox(player, randomBoxId)
end

function VIPBoxService.Init()
	PlayerDataService.PlayerReplicaAdded:Connect(function(player, replica)
		if replica.Data.Passes and replica.Data.Passes.Vip then
			player:SetAttribute("IsVIP", true)
		end
		if VIPBoxService:CanClaimDailyBox(player, replica) then
			VIPBoxService:AwardRandomBox(player, replica)
		end
	end)
end

return VIPBoxService
