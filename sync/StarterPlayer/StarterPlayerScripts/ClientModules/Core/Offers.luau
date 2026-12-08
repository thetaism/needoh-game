local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local ORIGINAL_SIZE = UDim2.fromScale(0.75, 0.75)
local SHRUNK_SIZE = UDim2.fromScale(0.65, 0.65)

local localPlayer: Player = Players.LocalPlayer
local playerGui: PlayerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui

local mainUi: ScreenGui = playerGui:WaitForChild("MainUI", math.huge)
local offers = mainUi:WaitForChild("Offers")
local randomNeeDoh = offers:WaitForChild("RandomNeeDoh")
local icon = randomNeeDoh:WaitForChild("Icon") :: TextButton
local image = icon:WaitForChild("Image")
local starterPack = offers:WaitForChild("StarterPack")
local starterPackIcon = starterPack:WaitForChild("Icon") :: TextButton
local starterPackImage = starterPackIcon:WaitForChild("Image")

local RandomNeeDoh = {}

function RandomNeeDoh.Init(): ()
	task.spawn(function()
		while task.wait(0.1) do
			image.ImageTransparency = 1
			TweenService:Create(image, TweenInfo.new(0.25, Enum.EasingStyle.Sine), {
				ImageTransparency = 0,
			}):Play()
			local randomId = Functions.GetRandomKeyValue(NeeDohIndex)
			image.Image = NeeDohIndex[randomId].PortraitId
			task.wait(2)
			image.ImageTransparency = 0
			local a = TweenService:Create(image, TweenInfo.new(0.25, Enum.EasingStyle.Sine), {
				ImageTransparency = 1,
			})
			a:Play()
			a.Completed:Wait()
		end
	end)

	TweenService:Create(
		image,
		TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true),
		{ Size = SHRUNK_SIZE }
	):Play()

	TweenService:Create(
		starterPackImage,
		TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, true),
		{ Size = SHRUNK_SIZE }
	):Play()

	icon.Activated:Connect(function()
		MarketplaceService:PromptProductPurchase(localPlayer, Constants.PRODUCT_IDS.PRODUCTS.RANDOM_NEEDOH)
	end)

	starterPackIcon.Activated:Connect(function()
		MarketplaceService:PromptProductPurchase(localPlayer, Constants.PRODUCT_IDS.PRODUCTS.STARTER_PACK)
	end)
end

return RandomNeeDoh
