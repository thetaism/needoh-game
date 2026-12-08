local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local CameraController = require(script.Parent.CameraController)
local NotificationController = require(script.Parent.NotificationController)
local UIStateController = require(script.Parent.UIStateController)
local SoundController = require(script.Parent.SoundController)

local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Types = require(ReplicatedStorage.SharedModules.Data.Types)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local DEFAULT_BUTTON_COLOR = ColorSequence.new(Color3.fromHex("#11ff00"), Color3.fromHex("#ffff07"))
local DISABLED_BUTTON_COLOR = ColorSequence.new(Color3.fromRGB(150, 150, 150))

local DEFAULT_STROKE_COLOR = Color3.fromHex("#005000")
local DISABLED_STROKE_COLOR = Color3.fromRGB(43, 43, 43)

local localPlayer: Player = Players.LocalPlayer
local playerGui: PlayerGui = localPlayer.PlayerGui

local rebirthEvent: RemoteEvent = Net:RemoteEvent("RebirthEvent")
local plotTeleportEvent: RemoteEvent = Net:RemoteEvent("PlotTeleportEvent")

local mainUi: ScreenGui = playerGui:WaitForChild("MainUI")
local leftButtons: Frame = mainUi:FindFirstChild("LeftButtons") :: Frame
local rebirthButton: TextButton = leftButtons:FindFirstChild("Rebirth") :: TextButton
local percent: TextLabel = rebirthButton:FindFirstChild("Percent") :: TextLabel

local frames: Frame = mainUi:FindFirstChild("Frames") :: Frame
local rebirthMenuFrame: Frame = frames:FindFirstChild("Rebirth") :: Frame
local rebirth: Frame = rebirthMenuFrame:FindFirstChild("Rebirth") :: Frame
local glow = rebirth:FindFirstChild("Glow")
local rebirthActivateButton: TextButton = rebirth:FindFirstChild("Rebirth") :: TextButton
local lock: Frame = rebirth:FindFirstChild("Lock") :: Frame
local holder: Frame = rebirthMenuFrame:FindFirstChild("Holder") :: Frame
local upgrade: Frame = holder:FindFirstChild("Upgrade") :: Frame
local title: TextLabel = upgrade:FindFirstChild("Title") :: TextLabel
local requirementsFrame: Frame = holder:FindFirstChild("RequirementsFrame") :: Frame
local rewardsFrame: Frame = holder:FindFirstChild("RewardsFrame") :: Frame
local rewardIconTemplate: Frame = rewardsFrame:WaitForChild("Item") :: Frame
local incomeBoost: Frame = rewardsFrame:WaitForChild("IncomeBoost") :: Frame
local luckBoost: Frame = rewardsFrame:WaitForChild("LuckBoost") :: Frame
local main1: Frame = requirementsFrame:FindFirstChild("Main") :: Frame
local main2: Frame = main1:FindFirstChild("Main") :: Frame
local progressBar: Frame = main2:FindFirstChild("Progress") :: Frame
local amount: TextLabel = main2:FindFirstChild("Amount") :: TextLabel
local closeButton: TextButton = rebirthMenuFrame:FindFirstChild("Close") :: TextButton

local rebirthEffectUi: ScreenGui = playerGui:WaitForChild("RebirthEffectUI") :: ScreenGui
local rebirthFrame: Frame = rebirthEffectUi:WaitForChild("Frame") :: Frame

local skipRebirthFrame = rebirthMenuFrame:WaitForChild("SkipRebirth")
local skipRebirthButton = skipRebirthFrame:WaitForChild("SkipRebirth") :: TextButton

local canRebirth = false
local isEnabled = false
local currentTargetScale = 0

local RebirthController = {}

local function updateRebirthUI(replica: ReplicaClient.Replica)
	local currentRebirths = replica.Data.Rebirths or 0
	local cost = Functions.GetRebirthCost(currentRebirths)
	local currentCash = replica.Data.Cash or 0

	title.Text = "REBIRTH " .. currentRebirths + 1

	if currentCash >= cost then
		amount.Text = "$ " .. Functions.FormatCash(cost) .. " / $ " .. Functions.FormatCash(cost)
		currentTargetScale = 1
		percent.Text = "100%!"
		percent:AddTag("Income")

		local gradient: UIGradient = rebirthActivateButton:WaitForChild("UIGradient") :: UIGradient
		gradient.Color = DEFAULT_BUTTON_COLOR

		local stroke: UIStroke = rebirthActivateButton:WaitForChild("UIStroke") :: UIStroke
		stroke.Color = DEFAULT_STROKE_COLOR

		glow.Visible = true

		canRebirth = true
	else
		amount.Text = "$ " .. Functions.FormatCash(currentCash) .. " / $ " .. Functions.FormatCash(cost)
		currentTargetScale = math.clamp(currentCash / cost, 0, 1)
		percent.Text = math.floor(currentTargetScale * 100) .. "%"
		if percent:HasTag("Income") then
			percent:RemoveTag("Income")
		end

		local gradient: UIGradient = rebirthActivateButton:WaitForChild("UIGradient") :: UIGradient
		gradient.Color = DISABLED_BUTTON_COLOR

		local stroke: UIStroke = rebirthActivateButton:WaitForChild("UIStroke") :: UIStroke
		stroke.Color = DISABLED_STROKE_COLOR

		glow.Visible = false

		canRebirth = false
	end

	if isEnabled then
		TweenService:Create(progressBar, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(currentTargetScale, progressBar.Size.Y.Scale),
		}):Play()
	else
		progressBar.Size = UDim2.fromScale(currentTargetScale, progressBar.Size.Y.Scale)
	end

	rewardIconTemplate.Visible = false

	for _, frame in rewardsFrame:GetChildren() do
		if frame:IsA("Frame") and frame ~= rewardIconTemplate and frame ~= incomeBoost and frame ~= luckBoost then
			frame:Destroy()
		end
	end

	local nextRewardsTable = Constants.REBIRTH_REWARDS[currentRebirths + 1]
	for _, reward in nextRewardsTable do
		local icon: Frame = rewardIconTemplate:Clone()

		local nameLabel = icon:FindFirstChild("BottomLabel")
		local iconLabel = icon:FindFirstChild("Icon")

		if reward.Type == "Cash" then
			nameLabel.Text = "+" .. Functions.FormatCash(reward.Amount)
			nameLabel:AddTag("Income")
			iconLabel.Image = Constants.IMAGE_IDS.CASH
		else
			local neeDoh: Types.NeeDoh? = NeeDohIndex[reward.Id]
			if not neeDoh then
				warn("needoh cant be found!")
				return
			end

			iconLabel.Image = neeDoh.PortraitId
			nameLabel.Text = neeDoh.DisplayName

			if Constants.RARITY_TAGS[neeDoh.Rarity] then
				nameLabel:AddTag(Constants.RARITY_TAGS[neeDoh.Rarity])
			end
		end

		icon.Parent = rewardsFrame
		icon.Visible = true
	end
end

function RebirthController.Init(): ()
	rebirthMenuFrame.Visible = false
	rebirthEffectUi.Enabled = false

	rebirthButton.Activated:Connect(function(_: InputObject, _: number)
		isEnabled = true
		UIStateController:SetState(false)
		rebirthMenuFrame.Visible = true
		rebirthMenuFrame.Position = UDim2.fromScale(0.5, 1)

		progressBar.Size = UDim2.fromScale(0, progressBar.Size.Y.Scale)
		TweenService:Create(progressBar, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(currentTargetScale, progressBar.Size.Y.Scale),
		}):Play()

		TweenService:Create(rebirthMenuFrame, Constants.BOUNCY_TWEEN_INFO, { Position = UDim2.fromScale(0.5, 0.5) })
			:Play()

		local originalSize: UDim2 = title.Size
		title.Size = UDim2.fromScale(originalSize.X.Scale * 7.5, originalSize.Y.Scale * 7.5)

		TweenService:Create(title, Constants.BOUNCY_TWEEN_INFO, {
			Size = originalSize,
		}):Play()
	end)

	closeButton.Activated:Connect(function(_: InputObject, _: number)
		isEnabled = false
		UIStateController:SetState(true)

		rebirthMenuFrame.Visible = false
	end)

	rebirthActivateButton.Activated:Connect(function(_: InputObject, _: number)
		if canRebirth then
			rebirthEvent:FireServer()
		else
			NotificationController:Notify("You need more Cash!", "Red")
		end
	end)

	skipRebirthButton.Activated:Connect(function(_: InputObject, _: number)
		MarketplaceService:PromptProductPurchase(localPlayer, Constants.PRODUCT_IDS.PRODUCTS.SKIP_REBIRTH)
	end)

	rebirthEvent.OnClientEvent:Connect(function(totalRebirths: number)
		isEnabled = false
		
		SoundController:PlaySound("Rebirth")
		
		UIStateController:SetState(false, true)

		rebirthMenuFrame.Visible = false
		rebirthEffectUi.Enabled = true

		local transparencyValue = Instance.new("NumberValue")
		transparencyValue.Value = 1

		transparencyValue:GetPropertyChangedSignal("Value"):Connect(function()
			rebirthFrame.BackgroundTransparency = transparencyValue.Value
		end)

		local outTweenFov = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(1, Enum.EasingStyle.Linear), {
			FieldOfView = 120,
		})
		local outTween = TweenService:Create(transparencyValue, TweenInfo.new(1, Enum.EasingStyle.Sine), {
			Value = 0,
		})
		local inTweenFov = TweenService:Create(workspace.CurrentCamera, TweenInfo.new(2, Enum.EasingStyle.Circular), {
			FieldOfView = CameraController.DefaultFov,
		})
		local inTween = TweenService:Create(transparencyValue, TweenInfo.new(1, Enum.EasingStyle.Sine), {
			Value = 1,
		})

		outTweenFov:Play()
		outTween:Play()
		outTween.Completed:Wait()
		plotTeleportEvent:FireServer()
		task.wait(2)
		inTweenFov:Play()
		inTween:Play()
		inTweenFov.Completed:Wait()
		UIStateController:SetState(true, true)
		NotificationController:Notify("+1 Rebirth! Total rebirths: " .. totalRebirths, "Green")
	end)

	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(replica)
		if replica.Tags.UserId == localPlayer.UserId then
			updateRebirthUI(replica)

			replica:OnChange(function(_, path)
				if path[1] == "Cash" or path[1] == "Rebirths" then
					updateRebirthUI(replica)
				end
			end)
		end
	end)
end

return RebirthController
