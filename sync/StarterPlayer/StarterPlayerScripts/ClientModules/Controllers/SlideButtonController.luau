local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local SoundController = require(script.Parent.SoundController)

local SlideButtonController = {}

local TAG_NAME = "SlideButton"
local TWEEN_INFO = TweenInfo.new(0.1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

local HOVER_OFFSET = UDim2.fromScale(0.05, 0)
local CLICK_OFFSET = UDim2.fromScale(0.025, 0)

local function setupButton(button: GuiButton)
	if not button:IsA("GuiButton") then
		return
	end

	local originalPosition = button.Position
	local hoverPosition = originalPosition + HOVER_OFFSET
	local clickPosition = originalPosition + CLICK_OFFSET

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
		TweenService:Create(button, TWEEN_INFO, { Position = hoverPosition }):Play()
		SoundController:PlaySound("UIHover")
	end)

	button.MouseLeave:Connect(function()
		if not button.Active then
			return
		end
		isHovering = false
		TweenService:Create(button, TWEEN_INFO, { Position = originalPosition }):Play()
	end)

	button.MouseButton1Down:Connect(function()
		if not button.Active then
			return
		end
		TweenService:Create(button, TWEEN_INFO, { Position = clickPosition }):Play()
	end)

	button.MouseButton1Up:Connect(function()
		if not button.Active then
			return
		end
		local targetPosition = isHovering and hoverPosition or originalPosition
		TweenService:Create(button, TWEEN_INFO, { Position = targetPosition }):Play()
	end)
end

function SlideButtonController:Start()
	for _, button in CollectionService:GetTagged(TAG_NAME) do
		task.defer(function()
			setupButton(button)
		end)
	end

	CollectionService:GetInstanceAddedSignal(TAG_NAME):Connect(setupButton)
end

return SlideButtonController
