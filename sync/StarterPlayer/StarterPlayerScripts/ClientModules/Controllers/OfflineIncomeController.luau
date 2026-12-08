local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ClientState = require(ReplicatedStorage.SharedModules.ClientState)
local NotificationController = require(script.Parent.NotificationController)
local SoundController = require(script.Parent.SoundController)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local UIStateController = require(script.Parent.UIStateController)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local Signal = require(ReplicatedStorage.SharedModules.Libraries.Signal)

local offlineIncomeEvent = Net:RemoteEvent("OfflineIncomeEvent")
local purchaseSuccessEvent = Net:RemoteEvent("PurchaseSuccessEvent")

local localPlayer: Player = Players.LocalPlayer
local playerGui: PlayerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local mainUi: ScreenGui = playerGui:FindFirstChild("MainUI")
local frames: Frame = mainUi:FindFirstChild("Frames") :: Frame
local offlineReward: Frame = frames:FindFirstChild("OfflineReward") :: Frame
local collect: Frame = offlineReward:FindFirstChild("Collect") :: Frame
local closeButton: TextButton = offlineReward:FindFirstChild("Close") :: TextButton
local tenTimesButton: TextButton = collect:FindFirstChild("Claim") :: TextButton

local info: Frame = offlineReward:FindFirstChild("Info") :: Frame
local amountFrame: Frame = info:WaitForChild("AmountFrame") :: Frame
local amount: TextLabel = amountFrame:FindFirstChild("Amount") :: TextLabel

local extra: Frame = info:WaitForChild("Extra") :: Frame
local extraText = extra:WaitForChild("TextLabel") :: TextLabel

local income = 0

local OfflineIncomeController = {}
OfflineIncomeController.Claimed = Signal()

function OfflineIncomeController.Init(): ()
	offlineReward.Visible = false
	offlineIncomeEvent.OnClientEvent:Connect(function(totalIncome: number, extraAmount: number)
		ClientState.GameLoaded:Wait()
		if totalIncome <= 0 then
			OfflineIncomeController.Claimed:Fire()
			return
		end

		income = totalIncome

		closeButton.Visible = false
		UIStateController:SetState(false)
		offlineReward.Visible = true
		offlineReward.Position = UDim2.fromScale(0.5, 1)
		local tween: Tween =
			TweenService:Create(offlineReward, Constants.BOUNCY_TWEEN_INFO, { Position = UDim2.fromScale(0.5, 0.5) })
		tween:Play()

		local intValue: IntValue = Instance.new("IntValue")
		intValue.Value = 0

		local intValue2: IntValue = Instance.new("IntValue")
		intValue2.Value = 0

		local tweenDuration = 5
		if RunService:IsStudio() then 
			tweenDuration = 0.5
		end

		local incomeTween: Tween =
			TweenService:Create(intValue, TweenInfo.new(tweenDuration, Enum.EasingStyle.Linear), { Value = totalIncome })
		incomeTween:Play()

		local extraTween: Tween =
			TweenService:Create(intValue2, TweenInfo.new(tweenDuration, Enum.EasingStyle.Linear), { Value = extraAmount })
		extraTween:Play()

		local lastSoundTime = 0
		local soundCooldown = 0.08

		intValue2:GetPropertyChangedSignal("Value"):Connect(function()
			extraText.Text = "+$" .. Functions.FormatCash(intValue2.Value) .. " extra!"
		end)

		intValue:GetPropertyChangedSignal("Value"):Connect(function()
			amount.Text = "$" .. Functions.FormatCash(intValue.Value)
			local now = os.clock()
			if now - lastSoundTime >= soundCooldown then
				lastSoundTime = now

				SoundController:PlaySound("MoneySFX", nil, true)
			end

			if intValue.Value == totalIncome then
				local amountBigTween: Tween = TweenService:Create(
					amount,
					TweenInfo.new(1, Enum.EasingStyle.Elastic),
					{ Size = UDim2.fromScale(1.15, 1.15) }
				)
				local amountSmallTween: Tween = TweenService:Create(
					amount,
					TweenInfo.new(1.5, Enum.EasingStyle.Elastic),
					{ Size = UDim2.fromScale(1, 1) }
				)
				amountBigTween:Play()
				amountBigTween.Completed:Connect(function(_: Enum.PlaybackState)
					amountSmallTween:Play()
				end)

				amount:AddTag("Income")

				closeButton.Visible = true
				SoundController:PlaySound("UISound1")
			end
		end)
	end)

	closeButton.Activated:Connect(function(_: InputObject, _: number)
		offlineReward.Visible = false
		UIStateController:SetState(true)
		NotificationController:Notify("Claimed $" .. Functions.FormatCash(income) .. " from offline earnings!", "Green")
		offlineIncomeEvent:FireServer()

		OfflineIncomeController.Claimed:Fire()
	end)

	tenTimesButton.MouseButton1Click:Connect(function()
		MarketplaceService:PromptProductPurchase(localPlayer, Constants.PRODUCT_IDS.PRODUCTS.TEN_TIMES_OFFLINE_INCOME)
	end)

	purchaseSuccessEvent.OnClientEvent:Connect(function(productId: number)
		if productId ~= Constants.PRODUCT_IDS.PRODUCTS.TEN_TIMES_OFFLINE_INCOME then
			return
		end

		offlineReward.Visible = false
		UIStateController:SetState(true)
		OfflineIncomeController.Claimed:Fire()
	end)
end

return OfflineIncomeController
