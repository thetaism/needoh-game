local LOADING_TIPS = {
	"💎 Unlock NEW Needohs from boxes to earn GEMS! 💎",
	"🏪 Spend your GEMS in the Gem Shop for EPIC boxes & LIMITED-TIME gamepasses that usually cost Robux! 🏪",
}

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

ReplicatedFirst:RemoveDefaultLoadingScreen()

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui", math.huge)

local mainUi = playerGui:WaitForChild("MainUI", math.huge) :: ScreenGui
local loadingUi = playerGui:WaitForChild("LoadingUI", math.huge) :: ScreenGui
local boxesUi = playerGui:WaitForChild("Boxes", math.huge) :: ScreenGui
local backpackGui = playerGui:WaitForChild("BackpackGui", math.huge) :: ScreenGui
local topBar = playerGui:WaitForChild("TopbarStandard", math.huge) :: ScreenGui
local particleUi = playerGui:WaitForChild("ParticleUI", math.huge) :: ScreenGui

loadingUi.Enabled = true
mainUi.Enabled = false
boxesUi.Enabled = false
backpackGui.Enabled = false
topBar.Enabled = false
particleUi.Enabled = false

local loadingText = loadingUi:FindFirstChild("LoadingText") :: TextLabel
local thread = nil

thread = task.spawn(function()
	loadingText.Text = "TIP: " .. LOADING_TIPS[math.random(1,#LOADING_TIPS)]
	while task.wait(1) do
		loadingText.Text = "TIP: " .. LOADING_TIPS[math.random(1,#LOADING_TIPS)]
	end
end)

local isLoading = true

task.spawn(function()
	while isLoading do
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
		task.wait()
	end
end)

local rawAssetIds = {}
local seenAssets = {}

local function addAssetId(assetId: string?)
	if not assetId or assetId == "" or seenAssets[assetId] then
		return
	end
	seenAssets[assetId] = true
	table.insert(rawAssetIds, assetId)
end

local sharedModules = ReplicatedStorage:WaitForChild("SharedModules")
local dataFolder = sharedModules:WaitForChild("Data")

for _, v in pairs(mainUi:GetDescendants()) do
	if v:IsA("ImageLabel") then
		addAssetId(v.Image)
	end
end

for _, v in pairs(require(dataFolder:WaitForChild("NeeDohIndex"))) do
	addAssetId(v.PortraitId)
end

for _, v in pairs(require(dataFolder:WaitForChild("BoxIndex"))) do
	addAssetId(v.PortraitId)
end

local preloadGui = Instance.new("ScreenGui")
preloadGui.Name = "TemporaryPreloadGui"
preloadGui.ResetOnSpawn = false
preloadGui.IgnoreGuiInset = true
preloadGui.Parent = playerGui

for i, assetId in rawAssetIds do
	local forceRenderLabel = Instance.new("ImageLabel")
	forceRenderLabel.Image = assetId
	forceRenderLabel.Position = UDim2.fromOffset(i, 0)
	forceRenderLabel.Size = UDim2.fromOffset(1, 1)
	forceRenderLabel.BackgroundTransparency = 1
	forceRenderLabel.ImageTransparency = 0.99
	forceRenderLabel.Parent = preloadGui
end

local instancesToPreload = { preloadGui, mainUi }

pcall(function()
	ContentProvider:PreloadAsync(instancesToPreload)
end)

preloadGui:Destroy()

isLoading = false
task.wait()

local frame = loadingUi:FindFirstChild("Frame") :: Frame
local frameTween = TweenService:Create(frame, TweenInfo.new(0.5, Enum.EasingStyle.Sine), {
	BackgroundTransparency = 1,
})
frameTween:Play()
local textTween = TweenService:Create(loadingText, TweenInfo.new(0.5, Enum.EasingStyle.Sine), {
	TextTransparency = 1,
})
textTween:Play()
local textStrokeTween = TweenService:Create(loadingText:FindFirstChildWhichIsA("UIStroke"), TweenInfo.new(0.5, Enum.EasingStyle.Sine), {
	Transparency = 1,
})
textStrokeTween:Play()
frameTween.Completed:Wait()

task.cancel(thread)

local ClientState = require(sharedModules:WaitForChild("ClientState"))
ClientState.GameLoaded:Fire()
mainUi.Enabled = true
boxesUi.Enabled = true
backpackGui.Enabled = true
topBar.Enabled = true
particleUi.Enabled = true

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true)
