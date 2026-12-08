local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local PulsingController = {}
local TAG_NAME = "Pulsing"

local function animateImage(image: ImageLabel): ()
	local dupeFrame = image:Clone()
	dupeFrame.Parent = image.Parent
	dupeFrame.Size = image.Size
	dupeFrame.Position = image.Position
	dupeFrame.AnchorPoint = image.AnchorPoint
	dupeFrame.ZIndex = image.ZIndex - 1
	dupeFrame.ImageTransparency = 0.5

	local tween = TweenService:Create(
		dupeFrame,
		TweenInfo.new(2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, 2),
		{
			Size = UDim2.new(dupeFrame.Position.X.Scale, 200, dupeFrame.Position.Y.Scale, 200),
			ImageTransparency = 1,
		}
	)
	tween:Play()
end

function PulsingController.Init(): ()
	for _, image in CollectionService:GetTagged(TAG_NAME) do
		animateImage(image)
	end

	CollectionService:GetInstanceAddedSignal(TAG_NAME):Connect(animateImage)
end

return PulsingController
