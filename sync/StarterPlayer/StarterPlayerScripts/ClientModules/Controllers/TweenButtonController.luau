local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local SoundController = require(script.Parent.SoundController)

local TweenButtonController = {}

local TAG_NAME = "TweenButton"
local TWEEN_INFO = TweenInfo.new(0.5, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)

local HOVER_MULTIPLIER = 1.1
local CLICK_MULTIPLIER = 0.9

-- local HOVER_SOUND = SoundService:WaitForChild("HoverSound")
-- local CLICK_SOUND = SoundService:WaitForChild("ClickSound")

local function scaleUDim2(udim2: UDim2, multiplier: number): UDim2
	return UDim2.new(
		udim2.X.Scale * multiplier,
		udim2.X.Offset * multiplier,
		udim2.Y.Scale * multiplier,
		udim2.Y.Offset * multiplier
	)
end

local function setupButton(button: GuiButton)
	if not button:IsA("GuiButton") then
		return
	end

	local originalSize = button.Size
	local hoverSize = scaleUDim2(originalSize, HOVER_MULTIPLIER)
	local clickSize = scaleUDim2(originalSize, CLICK_MULTIPLIER)

	local isHovering = false

	button.Activated:Connect(function()
		if not button.Active then
			return
		end

		SoundController:PlaySound("UIClick")
	end)

	button.MouseEnter:Connect(function()
		if not button.Active then
			return
		end
		isHovering = true
		TweenService:Create(button, TWEEN_INFO, { Size = hoverSize }):Play()
		SoundController:PlaySound("UIHover")
	end)

	button.MouseLeave:Connect(function()
		if not button.Active then
			return
		end
		isHovering = false
		TweenService:Create(button, TWEEN_INFO, { Size = originalSize }):Play()
	end)

	button.MouseButton1Down:Connect(function()
		if not button.Active then
			return
		end
		TweenService:Create(button, TWEEN_INFO, { Size = clickSize }):Play()
	end)

	button.MouseButton1Up:Connect(function()
		if not button.Active then
			return
		end
		local targetSize = isHovering and hoverSize or originalSize
		TweenService:Create(button, TWEEN_INFO, { Size = targetSize }):Play()
	end)
end

function TweenButtonController:Start()
	for _, button in CollectionService:GetTagged(TAG_NAME) do
		task.defer(function()
			setupButton(button)
		end)
	end

	CollectionService:GetInstanceAddedSignal(TAG_NAME):Connect(setupButton)
end

return TweenButtonController
