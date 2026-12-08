local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TutorialService = require(script.Parent.TutorialService)
local ReplicaServer = require(ServerStorage.ReplicaServer)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local PlayerAddition = require(ReplicatedStorage.SharedModules.Libraries.PlayerAddition)
local PlayerDataService = require(ServerStorage.ServerModules.Services.PlayerDataService)

local placeNeeDohEvent = Net:RemoteEvent("PlaceNeeDohEvent")
local removeNeeDohEvent = Net:RemoteEvent("RemoveNeeDohEvent")
local plotTeleportEvent = Net:RemoteEvent("PlotTeleportEvent")
local claimCashEvent = Net:RemoteEvent("ClaimCashEvent")
local neeDohPlacedEvent = Net:RemoteEvent("NeeDohPlacedEvent")
local neeDohRemovedEvent = Net:RemoteEvent("NeeDohRemovedEvent")
local notificationEvent = Net:RemoteEvent("NotificationEvent")
local playSpatialSoundEvent = Net:RemoteEvent("PlaySpatialSoundEvent")

local particles = ReplicatedStorage.Assets.Miscellaneous["Basic Spec"]
local shopTeleportPart: BasePart = workspace.Map.ShopTeleportPart

local plotsFolder = Workspace:WaitForChild("Plots")
local playerPlots = {}
local pendingSteals = {}

local PlotService = {}

local function isSlotUnlocked(replica, slotName: string): boolean
	local requirements = Constants.SLOT_REQUIREMENTS[slotName]

	if not requirements then
		return true
	end

	if replica.Data.UnlockedSlots and replica.Data.UnlockedSlots[slotName] then
		return true
	end

	if requirements.Rebirths and (replica.Data.Rebirths or 0) >= requirements.Rebirths then
		return true
	end

	return false
end

local function teleportPlayerToPlot(player: Player): ()
	local assignedPlot = playerPlots[player]
	if not assignedPlot then
		warn("Player has no plot, can't teleport.")
		return
	end
	local spawnLocation = assignedPlot:FindFirstChildWhichIsA("SpawnLocation")
	if spawnLocation then
		local character = player.Character or player.CharacterAdded:Wait()
		character:PivotTo(spawnLocation.CFrame)
	end
end

local function updateStatsUI(slotModel: Model, neeDohId: string?)
	local displayPart = slotModel:FindFirstChild("DisplayPart")
	if not displayPart then
		return
	end

	local statsGui = displayPart:FindFirstChild("StatsGui")
	if not statsGui then
		return
	end

	if not neeDohId then
		statsGui.Enabled = false
		return
	end

	local neeDohData = NeeDohIndex[neeDohId]
	if not neeDohData then
		return
	end

	local frame = statsGui:FindFirstChild("Frame")
	if not frame then
		return
	end

	local nameLabel = frame:FindFirstChild("NameLabel")
	local rarityLabel = frame:FindFirstChild("RarityLabel")
	local levelLabel = frame:FindFirstChild("LevelLabel")
	local incomeLabel = frame:FindFirstChild("IncomeLabel")

	if nameLabel and nameLabel:IsA("TextLabel") then
		nameLabel.Text = neeDohData.DisplayName or neeDohId
	end
	if rarityLabel and rarityLabel:IsA("TextLabel") then
		for _, v in rarityLabel:GetTags() do
			rarityLabel:RemoveTag(v)
		end
		rarityLabel.Text = neeDohData.Rarity or "Common"
		if Constants.RARITY_TAGS[neeDohData.Rarity] then
			rarityLabel:AddTag(Constants.RARITY_TAGS[neeDohData.Rarity])
		end
	end
	if levelLabel and levelLabel:IsA("TextLabel") then
		levelLabel.Text = "Lv. " .. tostring(neeDohData.Level or 1)
	end
	if incomeLabel and incomeLabel:IsA("TextLabel") then
		incomeLabel.Text = tostring(neeDohData.CashPerTick or "idk") .. " $/s"
	end

	statsGui.Enabled = true
end

local function updateEarningUI(slotModel: Model, amount: number)
	local earningPart: BasePart? = slotModel:FindFirstChild("EarningPart") :: BasePart?
	if not earningPart then
		return
	end

	local billboardGui = earningPart:FindFirstChild("EarningGui")
	local main = billboardGui and billboardGui:FindFirstChild("Main")
	local info = main and main:FindFirstChild("Info")

	if info and info:IsA("TextLabel") then
		info.Text = "$" .. Functions.FormatCash(math.floor(amount))
	end
end

local function spawnNeeDohModel(plotModel: Model, slotName: string, neeDohId: string)
	local slotsFolder = plotModel:FindFirstChild("Slots")
	if not slotsFolder then
		return
	end

	local slotModel = slotsFolder:FindFirstChild(slotName)
	if not slotModel then
		return
	end

	local neeDohData = NeeDohIndex[neeDohId]
	if not neeDohData then
		return
	end

	local existing = slotModel:FindFirstChild("DisplayedNeeDoh")
	if existing then
		existing:Destroy()
	end

	local template = ReplicatedStorage.Assets.NeeDohs:FindFirstChild(neeDohData.ModelName)
	if not template then
		return
	end

	local newPart: BasePart = template:Clone()
	newPart.Anchored = true
	newPart.CanCollide = false

	particles:Clone().Parent = newPart

	local newModel = Instance.new("Model")
	newModel.PrimaryPart = newPart
	newPart.Parent = newModel
	newModel.Name = "DisplayedNeeDoh"

	local displayPart = slotModel:FindFirstChild("DisplayPart")
	if not displayPart then
		return
	end

	newModel:PivotTo(displayPart.CFrame)
	newModel.Parent = slotModel
	neeDohPlacedEvent:FireAllClients(newModel)

	updateStatsUI(slotModel, neeDohId)
end

local function clearSlotModel(plotModel: Model, slotName: string)
	local slotsFolder = plotModel:FindFirstChild("Slots")
	if not slotsFolder then
		return
	end

	local slotModel = slotsFolder:FindFirstChild(slotName)
	if not slotModel then
		return
	end

	local existing = slotModel:FindFirstChild("DisplayedNeeDoh")
	if existing then
		neeDohRemovedEvent:FireAllClients(existing)
		existing:Destroy()
	end

	updateStatsUI(slotModel, nil)
end

local function calculatePlotIncomePerSecond(replica): number
	local totalCPS = 0
	local currentRebirths = replica.Data.Rebirths or 0
	local rebirthMultiplier = 1 + (currentRebirths * Constants.INCOME_BOOST_PER_REBIRTH)

	for _, neeDohId in pairs(replica.Data.Plot) do
		if not neeDohId then
			continue
		end

		local neeDohData = NeeDohIndex[neeDohId]
		local baseCPS = neeDohData and (neeDohData.CashPerSecond or neeDohData.CashPerTick) or 0

		totalCPS += baseCPS
	end

	return totalCPS * rebirthMultiplier
end

local function updateCashPerTick(player: Player): ()
	local replica = PlayerDataService:GetReplica(player)
	if not replica then
		return
	end

	local assignedPlot = playerPlots[player]
	while not assignedPlot do
		task.wait(0.1)
		if not player.Parent then
			return
		end
		assignedPlot = playerPlots[player]
	end

	local ownershipGui: BillboardGui = assignedPlot:FindFirstChild("OwnershipGui") :: BillboardGui
	local frame: Frame = ownershipGui:FindFirstChildWhichIsA("Frame") :: Frame
	local cashPerTick: TextLabel = frame:FindFirstChild("CashPerTick") :: TextLabel
	local cashPerTickInner: TextLabel = cashPerTick:FindFirstChild("CashPerTickInner") :: TextLabel

	cashPerTick.Text = tostring(calculatePlotIncomePerSecond(replica)) .. " $/s"
	cashPerTickInner.Text = tostring(calculatePlotIncomePerSecond(replica)) .. " $/s"
end

function PlotService:AutoEquipBest(player: Player)
	local replica = PlayerDataService:GetReplica(player)
	if not replica or not playerPlots[player] then
		return
	end

	local plot = playerPlots[player]
	local allNeeDohs = {}

	for _, neeDohId in ipairs(replica.Data.Inventory) do
		table.insert(allNeeDohs, neeDohId)
	end

	for slotName, neeDohId in pairs(replica.Data.Plot) do
		if neeDohId then
			table.insert(allNeeDohs, neeDohId)
		end
	end

	table.sort(allNeeDohs, function(a, b)
		local dataA = NeeDohIndex[a]
		local dataB = NeeDohIndex[b]
		local incomeA = dataA and (dataA.CashPerTick or dataA.CashPerSecond) or 0
		local incomeB = dataB and (dataB.CashPerTick or dataB.CashPerSecond) or 0
		return incomeA > incomeB
	end)

	local unlockedSlots = {}
	for _, slotModel in plot.Slots:GetChildren() do
		if isSlotUnlocked(replica, slotModel.Name) then
			table.insert(unlockedSlots, slotModel.Name)
		end
	end

	local newInventory = {}
	for _, neeDohId in ipairs(allNeeDohs) do
		if #unlockedSlots > 0 then
			local slotName = table.remove(unlockedSlots, 1)

			if replica.Data.Plot[slotName] ~= neeDohId then
				replica:Set({ "Plot", slotName }, neeDohId)
				spawnNeeDohModel(plot, slotName, neeDohId)
			end
		else
			table.insert(newInventory, neeDohId)
		end
	end

	for _, slotName in ipairs(unlockedSlots) do
		if replica.Data.Plot[slotName] ~= nil then
			replica:Set({ "Plot", slotName }, nil)
			clearSlotModel(plot, slotName)
		end
	end

	replica:Set({ "Inventory" }, newInventory)
	updateCashPerTick(player)

	local function cleanupTools(container)
		if not container then
			return
		end
		for _, item in container:GetChildren() do
			if item:IsA("Tool") and item:GetAttribute("NeeDohId") then
				if not table.find(newInventory, item:GetAttribute("NeeDohId")) then
					item:Destroy()
				end
			end
		end
	end

	cleanupTools(player.Character)
	cleanupTools(player:FindFirstChild("Backpack"))
end

function PlotService:AssignPlot(player: Player)
	local assignedPlot = nil
	for _, plot in plotsFolder:GetChildren() do
		local ownerId = plot:GetAttribute("OwnerId")
		if ownerId == 0 or ownerId == nil then
			assignedPlot = plot
			break
		end
	end

	if not assignedPlot then
		warn("No empty plots available for " .. player.Name)
		return
	end

	assignedPlot:SetAttribute("OwnerId", player.UserId)
	playerPlots[player] = assignedPlot

	local ownershipGui: BillboardGui = assignedPlot:FindFirstChild("OwnershipGui") :: BillboardGui
	local frame: Frame = ownershipGui:FindFirstChild("Frame") :: Frame
	local avatarFrame: Frame = frame:FindFirstChild("Avatar") :: Frame
	local avatar: ImageLabel = avatarFrame:FindFirstChild("Avatar") :: ImageLabel
	local name: TextLabel = frame:FindFirstChild("Name") :: TextLabel
	local nameInner: TextLabel = name:FindFirstChild("NameInner") :: TextLabel

	local success, content = pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
	end)

	if success then
		ownershipGui.Enabled = true
	end

	avatar.Image = content
	name.Text = player.Name
	nameInner.Text = player.Name

	if player.Character then
		teleportPlayerToPlot(player)
	end

	player.CharacterAdded:Connect(function()
		task.defer(function()
			teleportPlayerToPlot(player)
		end)
	end)
	local teleportModel: Model = assignedPlot:FindFirstChild("Teleport")
	local teleportPart: BasePart = teleportModel:FindFirstChild("TeleportPart") :: BasePart

	teleportPart.Touched:Connect(function(part: BasePart)
		if part.Parent ~= player.Character or not player.Character then
			return
		end

		player.Character:PivotTo(shopTeleportPart.CFrame)
	end)
end

function PlotService:LoadPlotData(player: Player, replica: ReplicaServer.Replica)
	local assignedPlot = playerPlots[player]
	while not assignedPlot do
		task.wait(0.1)
		if not player.Parent then
			return
		end
		assignedPlot = playerPlots[player]
	end

	updateCashPerTick(player)

	for slotName, neeDohId in pairs(replica.Data.Plot) do
		if neeDohId then
			spawnNeeDohModel(assignedPlot, slotName, neeDohId)
		else
			local slotsFolder = assignedPlot:FindFirstChild("Slots")
			local slotModel = slotsFolder and slotsFolder:FindFirstChild(slotName)
			if slotModel then
				updateStatsUI(slotModel, nil)
			end
		end
	end

	for _, slotModel in assignedPlot.Slots:GetChildren() do
		local savedCash = replica.Data.PlotCash[slotModel.Name] or 0
		updateEarningUI(slotModel, savedCash)
	end
end

function PlotService:ReleasePlot(player: Player)
	local assignedPlot = playerPlots[player]
	if not assignedPlot then
		return
	end

	for _, slotPart in assignedPlot.Slots:GetChildren() do
		clearSlotModel(assignedPlot, slotPart.Name)
		updateEarningUI(slotPart, 0)
		updateStatsUI(slotPart, nil)
	end

	local ownershipGui: BillboardGui = assignedPlot:FindFirstChild("OwnershipGui") :: BillboardGui

	ownershipGui.Enabled = false
	assignedPlot:SetAttribute("OwnerId", 0)
	playerPlots[player] = nil
end

function PlotService:PlaceNeeDoh(player: Player, slotName: string, neeDohId: string)
	local replica = PlayerDataService:GetReplica(player)
	if not replica or not playerPlots[player] then
		return
	end

	if not isSlotUnlocked(replica, slotName) then
		return
	end

	local plot = playerPlots[player]
	local inventoryIndex = table.find(replica.Data.Inventory, neeDohId)
	if not inventoryIndex or not plot.Slots:FindFirstChild(slotName) then
		return
	end
	if replica.Data.Plot[slotName] ~= nil then
		return
	end

	replica:TableRemove({ "Inventory" }, inventoryIndex)
	replica:Set({ "Plot", slotName }, neeDohId)

	if player.Character then
		for _, item in player.Character:GetChildren() do
			if item:IsA("Tool") and item:GetAttribute("NeeDohId") == neeDohId then
				item:Destroy()
				break
			end
		end
	end

	spawnNeeDohModel(plot, slotName, neeDohId)
	updateCashPerTick(player)

	if slotName == "1" then
		TutorialService:OnAction(player, "PlaceNeeDoh")
	end
end

function PlotService:RemoveNeeDoh(player: Player, slotName: string)
	local replica = PlayerDataService:GetReplica(player)
	if not replica or not playerPlots[player] then
		return false
	end

	local plot = playerPlots[player]
	local placedNeeDohId = replica.Data.Plot[slotName]
	if not placedNeeDohId then
		return false
	end

	PlayerDataService:AddNeeDoh(player, placedNeeDohId)
	replica:Set({ "Plot", slotName }, nil)

	clearSlotModel(plot, slotName)

	updateCashPerTick(player)
	return true
end

local function getPlotHierarchyFromPrompt(prompt: ProximityPrompt)
	local displayPart = prompt.Parent
	local slotModel = displayPart and displayPart.Parent
	local slotsFolder = slotModel and slotModel.Parent
	local plotModel = slotsFolder and slotsFolder.Parent
	return plotModel, slotModel
end

local function onPromptTriggered(player: Player, prompt: ProximityPrompt)
	local plotModel, slotModel = getPlotHierarchyFromPrompt(prompt)
	if not plotModel or not slotModel then
		return
	end

	local slotName = slotModel.Name
	local ownerId = plotModel:GetAttribute("OwnerId")

	if not ownerId or ownerId == 0 then
		return
	end

	if player.UserId == ownerId then
		local replica = PlayerDataService:GetReplica(player)
		if not replica then
			return
		end

		if not isSlotUnlocked(replica, slotName) then
			local reqs = Constants.SLOT_REQUIREMENTS[slotName]
			if reqs and reqs.ProductId then
				MarketplaceService:PromptProductPurchase(player, reqs.ProductId)
			end
			return
		end

		local placedNeeDohId = replica.Data.Plot[slotName]
		if placedNeeDohId then
			PlotService:RemoveNeeDoh(player, slotName)
		else
			local equippedTool = player.Character and player.Character:FindFirstChildWhichIsA("Tool")
			if not equippedTool then
				return
			end

			local neeDohId = equippedTool:GetAttribute("NeeDohId")
			if not neeDohId or not NeeDohIndex[neeDohId] then
				return
			end

			PlotService:PlaceNeeDoh(player, slotName, neeDohId)
		end
	else
		local ownerPlayer = Players:GetPlayerByUserId(ownerId)
		if not ownerPlayer then
			return
		end

		local ownerReplica = PlayerDataService:GetReplica(ownerPlayer)
		if not ownerReplica then
			return
		end

		if ownerReplica.Data.Plot[slotName] then
			PlotService:RequestStealNeeDoh(player, ownerId, slotName)
		end
	end
end

local function setupEarningPart(plotModel: Model, slotModel: Model)
	local earningPart = slotModel:FindFirstChild("EarningPart")
	if not earningPart then
		return
	end

	local debounce = false
	earningPart.Touched:Connect(function(hit)
		if debounce then
			return
		end

		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if not player or player.UserId ~= plotModel:GetAttribute("OwnerId") then
			return
		end

		local replica = PlayerDataService:GetReplica(player)
		if not replica then
			return
		end

		local currentCash = replica.Data.PlotCash[slotModel.Name] or 0
		local hasDoubleCashPass = replica.Data.Passes.DoubleCash

		if currentCash > 0 then
			debounce = true
			if hasDoubleCashPass then
				replica:Set({ "Cash" }, (replica.Data.Cash or 0) + currentCash * 2)
			else
				replica:Set({ "Cash" }, (replica.Data.Cash or 0) + currentCash)
			end
			replica:Set({ "PlotCash", slotModel.Name }, 0)

			updateEarningUI(slotModel, 0)

			claimCashEvent:FireClient(player, (slotModel:FindFirstChild("Sell") :: Model):FindFirstChild("GreenPart"))

			if replica.Data.Cash and replica.Data.Cash >= 100 then
				TutorialService:OnAction(player, "EarnCash")
			end

			task.wait(0.75)
			debounce = false
		end
	end)
end

local function startCashGenerationLoop()
	task.spawn(function()
		while task.wait(0.5) do
			for player, plotModel in pairs(playerPlots) do
				local replica = PlayerDataService:GetReplica(player)
				if not replica then
					continue
				end

				local currentRebirths = replica.Data.Rebirths or 0
				local multiplier = 1 + (currentRebirths * 0.5)

				local isAutoCollect = replica.Data.Settings.AutoCollect
				local hasDoubleCashPass = replica.Data.Passes and replica.Data.Passes.DoubleCash

				for slotName, neeDohId in pairs(replica.Data.Plot) do
					if not neeDohId then
						continue
					end

					local neeDohData = NeeDohIndex[neeDohId]
					local baseIncome = neeDohData and (neeDohData.CashPerTick or neeDohData.CashPerSecond) or 0

					if baseIncome > 0 then
						local boostedIncome = baseIncome * multiplier

						local slotsFolder = plotModel:FindFirstChild("Slots")
						local slotModel = slotsFolder and slotsFolder:FindFirstChild(slotName)

						if isAutoCollect then
							local finalIncome = hasDoubleCashPass and (boostedIncome * 2) or boostedIncome
							replica:Set({ "Cash" }, (replica.Data.Cash or 0) + finalIncome)

							replica:Set({ "PlotCash", slotName }, 0)
							if slotModel then
								updateEarningUI(slotModel, 0)
							end
						else
							local currentCash = replica.Data.PlotCash[slotName] or 0
							local newCash = currentCash + boostedIncome

							replica:Set({ "PlotCash", slotName }, newCash)

							if slotModel then
								updateEarningUI(slotModel, newCash)
							end
						end
					end
				end
			end
		end
	end)
end

function PlotService:RequestStealNeeDoh(stealingPlayer: Player, targetUserId: number, slotName: string)
	local targetPlayer = Players:GetPlayerByUserId(targetUserId)
	if not targetPlayer then
		return
	end

	local targetReplica = PlayerDataService:GetReplica(targetPlayer)
	if not targetReplica then
		return
	end

	local neeDohId = targetReplica.Data.Plot[slotName]
	if not neeDohId then
		return
	end

	local neeDohData = NeeDohIndex[neeDohId]
	if not neeDohData then
		return
	end

	local rarity = neeDohData.Rarity or "Common"
	local stealId = Constants.PRODUCT_IDS.STEALING[rarity]
	if not stealId then
		return
	end

	pendingSteals[stealingPlayer.UserId] = {
		targetUserId = targetUserId,
		slotName = slotName,
		neeDohId = neeDohId,
		productId = stealId,
	}

	MarketplaceService:PromptProductPurchase(stealingPlayer, stealId)
end

function PlotService:ProcessReceipt(receiptInfo): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local pendingSteal = pendingSteals[receiptInfo.PlayerId]
	if pendingSteal and pendingSteal.productId == receiptInfo.ProductId then
		local targetPlayer = Players:GetPlayerByUserId(pendingSteal.targetUserId)
		if not targetPlayer then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local targetReplica = PlayerDataService:GetReplica(targetPlayer)
		if not targetReplica or targetReplica.Data.Plot[pendingSteal.slotName] ~= pendingSteal.neeDohId then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end

		local targetPlot = playerPlots[targetPlayer]
		targetReplica:Set({ "Plot", pendingSteal.slotName }, nil)
		if targetPlot then
			clearSlotModel(targetPlot, pendingSteal.slotName)
			updateCashPerTick(targetPlayer)
		end
		PlayerDataService:AddNeeDoh(player, pendingSteal.neeDohId)

		notificationEvent:FireClient(player, "NeeDoh successfully stolen! You are quite a thief.", "Green")
		notificationEvent:FireClient(targetPlayer, "Someone stole one of your NeeDohs!", "Red")
		pendingSteals[receiptInfo.PlayerId] = nil
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	for slotName, requirements in pairs(Constants.SLOT_REQUIREMENTS) do
		if requirements.ProductId == receiptInfo.ProductId then
			PlayerDataService:UnlockSlot(player, slotName)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end

	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function PlotService.Init(): ()
	for _, plotModel in plotsFolder:GetChildren() do
		local slotsFolder = plotModel:FindFirstChild("Slots")
		if not slotsFolder then
			continue
		end

		for _, slotModel in slotsFolder:GetChildren() do
			updateStatsUI(slotModel, nil)

			local displayPart = slotModel:FindFirstChild("DisplayPart")
			local prompt = displayPart and displayPart:FindFirstChildWhichIsA("ProximityPrompt")
			if prompt then
				prompt.Triggered:Connect(function(player)
					onPromptTriggered(player, prompt)
				end)
			end

			setupEarningPart(plotModel, slotModel)
		end
	end

	PlayerAddition:BindPlayer(function(player)
		PlotService:AssignPlot(player)
	end)

	for _, player in Players:GetPlayers() do
		PlotService:AssignPlot(player)
	end

	PlayerDataService.PlayerReplicaAdded:Connect(function(player, replica)
		PlotService:LoadPlotData(player, replica)
	end)

	PlayerAddition:BindPlayerRemoving(function(player)
		PlotService:ReleasePlot(player)
	end)

	PlayerDataService.NeeDohGranted:Connect(function(player)
		local replica = PlayerDataService:GetReplica(player)
		if replica and replica.Data.Settings.AutoEquipBest then
			PlotService:AutoEquipBest(player)
		end
	end)
end

function PlotService.Start(): ()
	startCashGenerationLoop()

	placeNeeDohEvent.OnServerEvent:Connect(function(player, slotName, neeDohId)
		PlotService:PlaceNeeDoh(player, slotName, neeDohId)
	end)

	removeNeeDohEvent.OnServerEvent:Connect(function(player, slotName)
		PlotService:RemoveNeeDoh(player, slotName)
	end)

	plotTeleportEvent.OnServerEvent:Connect(function(player)
		teleportPlayerToPlot(player)
	end)
end

return PlotService
