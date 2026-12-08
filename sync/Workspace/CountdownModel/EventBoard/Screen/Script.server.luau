local SocialService = game:GetService("SocialService")

local EVENT_ID : string = "5139693064196719220"

local followPrompt : ProximityPrompt = script.Parent.ProximityPrompt

local function updatePrompt(rsvpStatus : Enum.RsvpStatus)
	if rsvpStatus == Enum.RsvpStatus.Going then
		followPrompt.Enabled = false
	else
		followPrompt.Enabled = true
	end
end

local success, currentRsvpStatus = pcall(function()
	return SocialService:GetEventRsvpStatusAsync(EVENT_ID)
end)

if not success then
	-- Could not retrieve RSVP status, don't enable either proximity prompt
	warn("Failed to get RSVP status:", currentRsvpStatus)
	return
end

print("CurrentRsvpStatus:", currentRsvpStatus)

updatePrompt(currentRsvpStatus)


followPrompt.Triggered:Connect(function(player)
	local rsvpStatus = SocialService:PromptRsvpToEventAsync(EVENT_ID)
	updatePrompt(rsvpStatus)
end)