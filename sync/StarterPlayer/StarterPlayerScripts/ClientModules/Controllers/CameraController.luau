local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local currentCamera: Camera = workspace.CurrentCamera

local blur: BlurEffect = Lighting:WaitForChild("Blur")

local CameraController = {}
CameraController.DefaultFov = currentCamera.FieldOfView

function CameraController:SetBlur(blurRadius: number): ()
	local tween: Tween = TweenService:Create(blur, Constants.BOUNCY_TWEEN_INFO, {
		Size = blurRadius,
	})
	tween:Play()
end

function CameraController:SetFov(fov: number, withoutBounce: boolean?): ()
	if withoutBounce then
		currentCamera.FieldOfView = fov
		return
	end
	local tween: Tween = TweenService:Create(currentCamera, Constants.BOUNCY_TWEEN_INFO, {
		FieldOfView = fov,
	})

	tween:Play()
end

function CameraController.Init(): () end

return CameraController
