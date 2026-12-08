local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local PointsService = game:GetService("PointsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local localPlayer: Player = Players.LocalPlayer
local playerGui: PlayerGui = localPlayer.PlayerGui
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Signal = require(ReplicatedStorage.SharedModules.Libraries.Signal)
local CameraController = require("./CameraController")
local InventoryController = require("./InventoryController")

local DISABLED_FOV: number = 90
local ENABLED_FOV: number = 70
local BLUR_RADIUS: number = 24

local particleUi: ScreenGui = playerGui:WaitForChild("ParticleUI") :: ScreenGui
local boxesUi: ScreenGui = playerGui:WaitForChild("Boxes")
local cases: Frame = boxesUi:FindFirstChild("Cases") :: Frame
local mainUi: ScreenGui = playerGui:WaitForChild("MainUI")
local leftButtons: Frame = mainUi:FindFirstChild("LeftButtons") :: Frame
local spinButton: Frame = mainUi:FindFirstChild("SpinButton") :: Frame
local topButtons: Frame = mainUi:FindFirstChild("TopButtons") :: Frame
local currency: Frame = mainUi:FindFirstChild("Currency") :: Frame
local offers: Frame = mainUi:FindFirstChild("Offers") :: Frame
local bestOffers: Frame = mainUi:FindFirstChild("BestOffers") :: Frame
local boosts: Frame = mainUi:FindFirstChild("Boosts") :: Frame

local numberValue: NumberValue = Instance.new("NumberValue")
local tweenToZero: Tween = TweenService:Create(numberValue, TweenInfo.new(0.25), {
	Value = 0,
})
local tweenToGoal: Tween = TweenService:Create(numberValue, TweenInfo.new(0.25), {
	Value = BLUR_RADIUS,
})

local UIStateController = {}
UIStateController.Enabled = true
UIStateController.StateChanged = Signal()

local function bouncyTween(guiObject: GuiObject, propertyTable: {}): ()
	local tween: Tween = TweenService:Create(guiObject, Constants.BOUNCY_TWEEN_INFO, propertyTable)

	tween:Play()
end

function UIStateController:SetState(state: boolean, withoutBlur: boolean?): ()
	if state then -- When the state is enabled
		particleUi.Enabled = true
		CameraController:SetFov(ENABLED_FOV)
		tweenToZero:Play()
		self.Enabled = true
		bouncyTween(InventoryController:GetMainFrame(), { Position = UDim2.fromScale(0, 0) })
		bouncyTween(leftButtons, { Position = UDim2.fromScale(0, 0.5) })
		bouncyTween(currency, { Position = UDim2.fromScale(0, 1) })
		bouncyTween(offers, { Position = UDim2.fromScale(1, 0.5) })
		bouncyTween(topButtons, { Position = UDim2.fromScale(0.5, 0) })
		bouncyTween(spinButton, { Position = UDim2.fromScale(0.813, -0.11) })
		bouncyTween(bestOffers, { Position = UDim2.fromScale(0.85, 0.2) })
		bouncyTween(cases, { Position = UDim2.new(0.5, 0, 1, -125) })
		bouncyTween(boosts, { Position = UDim2.fromScale(1, 1) })

		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
		InventoryController:SetInventoryEnabled(true)

		self.StateChanged:Fire(true)
	else -- When the state is disabled idk
		particleUi.Enabled = false
		if withoutBlur ~= nil and withoutBlur then
			tweenToZero:Play()
		else
			CameraController:SetFov(DISABLED_FOV)
			tweenToGoal:Play()
		end
		self.Enabled = false
		bouncyTween(InventoryController:GetMainFrame(), { Position = UDim2.fromScale(0, 1.5) })

		bouncyTween(leftButtons, { Position = UDim2.fromScale(-0.5, 0.5) })
		bouncyTween(currency, { Position = UDim2.fromScale(-0.5, 1) })
		bouncyTween(offers, { Position = UDim2.fromScale(1.5, 0.5) })
		bouncyTween(topButtons, { Position = UDim2.fromScale(0.5, -0.5) })
		bouncyTween(spinButton, { Position = UDim2.fromScale(0.813, -0.5) })
		bouncyTween(bestOffers, { Position = UDim2.fromScale(0.85, -0.2) })
		bouncyTween(cases, { Position = UDim2.new(0.5, 0, 2, -125) })
		bouncyTween(boosts, { Position = UDim2.fromScale(2, 1) })

		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		InventoryController:SetInventoryEnabled(false)
		self.StateChanged:Fire(false)
	end
end

function UIStateController.Init(): ()
	UIStateController:SetState(UIStateController.Enabled)

	numberValue:GetPropertyChangedSignal("Value"):Connect(function()
		CameraController:SetBlur(numberValue.Value)
	end)

	--[[task.defer(function()
		while true do
			task.wait(2)
			UIStateController:SetState(not UIStateController.Enabled)
		end
	end)]]
end

return UIStateController
