local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.SharedModules.Libraries.Signal)

local ClientState = {}

ClientState.HasCompletedTutorial = false

ClientState.GameLoaded = Signal()

return ClientState
