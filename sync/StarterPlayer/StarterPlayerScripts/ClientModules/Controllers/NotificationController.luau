local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundController = require(script.Parent.SoundController)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local DEFAULT_DURATION = 4
local FADE_TIME = 0.5
local MAX_NOTIFICATIONS = 3 -- The limit for currently displayed notifications

local notificationEvent = Net:RemoteEvent("NotificationEvent")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local notificationUI = playerGui:WaitForChild("NotificationUI")
local holder = notificationUI:WaitForChild("Holder")

local templates = {
	Normal = holder:WaitForChild("NormalNotificationFrame"),
	Green = holder:WaitForChild("GreenNotificationFrame"),
	Red = holder:WaitForChild("RedNotificationFrame"),
	Gold = holder:WaitForChild("GoldNotificationFrame"),
}

local activeNotifications = {}
local notificationOrder = {}
local NotificationController = {}

function NotificationController:Notify(message: string, notifType: string?, duration: number?)
	notifType = notifType or "Normal"

	if notifType == "Green" or notifType == "Gold" then
		SoundController:PlaySound("UISuccess", nil, true)
	elseif notifType == "Red" then
		SoundController:PlaySound("UIError")
	else
		SoundController:PlaySound("UIJingle")
	end

	local displayDuration = duration or DEFAULT_DURATION

	local existingNotif = activeNotifications[message]

	if existingNotif then
		existingNotif.Count += 1

		if existingNotif.TextLabel then
			existingNotif.TextLabel.Text = message .. " (x" .. existingNotif.Count .. ")"
		end

		if existingNotif.CloseTask then
			task.cancel(existingNotif.CloseTask)
		end

		existingNotif.CloseTask = task.delay(displayDuration, function()
			self:Remove(message)
		end)

		return
	end

	if #notificationOrder >= MAX_NOTIFICATIONS then
		local oldestMessage = notificationOrder[1]

		task.spawn(function()
			self:Remove(oldestMessage)
		end)
	end

	local template = templates[notifType]
	if not template then
		warn("NotificationController: Invalid type '" .. tostring(notifType) .. "'. Defaulting to Normal.")
		template = templates.Normal
	end

	local newFrame = template:Clone()
	newFrame.Visible = true
	newFrame.Parent = holder

	local originalSize = newFrame.Size
	newFrame.Size = UDim2.fromScale(0, 0)
	local popTween =
		TweenService:Create(newFrame, TweenInfo.new(1, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out, 0, false), {
			Size = originalSize,
		})
	popTween:Play()

	local textLabel = newFrame:FindFirstChild("MessageLabel") or newFrame:FindFirstChildWhichIsA("TextLabel")
	if textLabel then
		textLabel.Text = message

		local originalTextPosition = textLabel.Position
		local random = math.random(1, 2)
		if random == 1 then
			textLabel.Position = originalTextPosition + UDim2.fromScale(1, 0)
		else
			textLabel.Position = originalTextPosition - UDim2.fromScale(1, 0)
		end
		local textTween = TweenService:Create(
			textLabel,
			TweenInfo.new(1, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out, 0, false),
			{
				Position = originalTextPosition,
			}
		)
		textTween:Play()
	end

	local notifData = {
		Frame = newFrame,
		OriginalSize = newFrame.Size,
		TextLabel = textLabel,
		Count = 1,
		CloseTask = nil,
	}

	activeNotifications[message] = notifData
	table.insert(notificationOrder, message)

	notifData.CloseTask = task.delay(displayDuration, function()
		self:Remove(message)
	end)
end

function NotificationController:Remove(message: string)
	local notifData = activeNotifications[message]
	if not notifData then
		return
	end

	activeNotifications[message] = nil

	local orderIndex = table.find(notificationOrder, message)
	if orderIndex then
		table.remove(notificationOrder, orderIndex)
	end

	if notifData.CloseTask and type(notifData.CloseTask) == "thread" then
		if coroutine.status(notifData.CloseTask) == "suspended" then
			task.cancel(notifData.CloseTask)
		end
	end

	local frame = notifData.Frame
	local textLabel = notifData.TextLabel

	local fadeTween =
		TweenService:Create(frame, TweenInfo.new(FADE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1,
		})

	local textTween = TweenService:Create(
		textLabel,
		TweenInfo.new(0.25, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out, 0, false),
		{
			Position = textLabel.Position + UDim2.fromScale(1, 0),
		}
	)
	textTween:Play()

	fadeTween:Play()
	fadeTween.Completed:Wait()

	frame:Destroy()
end

function NotificationController.Init(): ()
	for _, template in pairs(templates) do
		template.Visible = false
	end

	notificationEvent.OnClientEvent:Connect(function(message: string, type: string, duration: number?)
		NotificationController:Notify(message, type, duration)
	end)
end

return NotificationController
