local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EasyVisuals = require(ReplicatedStorage.SharedModules.Libraries.EasyVisuals)

local TextEffectsManager = {}
local activeEffects = setmetatable({}, { __mode = "k" })

local TAG_CONFIGURATIONS = {
	["Income"] = {
		ConstructorType = "Default",
		PresetName = "IncomeShine",
		CustomColor = Color3.fromRGB(60, 255, 0),
		Speed = 1,
		Size = 1,
		ResumesOnVisible = true,
	},
	["RedShine"] = {
		ConstructorType = "Default",
		PresetName = "RedShine",
		CustomColor = Color3.fromRGB(255, 0, 0),
		Speed = 1,
		Size = 1,
		ResumesOnVisible = true,
	},

	["TextDropShadow"] = {
		ConstructorType = "Dropshadow",
	},
	["Uncommon"] = {
		ConstructorType = "Default",
		PresetName = "Shine",
		CustomColor = Color3.fromRGB(138, 138, 138),
		Speed = 1,
		Size = 1,
		ResumesOnVisible = true,
	},
	["Rare"] = {
		ConstructorType = "Default",
		PresetName = "Shine",
		CustomColor = Color3.fromRGB(105, 195, 255),
		Speed = 1,
		Size = 1,
		ResumesOnVisible = true,
	},
	["Epic"] = {
		ConstructorType = "Default",
		PresetName = "Shine",
		CustomColor = Color3.fromRGB(89, 0, 255),
		Speed = 1,
		Size = 1,
		ResumesOnVisible = true,
	},
	["Legendary"] = {
		ConstructorType = "Default",
		PresetName = "Gold",
		Speed = 0.5,
		Size = 10,
		ResumesOnVisible = true,
	},
	["Mythic"] = {
		ConstructorType = "Default",
		PresetName = "Rainbow",
		Speed = 0.5,
		Size = 2,
		ResumesOnVisible = true,
	},
	["Rainbow"] = {
		ConstructorType = "Default",
		PresetName = "Rainbow",
		Speed = 0.5,
		Size = 2,
		ResumesOnVisible = true,
	},

	["RedStroke"] = {
		ConstructorType = "Default",
		PresetName = "RedStroke",
		Speed = 0.5,
		Size = 3,
		ResumesOnVisible = true,
	},
	["Red"] = {
		ConstructorType = "Default",
		PresetName = "Red",
		Speed = 0.5,
		ResumesOnVisible = true,
	},

	["Zebra"] = {
		ConstructorType = "Default",
		PresetName = "Zebra",
		Speed = 0.5,
		Size = 2,
		ResumesOnVisible = true,
	},
}

local function getConstructor(constructorType: string)
	if constructorType == "Gradient" then
		return EasyVisuals.Gradient.new or EasyVisuals.Gradient
	elseif constructorType == "Stroke" then
		return EasyVisuals.Stroke.new or EasyVisuals.Stroke
	elseif constructorType == "Dropshadow" then
		return EasyVisuals.Dropshadow.new or EasyVisuals.Dropshadow
	else
		return EasyVisuals.new
	end
end

local function applyTagEffect(instance: Instance, tag: string, config: any)
	if not instance:IsA("GuiObject") then
		return
	end

	if not activeEffects[instance] then
		activeEffects[instance] = {}
	end

	if activeEffects[instance][tag] then
		return
	end

	local constructor = getConstructor(config.ConstructorType)
	local effectInstance

	if config.ConstructorType == "Gradient" or config.ConstructorType == "Dropshadow" then
		effectInstance = constructor(instance, config.CustomColor, config.CustomTransparency)
	elseif config.ConstructorType == "Stroke" then
		effectInstance = constructor(instance, config.Size, config.CustomColor, config.CustomTransparency)
	else
		effectInstance = constructor(
			instance,
			config.PresetName,
			config.Speed,
			config.Size,
			config.SaveObjects,
			config.CustomColor,
			config.CustomTransparency,
			config.ResumesOnVisible
		)
	end

	activeEffects[instance][tag] = effectInstance
end

local function removeTagEffect(instance: Instance, tag: string)
	if not activeEffects[instance] then
		return
	end

	local effectInstance = activeEffects[instance][tag]
	if effectInstance then
		effectInstance:Destroy()

		activeEffects[instance][tag] = nil
	end

	if next(activeEffects[instance]) == nil then
		activeEffects[instance] = nil
	end
end

function TextEffectsManager.Init()
	for tag, config in pairs(TAG_CONFIGURATIONS) do
		for _, instance in CollectionService:GetTagged(tag) do
			task.spawn(applyTagEffect, instance, tag, config)
		end

		CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance)
			applyTagEffect(instance, tag, config)
		end)

		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
			removeTagEffect(instance, tag)
		end)
	end
end

return TextEffectsManager
