local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local PlayerDataService = require(script.Parent.PlayerDataService)
local TutorialIndex = require(ReplicatedStorage.SharedModules.Data.TutorialIndex)

local tutorialActionEvent = Net:RemoteEvent("TutorialActionEvent")
local tutorialCompletedEvent = Net:RemoteEvent("TutorialCompletedEvent")

local TutorialService = {}

function TutorialService:OnAction(player, actionId)
	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return
	end
		

	local currentStep = replica.Data.TutorialStep or 1
	local stepData = TutorialIndex[currentStep]

	if currentStep == -1 or not stepData then
		return
	end

	if stepData.Action == actionId then
		local nextStep = currentStep + 1

		if not TutorialIndex[nextStep] then
			nextStep = -1
		end
		replica:Set({ "TutorialStep" }, nextStep)
	end
end

function TutorialService.Init(): ()
	tutorialActionEvent.OnServerEvent:Connect(function(player, actionId)
		TutorialService:OnAction(player, actionId)		
	end)

	tutorialCompletedEvent.OnServerEvent:Connect(function(player)
		local replica = PlayerDataService:GetReplica(player)
		if not replica then
			return
		end

		replica:Set({"TutorialCompleted"}, true)
	end)
end

return TutorialService
