local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BoxIndex = require(ReplicatedStorage.SharedModules.Data.BoxIndex)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Types = require(ReplicatedStorage.SharedModules.Data.Types)
local UIStateController = require(script.Parent.UIStateController)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local mainUi = playerGui:WaitForChild("MainUI")
local frames = mainUi:WaitForChild("Frames")
local boxPreviewFrame = frames:WaitForChild("NeedohBoxPreview")
local frameIcon = boxPreviewFrame:WaitForChild("FrameName"):WaitForChild("ImageLabel")
local frameName = boxPreviewFrame:WaitForChild("FrameName"):WaitForChild("TextLabel")
local closeButton = boxPreviewFrame:WaitForChild("Close")
local contents = boxPreviewFrame:WaitForChild("Contents")
local itemTemplate = contents:WaitForChild("ItemFrame") :: Frame

local BoxPreviewController = {}

local activeThreads = {}

local function cancelActiveThreads()
	for _, thread in activeThreads do
		task.cancel(thread)
	end
	table.clear(activeThreads)
end

function BoxPreviewController:Open(boxId: string)
	local boxData: Types.Box = BoxIndex[boxId]
	if not boxData then
		warn("Invalid box.")
		return
	end

	cancelActiveThreads()

	boxPreviewFrame.Visible = true
	itemTemplate.Visible = false
	UIStateController:SetState(false)

	boxPreviewFrame.Position = UDim2.fromScale(0.5, 1)
	contents.CanvasPosition = Vector2.zero

	frameIcon.Image = boxData.PortraitId
	frameName.Text = boxData.DisplayName

	for _, v in contents:GetChildren() do
		if v ~= itemTemplate and v:IsA("Frame") then
			v:Destroy()
		end
	end

	TweenService:Create(boxPreviewFrame, Constants.BOUNCY_TWEEN_INFO, { Position = UDim2.fromScale(0.5, 0.5) }):Play()

	local dropsTable = {}

	for _, v in boxData.Drops do
		if dropsTable[v.Rarity] == nil then
			dropsTable[v.Rarity] = {}
		end
		table.insert(dropsTable[v.Rarity], v)
	end

	for rarity, rarityTable in dropsTable do
		local itemFrame = itemTemplate:Clone()
		itemFrame.Parent = contents
		itemFrame.Visible = true

		local itemIcon = itemFrame:FindFirstChild("Icon")
		local nameLabel = itemFrame:FindFirstChild("BottomLabel"):FindFirstChild("Name")
		local percentLabel = itemFrame:FindFirstChild("BottomLabel"):FindFirstChild("Percent")

		for _, tag in nameLabel:GetTags() do
			nameLabel:RemoveTag(tag)
		end
		nameLabel:AddTag(rarity)
		nameLabel.Text = rarity

		percentLabel.Text = math.round((#rarityTable / #boxData.Drops) * 100) .. "%"

		local animationThread = task.spawn(function()
			itemIcon.ImageTransparency = 1

			while true do
				local randomNeeDoh = NeeDohIndex[rarityTable[math.random(1, #rarityTable)].Id]
				itemIcon.Image = randomNeeDoh.PortraitId

				local fadeIn =
					TweenService:Create(itemIcon, TweenInfo.new(0.25, Enum.EasingStyle.Sine), { ImageTransparency = 0 })
				fadeIn:Play()
				fadeIn.Completed:Wait()

				task.wait(math.random(1, 2))

				local fadeOut =
					TweenService:Create(itemIcon, TweenInfo.new(0.25, Enum.EasingStyle.Sine), { ImageTransparency = 1 })
				fadeOut:Play()
				fadeOut.Completed:Wait()
			end
		end)

		table.insert(activeThreads, animationThread)
	end
end

function BoxPreviewController.Init(): ()
	boxPreviewFrame.Visible = false
	closeButton.Activated:Connect(function()
		boxPreviewFrame.Visible = false
		UIStateController:SetState(true)

		cancelActiveThreads()
	end)
end

return BoxPreviewController
