local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)

local playSpatialSoundEvent = Net:RemoteEvent("PlaySpatialSoundEvent")
local playUISoundEvent = Net:RemoteEvent("PlayUISoundEvent")

local SoundController = {}

local soundFolder = nil
local soundsMuted = false

local activeSounds = {}

local soundChains = {}
local RESET_DELAY = 1.25
local PITCH_INCREMENT = 0.05
local MAX_PITCH = 2.0

function SoundController:PlaySpatialSound(soundName: string, targetInstance: Instance)
	if soundsMuted then
		return
	end

	local sourceSound = soundFolder and soundFolder:FindFirstChild(soundName) or SoundService:FindFirstChild(soundName)
	if not sourceSound then
		return
	end

	if not targetInstance or not targetInstance:IsA("Instance") then
		return
	end

	local soundClone = sourceSound:Clone()
	soundClone.Parent = targetInstance
	soundClone:Play()

	table.insert(activeSounds, soundClone)

	soundClone.Ended:Connect(function()
		local index = table.find(activeSounds, soundClone)
		if index then
			table.remove(activeSounds, index)
		end
		soundClone:Destroy()
	end)
end

function SoundController:PlaySound(soundName: string, parent: Instance?, increasePitch: boolean?)
	if soundsMuted then
		return
	end

	local sourceSound = soundFolder and soundFolder:FindFirstChild(soundName) or SoundService:FindFirstChild(soundName)
	if not sourceSound then
		warn("NO SOUND")
		return
	end

	local soundClone = sourceSound:Clone()

	if increasePitch then
		local now = os.clock()
		local chain = soundChains[soundName]

		if not chain then
			chain = { lastPlayTime = 0, currentStep = 0 }
			soundChains[soundName] = chain
		end

		if now - chain.lastPlayTime > RESET_DELAY then
			chain.currentStep = 0
		else
			chain.currentStep += 1
		end

		local calculatedSpeed = sourceSound.PlaybackSpeed + (chain.currentStep * PITCH_INCREMENT)
		soundClone.PlaybackSpeed = math.min(calculatedSpeed, MAX_PITCH)

		chain.lastPlayTime = now
	end

	soundClone.Parent = parent or SoundService.ACTIVE_SOUNDS
	soundClone:Play()

	table.insert(activeSounds, soundClone)

	soundClone.Ended:Connect(function()
		local index = table.find(activeSounds, soundClone)
		if index then
			table.remove(activeSounds, index)
		end
		soundClone:Destroy()
	end)
end

local function handleMuteStateChange(isMuted: boolean)
	soundsMuted = isMuted
	if soundsMuted then
		for _, sound in activeSounds do
			if sound and sound.Parent then
				sound:Stop()
				sound:Destroy()
			end
		end
		table.clear(activeSounds)
	end
end

function SoundController.Init()
	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(playerReplica)
		if playerReplica.Tags.UserId == game.Players.LocalPlayer.UserId then
			local settings = playerReplica.Data.Settings or {}
			handleMuteStateChange(settings.MuteSounds or false)

			playerReplica:OnChange(function(action, path, value)
				if action == "Set" and path[1] == "Settings" and path[2] == "MuteSounds" then
					handleMuteStateChange(value)
				end
			end)
		end
	end)

	playSpatialSoundEvent.OnClientEvent:Connect(function(soundName: string, targetInstance: Instance)
		SoundController:PlaySpatialSound(soundName, targetInstance)
	end)

	playUISoundEvent.OnClientEvent:Connect(function(soundName: string, targetInstance: Instance)
		SoundController:PlaySound(soundName, targetInstance)
	end)
end

return SoundController
