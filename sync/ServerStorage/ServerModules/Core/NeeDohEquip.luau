--[[                                       
████████╗██╗  ██╗███████╗████████╗ █████╗       ██╗██████╗ 
╚══██╔══╝██║  ██║██╔════╝╚══██╔══╝██╔══██╗     ██╔╝╚════██╗
   ██║   ███████║█████╗     ██║   ███████║    ██╔╝  █████╔╝
   ██║   ██╔══██║██╔══╝     ██║   ██╔══██║    ╚██╗  ╚═══██╗
   ██║   ██║  ██║███████╗   ██║   ██║  ██║     ╚██╗██████╔╝
   ╚═╝   ╚═╝  ╚═╝╚══════╝   ╚═╝   ╚═╝  ╚═╝      ╚═╝╚═════╝ 
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TutorialService = require(ServerStorage.ServerModules.Services.TutorialService)
local Constants = require(ReplicatedStorage.SharedModules.Data.Constants)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)
local NeeDohIndex = require(ReplicatedStorage.SharedModules.Data.NeeDohIndex)
local Types = require(ReplicatedStorage.SharedModules.Data.Types)
local Net = require(ReplicatedStorage.SharedModules.Libraries.Net)

local PlayerDataService = require("../Services/PlayerDataService")

local statsGui = ReplicatedStorage.Assets.Miscellaneous.StatsGui

local squishNeeDohEvent: RemoteEvent = Net:RemoteEvent("SquishNeeDohEvent")
local playSpatialSoundEvent = Net:RemoteEvent("PlaySpatialSoundEvent")

local NeeDohEquip = {}

local function createPhysicalTool(player: Player, neeDohId: string)
    -- Guard against 'nil' firings from ToggleEvents
    if not neeDohId then return end 

    local neeDoh: Types.NeeDoh = NeeDohIndex[neeDohId]
    if not neeDoh then
        return
    end

    local tool = Instance.new("Tool")
    tool.TextureId = neeDoh.PortraitId
    tool.Name = neeDoh.DisplayName
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool:SetAttribute("DisplayName", neeDoh.DisplayName)
    tool:SetAttribute("Rarity", neeDoh.Rarity)
    tool:SetAttribute("CashPerTick", neeDoh.CashPerTick)
    tool:SetAttribute("NeeDohId", neeDohId)

    tool.Grip = CFrame.new(0, -0.75, 0.25)

    local gui: BillboardGui = statsGui:Clone()
    gui.Name = "StatsGui"
    gui.Enabled = true

    local frame: Frame = gui:FindFirstChild("Frame") :: Frame
    local incomeLabel = frame:FindFirstChild("IncomeLabel")
    local nameLabel = frame:FindFirstChild("NameLabel")
    local rarityLabel = frame:FindFirstChild("RarityLabel")

    incomeLabel.Text = Functions.FormatCash(neeDoh.CashPerTick) .. "$/s"
    nameLabel.Text = neeDoh.DisplayName
    rarityLabel.Text = neeDoh.Rarity

    if Constants.RARITY_TAGS[neeDoh.Rarity] then
        rarityLabel:AddTag(Constants.RARITY_TAGS[neeDoh.Rarity])
    end

    gui.Parent = tool

    local prefab = ReplicatedStorage.Assets.NeeDohs:FindFirstChild(neeDoh.ModelName)
    if prefab then
        local prefabClone: BasePart = prefab:Clone()
        prefabClone.Name = "Handle"
        prefabClone.Parent = tool
        prefabClone.Size = Vector3.new(prefabClone.Size.X / 2, prefabClone.Size.Y / 2, prefabClone.Size.Z / 2)

        gui.Parent = prefabClone

        prefabClone.CanCollide = false
        prefabClone.Massless = true

        tool.Equipped:Connect(function()
            gui.Parent = prefabClone
            TutorialService:OnAction(player, "EquipNeeDoh")
        end)

        tool.Activated:Connect(function()
            squishNeeDohEvent:FireAllClients(prefabClone)
            playSpatialSoundEvent:FireAllClients("Squish" .. math.random(1, 4), prefabClone)
        end)
    else
        print("cant find model of: " .. neeDohId)
    end

    -- FIX: Removed yielding WaitForChild and verify data to prevent auto-equip race conditions
    local backpack = player:FindFirstChild("Backpack")
    local replica = PlayerDataService:GetReplica(player)
    local stillInInventory = false

    if replica and replica.Data.Inventory then
        for _, id in replica.Data.Inventory do
            if id == neeDohId then
                stillInInventory = true
                break
            end
        end
    end

    if backpack and stillInInventory then
        tool.Parent = backpack
    else
        -- If auto-equipped instantly (or backpack is missing), trash the tool
        tool:Destroy()
    end
end

local function removePhysicalTool(player: Player, neeDohId: string)
    -- Guard against 'nil'
    if not neeDohId then return end

    local function searchAndDestroy(container: Instance): boolean
        for _, child in container:GetChildren() do
            if child:IsA("Tool") and child:GetAttribute("NeeDohId") == neeDohId then
                child:Destroy()
                return true
            end
        end
        return false
    end

    if player.Character then
        local found = searchAndDestroy(player.Character)
        if found then
            return
        end
    end

    local backpack = player:FindFirstChild("Backpack")
    if backpack then
        searchAndDestroy(backpack)
    end
end

local function giveInventoryTools(player: Player)
    local replica = PlayerDataService:GetReplica(player)
    if not replica then
        warn("No replica.")
        return
    end

    local backpack = player:WaitForChild("Backpack", 5)
    if not backpack then
        warn("Could not find backpack for " .. player.Name)
        return
    end

    backpack:ClearAllChildren()

    for _, neeDohId in replica.Data.Inventory do
        createPhysicalTool(player, neeDohId)
    end
end

function NeeDohEquip.Init(): ()
    PlayerDataService.PlayerReplicaAdded:Connect(function(player: Player)
        if player.Character then
            giveInventoryTools(player)
        end

        player.CharacterAdded:Connect(function(_)
            giveInventoryTools(player)
        end)
    end)
    PlayerDataService.NeeDohGranted:Connect(createPhysicalTool)
    PlayerDataService.NeeDohRemoved:Connect(removePhysicalTool)
end

return NeeDohEquip