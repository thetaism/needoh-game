local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local TAG_NAME = "RotatingFrame"

local ScrollingFrameController = {}

local function setupButton(image: GuiObject)
	if not image:IsA("GuiObject") then
		return
	end

	local scrollTweenInfo = TweenInfo.new(
		10 + math.random(7, 10) + math.random(1, 10) * 0.1,
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.InOut,
		-1,
		false,
		0
	)
	TweenService:Create(image, scrollTweenInfo, { Rotation = 360 }):Play()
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
