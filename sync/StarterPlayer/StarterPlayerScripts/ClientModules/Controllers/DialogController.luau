local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local AutoSellController = require(script.Parent.AutoSellController)
local SellController = require(script.Parent.SellController)
local UIStateController = require(script.Parent.UIStateController)
local PlayerAddition = require(ReplicatedStorage.SharedModules.Libraries.PlayerAddition)
local QuickZone = require(ReplicatedStorage.SharedModules.Libraries.QuickZone)

local localPlayer = Players.LocalPlayer
local playerGui: PlayerGui = localPlayer:WaitForChild("PlayerGui")

local sellingUi: BillboardGui = playerGui:FindFirstChild("SellingUI") :: BillboardGui
local dialogFrame: Frame = sellingUi:FindFirstChild("DialogFrame") :: Frame
local sellInv: TextButton = dialogFrame:FindFirstChild("SellInv") :: TextButton
local autoSell: TextButton = dialogFrame:FindFirstChild("AutoSell") :: TextButton
local nvm: TextButton = dialogFrame:FindFirstChild("Nvm") :: TextButton

local entered = false
local circleModel = workspace.SellHitbox.Model.circle.Body

local dialogZone = QuickZone.Zone.fromParts(workspace.SellHitbox:GetChildren())
local dialogGroup = QuickZone.Group.localPlayer()
local dialogObserver = QuickZone.Observer.new({
	updateRate = 60,
	precision = 1,
})
dialogObserver:subscribe(dialogGroup)
dialogObserver:attach(dialogZone)

local DialogController = {}

local currentTransitionId = 0

local function openSellingGui(): ()
	currentTransitionId += 1
	local thisTransition = currentTransitionId

	sellInv.Position = UDim2.fromScale(-1, 0)
	autoSell.Position = UDim2.fromScale(-1, 0.3)
	nvm.Position = UDim2.fromScale(-1, 0.6)
	sellingUi.Enabled = true
	sellInv.Active = false
	autoSell.Active = false
	nvm.Active = false

	TweenService:Create(sellInv, TweenInfo.new(0.7, Enum.EasingStyle.Quart), {
		Position = UDim2.fromScale(0, 0),
	}):Play()
	task.wait(0.1)

	if currentTransitionId ~= thisTransition then
		return
	end

	TweenService:Create(autoSell, TweenInfo.new(0.7, Enum.EasingStyle.Quart), {
		Position = UDim2.fromScale(0, 0.3),
	}):Play()
	task.wait(0.1)

	if currentTransitionId ~= thisTransition then
		return
	end

	local finalTween = TweenService:Create(nvm, TweenInfo.new(0.7, Enum.EasingStyle.Quart), {
		Position = UDim2.fromScale(0, 0.6),
	})
	finalTween:Play()

	finalTween.Completed:Wait()

	if currentTransitionId == thisTransition then
		sellInv.Active = true
		autoSell.Active = true
		nvm.Active = true
	end
end

local function closeSellingGui(): ()
	currentTransitionId += 1
	local thisTransition = currentTransitionId

	sellInv.Active = false
	autoSell.Active = false
	nvm.Active = false

	TweenService:Create(sellInv, TweenInfo.new(0.7, Enum.EasingStyle.Quart), {
		Position = UDim2.fromScale(-1, 0),
	}):Play()
	task.wait(0.1)

	if currentTransitionId ~= thisTransition then
		return
	end

	TweenService:Create(autoSell, TweenInfo.new(0.7, Enum.EasingStyle.Quart), {
		Position = UDim2.fromScale(-1, 0.3),
	}):Play()
	task.wait(0.1)

	if currentTransitionId ~= thisTransition then
		return
	end

	local finalTween = TweenService:Create(nvm, TweenInfo.new(0.7, Enum.EasingStyle.Quart), {
		Position = UDim2.fromScale(-1, 0.6),
	})
	finalTween:Play()

	finalTween.Completed:Wait()
	if currentTransitionId == thisTransition then
		sellingUi.Enabled = false
	end
end

function DialogController.Init(): ()
	PlayerAddition:BindCharacter(function(character: Model, player: Player)
		if player ~= localPlayer then
			return
		end
		if not sellingUi then
			return
		end

		local hrp = character:FindFirstChild("HumanoidRootPart")
		if not hrp then
			return
		end

		sellingUi.Adornee = hrp
	end)

	dialogObserver:observeLocalPlayer(function(zone)
		if UIStateController.Enabled then
			entered = true
			openSellingGui()
		end
		return function()
			if entered then
				entered = false
				closeSellingGui()
			end
		end
	end)

	sellInv.Activated:Connect(function()
		if not sellInv.Active then
			return
		end
		SellController:Open()
		closeSellingGui()
	end)

	autoSell.Activated:Connect(function()
		if not autoSell.Active then
			return
		end
		AutoSellController:Open()
		closeSellingGui()
	end)

	nvm.Activated:Connect(function()
		if not nvm.Active then
			return
		end
		closeSellingGui()
	end)

	RunService:BindToRenderStep("CircleRotateDialog", Enum.RenderPriority.Last.Value + 1, function(dt: number)
		if entered then
			circleModel:PivotTo(circleModel:GetPivot() * CFrame.fromOrientation(0, math.rad(300) * dt, 0))
		else
			circleModel:PivotTo(circleModel:GetPivot() * CFrame.fromOrientation(0, math.rad(100) * dt, 0))
		end
	end)
end

return DialogController
