local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LuckService = require(script.Parent.LuckService)
local BoxIndex = require(ReplicatedStorage.SharedModules.Data.BoxIndex)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SpinWheelService = require(script.Parent.SpinWheelService)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local GemShopService = {}

local purchaseWithGemsEvent = Net:RemoteEvent("PurchaseWithGemsEvent")

local notificationEvent = Net:RemoteEvent("NotificationEvent")

function GemShopService.Init(): ()
	purchaseWithGemsEvent.OnServerEvent:Connect(function(player, type, nameOrId, amount)
		local replica = PlayerDataService:GetReplica(player)
		if not replica then
			return
		end

		local currentGems = replica.Data.Gems

		if type == "Box" then
			local cost = Constants.GEM_SHOP_PRICES.BOXES[nameOrId]
			if currentGems < cost * amount then
				notificationEvent:FireClient(player, "Not enough Gems...", "Red")
				return
			end
			replica:Set({ "Gems" }, currentGems - cost * amount)
			PlayerDataService:GrantBox(player, nameOrId, amount)
			notificationEvent:FireClient(player, "+" .. amount .. " " .. BoxIndex[nameOrId].DisplayName .. "!", "Green")
		elseif type == "Passes" then
			local cost = Constants.GEM_SHOP_PRICES.PASSES[nameOrId]
			if currentGems < cost then
				notificationEvent:FireClient(player, "Not enough Gems...", "Red")
				return
			end
			replica:Set({ "Gems" }, currentGems - cost)
			if nameOrId == "FastSpin" then
				SpinWheelService:GrantTemporaryFastSpin(player, 60 * 60)
			elseif nameOrId == "Lucky" then
				LuckService:ApplyTemporaryLuck(player, "GEM_LUCK_BOOST", 60 * 60)
				notificationEvent:FireClient(player, "Redeemed temporary luck boost!", "Green")
			elseif nameOrId == "UltraLucky" then
				LuckService:ApplyTemporaryLuck(player, "GEM_SUPER_LUCK_BOOST", 60 * 60)
				notificationEvent:FireClient(player, "Redeemed temporary super luck boost!", "Green")
			end
		end
	end)
end

return GemShopService
