local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)
local ClientState = require(ReplicatedStorage.SharedModules.ClientState)

local MusicController = {}

local START_DELAY: number = 2
local INTERVAL: number = 5
local VOLUME: number = 0.7
local TWEEN_INFO: TweenInfo = TweenInfo.new(0.25)

local musicList = {
	"rbxassetid://9047881924",
	"rbxassetid://115997397744543",
	"rbxassetid://130199443080446",
	"rbxassetid://97135398416629",
}

local audioPlayer: AudioPlayer = SoundService:FindFirstChildWhichIsA("AudioPlayer")
local audioFader: AudioFader = SoundService:FindFirstChildWhichIsA("AudioFader")

local musicMuted = false
local musicLoopStarted = false

local function FadeMusicOut(duration: number?)
	local dynamicTweenInfo = duration and TweenInfo.new(duration) or TWEEN_INFO
	local tween: Tween = TweenService:Create(audioFader, dynamicTweenInfo, { Volume = 0 })
	tween:Play()
end

local function FadeMusicIn(duration: number?)
	if musicMuted then
		return
	end

	local dynamicTweenInfo = duration and TweenInfo.new(duration) or TWEEN_INFO
	local tween: Tween = TweenService:Create(audioFader, dynamicTweenInfo, { Volume = VOLUME })
	tween:Play()
end

local function handleMuteStateChange(isMuted: boolean)
	musicMuted = isMuted
	if musicMuted then
		FadeMusicOut()
	else
		FadeMusicIn()
	end
end

local function playMusicLoop(): ()
	ClientState.GameLoaded:Wait()
	if not audioPlayer or not audioFader then
		return
	end

	audioPlayer.Looping = false
	audioPlayer.Volume = VOLUME

	while true do
		local randomIndex = math.random(1, #musicList)
		audioPlayer.Asset = musicList[randomIndex]

		audioPlayer.TimePosition = 0
		audioPlayer:Play()

		FadeMusicIn(1)

		while audioPlayer.TimeLength <= 0 do
			task.wait(0.1)
		end

		local speed = math.max(audioPlayer.PlaybackSpeed, 0.01)
		task.wait(audioPlayer.TimeLength / speed)

		task.wait(INTERVAL)
	end
end

function MusicController.Init(): ()
	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, function(playerReplica)
		if playerReplica.Tags.UserId == game.Players.LocalPlayer.UserId then
			local settings = playerReplica.Data.Settings or {}
			handleMuteStateChange(settings.MuteMusic or false)

			playerReplica:OnChange(function(action, path, value)
				if action == "Set" and path[1] == "Settings" and path[2] == "MuteMusic" then
					handleMuteStateChange(value)
				end
			end)
		end
	end)

	if not musicLoopStarted then
		musicLoopStarted = true
		task.defer(playMusicLoop)
	end
end

return MusicController
