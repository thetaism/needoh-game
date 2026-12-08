local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local mainUi = playerGui:WaitForChild("MainUI")
local boostsFrame = mainUi:WaitForChild("Boosts")

local dailySuperLuckBoostFrame = boostsFrame:WaitForChild("DailySuperLuckBoost")
local dailySuperLuckBoostDurationLabel = dailySuperLuckBoostFrame:WaitForChild("Time")
local dailyLuckBoostFrame = boostsFrame:WaitForChild("DailyLuckBoost")
local dailyLuckBoostDurationLabel = dailyLuckBoostFrame:WaitForChild("Time")

local gemSuperLuckBoostFrame = boostsFrame:WaitForChild("GemUltraLuckBoost")
local gemSuperLuckBoostDurationLabel = gemSuperLuckBoostFrame:WaitForChild("Time")
local gemLuckBoostFrame = boostsFrame:WaitForChild("GemLuckBoost")
local gemLuckBoostDurationLabel = gemLuckBoostFrame:WaitForChild("Time")

local temporaryFastSpinFrame = boostsFrame:WaitForChild("TemporaryFastSpin")
local temporaryFastSpinFrameDurationLabel = temporaryFastSpinFrame:WaitForChild("Time")

local serverLuckFrame = boostsFrame:WaitForChild("ServerLuck")
local serverLuckDurationLabel = serverLuckFrame:WaitForChild("Time")
local plusBoostFrame = boostsFrame:WaitForChild("PlusBoost")
local ultraLuckyFrame = boostsFrame:WaitForChild("UltraLucky")
local luckyFrame = boostsFrame:WaitForChild("Lucky")
local doubleCashFrame = boostsFrame:WaitForChild("DoubleCash")
local vipFrame = boostsFrame:WaitForChild("Vip")

local currentReplica: ReplicaClient.Replica = nil

local BoostWidgetController = {}

local function updatePersonalLuckVisuals()
	if not currentReplica then
		dailyLuckBoostFrame.Visible = false
		dailySuperLuckBoostFrame.Visible = false
		gemLuckBoostFrame.Visible = false
		gemSuperLuckBoostFrame.Visible = false
		temporaryFastSpinFrame.Visible = false
		return
	end

	local currentTime = os.time()
	local activeBoosts = currentReplica.Data.ActiveLuckBoosts or {}

	local dailyLuckExpiration = activeBoosts["DAILY_LUCK_BOOST"] or 0
	local dailyLuckRemaining = dailyLuckExpiration - currentTime

	if dailyLuckRemaining > 0 then
		dailyLuckBoostFrame.Visible = true
		dailyLuckBoostDurationLabel.Text = Functions.FormatTime(dailyLuckRemaining)
	else
		dailyLuckBoostFrame.Visible = false
	end

	local superLuckExpiration = activeBoosts["DAILY_SUPER_LUCK_BOOST"] or 0
	local superLuckRemaining = superLuckExpiration - currentTime

	if superLuckRemaining > 0 then
		dailySuperLuckBoostFrame.Visible = true
		dailySuperLuckBoostDurationLabel.Text = Functions.FormatTime(superLuckRemaining)
	else
		dailySuperLuckBoostFrame.Visible = false
	end

	local gemSuperLuckExpiration = activeBoosts["GEM_SUPER_LUCK_BOOST"] or 0
	local gemSuperLuckRemaining = gemSuperLuckExpiration - currentTime

	if gemSuperLuckRemaining > 0 then
		gemSuperLuckBoostFrame.Visible = true
		gemSuperLuckBoostDurationLabel.Text = Functions.FormatTime(gemSuperLuckRemaining)
	else
		gemSuperLuckBoostFrame.Visible = false
	end

	local gemLuckExpiration = activeBoosts["GEM_LUCK_BOOST"] or 0
	local gemLuckRemaining = gemLuckExpiration - currentTime

	if gemLuckRemaining > 0 then
		gemLuckBoostFrame.Visible = true
		gemLuckBoostDurationLabel.Text = Functions.FormatTime(gemLuckRemaining)
	else
		gemLuckBoostFrame.Visible = false
	end

	local fastSpinExpiration = currentReplica.Data.FastSpinEndTime or 0
	local fastSpinRemaining = fastSpinExpiration - currentTime

	if fastSpinRemaining > 0 then
		temporaryFastSpinFrame.Visible = true
		temporaryFastSpinFrameDurationLabel.Text = Functions.FormatTime(fastSpinRemaining)
	else
		temporaryFastSpinFrame.Visible = false
	end
end

local function refreshBoostsVisuals(): ()
	if not currentReplica then
		return
	end

	--plusBoostFrame.Visible = localPlayer.HasRobloxSubscription == true
	--vipFrame.Visible = currentReplica.Data.Passes.Vip == true or false
	--doubleCashFrame.Visible = currentReplica.Data.Passes.DoubleCash == true or false
	--luckyFrame.Visible = currentReplica.Data.Passes.Lucky == true or false
	--.Visible = currentReplica.Data.Passes.UltraLucky == true or false

	updatePersonalLuckVisuals()
end

local function updateServerLuckVisuals()
	local endTime = ReplicatedStorage:GetAttribute("ServerLuckEndTime") or 0
	local remainingTime = endTime - os.time()

	if remainingTime > 0 then
		serverLuckFrame.Visible = true
		serverLuckDurationLabel.Text = Functions.FormatTime(remainingTime)
	else
		serverLuckFrame.Visible = false
	end
end

function BoostWidgetController.Init(): ()
	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(replica: ReplicaClient.Replica)
		currentReplica = replica

		replica:OnChange(
			function(action: "Set" | "SetValues" | "TableInsert" | "TableRemove", path: { any }, value: any)
				refreshBoostsVisuals()
			end
		)

		refreshBoostsVisuals()
	end)

	ReplicatedStorage:GetAttributeChangedSignal("ServerLuckEndTime"):Connect(function()
		updateServerLuckVisuals()
	end)

	task.spawn(function()
		while true do
			updateServerLuckVisuals()
			updatePersonalLuckVisuals()
			task.wait(1)
		end
	end)
end

return BoostWidgetController
