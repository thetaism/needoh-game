local TextChatService = game:GetService("TextChatService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local systemChannel = TextChatService:WaitForChild("TextChannels"):WaitForChild("RBXSystem")

local globalChatEvent = Net:RemoteEvent("GlobalChatEvent")

local VIP_TAG = "<font color='#FFD700'><b>[VIP]</b></font> "
local ChatTagController = {}

function ChatTagController.Init(): ()
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local properties = Instance.new("TextChatMessageProperties")

		if message.TextSource then
			local sender = Players:GetPlayerByUserId(message.TextSource.UserId)

			if sender and sender:GetAttribute("IsVIP") then
				properties.PrefixText = VIP_TAG .. message.PrefixText
			end
		end

		return properties
	end

	globalChatEvent.OnClientEvent:Connect(function(message)
		systemChannel:DisplaySystemMessage(message)
	end)
end

return ChatTagController
