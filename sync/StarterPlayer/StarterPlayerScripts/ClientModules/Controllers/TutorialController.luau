local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local NotificationController = require(script.Parent.NotificationController)
local SoundController = require(script.Parent.SoundController)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local TutorialIndex = require(ReplicatedStorage.SharedModules.Data.TutorialIndex)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)

local POINTER_TAG_NAME = "Pointer"

local DEFAULT_SIZE = UDim2.fromScale(0.5, 0.075)


local tutorialActionEvent = Net:RemoteEvent("TutorialActionEvent")
local tutorialCompletedEvent = Net:RemoteEvent("TutorialCompletedEvent")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local mainUi = playerGui:WaitForChild("MainUI")
local leftButtons = mainUi:WaitForChild("LeftButtons")
local boxesButton = leftButtons:WaitForChild("Boxes")
local boxesPointer = boxesButton:WaitForChild("Pointer") :: ImageLabel

local frames = mainUi:WaitForChild("Frames")
local boxes = frames:WaitForChild("Boxes")
local closePointer = boxes:WaitForChild("Close"):WaitForChild("Pointer")
local contents = boxes:WaitForChild("Contents")

local boxesUi = playerGui:WaitForChild("Boxes")
local cases = boxesUi:WaitForChild("Cases")
local caseButton = cases:WaitForChild("Case")
local boxPointer = caseButton:WaitForChild("Pointer")

local tutorialUi = playerGui:WaitForChild("TutorialUI")
local tutorialFrame = tutorialUi:WaitForChild("Tutorial")
local tutorialText = tutorialFrame:WaitForChild("Text")

local currentStep = 1
local TutorialController = {}

local function animatePointer(pointer: ImageLabel): ()
	TweenService:Create(pointer, TweenInfo.new(0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1, true), {
		Position = UDim2.new(pointer.Position.X.Scale, pointer.Position.X.Offset, 0.65, pointer.Position.Y.Offset),
		ImageColor3 = Color3.new(1,0,0)
	}):Play()
end

local function updateTutorialUI(step: number, tutorialCompleted, replica)
	if tutorialCompleted then
		return
	end
	tutorialFrame.Visible = true
	local greenTween = TweenService:Create(tutorialFrame, TweenInfo.new(1, Enum.EasingStyle.Sine), {
		BackgroundColor3 = Color3.fromRGB(0, 128, 28)
	})


    boxesPointer.Visible = false
    closePointer.Visible = false
    boxPointer.Visible = false


    local commonBoxFrame = contents:FindFirstChild("Box")
    local buyOptions = commonBoxFrame and commonBoxFrame:FindFirstChild("BuyOptions")
    local buyButton = buyOptions and buyOptions:FindFirstChild("Button")
    local buyPointer = buyButton and buyButton:FindFirstChild("Pointer")
    if buyPointer then
        buyPointer.Visible = false
    end

    local backpackGui = playerGui:FindFirstChild("BackpackGui")
    local hotbar1 = backpackGui and backpackGui:FindFirstChild("Backpack") and backpackGui.Backpack:FindFirstChild("Hotbar") and backpackGui.Backpack.Hotbar:FindFirstChild("1")
    local hotbarPointer = hotbar1 and hotbar1:FindFirstChild("HotbarPointer")
    if hotbarPointer then
        hotbarPointer.Visible = false
    end

	local currentPlot = nil
		for _, v in workspace.Plots:GetChildren() do
			if v:GetAttribute("OwnerId") == localPlayer.UserId then
				currentPlot = v
				break
			end
		end

		if not currentPlot then
			print("no plot found")
			return
		end

		local slotPointer = currentPlot:WaitForChild("Slots"):WaitForChild("1"):WaitForChild("DisplayPart"):WaitForChild("TutorialGui"):WaitForChild("Pointer")
		local earningPartPointer = currentPlot:WaitForChild("Slots"):WaitForChild("1"):WaitForChild("EarningPart"):WaitForChild("TutorialGui"):WaitForChild("Pointer")
		slotPointer.Visible = false
		earningPartPointer.Visible = false

    if step == -1 then
		task.spawn(function()
			tutorialFrame.Size += UDim2.fromOffset(100, 100)
			TweenService:Create(tutorialFrame, TweenInfo.new(1, Enum.EasingStyle.Elastic), {
			Size = DEFAULT_SIZE
			}):Play()

			SoundController:PlaySound("UISound1")

			greenTween:Play()

			TweenService:Create(tutorialFrame, TweenInfo.new(0.5, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {
				Position = UDim2.fromScale(0.5, 0.5)
			}):Play()

			tutorialText.Text = "Tutorial complete!"
			task.wait(3)

			TweenService:Create(tutorialText, TweenInfo.new(1), {
				TextTransparency = 1
			}):Play()
			TweenService:Create(tutorialText:FindFirstChild("UIStroke"), TweenInfo.new(1), {
				Transparency = 1
			}):Play()
			local tween = TweenService:Create(tutorialFrame, TweenInfo.new(1), {
				BackgroundTransparency = 1
			})
			tween:Play()
			tween.Completed:Wait()
			tutorialFrame.Visible = false

			if not replica.Data.TutorialCompleted then
				tutorialCompletedEvent:FireServer()
			end
		end)
        return
    end

    local stepData = TutorialIndex[step]
    if not stepData then
        return
    end

	tutorialFrame.Size += UDim2.fromOffset(100, 100)

	TweenService:Create(tutorialFrame, TweenInfo.new(1, Enum.EasingStyle.Elastic), {
		Size = DEFAULT_SIZE
	}):Play()

	tutorialText.Text = stepData.Message
	SoundController:PlaySound("UISound1")

    if stepData.TargetLocation == "ShopButton" then
        boxesPointer.Visible = true
        
    elseif stepData.TargetLocation == "CommonBoxBuyButton" then
        local requiredBoxFrame = contents:WaitForChild("Box", 5)
        local requiredOptions = requiredBoxFrame and requiredBoxFrame:WaitForChild("BuyOptions", 5)
        local requiredButton = requiredOptions and requiredOptions:WaitForChild("Button", 5)
        local requiredPointer = requiredButton and requiredButton:WaitForChild("Pointer", 5)
        if requiredPointer then
            requiredPointer.Visible = true
        end
        
    elseif stepData.TargetLocation == "BoxesCloseButton" then
        closePointer.Visible = true
        
    elseif stepData.TargetLocation == "BoxButton" then
        boxPointer.Visible = true
        
    elseif stepData.TargetLocation == "Hotbar1" then
        if hotbar1 then
            if not hotbarPointer then
                hotbarPointer = boxesPointer:Clone()
                hotbarPointer.Name = "HotbarPointer"
                hotbarPointer.Parent = hotbar1
				hotbarPointer.Position = UDim2.fromScale(0.5, 0.5)
				hotbarPointer.ImageColor3 = Color3.new(1,1,1)
            end
            hotbarPointer.Visible = true
        end
	elseif stepData.TargetLocation == "Slot1" then
		slotPointer.Visible = true
	elseif stepData.TargetLocation == "Slot1EarningPart" then
		earningPartPointer.Visible = true
    end
end

function TutorialController:FireAction(actionId: string)
    local stepData = TutorialIndex[currentStep]

    if stepData and stepData.Action == actionId then
        tutorialActionEvent:FireServer(actionId)
    end
end

function TutorialController.Init(): ()
    ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(replica)
        if replica.Tags.UserId == localPlayer.UserId then
            currentStep = replica.Data.TutorialStep or 1
			local tutorialCompleted = replica.Data.TutorialCompleted or false
            updateTutorialUI(currentStep, tutorialCompleted, replica)

            replica:OnChange(function(action, path, value)
                if path[1] == "TutorialStep" then
                    currentStep = value or 1
                    updateTutorialUI(currentStep, tutorialCompleted, replica)
                end
            end)
        end
    end)

	for _, v in CollectionService:GetTagged(POINTER_TAG_NAME) do
		animatePointer(v)
	end

	CollectionService:GetInstanceAddedSignal(POINTER_TAG_NAME):Connect(function(instance: Instance)
		if not instance:IsA("ImageLabel") then
			return
		end
		animatePointer(instance)
	end)
end

return TutorialController