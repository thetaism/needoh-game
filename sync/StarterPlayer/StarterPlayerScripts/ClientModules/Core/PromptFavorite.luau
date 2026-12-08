local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local GroupService: GroupService = game:GetService("GroupService")
local AvatarEditorService: AvatarEditorService = game:GetService("AvatarEditorService")
local Players: Players = game:GetService("Players")

local localPlayer = Players.LocalPlayer

local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)

local PromptFavorite = {}

function PromptFavorite.Init(): ()
	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(replica)
		if replica.Tags.UserId == localPlayer.UserId then
			local hasNotifiedJoinGroup = replica.Data.HasNotifiedJoinGroup or true
			
			if not hasNotifiedJoinGroup then
				task.delay(60 * 3, function()
					GroupService:PromptJoinAsync(370971360)
				end)
			end
		end
	end)
end

return PromptFavorite
