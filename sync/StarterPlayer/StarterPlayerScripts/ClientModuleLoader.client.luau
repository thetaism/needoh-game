--[[                                       
████████╗██╗  ██╗███████╗████████╗ █████╗       ██╗██████╗ 
╚══██╔══╝██║  ██║██╔════╝╚══██╔══╝██╔══██╗     ██╔╝╚════██╗
   ██║   ███████║█████╗     ██║   ███████║    ██╔╝  █████╔╝
   ██║   ██╔══██║██╔══╝     ██║   ██╔══██║    ╚██╗  ╚═══██╗
   ██║   ██║  ██║███████╗   ██║   ██║  ██║     ╚██╗██████╔╝
   ╚═╝   ╚═╝  ╚═╝╚══════╝   ╚═╝   ╚═╝  ╚═╝      ╚═╝╚═════╝ 
]]

local Players: Players = game:GetService("Players")

local LocalPlayer: Player = Players.LocalPlayer
local PlayerScripts: PlayerScripts = LocalPlayer.PlayerScripts

for _, m in PlayerScripts.ClientModules:GetDescendants() do
	if m:IsA("ModuleScript") then
		local service = require(m)

		if service.Init then
			service.Init()
			print("Init: " .. m.Name)
		end
	end
end

for _, m in PlayerScripts.ClientModules:GetDescendants() do
	if m:IsA("ModuleScript") then
		local service = require(m)

		if service.Start then
			service.Start()
			print("Start: " .. m.Name)
		end
	end
end
