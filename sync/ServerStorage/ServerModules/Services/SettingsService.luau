local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerDataService = require(script.Parent.PlayerDataService)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local changeSettingsEvent = Net:RemoteEvent("ChangeSettingsEvent")

local SettingsService = {}

function SettingsService.Init(): ()
	changeSettingsEvent.OnServerEvent:Connect(function(player: Player, settingName: string, value: boolean)
		if
			settingName ~= "MuteSounds"
			and settingName ~= "MuteMusic"
			and settingName ~= "AutoCollect"
			and settingName ~= "AutoEquipBest"
		then
			return
		end
		if typeof(value) ~= "boolean" then
			return
		end

		local replica = PlayerDataService:GetReplica(player)
		if replica then
			replica:Set({ "Settings", settingName }, value)
		end

		if settingName == "AutoEquipBest" and value then
			PlayerDataService.NeeDohGranted:Fire(player, nil)
		end
	end)
end

return SettingsService
