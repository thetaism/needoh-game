local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local camera = workspace.CurrentCamera

local UIStateController = require(script.Parent.UIStateController)
local InventoryController = require(script.Parent.InventoryController)
local NotificationController = require(script.Parent.NotificationController)
local SoundController = require(script.Parent.SoundController)
local TutorialController = require(script.Parent.TutorialController)
local BoxIndex = require(ReplicatedStorage.SharedModules.Data.BoxIndex)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)
local Signal = require(ReplicatedStorage.SharedModules.Libraries.Signal)

local DEFAULT_COLOR = Color3.new(1, 1, 1)
local ENABLED_COLOR = Color3.new(0, 1, 0)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer.PlayerGui

local boxesGui = playerGui:WaitForChild("Boxes")
local boxesPopup = boxesGui:WaitForChild("Cases") :: Frame
local mainBoxButton = boxesPopup:WaitForChild("Case") :: ImageButton
local mainBoxDeleteIcon = mainBoxButton:WaitForChild("Delete") :: ImageLabel
local moreButton = boxesPopup:WaitForChild("More") :: TextButton
local other = boxesPopup:WaitForChild("Other") :: Frame
local scrollingFrame = other:WaitForChild("ScrollingFrame") :: ScrollingFrame
local toggleDeleteButton = other:WaitForChild("ToggleDelete") :: TextButton

local rollingUi = playerGui:WaitForChild("RollingUI")
local main = rollingUi:FindFirstChild("Main") :: Frame
local effectsHolder = main:WaitForChild("EffectsHolder") :: Frame
local glowEffect = effectsHolder:WaitForChild("Glow") :: ImageLabel
local itemFrame = main:FindFirstChild("ItemFrame") :: Frame
local imageFrame = itemFrame:FindFirstChild("Image") :: Frame
local imageLabel = imageFrame:FindFirstChildWhichIsA("ImageLabel") :: ImageLabel
local nameFrame = itemFrame:FindFirstChild("Name") :: Frame
local nameLabel = nameFrame:FindFirstChildWhichIsA("TextLabel") :: TextLabel
local rarityFrame = itemFrame:FindFirstChild("Rarity") :: Frame
local rarityLabel = rarityFrame:FindFirstChildWhichIsA("TextLabel") :: TextLabel

local autoOpenButton = main:WaitForChild("AutoOpen") :: TextButton
local autoOpenText = autoOpenButton:WaitForChild("TextLabel")
local hideButton = main:WaitForChild("Hide") :: TextButton
local autoSkipButton = main:WaitForChild("AutoSkip") :: TextButton
local hideText = hideButton:WaitForChild("TextLabel")
local reloadIcon = mainBoxButton:WaitForChild("ReloadIcon") :: ImageLabel

local deleteBoxEvent = Net:RemoteEvent("DeleteBoxEvent")
local openBoxEvent = Net:RemoteEvent("OpenBoxEvent")

local isInventoryOpen = false
local isDeleteMode = false
local currentSelectedBoxId = nil
local firstBox = false
local activeReplica = nil
local isOpening = false

local isAutoOpen = false
local isHideMode = false
local originalMainSize = main.Size
local originalMainPosition = main.Position
local spinConnection: RBXScriptConnection? = nil

local boxTemplate = scrollingFrame:WaitForChild("SourceBox")
boxTemplate.Parent = script
boxTemplate.Visible = true

local BoxController = {}
BoxController.BoxRollStarted = Signal()
BoxController.BoxRollDone = Signal()

local function createUIExplosion(parentGui: Instance, originPos: UDim2, color: Color3?)
	local particleCount = 20
	local minDistance = 0.5
	local maxDistance = 1.5
	local minDuration = 0.4
	local maxDuration = 1
	local startSize = 0.65

	for _ = 1, particleCount do
		local square = Instance.new("Frame")
		square.Name = "ExplosionParticle"
		square.Size = UDim2.fromScale(startSize, startSize)
		square.Position = originPos
		square.AnchorPoint = Vector2.new(0.5, 0.5)
		square.BackgroundTransparency = 0.1
		square.BackgroundColor3 = color or Color3.new(1, 1, 1)
		square.BorderSizePixel = 0
		square.Parent = parentGui

		local angle = math.random() * math.pi * 2
		local distance = math.random(minDistance, maxDistance)

		local xOffset = math.cos(angle) * distance
		local yOffset = math.sin(angle) * distance

		local endPos = originPos + UDim2.fromScale(xOffset, yOffset)

		local duration = minDuration + (math.random() * (maxDuration - minDuration))
		local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)

		local tween = TweenService:Create(square, tweenInfo, {
			Position = endPos,
			Size = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
			Rotation = math.random(-180, 180),
		})

		tween:Play()

		tween.Completed:Connect(function()
			square:Destroy()
		end)
	end
end

local function shakeCamera(duration: number, intensity: number)
	local startTime = os.clock()
	local connection: RBXScriptConnection? = nil

	connection = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - startTime

		if elapsed >= duration then
			if connection then
				connection:Disconnect()
				connection = nil
			end
			return
		end
		local currentIntensity = intensity * (1 - (elapsed / duration))

		local xOffset = math.noise(elapsed * 20, 0, 0) * currentIntensity
		local yOffset = math.noise(0, elapsed * 20, 0) * currentIntensity
		local zOffset = math.noise(0, 0, elapsed * 20) * currentIntensity

		local rollOffset = math.noise(elapsed * 15, elapsed * 15, 0) * (currentIntensity * 0.05)

		camera.CFrame = camera.CFrame * CFrame.new(xOffset, yOffset, zOffset) * CFrame.Angles(0, 0, rollOffset)
	end)
end

local function getRandomDropFromBox(boxId: string): string
	local boxData = BoxIndex[boxId]
	if not boxData or #boxData.Drops == 0 then
		return "Aqua"
	end
	local randomDrop = boxData.Drops[math.random(1, #boxData.Drops)]
	return randomDrop.Id
end

local function updateHideModeVisuals()
	if isHideMode then
		main.Size = UDim2.fromScale(0.5 / 4, 0.7 / 4)
		main.Position = UDim2.fromScale(0.5, 0.25)
		reloadIcon.Visible = true
		autoOpenButton.Visible = false
		hideButton.Visible = false
		hideText.TextColor3 = ENABLED_COLOR

		autoSkipButton.Visible = false

		if not spinConnection then
			spinConnection = RunService.RenderStepped:Connect(function(deltaTime)
				reloadIcon.Rotation += 180 * deltaTime
			end)
		end
	else
		main.Size = originalMainSize
		main.Position = originalMainPosition
		autoOpenButton.Visible = true
		hideButton.Visible = isAutoOpen
		hideText.TextColor3 = DEFAULT_COLOR
		reloadIcon.Visible = false

		if not activeReplica.Data.Passes.AutoSkip then
			autoSkipButton.Visible = true
		end

		if spinConnection then
			spinConnection:Disconnect()
			spinConnection = nil
		end
	end
end

local function cancelHideModeSilently()
	isHideMode = false
	hideText.TextColor3 = DEFAULT_COLOR
	reloadIcon.Visible = false
	if spinConnection then
		spinConnection:Disconnect()
		spinConnection = nil
	end
end

local function setCurrentSelectedBox(boxId: string)
	local previousBoxId = currentSelectedBoxId
	currentSelectedBoxId = boxId
	local box = BoxIndex[boxId]

	if not box then
		return
	end

	local boxName = mainBoxButton:FindFirstChild("BoxName") :: TextLabel
	local boxQuantity = mainBoxButton:FindFirstChild("BoxQuantity") :: TextLabel

	local liveQuantity = 0
	if activeReplica and activeReplica.Data.Boxes[boxId] then
		liveQuantity = activeReplica.Data.Boxes[boxId]
	end

	boxName.Text = box.DisplayName
	boxQuantity.Text = "x" .. tostring(liveQuantity)
	mainBoxButton.Image = box.PortraitId

	local newSelectedButton = scrollingFrame:FindFirstChild(boxId)
	if newSelectedButton and newSelectedButton:IsA("ImageButton") then
		newSelectedButton.Visible = false
	end

	if previousBoxId and previousBoxId ~= boxId then
		local oldSelectedButton = scrollingFrame:FindFirstChild(previousBoxId)
		if oldSelectedButton and oldSelectedButton:IsA("ImageButton") then
			oldSelectedButton.Visible = true
		end
	end
end

local function clearCurrentSelectedBox()
	local previousBoxId = currentSelectedBoxId
	currentSelectedBoxId = nil
	local boxName = mainBoxButton:FindFirstChild("BoxName") :: TextLabel
	local boxQuantity = mainBoxButton:FindFirstChild("BoxQuantity") :: TextLabel

	boxName.Text = ""
	boxQuantity.Text = ""
	mainBoxButton.Image = ""

	if previousBoxId then
		local oldSelectedButton = scrollingFrame:FindFirstChild(previousBoxId)
		if oldSelectedButton and oldSelectedButton:IsA("ImageButton") then
			oldSelectedButton.Visible = true
		end
	end
end

local function selectNextAvailableBox(ignoreBoxId: string?)
	if not activeReplica then
		clearCurrentSelectedBox()
		firstBox = false
		return
	end

	for boxId, quantity in pairs(activeReplica.Data.Boxes) do
		if boxId ~= ignoreBoxId and quantity > 0 then
			setCurrentSelectedBox(boxId)
			return
		end
	end

	clearCurrentSelectedBox()
	firstBox = false
end

local function toggleDelete()
	isDeleteMode = not isDeleteMode

	if mainBoxDeleteIcon then
		mainBoxDeleteIcon.Visible = isDeleteMode
	end

	for _, child in scrollingFrame:GetChildren() do
		if child:IsA("ImageButton") then
			local deleteIcon = child:FindFirstChild("Delete") :: ImageLabel?
			if deleteIcon then
				deleteIcon.Visible = isDeleteMode
			end
		end
	end
end

local function toggleInventory()
	isInventoryOpen = not isInventoryOpen
	other.Visible = isInventoryOpen
	scrollingFrame.CanvasPosition = Vector2.zero
	moreButton.Rotation = isInventoryOpen and 180 or 0

	if not isInventoryOpen and isDeleteMode then
		toggleDelete()
	end
end

local function openSelectedBox()
	if isHideMode then
		isAutoOpen = false
		autoOpenText.TextColor3 = DEFAULT_COLOR
		cancelHideModeSilently()
		return
	end

	if not currentSelectedBoxId then
		return
	end
	openBoxEvent:FireServer(currentSelectedBoxId)
end

local function updateBoxesVisibility(boxesTable: { [string]: number })
	local totalBoxes = 0
	for _, quantity in pairs(boxesTable) do
		if quantity > 0 then
			totalBoxes += quantity
		end
	end

	boxesPopup.Visible = (totalBoxes > 0)
	if totalBoxes == 0 and isInventoryOpen then
		toggleInventory()
	end
end

local function createBoxButton(
	boxId: string,
	quantity: number,
	boxDisplayName: string,
	boxPortraitId: string
): ImageButton
	local newBoxButton = boxTemplate:Clone()
	newBoxButton.Name = boxId
	newBoxButton.Image = boxPortraitId
	newBoxButton.Active = true
	newBoxButton.Visible = (boxId ~= currentSelectedBoxId)

	local boxName = newBoxButton:FindFirstChild("BoxName") :: TextLabel
	boxName.Text = boxDisplayName

	local boxQuantity = newBoxButton:FindFirstChild("BoxQuantity") :: TextLabel
	boxQuantity.Text = "x" .. tostring(quantity)

	local deleteIcon = newBoxButton:FindFirstChild("Delete") :: ImageLabel?
	if deleteIcon then
		deleteIcon.Visible = isDeleteMode
	end

	newBoxButton.Activated:Connect(function()
		if isDeleteMode then
			deleteBoxEvent:FireServer(boxId)
		else
			setCurrentSelectedBox(boxId)
			if isInventoryOpen then
				toggleInventory()
			end
		end
	end)

	newBoxButton.Parent = scrollingFrame
	return newBoxButton
end

local function removeBoxUI(boxId: string)
	local existingButton = scrollingFrame:FindFirstChild(boxId)
	if existingButton then
		existingButton:Destroy()
	end
	if currentSelectedBoxId == boxId then
		selectNextAvailableBox(boxId)
	end
end

local function updateBoxUI(boxId: string, quantity: number)
	if quantity <= 0 then
		removeBoxUI(boxId)
		return
	end

	local boxData = BoxIndex[boxId]
	if not boxData then
		return
	end

	local existingButton = scrollingFrame:FindFirstChild(boxId) :: ImageButton

	if existingButton then
		local boxQuantity = existingButton:FindFirstChild("BoxQuantity") :: TextLabel
		boxQuantity.Text = "x" .. tostring(quantity)

		if currentSelectedBoxId == boxId then
			setCurrentSelectedBox(boxId)
		end
	else
		if not firstBox then
			firstBox = true
			setCurrentSelectedBox(boxId)
		end
		createBoxButton(boxId, quantity, boxData.DisplayName, boxData.PortraitId)
	end
end

function BoxController:PlaySpinAnimation(boxId: string, wonNeeDohId: string, isAutoSold: boolean?, earnedCash: number?)
	if isOpening then
		return
	end
	BoxController.BoxRollStarted:Fire()
	isOpening = true
	updateHideModeVisuals()

	local boxData = BoxIndex[boxId]
	local wonNeeDoh = NeeDohIndex[wonNeeDohId]

	if not boxData or not wonNeeDoh then
		isOpening = false
		return
	end

	rollingUi.Enabled = true

	createUIExplosion(effectsHolder, effectsHolder.Position)
	SoundController:PlaySound("BoxOpen")

	local closeTween = TweenService:Create(itemFrame, TweenInfo.new(0.35, Enum.EasingStyle.Quart), {
		Size = UDim2.fromScale(0, 0),
	})

	local tween = nil
	local openTween = nil

	local hasAutoSkip = activeReplica and activeReplica.Data.Passes and activeReplica.Data.Passes.AutoSkip == true

	if not hasAutoSkip then
		for i = 1, 7 do
			SoundController:PlaySound("BoxRollSFX", nil, true)
			local randomNeeDohId = getRandomDropFromBox(boxId)
			local randomNeeDoh = NeeDohIndex[randomNeeDohId]

			nameLabel.Text = randomNeeDoh.DisplayName
			rarityLabel.Text = randomNeeDoh.Rarity

			for _, v in rarityLabel:GetTags() do
				rarityLabel:RemoveTag(v)
			end
			if Constants.RARITY_TAGS[randomNeeDoh.Rarity] ~= nil then
				rarityLabel:AddTag(Constants.RARITY_TAGS[randomNeeDoh.Rarity])
			end

			imageLabel.Image = randomNeeDoh.PortraitId
			itemFrame.Rotation = math.random(-10, 10)
			itemFrame.Size = UDim2.fromScale(0, 0)

			if openTween then
				openTween:Cancel()
			end
			openTween = TweenService:Create(itemFrame, TweenInfo.new(0.025, Enum.EasingStyle.Quart), {
				Size = UDim2.fromScale(1.25, 1.25),
			})
			openTween:Play()
			openTween.Completed:Wait()

			if tween then
				tween:Cancel()
			end
			tween = TweenService:Create(itemFrame, TweenInfo.new(0.3, Enum.EasingStyle.Elastic), {
				Size = UDim2.fromScale(1, 1),
			})
			tween:Play()
			task.wait(i / 90)
		end
		task.wait(0.35)
	end

	nameLabel.Text = wonNeeDoh.DisplayName
	rarityLabel.Text = wonNeeDoh.Rarity

	for _, v in rarityLabel:GetTags() do
		rarityLabel:RemoveTag(v)
	end
	if Constants.RARITY_TAGS[wonNeeDoh.Rarity] ~= nil then
		rarityLabel:AddTag(Constants.RARITY_TAGS[wonNeeDoh.Rarity])
	end

	imageLabel.Image = wonNeeDoh.PortraitId
	itemFrame.Rotation = 0

	if not isHideMode and not hasAutoSkip then
		task.spawn(function()
			task.wait(0.1)
			shakeCamera(0.4, 2)
		end)
	end

	if isAutoSold and earnedCash then
		NotificationController:Notify("Auto-sold for $" .. Functions.FormatCash(earnedCash) .. "!", "Green")
	end

	TweenService:Create(glowEffect, TweenInfo.new(0.5), {
		ImageTransparency = 0.35,
	}):Play()
	createUIExplosion(effectsHolder, effectsHolder.Position)
	SoundController:PlaySound("BoxResult")

	if tween then
		tween:Cancel()
	end
	itemFrame.Size = UDim2.fromScale(2, 2)
	tween = TweenService:Create(itemFrame, TweenInfo.new(hasAutoSkip and 0.5 or 1.75, Enum.EasingStyle.Elastic), {
		Size = UDim2.fromScale(1, 1),
	})
	tween:Play()
	tween.Completed:Wait()

	task.wait(0.1)
	TweenService:Create(glowEffect, TweenInfo.new(0.5), {
		ImageTransparency = 1,
	}):Play()
	closeTween:Play()
	closeTween.Completed:Wait()

	local willContinue = false
	if isAutoOpen and currentSelectedBoxId == boxId then
		local remaining = activeReplica and activeReplica.Data.Boxes[boxId] or 0
		if remaining > 0 then
			willContinue = true
			openBoxEvent:FireServer(boxId)
		end
	end

	if not willContinue then
		isAutoOpen = false
		autoOpenText.TextColor3 = DEFAULT_COLOR
		cancelHideModeSilently()
	end

	rollingUi.Enabled = false
	isOpening = false
	BoxController.BoxRollDone:Fire()
end

local function onNewReplica(replica: ReplicaClient.Replica)
	activeReplica = replica
	local playerData = replica.Data
	local boxes = playerData.Boxes

	updateBoxesVisibility(boxes)

	for boxId, quantity in boxes do
		if quantity <= 0 then
			continue
		end
		local box = BoxIndex[boxId]
		if not box then
			continue
		end

		if not firstBox then
			firstBox = true
			setCurrentSelectedBox(boxId)
		end
		createBoxButton(boxId, quantity, box.DisplayName, box.PortraitId)
	end

	replica:OnChange(function(action, path, value)
		if path[1] ~= "Boxes" then
			return
		end

		if action == "SetValues" then
			for boxId, quantity in pairs(value) do
				updateBoxUI(boxId, quantity)
			end
		elseif action == "Set" then
			local boxId = path[2]
			if boxId then
				updateBoxUI(boxId, value)
			end
		end

		updateBoxesVisibility(replica.Data.Boxes)
	end)

	if activeReplica.Data.Passes.AutoSkip == true then
		autoSkipButton.Visible = false
	end
end

function BoxController:SetBoxUIEnabled(state: boolean)
	boxesGui.Enabled = state
end

function BoxController.Init(): ()
	rollingUi.Enabled = false
	reloadIcon.Visible = false
	hideButton.Visible = false

	moreButton.Activated:Connect(toggleInventory)

	mainBoxButton.Activated:Connect(function()
		TutorialController:FireAction("OpenBox")
		if isDeleteMode then
			if isOpening then
				NotificationController:Notify("You cannot delete a box while it is rolling!", "Red")
				return
			end

			if currentSelectedBoxId then
				deleteBoxEvent:FireServer(currentSelectedBoxId)
			end
		else
			openSelectedBox()
		end
	end)

	toggleDeleteButton.Activated:Connect(toggleDelete)
	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, onNewReplica)

	autoOpenButton.Activated:Connect(function()
		isAutoOpen = not isAutoOpen
		autoOpenText.TextColor3 = isAutoOpen and ENABLED_COLOR or DEFAULT_COLOR
		hideButton.Visible = isAutoOpen

		if not isAutoOpen and isHideMode then
			cancelHideModeSilently()
		end
	end)

	hideButton.Activated:Connect(function()
		if not isAutoOpen then
			return
		end
		isHideMode = not isHideMode

		if isHideMode then
			updateHideModeVisuals()
			UIStateController:SetState(true)
		else
			cancelHideModeSilently()
			if isOpening then
				UIStateController:SetState(false)
			end
		end
	end)

	autoSkipButton.Activated:Connect(function()
		MarketplaceService:PromptProductPurchase(localPlayer, Constants.PRODUCT_IDS.PASSES.AutoSkip)
	end)

	openBoxEvent.OnClientEvent:Connect(
		function(boxId: string, wonNeeDohId: string, isAutoSold: boolean?, earnedCash: number?)
			if not isHideMode then
				UIStateController:SetState(false)
			end

			BoxController:PlaySpinAnimation(boxId, wonNeeDohId, isAutoSold, earnedCash)

			if not isHideMode then
				UIStateController:SetState(true)
			end
		end
	)

	InventoryController.InventoryOpened:Connect(function()
		BoxController:SetBoxUIEnabled(false)
	end)

	InventoryController.InventoryClosed:Connect(function()
		BoxController:SetBoxUIEnabled(true)
	end)
end

return BoxController
