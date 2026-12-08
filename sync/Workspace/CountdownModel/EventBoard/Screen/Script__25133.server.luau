local SocialService = game:GetService("SocialService")

local EVENT_ID: string = "5139693064196719220" 

local Part = script.Parent
local ProximityPrompt = Part:WaitForChild("ProximityPrompt")
local TimeLabel = Part:WaitForChild("BillboardGui").Frame.Time

local eventStartTime = 0

task.spawn(function()
	local success, details = pcall(function()
		return SocialService:GetEventRsvpStatusAsync(EVENT_ID)
	end)

	if success and details then
		eventStartTime = details.StartTime
	else
		warn("Failed to get event details:", details)
		TimeLabel.Text = "Event TBA"
	end
end)

ProximityPrompt.Triggered:Connect(function(player)
	local success, rsvpStatus = pcall(function()
		return SocialService:PromptRsvpToEventAsync(player, EVENT_ID)
	end)

	if success then
		print(player.Name .. " RSVP status: " .. tostring(rsvpStatus))
	end
end)

local function formatTime(seconds: number)
	if seconds <= 0 then return "Event Live!" end

	local days = math.floor(seconds / 86400)
	local hours = math.floor((seconds % 86400) / 3600)
	local mins = math.floor((seconds % 3600) / 60)
	local secs = math.floor(seconds % 60)

	return string.format("%dd %dh %dm %ds", days, hours, mins, secs)
end

task.spawn(function()
	while task.wait(1) do
		if eventStartTime > 0 then
			local now = os.time()
			local timeLeft = eventStartTime - now
			TimeLabel.Text = formatTime(timeLeft)
		end
	end
end)