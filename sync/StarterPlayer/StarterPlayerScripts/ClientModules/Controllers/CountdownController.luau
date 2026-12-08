local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService: SocialService = game:GetService("SocialService")
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)

local countdownModel = workspace.CountdownModel
local eventBoardModel = countdownModel.EventBoard
local screenPart: BasePart = eventBoardModel:WaitForChild("Screen")
local topGui: BillboardGui = screenPart:WaitForChild("TopGui") :: BillboardGui
local frame: Frame = topGui:WaitForChild("Frame") :: Frame
local timeText: TextLabel = frame:WaitForChild("Time") :: TextLabel
local timeTextInner: TextLabel = timeText:WaitForChild("TimeInner") :: TextLabel
local prox: BasePart = eventBoardModel:WaitForChild("Prox")
local prompt: ProximityPrompt = prox:WaitForChild("ProximityPrompt") :: ProximityPrompt

local DEADLINE = os.time({year = 2026, month = 6, day = 27, hour = 23, min = 0, sec = 0})

local CountdownController = {}

local function updateCountdownText(): ()
	timeText.Text = Functions.FormatTimeWithDay(DEADLINE - os.time())
	timeTextInner.Text = Functions.FormatTimeWithDay(DEADLINE - os.time())
end


function CountdownController.Init(): ()
	task.spawn(function()
		while task.wait(1) do
			updateCountdownText()
		end
	end)
	
	prompt.Triggered:Connect(function()
		SocialService:PromptRsvpToEventAsync("4766750422524363339")
	end)
end

return CountdownController
