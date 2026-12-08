local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BoxPreviewController = require(script.Parent.BoxPreviewController)
local GiftController = require(script.Parent.GiftController)
local NotificationController = require(script.Parent.NotificationController)
local TutorialController = require(script.Parent.TutorialController)
local BoxIndex = require(ReplicatedStorage.SharedModules.Data.BoxIndex)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local Types = require(ReplicatedStorage.SharedModules.Data.Types)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)
local UIStateController = require(script.Parent.UIStateController)

local DEFAULT_BUTTON_COLOR = ColorSequence.new(Color3.fromHex("#11ff00"), Color3.fromHex("#ffff07"))
local DISABLED_BUTTON_COLOR = Color3.fromRGB(150, 150, 150)

local DEFAULT_STROKE_COLOR = Color3.fromHex("#005000")
local DISABLED_STROKE_COLOR = Color3.fromRGB(43, 43, 43)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local purchaseBoxEvent = Net:RemoteEvent("PurchaseBoxEvent")
local toggleAutoBuyEvent = Net:RemoteEvent("ToggleAutoBuyEvent")
local restockedEvent = Net:RemoteEvent("RestockedEvent")

local mainUi = playerGui:WaitForChild("MainUI") :: ScreenGui
local leftButtons = mainUi:FindFirstChild("LeftButtons") :: Frame
local boxesButton = leftButtons:FindFirstChild("Boxes") :: TextButton
local boxesButtonImage = boxesButton:FindFirstChild("BoxImage") :: TextButton
local frames = mainUi:FindFirstChild("Frames") :: Frame
local boxesMenuFrame = frames:FindFirstChild("Boxes") :: Frame
local frameName = boxesMenuFrame:FindFirstChild("FrameName")
local menuIcon = frameName:FindFirstChild("ImageLabel")
local restocked = boxesMenuFrame:FindFirstChild("Restocked") :: TextLabel
local closeButton = boxesMenuFrame:FindFirstChild("Close") :: TextButton
local restockButton = boxesMenuFrame:WaitForChild("Refill") :: TextButton
local contents = boxesMenuFrame:WaitForChild("Contents") :: ScrollingFrame
local timeLabel = boxesMenuFrame:WaitForChild("RestockTime") :: TextLabel

local indicatorLabel = boxesButton:WaitForChild("Sec"):WaitForChild("TextLabel") :: TextLabel

local spaceFrame = contents:WaitForChild("Space") :: Frame
local itemTemplate = contents:WaitForChild("Item") :: Frame
local paidItemTemplate = contents:WaitForChild("PaidItem") :: Frame

local isEnabled = false
local shopReplica = nil
local thread = nil

local userAutoBuyStates = {}
local originalSizes = {}
local currentStocks = {}
local boxRegistry = {}
local playerCash = 0
local playerRebirths = 0

local BoxShopController = {}

local function updateLocks()
	for boxId, registry in pairs(boxRegistry) do
		local stock = currentStocks[boxId] or math.huge
		local lacksRebirths = playerRebirths < registry.rebirthReq
		local isLocked = stock <= 0 or playerCash < registry.cost or lacksRebirths
		local gradient: UIGradient = registry.button:FindFirstChild("UIGradient")
		local stroke: UIStroke = registry.button:FindFirstChild("UIStroke")
		local glow: ImageLabel = registry.button:FindFirstChild("Glow")

		if isLocked then
			glow.Visible = false
			stroke.Color = DISABLED_STROKE_COLOR
			gradient.Color = ColorSequence.new(DISABLED_BUTTON_COLOR)
		else
			glow.Visible = true
			stroke.Color = DEFAULT_STROKE_COLOR
			gradient.Color = DEFAULT_BUTTON_COLOR
		end

		if registry.lockFrame then
			registry.lockFrame.Visible = false
		end
	end
end

function BoxShopController:Close(): ()
	isEnabled = false
	UIStateController:SetState(true)
	boxesMenuFrame.Visible = false
end

function BoxShopController.Init(): ()
	itemTemplate.Visible = false
	paidItemTemplate.Visible = false
	boxesMenuFrame.Visible = false
	restocked.Visible = false

	restockButton.Activated:Connect(function()
		if not Constants.PRODUCT_IDS.PRODUCTS.RESTOCK then
			return
		end
		MarketplaceService:PromptProductPurchase(localPlayer, Constants.PRODUCT_IDS.PRODUCTS.RESTOCK)
	end)

	local sortedBoxes = {}
	for boxId, boxData in pairs(BoxIndex) do
		if boxData.RobuxCost and boxData.Cost then
			table.insert(sortedBoxes, { id = boxId, data = boxData })
		end
	end

	table.sort(sortedBoxes, function(a, b)
		local costA = a.data.Cost or 0
		local costB = b.data.Cost or 0
		return costA < costB
	end)

	local layoutOrder = 0

	for _, boxEntry in sortedBoxes do
		local boxId = boxEntry.id
		local boxData = boxEntry.data

		layoutOrder += 1

		if not boxData.IsPaid then
			local item = itemTemplate:Clone() :: Frame
			item.Name = boxId
			item.LayoutOrder = layoutOrder
			item.Visible = true
			originalSizes[layoutOrder] = item.Size
			item.Size = UDim2.fromScale(0, 0)

			local buyOptions = item:WaitForChild("BuyOptions")
			local buyButton =
				buyOptions:WaitForChild("Button"):WaitForChild("Money"):WaitForChild("TextButton") :: TextButton
			local priceLabel =
				buyOptions:WaitForChild("Button"):WaitForChild("Money"):WaitForChild("Price") :: TextLabel

			local robuxBuyButton =
				buyOptions:WaitForChild("RobuxButton"):WaitForChild("Money"):WaitForChild("TextButton") :: TextButton
			local robuxBuyLabel =
				buyOptions:WaitForChild("RobuxButton"):WaitForChild("Money"):WaitForChild("Price") :: TextLabel

			local giftButton = buyOptions:WaitForChild("Gift"):WaitForChild("Buy3") :: TextButton

			local autoBuyCheckbox = item:WaitForChild("AutoBuyFrame"):WaitForChild("AutoBuy") :: TextButton
			local boxPreviewButton = item:WaitForChild("AutoBuyFrame"):WaitForChild("BoxPreview") :: TextButton
			local autoBuyCheckmark = autoBuyCheckbox:WaitForChild("Frame"):WaitForChild("ImageLabel") :: TextLabel

			local stockLabel = item:WaitForChild("Info"):WaitForChild("Stock") :: TextLabel
			local nameLabel = item:WaitForChild("Info"):WaitForChild("Top") :: TextLabel
			local icon = item:WaitForChild("Icon") :: ImageLabel
			local lock = buyOptions:WaitForChild("Button"):WaitForChild("Lock") :: Frame

			boxRegistry[boxId] = {
				button = buyButton,
				cost = boxData.Cost,
				stockLabel = stockLabel,
				maxStock = boxData.MaxStock,
				rebirthReq = boxData.RebirthReq or 0,
				lockFrame = lock,
			}
			currentStocks[boxId] = boxData.MaxStock

			icon.Image = boxData.PortraitId
			robuxBuyLabel.Text = "" .. tostring(boxData.RobuxCost)
			priceLabel.Text = "$" .. Functions.FormatCash(boxData.Cost)
			nameLabel.Text = boxData.DisplayName

			item.Parent = contents

			robuxBuyButton.Activated:Connect(function()
				if not boxData.ProductId then
					return
				end
				MarketplaceService:PromptProductPurchase(localPlayer, boxData.ProductId)
			end)

			buyButton.Activated:Connect(function()
				local currentStock = currentStocks[boxId] or math.huge

				if playerRebirths < (boxData.RebirthReq or 0) then
					NotificationController:Notify(
						"You need " .. boxData.RebirthReq .. " Rebirths to buy this box!",
						"Red"
					)
					return
				end

				if currentStock <= 0 then
					NotificationController:Notify("This box is currently out of stock!", "Red")
					return
				end

				if playerCash < boxData.Cost then
					NotificationController:Notify("You cannot afford this box!", "Red")
					return
				end

				if boxId == "Box" then
					TutorialController:FireAction("BuyBox")
				end

				purchaseBoxEvent:FireServer(boxId)
			end)

			giftButton.Activated:Connect(function()
				if not boxData.ProductId then
					return
				end

				isEnabled = false
				UIStateController:SetState(true)
				boxesMenuFrame.Visible = false

				GiftController:Open(boxData.ProductId)
			end)

			userAutoBuyStates[boxId] = false

			autoBuyCheckbox.Activated:Connect(function()
				if playerRebirths < (boxData.RebirthReq or 0) then
					NotificationController:Notify(
						"You need " .. boxData.RebirthReq .. " Rebirths to auto-buy this box!",
						"Red"
					)
					return
				end

				local currentState = not userAutoBuyStates[boxId]
				userAutoBuyStates[boxId] = currentState
				autoBuyCheckmark.Visible = currentState
				toggleAutoBuyEvent:FireServer(boxId, currentState)
			end)

			boxPreviewButton.Activated:Connect(function()
				BoxShopController:Close()
				BoxPreviewController:Open(boxId)
			end)
		else
			local paidItem = paidItemTemplate:Clone() :: Frame
			paidItem.LayoutOrder = layoutOrder
			paidItem.Parent = contents
		end
	end

	ReplicaClient.OnNew(Constants.SHOP_STATE_TOKEN, function(replica)
		shopReplica = replica

		local function updateShopUI()
			for boxId, registry in pairs(boxRegistry) do
				local currentStock = shopReplica.Data.Stocks[boxId]
				currentStocks[boxId] = currentStock or registry.maxStock

				if registry.stockLabel and registry.maxStock ~= math.huge then
					registry.stockLabel.Text = "x" .. tostring(currentStocks[boxId]) .. " left in stock"
				end
			end
			updateLocks()
		end

		updateShopUI()
		replica:OnChange(function(_, path)
			if path[1] == "Stocks" then
				updateShopUI()
			end
		end)
	end)

	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(replica)
		if replica.Tags.UserId == localPlayer.UserId then
			playerCash = replica.Data.Cash or replica.Data.Money or 0
			playerRebirths = replica.Data.Rebirths or 0
			updateLocks()

			replica:OnChange(function(_, path)
				if path[1] == "Cash" or path[1] == "Money" or path[1] == "Rebirths" then
					playerCash = replica.Data.Cash or replica.Data.Money or 0
					playerRebirths = replica.Data.Rebirths or 0
					updateLocks()
				end
			end)
		end
	end)

	task.spawn(function()
		while task.wait(1) do
			if shopReplica then
				local timeLeft = math.max(0, shopReplica.Data.NextRestock - os.time())
				timeLabel.Text = "Restock in: " .. Functions.FormatTime(timeLeft)
				indicatorLabel.Text = tostring(shopReplica.Data.NextRestock - os.time())
			end
		end
	end)

	boxesButton.Activated:Connect(function()
		TutorialController:FireAction("OpenBoxShop")
		isEnabled = true
		UIStateController:SetState(false)
		boxesMenuFrame.Visible = true
		boxesMenuFrame.Position = UDim2.fromScale(0.5, 1)

		TweenService:Create(boxesMenuFrame, Constants.BOUNCY_TWEEN_INFO, { Position = UDim2.fromScale(0.5, 0.5) })
			:Play()
		contents.CanvasPosition = Vector2.zero

		if thread then
			task.cancel(thread)
		end

		thread = task.spawn(function()
			local items = {}
			for _, frame in contents:GetChildren() do
				if
					frame:IsA("Frame")
					and frame ~= itemTemplate
					and frame ~= paidItemTemplate
					and frame ~= spaceFrame
				then
					frame.Visible = false
					table.insert(items, frame)
				end
			end

			table.sort(items, function(a, b)
				return a.LayoutOrder < b.LayoutOrder
			end)

			for _, frame in items do
				frame.Visible = true
				frame.Size = UDim2.fromScale(0, 0)
				TweenService:Create(frame, Constants.BOUNCY_TWEEN_INFO, { Size = originalSizes[frame.LayoutOrder] })
					:Play()
				task.wait(0.3)
			end

			spaceFrame.Visible = true
		end)
	end)

	closeButton.Activated:Connect(function()
		TutorialController:FireAction("CloseBoxShop")
		BoxShopController:Close()
	end)

	restockedEvent.OnClientEvent:Connect(function()
		local stroke = restocked:FindFirstChildWhichIsA("UIStroke") :: UIStroke

		restocked.Visible = true
		restocked.TextTransparency = 0
		stroke.Transparency = 0

		local originalSize = restocked.Size
		restocked.Size = originalSize + UDim2.fromScale(0, 0.3)
		restocked.Position = UDim2.fromScale(0.5, 0.75)

		TweenService:Create(restocked, TweenInfo.new(1, Enum.EasingStyle.Elastic), { Size = originalSize }):Play()
		TweenService:Create(restocked, TweenInfo.new(1), { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(1), { Transparency = 1 }):Play()
		TweenService:Create(restocked, TweenInfo.new(1), { Position = UDim2.fromScale(0.5, 0.25) }):Play()
	end)

	task.spawn(function()
		while true do
			boxesButtonImage.ImageTransparency = 1
			TweenService:Create(boxesButtonImage, TweenInfo.new(0.25, Enum.EasingStyle.Sine), {
				ImageTransparency = 0,
			}):Play()
			TweenService:Create(menuIcon, TweenInfo.new(0.25, Enum.EasingStyle.Sine), {
				ImageTransparency = 0,
			}):Play()
			local randomId = Functions.GetRandomKeyValue(BoxIndex)
			boxesButtonImage.Image = BoxIndex[randomId].PortraitId
			menuIcon.Image = BoxIndex[randomId].PortraitId
			task.wait(3)
			boxesButtonImage.ImageTransparency = 0
			TweenService:Create(menuIcon, TweenInfo.new(0.25, Enum.EasingStyle.Sine), {
				ImageTransparency = 1,
			}):Play()
			local a = TweenService:Create(boxesButtonImage, TweenInfo.new(0.25, Enum.EasingStyle.Sine), {
				ImageTransparency = 1,
			})
			a:Play()
			a.Completed:Wait()
		end
	end)
end

return BoxShopController
