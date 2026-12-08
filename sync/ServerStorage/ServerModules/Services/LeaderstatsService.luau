local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local PlayerDataService = require(script.Parent.PlayerDataService)

local LeaderstatsService = {}

local function calculatePlotIncomePerSecond(replica): number
	local totalCPS = 0
	local currentRebirths = replica.Data.Rebirths or 0
	local rebirthMultiplier = 1 + (currentRebirths * Constants.INCOME_BOOST_PER_REBIRTH)

	for _, neeDohId in pairs(replica.Data.Plot) do
		if not neeDohId then
			continue
		end

		local neeDohData = NeeDohIndex[neeDohId]
		local baseCPS = neeDohData and (neeDohData.CashPerSecond or neeDohData.CashPerTick) or 0

		totalCPS += baseCPS
	end

	return totalCPS * rebirthMultiplier
end

local function startUpdateLoop(player, replica, rebirthsValue, cashValue, cashPerSecondValue): ()
	task.spawn(function()
		while player:IsDescendantOf(Players) do
			task.wait(1)
			rebirthsValue.Value = replica.Data.Rebirths or 0
			cashValue.Value = Functions.FormatCash(replica.Data.Cash or 0)
			cashPerSecondValue.Value = calculatePlotIncomePerSecond(replica)
			--[[if replica.Data.Playtime ~= nil then
					replica:Set({ "Playtime" }, replica.Data.Playtime + 1)
					playtimeValue.Value = math.floor(replica.Data.Playtime / 60)
				end]]
		end
	end)
end

function LeaderstatsService.Start(): ()
	PlayerDataService.PlayerReplicaAdded:Connect(function(player: Player, replica)
		local leaderstats = Instance.new("Folder")
		leaderstats.Name = "leaderstats"
		leaderstats.Parent = player

		local rebirthsValue = Instance.new("IntValue")
		rebirthsValue.Name = "Rebirths"
		rebirthsValue.Value = replica.Data.Rebirths or 0
		rebirthsValue.Parent = leaderstats

		local cashValue = Instance.new("StringValue")
		cashValue.Name = "Cash"
		cashValue.Value = Functions.FormatCash(replica.Data.Cash or 0)
		cashValue.Parent = leaderstats

		local cashPerSecondValue = Instance.new("StringValue")
		cashPerSecondValue.Name = "$/s"
		cashPerSecondValue.Value = calculatePlotIncomePerSecond(replica)
		cashPerSecondValue.Parent = leaderstats

		

		startUpdateLoop(player, replica, rebirthsValue, cashValue, cashPerSecondValue)
	end)
end

function LeaderstatsService.Init(): () end

return LeaderstatsService
