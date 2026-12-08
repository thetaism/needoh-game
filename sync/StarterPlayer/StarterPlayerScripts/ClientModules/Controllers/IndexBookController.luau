local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UIStateController = require(script.Parent.UIStateController)
local Replica = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local DEFAULT_SIZE = UDim2.fromScale(0.178, 0.126)
local claimDiscoveryEvent = Net:RemoteEvent("ClaimDiscoveryEvent")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local mainUI = playerGui:WaitForChild("MainUI")
local frames = mainUI:WaitForChild("Frames")
local leftButtons = mainUI:WaitForChild("LeftButtons")

local indexBookFrame = frames:WaitForChild("Index") :: Frame
local contents = indexBookFrame:WaitForChild("Contents") :: ScrollingFrame
local closeButton = indexBookFrame:WaitForChild("Close") :: TextButton
local slotTemplate = contents:WaitForChild("ItemFrame") :: Frame

local indexBookButton = leftButtons:WaitForChild("Index") :: TextButton
local unclaimedFrame = indexBookButton:WaitForChild("Sec")
local unclaimedLabel = unclaimedFrame:WaitForChild("TextLabel") :: TextLabel

local isEnabled = false
local thread = nil

local RARITY_ORDER = {
	["Common"] = 1,
	["Uncommon"] = 2,
	["Rare"] = 3,
	["Epic"] = 4,
	["Legendary"] = 5,
	["Mythic"] = 6,
}

local sortedNeeDohs = {}
for id, data in pairs(NeeDohIndex) do
	table.insert(sortedNeeDohs, { Id = id, Data = data })
end

table.sort(sortedNeeDohs, function(a, b)
	local orderA = RARITY_ORDER[a.Data.Rarity] or 99
	local orderB = RARITY_ORDER[b.Data.Rarity] or 99

	if orderA == orderB then
		return (a.Data.CashPerTick or 0) < (b.Data.CashPerTick or 0)
	end

	return orderA < orderB
end)

local IndexController = {}

function IndexController.Init()
	slotTemplate.Visible = false
	indexBookFrame.Visible = false

	Replica.OnNew(Constants.PLAYER_DATA_TOKEN, function(replica)
		if replica.Tags.UserId ~= localPlayer.UserId then
			return
		end

		local function updateIndexUI()
			local discoveredData = replica.Data.Discovered or {}
			local claimedData = replica.Data.ClaimedDiscoveries or {}

			local unlockedCount = 0
			local claimedCount = 0
			local layoutOrder = 0
			for _, item in ipairs(sortedNeeDohs) do
				local neeDohId = item.Id
				local neeDohData = item.Data

				layoutOrder += 1

				local isDiscovered = discoveredData[neeDohId]
				local isClaimed = claimedData[neeDohId]

				if isClaimed then
					claimedCount += 1
				end
				if isDiscovered then
					unlockedCount += 1
				end

				local slot = contents:FindFirstChild(neeDohId) :: Frame
				if not slot then
					slot = slotTemplate:Clone() :: Frame
					slot.Name = neeDohId
					slot.Parent = contents
					slot.Visible = true

					local newClaimButton = slot:FindFirstChild("Item"):FindFirstChild("Claim") :: TextButton
					newClaimButton.Activated:Connect(function()
						claimDiscoveryEvent:FireServer(neeDohId)
					end)
				end

				slot:FindFirstChild("Item").LayoutOrder = layoutOrder
				slot.LayoutOrder = layoutOrder

				local itemIcon = slot:FindFirstChild("Item"):FindFirstChild("Icon") :: ImageLabel
				local itemName = slot:FindFirstChild("Item"):FindFirstChild("BottomLabel") :: TextLabel
				local claimButton = slot:FindFirstChild("Item"):FindFirstChild("Claim") :: TextButton

				itemIcon.Image = neeDohData.PortraitId

				if isDiscovered then
					itemIcon.ImageColor3 = Color3.new(1, 1, 1)
					itemName:AddTag(neeDohData.Rarity)
					itemName.Text = neeDohData.DisplayName or neeDohId
					claimButton.Visible = not isClaimed
				else
					itemIcon.ImageColor3 = Color3.new(0, 0, 0)
					itemName.Text = "???"
					claimButton.Visible = false
				end
			end

			local unclaimedCount = unlockedCount - claimedCount
			unclaimedFrame.Visible = unclaimedCount > 0
			unclaimedLabel.Text = tostring(unclaimedCount)
		end

		updateIndexUI()

		replica:OnChange(function(_, path)
			if path[1] == "Discovered" or path[1] == "ClaimedDiscoveries" then
				updateIndexUI()
			end
		end)
	end)

	indexBookButton.Activated:Connect(function()
		isEnabled = true
		UIStateController:SetState(false)

		indexBookFrame.Visible = true
		indexBookFrame.Position = UDim2.fromScale(0.5, 1)
		contents.CanvasPosition = Vector2.zero

		TweenService:Create(indexBookFrame, Constants.BOUNCY_TWEEN_INFO, { Position = UDim2.fromScale(0.5, 0.5) })
			:Play()

		if thread then
			task.cancel(thread)
		end

		thread = task.spawn(function()
			local slots = {}

			for _, frame in contents:GetChildren() do
				if frame:IsA("Frame") and frame ~= slotTemplate then
					frame.Visible = true
					frame:FindFirstChild("Item").Visible = false
					table.insert(slots, frame:FindFirstChild("Item"))
				end
			end

			table.sort(slots, function(a, b)
				return a.LayoutOrder < b.LayoutOrder
			end)

			for _, frame in slots do
				frame.Visible = true
				frame.Size = UDim2.fromScale(0, 0)
				TweenService:Create(frame, Constants.BOUNCY_TWEEN_INFO, { Size = UDim2.fromScale(1, 1) }):Play()
				task.wait(0.05)
			end
		end)
	end)

	closeButton.Activated:Connect(function()
		isEnabled = false
		UIStateController:SetState(true)
		indexBookFrame.Visible = false
	end)
end

return IndexController
