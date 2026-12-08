--[[                                       
████████╗██╗  ██╗███████╗████████╗ █████╗       ██╗██████╗ 
╚══██╔══╝██║  ██║██╔════╝╚══██╔══╝██╔══██╗     ██╔╝╚════██╗
   ██║   ███████║█████╗     ██║   ███████║    ██╔╝  █████╔╝
   ██║   ██╔══██║██╔══╝     ██║   ██╔══██║    ╚██╗  ╚═══██╗
   ██║   ██║  ██║███████╗   ██║   ██║  ██║     ╚██╗██████╔╝
   ╚═╝   ╚═╝  ╚═╝╚══════╝   ╚═╝   ╚═╝  ╚═╝      ╚═╝╚═════╝ 
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage: ServerStorage = game:GetService("ServerStorage")
local Remotes = require(ServerStorage.ServerModules.Data.Remotes)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

for _, remoteName in Remotes do
	Net:RemoteEvent(remoteName)
end

for _, m in ServerStorage.ServerModules:GetDescendants() do
	if m:IsA("ModuleScript") then
		if m.Parent.Name == "Libraries" or m.Parent.Name == "Data" then
			continue
		end
		local service = require(m)

		if service.Init then
			service.Init()
			print("Init: " .. m.Name)
		end
	end
end

for _, m in ServerStorage.ServerModules:GetDescendants() do
	if m:IsA("ModuleScript") then
		if m.Parent.Name == "Libraries" or m.Parent.Name == "Data" then
			continue
		end
		local service = require(m)

		if service.Start then
			service.Start()
			print("Start: " .. m.Name)
		end
	end
end
