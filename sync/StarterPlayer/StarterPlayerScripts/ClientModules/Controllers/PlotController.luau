local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local CurrencyEffectController = require(script.Parent.CurrencyEffectController)
local SoundController = require(script.Parent.SoundController)
local TutorialController = require(script.Parent.TutorialController)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)
local PlayerAddition = require(ReplicatedStorage.SharedModules.Libraries.PlayerAddition)
local ReplicaClient = require(ReplicatedStorage.SharedModules.Libraries.ReplicaClient)

local DEFAULT_COLOR = Color3.fromRGB(122, 255, 61)
local HIGHLIGHT_COLOR = Color3.fromRGB(217, 255, 199)
local SPECIAL_COLOR = Color3.fromRGB(255, 0, 191)
local SPECIAL_HIGHLIGHT_COLOR = Color3.fromRGB(255, 132, 222)

local plotTeleportEvent = Net:RemoteEvent("PlotTeleportEvent")
local claimCashEvent = Net:RemoteEvent("ClaimCashEvent")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local lockTemplate = ReplicatedStorage.Assets.Miscellaneous.Placeholder
local plotButton: TextButton =
	playerGui:WaitForChild("MainUI"):WaitForChild("TopButtons"):WaitForChild("Plot"):WaitForChild("Plot")
local plotsFolder = workspace:WaitForChild("Plots")

local playerReplica = nil
local visualLockStates = {}

local autoEquipBestConnection = nil
local autoCollectConnection = nil

local PlotController = {}

local function tweenModelScale(model: Model, targetScale: number, isTweenIn: boolean?)
	local tweenInfo = nil
	if isTweenIn then
		tweenInfo = TweenInfo.new(1, Enum.EasingStyle.Elastic)
	else
		tweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	end

	local scaleProxy = Instance.new("NumberValue")
	scaleProxy.Value = model:GetScale()
	local connection = scaleProxy.Changed:Connect(function(newScale)
		if model:IsA("Model") then
			model:ScaleTo(newScale)
		elseif model:IsA("BasePart") then
			model.Size = model:GetAttribute("BaseSize") * newScale
		end
	end)

	local tween = TweenService:Create(scaleProxy, tweenInfo, { Value = targetScale })
	tween:Play()
	tween.Completed:Connect(function()
		connection:Disconnect()
		scaleProxy:Destroy()
	end)
end

local function refreshPlotVisuals(isMinorUpdate: boolean?)
	if not playerReplica then
		return
	end

	local character = localPlayer.Character
	local isHoldingNeeDoh = character and character:FindFirstChildWhichIsA("Tool") ~= nil or false
	local isAutoEquipEnabled = playerReplica.Data.Settings.AutoEquipBest or false
	local ownsAutoCollect = playerReplica.Data.Passes.AutoCollect == true
	local ownsAutoEquipBest = playerReplica.Data.Passes.AutoEquipBest == true

	for _, plotModel in plotsFolder:GetChildren() do
		local isMyPlot = (plotModel:GetAttribute("OwnerId") == localPlayer.UserId)
		local slotsFolder = plotModel:FindFirstChild("Slots")
		local teleportModel = plotModel:FindFirstChild("Teleport")
		local autoEquipBestModel = plotModel:FindFirstChild("AutoEquipBest")
		local autoCollectModel = plotModel:FindFirstChild("AutoCollect")

		if not slotsFolder then
			continue
		end

		if isMyPlot then
			for _, part in teleportModel:GetChildren() do
				if not part:IsA("BasePart") then
					continue
				end
				part.Transparency = 0
			end

			if autoCollectConnection then
				autoCollectConnection:Disconnect()
				autoCollectConnection = nil
			end

			if autoEquipBestConnection then
				autoEquipBestConnection:Disconnect()
				autoEquipBestConnection = nil
			end

			if not ownsAutoEquipBest then
				for _, v in autoEquipBestModel:GetDescendants() do
					if v:IsA("BasePart") then
						v.Transparency = 0
						v.CanCollide = true
						if v.Name == "TouchPart" then
							local originalPosition = v:GetAttribute("OriginalPosition")
							if not originalPosition then
								originalPosition = v.Position
								v:SetAttribute("OriginalPosition", originalPosition)
							else
								v.Position = originalPosition
							end

							local pressedPosition = originalPosition - Vector3.new(0, 0.3, 0)

							local bounceTweenInfo =
								TweenInfo.new(0.75, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
							local colorTweenInfo = TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

							local tweenDownPos = TweenService:Create(v, bounceTweenInfo, { Position = pressedPosition })
							local tweenDownColor = TweenService:Create(v, colorTweenInfo, { Color = SPECIAL_COLOR })
							local tweenUpPos = TweenService:Create(v, bounceTweenInfo, { Position = originalPosition })

							local isBouncing = false

							autoEquipBestConnection = v.Touched:Connect(function(hit: any)
								if Players:GetPlayerFromCharacter(hit.Parent) == localPlayer then
									if isBouncing then
										return
									end
									isBouncing = true
									
									SoundController:PlaySound("ButtonPress")

									v.Color = SPECIAL_HIGHLIGHT_COLOR
									tweenDownPos:Play()
									tweenDownColor:Play()

									task.delay(1, function()
										tweenUpPos:Play()
										task.delay(1, function()
											isBouncing = false
										end)
									end)

									MarketplaceService:PromptProductPurchase(
										localPlayer,
										Constants.PRODUCT_IDS.PASSES.AutoEquipBest
									)
								end
							end)
						end
					elseif v:IsA("BillboardGui") or v:IsA("ParticleEmitter") then
						v.Enabled = true
					end
				end
			else
				for _, v in autoEquipBestModel:GetDescendants() do
					if v:IsA("BasePart") then
						v.Transparency = 1
						v.CanCollide = false
						if v.Name == "TouchPart" then
							local originalPosition = v:GetAttribute("OriginalPosition")
							if originalPosition then
								v.Position = originalPosition
							end
						end
					elseif v:IsA("BillboardGui") or v:IsA("ParticleEmitter") then
						v.Enabled = false
					end
				end
			end

			if not ownsAutoCollect then
				for _, v in autoCollectModel:GetDescendants() do
					if v:IsA("BasePart") then
						v.Transparency = 0
						v.CanCollide = true
						if v.Name == "TouchPart" then
							local originalPosition = v:GetAttribute("OriginalPosition")
							if not originalPosition then
								originalPosition = v.Position
								v:SetAttribute("OriginalPosition", originalPosition)
							else
								v.Position = originalPosition
							end

							local pressedPosition = originalPosition - Vector3.new(0, 0.3, 0)

							local bounceTweenInfo =
								TweenInfo.new(0.75, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
							local colorTweenInfo = TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

							local tweenDownPos = TweenService:Create(v, bounceTweenInfo, { Position = pressedPosition })
							local tweenDownColor = TweenService:Create(v, colorTweenInfo, { Color = SPECIAL_COLOR })
							local tweenUpPos = TweenService:Create(v, bounceTweenInfo, { Position = originalPosition })

							local isBouncing = false

							autoEquipBestConnection = v.Touched:Connect(function(hit: any)
								if Players:GetPlayerFromCharacter(hit.Parent) == localPlayer then
									if isBouncing then
										return
									end
									isBouncing = true
									
									SoundController:PlaySound("ButtonPress")
									v.Color = SPECIAL_HIGHLIGHT_COLOR
									tweenDownPos:Play()
									tweenDownColor:Play()

									task.delay(1, function()
										tweenUpPos:Play()
										task.delay(1, function()
											isBouncing = false
										end)
									end)

									MarketplaceService:PromptProductPurchase(
										localPlayer,
										Constants.PRODUCT_IDS.PASSES.AutoCollect
									)
								end
							end)
						end
					elseif v:IsA("BillboardGui") or v:IsA("ParticleEmitter") then
						v.Enabled = true
					end
				end
			else
				for _, v in autoCollectModel:GetDescendants() do
					if v:IsA("BasePart") then
						v.Transparency = 1
						v.CanCollide = false
						if v.Name == "TouchPart" then
							local originalPosition = v:GetAttribute("OriginalPosition")
							if originalPosition then
								v.Position = originalPosition
							end
						end
					elseif v:IsA("BillboardGui") or v:IsA("ParticleEmitter") then
						v.Enabled = false
					end
				end
			end

			local gui: BillboardGui = teleportModel:FindFirstChild("IndicatorGui")
			gui.Enabled = true
		end

		for _, slotModel in slotsFolder:GetChildren() do
			local displayPart = slotModel:FindFirstChild("DisplayPart")
			local prompt = displayPart and displayPart:FindFirstChildWhichIsA("ProximityPrompt")

			if not prompt then
				continue
			end

			local slotName = slotModel.Name

			if not isMyPlot then
				local hasNeeDoh = (slotModel:FindFirstChild("DisplayedNeeDoh") ~= nil)
				prompt.Enabled = hasNeeDoh
				if hasNeeDoh then
					prompt.ActionText = "Steal"
					prompt.ObjectText = slotModel:FindFirstChild("DisplayedNeeDoh"):FindFirstChildWhichIsA("BasePart").Name
						or "NeeDoh"
				end
				continue
			end

			local reqs = Constants.SLOT_REQUIREMENTS and Constants.SLOT_REQUIREMENTS[slotName]
			local isUnlocked = true

			if reqs then
				local boughtWithRobux = playerReplica.Data.UnlockedSlots and playerReplica.Data.UnlockedSlots[slotName]
				local meetsRebirths = reqs.Rebirths and (playerReplica.Data.Rebirths or 0) >= reqs.Rebirths
				if not (boughtWithRobux or meetsRebirths) then
					isUnlocked = false
				end
			end

			local stateKey = plotModel.Name .. "_" .. slotName

			if not isUnlocked then
				if not isMinorUpdate then
					if not visualLockStates[stateKey] then
						if lockTemplate then
							local newLock = lockTemplate:Clone()
							newLock.Name = "ClientLockedModel"
							newLock:PivotTo(displayPart.CFrame)
							newLock.Parent = slotModel
							visualLockStates[stateKey] = newLock
							newLock:ScaleTo(0.001)
							tweenModelScale(newLock, 1, true)
						end
					end
				end

				prompt.Enabled = true
				prompt.ObjectText = reqs.Rebirths and (reqs.Rebirths .. " Rebirth(s) Required") or "Locked Slot"
				prompt.ActionText = reqs.RobuxCost and ("Unlock for " .. reqs.RobuxCost .. " Robux") or "Locked"
			else
				if not isMinorUpdate then
					local existingLock = visualLockStates[stateKey]
					if existingLock then
						visualLockStates[stateKey] = nil
						tweenModelScale(existingLock, 0.001)
						task.delay(0.4, function()
							if existingLock then
								existingLock:Destroy()
							end
						end)
					end
				end

				prompt.ObjectText = "Slot"

				if isAutoEquipEnabled then
					prompt.Enabled = false
				else
					local hasNeeDoh = (slotModel:FindFirstChild("DisplayedNeeDoh") ~= nil)

					if hasNeeDoh then
						prompt.Enabled = true
						prompt.ActionText = "Remove"
						prompt.ObjectText = slotModel
							:FindFirstChild("DisplayedNeeDoh")
							:FindFirstChildWhichIsA("BasePart").Name or "NeeDoh"
					else
						prompt.Enabled = isHoldingNeeDoh
						prompt.ActionText = "Place"
						prompt.ObjectText = ""
					end
				end
			end
		end
	end
end

local function onCharacterAdded(character)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			refreshPlotVisuals(true)
		end
	end)
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			refreshPlotVisuals(true)
		end
	end)
end

local function onNewReplica(replica: ReplicaClient.Replica): ()
	if replica.Tags.UserId ~= localPlayer.UserId then
		return
	end

	playerReplica = replica

	replica:OnChange(function(action: string, path: { string | number }, newValue: any, oldValue: any?)
		if
			path[1] == "UnlockedSlots"
			or path[1] == "Rebirths"
			or path[1] == "Plot"
			or (path[1] == "Settings" and path[2] == "AutoEquipBest")
			or (path[1] == "Passes")
		then
			refreshPlotVisuals()
		end
	end)

	refreshPlotVisuals()
end

function PlotController.Init(): ()
	ReplicaClient.OnNew(Constants.PLAYER_DATA_TOKEN, onNewReplica)

	for _, plot in plotsFolder:GetChildren() do
		plot:GetAttributeChangedSignal("OwnerId"):Connect(refreshPlotVisuals)
	end
	plotsFolder.DescendantAdded:Connect(function(descendant)
		if descendant.Name == "DisplayedNeeDoh" then
			task.defer(function()
				refreshPlotVisuals(true)
			end)
		end
	end)

	plotsFolder.DescendantRemoving:Connect(function(descendant)
		if descendant.Name == "DisplayedNeeDoh" then
			refreshPlotVisuals(true)
		end
	end)

	plotButton.Activated:Connect(function()
		plotTeleportEvent:FireServer()
	end)

	claimCashEvent.OnClientEvent:Connect(function(basePart: BasePart?)
		CurrencyEffectController:Spawn("Cash", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0, 1), math.random(5, 10))
		SoundController:PlaySound("MoneySFX2", nil, true)
		if not basePart then
			return
		end
		basePart.Color = HIGHLIGHT_COLOR
		TweenService:Create(basePart, TweenInfo.new(1, Enum.EasingStyle.Cubic), { Color = DEFAULT_COLOR }):Play()
	end)

	if localPlayer.Character then
		onCharacterAdded(localPlayer.Character)
	end
	localPlayer.CharacterAdded:Connect(onCharacterAdded)

	refreshPlotVisuals()
end

return PlotController
