local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local BoxController = require(script.Parent.BoxController)
local BoxIndex = require(ReplicatedStorage.SharedModules.Data.BoxIndex)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local QuickZone = require(ReplicatedStorage.SharedModules.Libraries.QuickZone)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)
local UIStateController = require(script.Parent.UIStateController)

local purchaseWithGemsEvent = Net:RemoteEvent("PurchaseWithGemsEvent")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local mainUi = playerGui:WaitForChild("MainUI")
local frames = mainUi:WaitForChild("Frames")

local gemShopFrame = frames:WaitForChild("GemShop")
local contents = gemShopFrame:WaitForChild("Contents")
local closeButton = gemShopFrame:WaitForChild("Close")

local sixSevenBoxFrame = contents:WaitForChild("SixSevenBox")
local items = sixSevenBoxFrame:WaitForChild("Items")
local buttons = sixSevenBoxFrame:WaitForChild("Buttons")
local pityCounterBar =
	sixSevenBoxFrame:WaitForChild("GuaranteedLimited"):WaitForChild("Bar"):WaitForChild("Progress") :: Frame
local pityCounterText =
	sixSevenBoxFrame:WaitForChild("GuaranteedLimited"):WaitForChild("Bar"):WaitForChild("Price") :: TextLabel

local buy1 = buttons:WaitForChild("Buy1")
local buy3 = buttons:WaitForChild("Buy3")
local buy5 = buttons:WaitForChild("Buy5")

local fastSpinBuy = contents
	:WaitForChild("Gamepasses1")
	:WaitForChild("FastSpin")
	:WaitForChild("Buttons")
	:WaitForChild("Buy")
	:WaitForChild("Buy3")
local luckBuy = contents
	:WaitForChild("Gamepasses1")
	:WaitForChild("Lucky")
	:WaitForChild("Buttons")
	:WaitForChild("Buy")
	:WaitForChild("Buy3")
local ultraLuckBuy = contents
	:WaitForChild("Gamepasses2")
	:WaitForChild("UltraLucky")
	:WaitForChild("Buttons")
	:WaitForChild("Buy")
	:WaitForChild("Buy3")

local circleModel = workspace.GemShopHitbox.Model.circle.Body
local entered = false

local gemShopZone = QuickZone.Zone.fromParts(workspace.GemShopHitbox:GetChildren())
local gemShopGroup = QuickZone.Group.localPlayer()
local gemShopObserver = QuickZone.Observer.new({
	updateRate = 60,
	precision = 1,
})
gemShopObserver:subscribe(gemShopGroup)
gemShopObserver:attach(gemShopZone)

local GemShopController = {}

local function updatePityForYinYangBox(replica): ()
	if not replica then
		return
	end
	local currentPity = replica.Data.PityCounters["YinYangBox"] or 0
	pityCounterText.Text = currentPity .. "/" .. BoxIndex.YinYangBox.PityThreshold
	pityCounterBar.Size = UDim2.fromScale(currentPity / BoxIndex.YinYangBox.PityThreshold, pityCounterBar.Size.Y.Scale)
end

function GemShopController:Close(): ()
	gemShopFrame.Visible = false
	UIStateController:SetState(true)
end

function GemShopController:Open(): ()
	gemShopFrame.Visible = true
	UIStateController:SetState(false)

	gemShopFrame.Position = UDim2.fromScale(0.5, 1)
	TweenService:Create(gemShopFrame, Constants.BOUNCY_TWEEN_INFO, { Position = UDim2.fromScale(0.5, 0.5) }):Play()
end

function GemShopController.Init(): ()
	gemShopFrame.Visible = false

	RunService:BindToRenderStep("CircleRotateGemShop", Enum.RenderPriority.Last.Value + 1, function(dt: number)
		if entered then
			circleModel:PivotTo(circleModel:GetPivot() * CFrame.fromOrientation(0, math.rad(300) * dt, 0))
		else
			circleModel:PivotTo(circleModel:GetPivot() * CFrame.fromOrientation(0, math.rad(100) * dt, 0))
		end
	end)

	gemShopObserver:observeLocalPlayer(function(zone)
		if UIStateController.Enabled then
			entered = true
			GemShopController:Open()
		end
		return function()
			if entered then
				entered = false
				GemShopController:Close()
			end
		end
	end)

	closeButton.Activated:Connect(function()
		GemShopController:Close()
	end)

	buy1.Activated:Connect(function()
		purchaseWithGemsEvent:FireServer("Box", "YinYangBox", 1)
	end)

	buy3.Activated:Connect(function()
		purchaseWithGemsEvent:FireServer("Box", "YinYangBox", 3)
	end)

	buy5.Activated:Connect(function()
		purchaseWithGemsEvent:FireServer("Box", "YinYangBox", 5)
	end)

	fastSpinBuy.Activated:Connect(function()
		purchaseWithGemsEvent:FireServer("Passes", "FastSpin")
	end)

	luckBuy.Activated:Connect(function()
		purchaseWithGemsEvent:FireServer("Passes", "Lucky")
	end)

	ultraLuckBuy.Activated:Connect(function()
		purchaseWithGemsEvent:FireServer("Passes", "UltraLucky")
	end)

	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(replica: ReplicaClient.Replica)
		if replica.Tags.UserId ~= localPlayer.UserId then
			return
		end

		replica:OnChange(function(action: string, path: { string | number }, newValue: any, oldValue: any?)
			if path[1] == "PityCounters" then
				updatePityForYinYangBox(replica)
			end
		end)

		updatePityForYinYangBox(replica)
	end)

	for i, v in BoxIndex.YinYangBox.Drops do
		local template = (items:FindFirstChild("ItemTemplate") :: Frame):Clone()
		template.Parent = items
		template.Visible = true

		local imageOfTheNeeDohThatIsAButtonForSomeReasonPleaseDontPmo = template:FindFirstChild("Item")
		imageOfTheNeeDohThatIsAButtonForSomeReasonPleaseDontPmo.Image = NeeDohIndex[v.Id].PortraitId

		local percentage = template:FindFirstChild("Percentage")
		percentage.Text = v.BaseWeight .. "%"
	end
end

return GemShopController
