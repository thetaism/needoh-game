local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CurrencyEffectController = require(script.Parent.CurrencyEffectController)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local mainUI = playerGui:WaitForChild("MainUI")
local currency = mainUI:WaitForChild("Currency")
local cashFrame = currency:WaitForChild("Cash")
local cashIcon = cashFrame:WaitForChild("Icon")
local amountLabel = cashFrame:WaitForChild("Amount")

local gemsIcon = currency:WaitForChild("Gems"):WaitForChild("Icon")
local gemsAmountLabel = currency:WaitForChild("Gems"):WaitForChild("Amount")

local originalSize = cashFrame.Size
local punchSize =
	UDim2.new(originalSize.X.Scale * 1.2, originalSize.X.Offset, originalSize.Y.Scale * 1.2, originalSize.Y.Offset)

local CurrencyController = {}

local function onCashChanged(newCash: number, oldCash: number?)
	if oldCash and newCash > oldCash then
		--CurrencyEffectController:Spawn("Cash", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0, 1), math.random(5, 10))
		local cashValue: IntValue = Instance.new("IntValue")
		cashValue.Value = oldCash
		cashValue:GetPropertyChangedSignal("Value"):Connect(function()
			amountLabel.Text = "$" .. Functions.FormatCash(cashValue.Value)
		end)
		local incomeTween: Tween =
			TweenService:Create(cashValue, TweenInfo.new(3, Enum.EasingStyle.Quart), { Value = newCash })
		incomeTween:Play()
		task.wait(0.5 + 0.65)

		local sizeTween = TweenService:Create(
			cashFrame,
			TweenInfo.new(0.1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false),
			{ Size = punchSize }
		)
		sizeTween:Play()
		sizeTween.Completed:Wait()
		local sizeTween2 =
			TweenService:Create(cashFrame, TweenInfo.new(2, Enum.EasingStyle.Elastic), { Size = originalSize })
		sizeTween2:Play()
	else
		amountLabel.Text = "$" .. Functions.FormatCash(newCash)
	end
end

local function onGemsChanged(newGems: number, oldGems: number?)
	if oldGems and newGems > oldGems then
		--CurrencyEffectController:Spawn("Gems", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0, 1), math.random(5, 10))
		local cashValue: IntValue = Instance.new("IntValue")
		cashValue.Value = oldGems
		local incomeTween: Tween =
			TweenService:Create(cashValue, TweenInfo.new(3, Enum.EasingStyle.Quart), { Value = newGems })
		incomeTween:Play()

		cashValue:GetPropertyChangedSignal("Value"):Connect(function()
			gemsAmountLabel.Text = Functions.FormatCash(cashValue.Value)
		end)
		task.wait(0.5 + 0.65)

		local sizeTween = TweenService:Create(
			cashFrame,
			TweenInfo.new(0.1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false),
			{ Size = punchSize }
		)
		sizeTween:Play()
		sizeTween.Completed:Wait()
		local sizeTween2 =
			TweenService:Create(cashFrame, TweenInfo.new(2, Enum.EasingStyle.Elastic), { Size = originalSize })
		sizeTween2:Play()
	else
		gemsAmountLabel.Text = Functions.FormatCash(newGems)
	end
end

local function onNewReplica(replica: ReplicaClient.Replica): ()
	if replica.Tags.UserId == localPlayer.UserId then
		onCashChanged(replica.Data.Cash or 0)
		onGemsChanged(replica.Data.Gems or 0)

		replica:OnChange(function(action: string, path: { string | number }, newValue: any, oldValue: any?)
			if path[1] == "Cash" and action == "Set" then
				local oldCash: number = oldValue :: number
				onCashChanged(newValue or 0, oldCash)
			elseif path[1] == "Gems" and action == "Set" then
				local oldGems: number = oldValue :: number
				onGemsChanged(newValue or 0, oldGems)
			end
		end)
	end
end

function CurrencyController.Init()
	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, onNewReplica)
end

return CurrencyController
