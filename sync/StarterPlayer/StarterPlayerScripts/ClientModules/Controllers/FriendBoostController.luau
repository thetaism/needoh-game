local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local NotificationController = require(script.Parent.NotificationController)

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local mainUi = playerGui:WaitForChild("MainUI")
local currency = mainUi:WaitForChild("Currency")
local friendBoost = currency:WaitForChild("FriendBoost")
local percentLabel = friendBoost:WaitForChild("Percent")
local addFriendButton = friendBoost:WaitForChild("AddFriends")

local FriendBoostController = {}

function FriendBoostController.Init(): ()
	localPlayer:GetAttributeChangedSignal("FriendLuckBoost"):Connect(function()
		local currentBoost = localPlayer:GetAttribute("FriendLuckBoost") or 0
		percentLabel.Text = currentBoost * 100 .. "%"
	end)

	addFriendButton.Activated:Connect(function()
		addFriendButton.Interactable = false

		task.spawn(function()
			local targetPlayer = nil
			local allPlayers = Players:GetPlayers()

			for _, player in allPlayers do
				if player ~= localPlayer then
					local success, isFriend = pcall(function()
						return localPlayer:IsFriendsWith(player.UserId)
					end)

					if success and not isFriend then
						targetPlayer = player
						break
					end
				end
			end

			if targetPlayer then
				pcall(function()
					StarterGui:SetCore("PromptSendFriendRequest", targetPlayer)
				end)
			else
				NotificationController:Notify("There are no players to send a friend request to...", "Red")
			end

			addFriendButton.Interactable = true
		end)
	end)
end

return FriendBoostController
