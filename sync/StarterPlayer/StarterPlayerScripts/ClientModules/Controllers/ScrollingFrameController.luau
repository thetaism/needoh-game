local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local TAG_NAME = "ScrollingFrame"

local ScrollingFrameController = {}

local function setupButton(image: ImageLabel)
	if not image:IsA("ImageLabel") then
		return
	end

	local tileSize = image.TileSize.X.Offset
	image.Size = UDim2.new(1, tileSize, 1, tileSize)
	image.Position = UDim2.fromOffset(-tileSize, -tileSize)

	local scrollTweenInfo = TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, false, 0)
	TweenService:Create(image, scrollTweenInfo, { Position = UDim2.fromOffset(0, 0) }):Play()
end

function ScrollingFrameController:Start()
	for _, image in CollectionService:GetTagged(TAG_NAME) do
		task.defer(function()
			setupButton(image)
		end)
	end

	CollectionService:GetInstanceAddedSignal(TAG_NAME):Connect(setupButton)
end

return ScrollingFrameController
