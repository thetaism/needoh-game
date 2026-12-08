local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BURST_TWEEN_INFO = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FLY_TWEEN_INFO = TweenInfo.new(0.65, Enum.EasingStyle.Circular, Enum.EasingDirection.In)
local MAX_DISTANCE = 100

local localPlayer: Player = Players.LocalPlayer
local playerGui: PlayerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local particleUi: ScreenGui = playerGui:WaitForChild("ParticleUI") :: ScreenGui
local cashTemplate: ImageLabel = particleUi:WaitForChild("CashTemplate") :: ImageLabel
local gemTemplate: ImageLabel = particleUi:WaitForChild("GemTemplate") :: ImageLabel

local CurrencyEffectController = {}

function CurrencyEffectController:Spawn(
	type: "Cash" | "Gems",
	startingUDim2: UDim2,
	targetUdDim2: UDim2,
	amount: number
): ()
	for i = 1, amount do
		task.defer(function()
			if i > 1 then
				task.wait(math.random(1, 10) * 0.01)
			end
			local icon: ImageLabel
			if type == "Cash" then
				icon = cashTemplate:Clone()
			else
				icon = gemTemplate:Clone()
			end
			icon.Visible = true
			icon.Parent = particleUi
			icon.Position = startingUDim2
			local burstTween: Tween = TweenService:Create(icon, BURST_TWEEN_INFO, {
				Position = UDim2.new(
					startingUDim2.X.Scale,
					startingUDim2.X.Offset
						+ math.cos(math.rad(math.random(-180, 180))) * math.random(-MAX_DISTANCE, MAX_DISTANCE),
					startingUDim2.Y.Scale,
					startingUDim2.Y.Offset
						+ math.sin(math.rad(math.random(-180, 180))) * math.random(-MAX_DISTANCE, MAX_DISTANCE)
				),
			})
			burstTween:Play()
			burstTween.Completed:Wait()

			local flyTween: Tween = TweenService:Create(icon, FLY_TWEEN_INFO, {
				Position = targetUdDim2,
				ImageTransparency = 1,
			})
			flyTween:Play()
			flyTween.Completed:Wait()
			icon:Destroy()
		end)
	end
end

return CurrencyEffectController
