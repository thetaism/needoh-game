local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ClientState = require(ReplicatedStorage.SharedModules.ClientState)
local SoundController = require(script.Parent.SoundController)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Satchel = require(ReplicatedStorage.SharedModules.Libraries.Satchel)
local Signal = require(ReplicatedStorage.SharedModules.Libraries.Signal)

local localPlayer: Player = Players.LocalPlayer
local noneButton = ReplicatedStorage.Assets.UI:FindFirstChild("NoneButton")
local nameButton = ReplicatedStorage.Assets.UI:FindFirstChild("NameButton")
local rarityButton = ReplicatedStorage.Assets.UI:FindFirstChild("RarityButton")
local cashButton = ReplicatedStorage.Assets.UI:FindFirstChild("CashButton")

local leftSide = nil :: Frame?
local rightSide = nil :: Frame?

local currentSortMode: "None" | "Name" | "Rarity" | "Cash" = "None"
local originalOrderCache = {}
local orderCounter = 0

local RarityWeights = {
	["Common"] = 1,
	["Uncommon"] = 2,
	["Rare"] = 3,
	["Epic"] = 4,
	["Legendary"] = 5,
	["Mythic"] = 6,
}

local InventoryController = {}

InventoryController.InventoryOpened = Signal()
InventoryController.InventoryClosed = Signal()

local function applyColorToSlot(textButton)
	if not textButton:IsA("TextButton") then
		return
	end
	local toolNameLabel: TextLabel = textButton:FindFirstChildWhichIsA("TextLabel") :: TextLabel
	local toolNameIcon: ImageLabel = textButton:FindFirstChildWhichIsA("ImageLabel") :: ImageLabel

	local tool = localPlayer.Backpack:FindFirstChild(toolNameLabel.Text)
		or (localPlayer.Character and localPlayer.Character:FindFirstChild(toolNameLabel.Text))

	if tool then
		local toolRarity = tool:GetAttribute("Rarity") or "Common"
		if Constants.RARITY_TAGS[toolRarity] ~= nil then
			toolNameLabel:AddTag(Constants.RARITY_TAGS[toolRarity])
		end
	end
end

local function applySort()
	local inventoryFrame = Satchel:GetInventoryFrame()
	assert(inventoryFrame, "no inv frame")

	local scrollingFrame: ScrollingFrame? = inventoryFrame:FindFirstChildWhichIsA("ScrollingFrame")
	assert(scrollingFrame, "no scrolling frame")

	local gridFrame: Frame? = scrollingFrame:FindFirstChildWhichIsA("Frame")
	assert(gridFrame, "no scrolling frame")

	local slotsData = {}

	for _, v in gridFrame:GetChildren() do
		if v:IsA("TextButton") then
			local toolNameLabel: TextLabel = v:FindFirstChildWhichIsA("TextLabel") :: TextLabel
			if not originalOrderCache[v] then
				orderCounter += 1
				originalOrderCache[v] = orderCounter
			end
			local tool = localPlayer.Backpack:FindFirstChild(toolNameLabel.Text)
				or (localPlayer.Character and localPlayer.Character:FindFirstChild(toolNameLabel.Text))

			if tool then
				table.insert(slotsData, {
					TextButton = v,
					Tool = tool,
					DisplayName = tool:GetAttribute("DisplayName") or tool.Name,
					Rarity = tool:GetAttribute("Rarity") or "Common",
					CashPerTick = tool:GetAttribute("CashPerTick") or 0,
				})
			end
		end
	end

	table.sort(slotsData, function(a, b)
		if currentSortMode == "Rarity" then
			local weightA = RarityWeights[a.Rarity] or 0
			local weightB = RarityWeights[b.Rarity] or 0
			if weightA == weightB then
				return a.DisplayName < b.DisplayName
			end
			return weightA > weightB
		elseif currentSortMode == "Cash" then
			return a.CashPerTick > b.CashPerTick
		elseif currentSortMode == "Name" then
			return a.DisplayName < b.DisplayName
		else
			local indexA = originalOrderCache[a.Frame] or 9999
			local indexB = originalOrderCache[b.Frame] or 9999
			return indexA < indexB
		end
	end)

	for index, data in slotsData do
		data.TextButton.LayoutOrder = index
	end
end

local function insertButtonContainers(): ()
	local InventoryFrame: Frame = Satchel:GetInventoryFrame()

	local LeftSideFrame: Frame = Instance.new("Frame")
	LeftSideFrame.Name = "LeftSide"
	LeftSideFrame.AnchorPoint = Vector2.new(1, 0)
	LeftSideFrame.BackgroundTransparency = 1
	LeftSideFrame.Size = UDim2.fromOffset(100, 0)
	LeftSideFrame.Position = UDim2.fromScale(0, 0)
	LeftSideFrame.Parent = InventoryFrame
	leftSide = LeftSideFrame

	local UIListLayoutForLeftSide: UIListLayout = Instance.new("UIListLayout")
	UIListLayoutForLeftSide.HorizontalAlignment = Enum.HorizontalAlignment.Right
	UIListLayoutForLeftSide.SortOrder = Enum.SortOrder.LayoutOrder
	UIListLayoutForLeftSide.Parent = LeftSideFrame

	local RightSideFrame: Frame = Instance.new("Frame")
	RightSideFrame.Name = "RightSide"
	RightSideFrame.AnchorPoint = Vector2.new(0, 0)
	RightSideFrame.BackgroundTransparency = 1
	RightSideFrame.Size = UDim2.fromScale(1, 0)
	RightSideFrame.Position = UDim2.fromScale(1, 0)
	RightSideFrame.Parent = InventoryFrame
	rightSide = RightSideFrame

	local UIListLayoutForRightSide: UIListLayout = Instance.new("UIListLayout")
	UIListLayoutForRightSide.HorizontalAlignment = Enum.HorizontalAlignment.Left
	UIListLayoutForRightSide.SortOrder = Enum.SortOrder.LayoutOrder
	UIListLayoutForRightSide.Parent = RightSideFrame
	UIListLayoutForRightSide.Padding = UDim.new(0, 10)

	local UIPaddingForRightSide: UIPadding = Instance.new("UIPadding")
	UIPaddingForRightSide.Parent = RightSideFrame
	UIPaddingForRightSide.PaddingLeft = UDim.new(0.01)
end
function InventoryController:SetInventoryEnabled(state: boolean): ()
	Satchel:SetBackpackEnabled(state)
end

function InventoryController:GetMainFrame(): Frame
	return Satchel:GetMainFrame()
end

function InventoryController.Init(): ()
	insertButtonContainers()

	local sortByNone: TextButton = noneButton:Clone()
	sortByNone.LayoutOrder = 1
	sortByNone.Parent = rightSide
	sortByNone.MouseButton1Click:Connect(function()
		if currentSortMode ~= "None" then
			currentSortMode = "None"
			applySort()
		end
	end)

	local sortByName: TextButton = nameButton:Clone()
	sortByName.LayoutOrder = 2
	sortByName.Parent = rightSide
	sortByName.MouseButton1Click:Connect(function()
		if currentSortMode ~= "Name" then
			currentSortMode = "Name"
			applySort()
		end
	end)

	local sortByRarity: TextButton = rarityButton:Clone()
	sortByRarity.LayoutOrder = 3
	sortByRarity.Parent = rightSide
	sortByRarity.MouseButton1Click:Connect(function()
		if currentSortMode ~= "Rarity" then
			currentSortMode = "Rarity"
			applySort()
		end
	end)

	local sortByCash: TextButton = cashButton:Clone()
	sortByCash.LayoutOrder = 4
	sortByCash.Parent = rightSide
	sortByCash.MouseButton1Click:Connect(function()
		if currentSortMode ~= "Cash" then
			currentSortMode = "Cash"
			applySort()
		end
	end)

	localPlayer.Backpack.ChildAdded:Connect(function(_)
		if currentSortMode ~= "None" then
			applySort()
		end
	end)

	localPlayer.Backpack.ChildRemoved:Connect(function(_)
		if currentSortMode ~= "None" then
			applySort()
		end
	end)

	local inventoryFrame = Satchel:GetInventoryFrame()
	local hotbarFrame = Satchel:GetHotbarFrame()

	local scrollingFrame: ScrollingFrame? = inventoryFrame:FindFirstChildWhichIsA("ScrollingFrame")
	assert(scrollingFrame, "no scrollingframe")

	local gridFrame: Frame? = scrollingFrame:FindFirstChildWhichIsA("Frame")
	assert(gridFrame, "no scrolling frame")

	for _, textButton in hotbarFrame:GetChildren() do
		local textLabel = textButton:FindFirstChildWhichIsA("TextLabel")
		textLabel.Changed:Connect(function(_: string)
			--applyColorToSlot(textButton)
		end)
	end

	Satchel:GetStateChangedEvent().Event:Connect(function(isNowOpen: boolean)
		if isNowOpen then
			InventoryController.InventoryOpened:Fire()
		else
			InventoryController.InventoryClosed:Fire()
		end
	end)
end

return InventoryController
