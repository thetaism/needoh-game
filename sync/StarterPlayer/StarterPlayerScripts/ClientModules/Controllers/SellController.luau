local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NotificationController = require(script.Parent.NotificationController)
local SoundController = require(script.Parent.SoundController)
local UIStateController = require(script.Parent.UIStateController)
local Replica = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local sellNeeDohEvent = Net:RemoteEvent("SellNeeDohEvent")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local mainUI = playerGui:WaitForChild("MainUI")
local frames = mainUI:WaitForChild("Frames")

local sellFrame = frames:WaitForChild("SellNeeDohs") :: Frame
local contents = sellFrame:WaitForChild("Contents") :: ScrollingFrame
local closeButton = sellFrame:WaitForChild("Close") :: TextButton
local slotTemplate = contents:WaitForChild("ItemFrame") :: Frame
local buttons = sellFrame:WaitForChild("Buttons") :: Frame

local sellButton = buttons:FindFirstChild("Sell") :: TextButton
local sellAllButton = buttons:FindFirstChild("SellAll") :: TextButton

local isEnabled = false
local thread = nil
local activeConnections = {}
local selectedItems = {}

local currentReplica = nil

local RARITY_ORDER = {
	["Common"] = 1,
	["Uncommon"] = 2,
	["Rare"] = 3,
	["Epic"] = 4,
	["Legendary"] = 5,
	["Mythic"] = 6,
}

local function countSelectedItems(t: { [number]: string }): number
	local count = 0
	for _ in pairs(t) do
		count += 1
	end
	return count
end

local SellController = {}

function SellController.Init()
	slotTemplate.Visible = false
	sellFrame.Visible = false

	Replica.OnNew(Constants.PLAYER_DATA_TOKEN, function(replica)
		if replica.Tags.UserId ~= localPlayer.UserId then
			return
		end

		currentReplica = replica

		local function updateSellUI()
			local inventoryList = replica.Data.Inventory or {}
			table.clear(selectedItems)

			for _, child in contents:GetChildren() do
				if child:IsA("Frame") and child ~= slotTemplate then
					child.Visible = false
				end
			end

			local sortedInventory = {}
			for originalIndex, neeDohId in inventoryList do
				local neeDohData = NeeDohIndex[neeDohId]
				if not neeDohData then
					continue
				end

				local rarity = neeDohData.Rarity or "Common"
				local rarityWeight = RARITY_ORDER[rarity] or 1

				table.insert(sortedInventory, {
					originalIndex = originalIndex,
					neeDohId = neeDohId,
					neeDohData = neeDohData,
					rarityWeight = rarityWeight,
					displayName = neeDohData.DisplayName or neeDohId,
				})
			end

			table.sort(sortedInventory, function(a, b)
				if a.rarityWeight ~= b.rarityWeight then
					return a.rarityWeight < b.rarityWeight
				else
					return a.displayName < b.displayName
				end
			end)

			for layoutOrder, itemData in sortedInventory do
				local index = itemData.originalIndex
				local neeDohId = itemData.neeDohId
				local neeDohData = itemData.neeDohData

				local slotName = "Slot_" .. tostring(index)
				local slot = contents:FindFirstChild(slotName) :: Frame
				if not slot then
					slot = slotTemplate:Clone() :: Frame
					slot.Name = slotName
					slot.Parent = contents
				end

				slot.Visible = true

				local itemButton = slot:FindFirstChild("Item") :: TextButton

				itemButton.LayoutOrder = layoutOrder
				slot.LayoutOrder = layoutOrder

				local itemIcon = itemButton:FindFirstChild("Icon") :: ImageLabel
				local itemName = itemButton:FindFirstChild("BottomLabel") :: TextLabel
				local checkmark = itemButton:FindFirstChild("Checkmark") :: Frame

				itemIcon.Image = neeDohData.PortraitId or ""
				itemIcon.ImageColor3 = Color3.new(1, 1, 1)
				itemName.Text = neeDohData.DisplayName or neeDohId
				for _, v in itemName:GetTags() do
					itemName:RemoveTag(v)
				end
				itemName:AddTag(neeDohData.Rarity)

				checkmark.Visible = false

				if activeConnections[slotName] then
					activeConnections[slotName]:Disconnect()
				end

				activeConnections[slotName] = itemButton.Activated:Connect(function()
					if selectedItems[index] then
						selectedItems[index] = nil
						checkmark.Visible = false
					else
						selectedItems[index] = neeDohId
						checkmark.Visible = true
					end
				end)
			end
		end

		updateSellUI()

		replica:OnChange(function(_, path)
			if path[1] == "Inventory" then
				updateSellUI()
			end
		end)
	end)

	local isSelling = false

	if sellButton then
		sellButton.Activated:Connect(function()
			if isSelling then
				return
			end

			if #currentReplica.Data.Inventory <= 0 then
				NotificationController:Notify("You don't have anything in your inventory!", "Red")
				return
			end

			if countSelectedItems(selectedItems) == 0 then
				NotificationController:Notify("You haven't selected anything!", "Red")
				return
			end

			local indicesToSell = {}
			for index, _ in pairs(selectedItems) do
				table.insert(indicesToSell, index)
			end

			if #indicesToSell > 0 then
				isSelling = true
				sellNeeDohEvent:FireServer(indicesToSell)
				SoundController:PlaySound("MoneySFX2")
				task.wait(0.5)
				isSelling = false
			end
		end)
	end

	if sellAllButton then
		sellAllButton.Activated:Connect(function()
			if not currentReplica then
				return
			end

			local inventoryList = currentReplica.Data.Inventory or {}

			if #inventoryList == 0 then
				NotificationController:Notify("You don't have anything in your inventory!", "Red")
				return
			end

			local allSelected = true
			for index = 1, #inventoryList do
				if not selectedItems[index] then
					allSelected = false
					break
				end
			end

			if allSelected then
				table.clear(selectedItems)
			end

			for index, neeDohId in inventoryList do
				if not allSelected then
					selectedItems[index] = neeDohId
				end

				local slotName = "Slot_" .. tostring(index)
				local slot = contents:FindFirstChild(slotName)

				if slot then
					local itemButton = slot:FindFirstChild("Item")
					if itemButton then
						local checkmark = itemButton:FindFirstChild("Checkmark")
						if checkmark then
							checkmark.Visible = not allSelected
						end
					end
				end
			end
		end)
	end

	closeButton.Activated:Connect(function()
		isEnabled = false
		UIStateController:SetState(true)
		sellFrame.Visible = false
		table.clear(selectedItems)
	end)
end

function SellController:Open()
	if isEnabled then
		return
	end
	isEnabled = true
	UIStateController:SetState(false)

	table.clear(selectedItems)

	sellFrame.Visible = true
	sellFrame.Position = UDim2.fromScale(0.5, 1)
	contents.CanvasPosition = Vector2.zero

	TweenService:Create(sellFrame, Constants.BOUNCY_TWEEN_INFO, { Position = UDim2.fromScale(0.5, 0.5) }):Play()

	if thread then
		task.cancel(thread)
	end

	thread = task.spawn(function()
		local slots = {}

		for _, frame in contents:GetChildren() do
			if frame:IsA("Frame") and frame ~= slotTemplate and frame.Visible then
				local item = frame:FindFirstChild("Item")
				if item then
					item.Visible = false
					table.insert(slots, item)
				end
			end
		end

		table.sort(slots, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)

		for _, itemButton in slots do
			itemButton.Visible = true

			local checkmark = itemButton:FindFirstChild("Checkmark")
			if checkmark then
				checkmark.Visible = false
			end

			itemButton.Size = UDim2.fromScale(0, 0)
			TweenService:Create(itemButton, Constants.BOUNCY_TWEEN_INFO, { Size = UDim2.fromScale(1, 1) }):Play()
			task.wait(0.05)
		end
	end)
end

return SellController
