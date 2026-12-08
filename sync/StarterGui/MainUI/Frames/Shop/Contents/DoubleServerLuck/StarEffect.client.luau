local AreaToStarIt = script.Parent
local TweenService = game:GetService("TweenService")

-- CONFIGURATION
local MIN_SCALE = 0.1 -- Smallest the star can be
local MAX_SCALE = 0.3 -- Largest the star can be (Adjust this to make them even smaller)
local STAR_ZINDEX = 100 -- Higher numbers stay on top of other UI

function VFX()
	local Star = script.Star:Clone()
	Star.ZIndex = STAR_ZINDEX -- Force star to the front
	Star.Parent = AreaToStarIt

	-- Pick a random spot (0% to 100% of the container)
	local newPosition = UDim2.fromScale(math.random(), math.random())

	-- Calculate a smaller scale
	local newScale = math.random(MIN_SCALE * 100, MAX_SCALE * 100) / 100

	-- Transparency Tween (Fade in and out)
	local tween = TweenService:Create(Star, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, true, 0.5), {
		ImageTransparency = 1
	})

	-- Scale Tween (Grow and Shrink)
	local scaleTween = TweenService:Create(Star.UIScale, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, true, 0), {
		Scale = newScale
	})

	-- Initialize state
	Star.UIScale.Scale = 0
	Star.Position = newPosition
	Star.ImageTransparency = 0 -- Ensure it starts visible

	-- Play effects
	tween:Play()
	scaleTween:Play()

	-- Cleanup
	tween.Completed:Once(function()
		Star:Destroy()
	end)
end

while true do
	VFX()
	-- Wait between 0.4 and 1 second before spawning next star
	task.wait(math.random(4, 10) / 10)
end