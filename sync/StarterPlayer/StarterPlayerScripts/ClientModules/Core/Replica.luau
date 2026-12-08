local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)

local Replica = {}

function Replica.Init(): ()
	ReplicaClient.RequestData()
end

return Replica
