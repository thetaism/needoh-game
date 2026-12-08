local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIStateController = require(script.Parent.UIStateController)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local QuickZone = require(ReplicatedStorage.SharedModules.Libraries.QuickZone)

local updateStockEvent = Net:RemoteEvent("UpdateStockEvent")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local mainUi = playerGui:WaitForChild("MainUI")

local frames = mainUi:WaitForChild("Frames")
local shopMenuFrame = frames:WaitForChild("Shop")

local contents = shopMenuFrame:WaitForChild("Contents")

local strawberryElephant = contents:WaitForChild("StrawberryElephant")
local strawberryElephantBuyButton = strawberryElephant:WaitForChild("Buy3")
local strawberryElephantStockLabel = strawberryElephant:WaitForChild("Frame"):WaitForChild("Amount")

local stockLabel: TextLabel = workspace.StrawberryElephant.Main.BillboardGui.Cost.AmountLabel

local entered = false
local circleModel = workspace.StrawberryElephant.Model.circle.Body

local buyZone = QuickZone.Zone.fromPart(workspace.StrawberryElephant:FindFirstChild("Hitbox"))
local buyGroup = QuickZone.Group.localPlayer()
local buyObserver = QuickZone.Observer.new({
	updateRate = 60,
	precision = 1,
})
buyObserver:subscribe(buyGroup)
buyObserver:attach(buyZone)

local LimitedItemController = {}

function LimitedItemController.Init(): ()
	RunService:BindToRenderStep("CircleRotateBuy", Enum.RenderPriority.Last.Value + 1, function(dt: number)
		if entered then
			circleModel:PivotTo(circleModel:GetPivot() * CFrame.fromOrientation(0, math.rad(300) * dt, 0))
		else
			circleModel:PivotTo(circleModel:GetPivot() * CFrame.fromOrientation(0, math.rad(100) * dt, 0))
		end
	end)

	buyObserver:observeLocalPlayer(function(zone)
		if UIStateController.Enabled then
			MarketplaceService:PromptProductPurchase(
				localPlayer,
				Constants.PRODUCT_IDS.LIMITED_STOCK.STRAWBERRY_ELEPHANT.ProductId
			)
		end
		entered = true
		return function()
			if entered then
				entered = false
			end
		end
	end)

	strawberryElephantBuyButton.Activated:Connect(function()
		MarketplaceService:PromptProductPurchase(
			localPlayer,
			Constants.PRODUCT_IDS.LIMITED_STOCK.STRAWBERRY_ELEPHANT.ProductId
		)
	end)

	updateStockEvent.OnClientEvent:Connect(function(productId, stock)
		if productId == Constants.PRODUCT_IDS.LIMITED_STOCK.STRAWBERRY_ELEPHANT.ProductId then
			stockLabel.Text = stock .. "/" .. Constants.PRODUCT_IDS.LIMITED_STOCK.STRAWBERRY_ELEPHANT.Stock

			strawberryElephantStockLabel.Text = stock
				.. "/"
				.. Constants.PRODUCT_IDS.LIMITED_STOCK.STRAWBERRY_ELEPHANT.Stock
		end
	end)
end

return LimitedItemController
