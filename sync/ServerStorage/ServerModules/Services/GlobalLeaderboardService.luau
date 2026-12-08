local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local PlayerDataService = require(ServerStorage.ServerModules.Services.PlayerDataService)
local PlayerAddition = require(ReplicatedStorage.SharedModules.Libraries.PlayerAddition)
local Functions = require(ReplicatedStorage.SharedModules.Data.Functions)

local GlobalLeaderboardService = {}

local UPLOAD_INTERVAL = 60
local REFRESH_INTERVAL = 120

local BOARDS_CONFIG = {
	Playtime = "Global_Playtime_V2",
	BoxesOpened = "Global_BoxesOpened_V2",
	Money = "Global_Money_V2",
	RobuxSpent = "Global_RobuxSpent_V2",
}

local nameCache = {}
local leaderboardFolder = nil

local function saveToOrderedDataStore(userId: number, data: any)
	pcall(function()
		DataStoreService:GetOrderedDataStore(BOARDS_CONFIG.Playtime)
			:SetAsync(tostring(userId), math.max(0, math.floor(data.Playtime or 0)))
		DataStoreService:GetOrderedDataStore(BOARDS_CONFIG.BoxesOpened)
			:SetAsync(tostring(userId), math.max(0, math.floor(data.BoxesOpened or 0)))
		DataStoreService:GetOrderedDataStore(BOARDS_CONFIG.Money)
			:SetAsync(tostring(userId), math.max(0, math.floor(data.Cash or 0)))
		DataStoreService:GetOrderedDataStore(BOARDS_CONFIG.RobuxSpent)
			:SetAsync(tostring(userId), math.max(0, math.floor(data.RobuxSpent or 0)))
	end)
end

local function getUsername(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local success, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if success and name then
		nameCache[userId] = name
		return name
	end
	return "Unknown Player"
end

local function updateTopTimeBoard(leaderboardData)
	local topTimeModel = workspace:FindFirstChild("Map"):FindFirstChild("NormalLB"):FindFirstChild("TopTime")
	if not topTimeModel then
		return
	end

	local listPart = topTimeModel:FindFirstChild("ListPart")
	if not listPart then
		return
	end

	local surfaceGui = listPart:FindFirstChild("SurfaceGui")
	if not surfaceGui then
		return
	end

	local scrollingFrame = surfaceGui:FindFirstChild("ScrollingFrame")
	if not scrollingFrame then
		return
	end

	local template = scrollingFrame:FindFirstChild("Template")
	if not template then
		return
	end

	for _, child in scrollingFrame:GetChildren() do
		if child:IsA("Frame") and child ~= template then
			child:Destroy()
		end
	end

	for _, entry in leaderboardData do
		local newEntry = template:Clone()
		newEntry.Visible = true
		newEntry.Name = "Rank_" .. tostring(entry.Rank)

		local playerPortrait = newEntry:FindFirstChild("ImageLabel")
		local playerNameLabel = newEntry:FindFirstChild("PlayerName")
		local rankLabel = newEntry:FindFirstChild("Rank")
		local valueLabel = newEntry:FindFirstChild("Value")

		if playerNameLabel then
			playerNameLabel.Text = entry.Username
		end

		if rankLabel then
			rankLabel.Text = "#" .. tostring(entry.Rank)
		end

		if valueLabel then
			valueLabel.Text = Functions.FormatTimeWithDay(entry.Value)
		end

		if playerPortrait then
			playerPortrait.Image =
				Players:GetUserThumbnailAsync(entry.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size60x60)
		end

		newEntry.Visible = true
		newEntry.Parent = scrollingFrame
	end
end

local function updateTopRollsBoard(leaderboardData)
	local topRollsModel = workspace:FindFirstChild("Map"):FindFirstChild("NormalLB"):FindFirstChild("TopRolls")
	if not topRollsModel then
		return
	end

	local listPart = topRollsModel:FindFirstChild("ListPart")
	if not listPart then
		return
	end

	local surfaceGui = listPart:FindFirstChild("SurfaceGui")
	if not surfaceGui then
		return
	end

	local scrollingFrame = surfaceGui:FindFirstChild("ScrollingFrame")
	if not scrollingFrame then
		return
	end

	local template = scrollingFrame:FindFirstChild("Template")
	if not template then
		return
	end


	for _, child in scrollingFrame:GetChildren() do
		if child:IsA("Frame") and child ~= template then
			child:Destroy()
		end
	end

	for _, entry in leaderboardData do
		local newEntry = template:Clone()
		newEntry.Visible = true
		newEntry.Name = "Rank_" .. tostring(entry.Rank)

		local playerPortrait = newEntry:FindFirstChild("ImageLabel")
		local playerNameLabel = newEntry:FindFirstChild("PlayerName")
		local rankLabel = newEntry:FindFirstChild("Rank")
		local valueLabel = newEntry:FindFirstChild("Value")

		if playerNameLabel then
			playerNameLabel.Text = entry.Username
		end

		if rankLabel then
			rankLabel.Text = "#" .. tostring(entry.Rank)
		end

		if valueLabel then
			valueLabel.Text = tostring(entry.Value)
		end

		if playerPortrait then
			playerPortrait.Image =
				Players:GetUserThumbnailAsync(entry.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size60x60)
		end

		newEntry.Visible = true
		newEntry.Parent = scrollingFrame
	end
end

local function updateTopMoneyBoard(leaderboardData)
	local topMoneyModel = workspace:FindFirstChild("Map"):FindFirstChild("NormalLB"):FindFirstChild("TopMoney")
	if not topMoneyModel then
		return
	end

	local listPart = topMoneyModel:FindFirstChild("ListPart")
	if not listPart then
		return
	end

	local surfaceGui = listPart:FindFirstChild("SurfaceGui")
	if not surfaceGui then
		return
	end

	local scrollingFrame = surfaceGui:FindFirstChild("ScrollingFrame")
	if not scrollingFrame then
		return
	end

	local template = scrollingFrame:FindFirstChild("Template")
	if not template then
		return
	end


	for _, child in scrollingFrame:GetChildren() do
		if child:IsA("Frame") and child ~= template then
			child:Destroy()
		end
	end

	for _, entry in leaderboardData do
		local newEntry = template:Clone()
		newEntry.Visible = true
		newEntry.Name = "Rank_" .. tostring(entry.Rank)

		local playerPortrait = newEntry:FindFirstChild("ImageLabel")
		local playerNameLabel = newEntry:FindFirstChild("PlayerName")
		local rankLabel = newEntry:FindFirstChild("Rank")
		local valueLabel = newEntry:FindFirstChild("Value")

		if playerNameLabel then
			playerNameLabel.Text = entry.Username
		end

		if rankLabel then
			rankLabel.Text = "#" .. tostring(entry.Rank)
		end

		if valueLabel then
			valueLabel.Text = "$" .. Functions.FormatCash(entry.Value)
		end

		if playerPortrait then
			playerPortrait.Image =
				Players:GetUserThumbnailAsync(entry.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size60x60)
		end

		newEntry.Visible = true
		newEntry.Parent = scrollingFrame
	end
end

local function updateTopRobuxSpentBoard(leaderboardData)
	local topRobuxSpentModel =
		workspace:FindFirstChild("Map"):FindFirstChild("NormalLB"):FindFirstChild("TopRobuxSpent")
	if not topRobuxSpentModel then
		return
	end

	local listPart = topRobuxSpentModel:FindFirstChild("ListPart")
	if not listPart then
		return
	end

	local surfaceGui = listPart:FindFirstChild("SurfaceGui")
	if not surfaceGui then
		return
	end

	local scrollingFrame = surfaceGui:FindFirstChild("ScrollingFrame")
	if not scrollingFrame then
		return
	end

	local template = scrollingFrame:FindFirstChild("Template")
	if not template then
		return
	end


	for _, child in scrollingFrame:GetChildren() do
		if child:IsA("Frame") and child ~= template then
			child:Destroy()
		end
	end

	for _, entry in leaderboardData do
		local newEntry = template:Clone()
		newEntry.Visible = true
		newEntry.Name = "Rank_" .. tostring(entry.Rank)

		local playerPortrait = newEntry:FindFirstChild("ImageLabel")
		local playerNameLabel = newEntry:FindFirstChild("PlayerName")
		local rankLabel = newEntry:FindFirstChild("Rank")
		local valueLabel = newEntry:FindFirstChild("Value")

		if playerNameLabel then
			playerNameLabel.Text = entry.Username
		end

		if rankLabel then
			rankLabel.Text = "#" .. tostring(entry.Rank)
		end

		if valueLabel then
			valueLabel.Text = "" .. tostring(entry.Value)
		end

		if playerPortrait then
			playerPortrait.Image =
				Players:GetUserThumbnailAsync(entry.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size60x60)
		end

		newEntry.Visible = true
		newEntry.Parent = scrollingFrame
	end
end

local function refreshGlobalLeaderboardData()
	for boardType, storeName in pairs(BOARDS_CONFIG) do
		local store = DataStoreService:GetOrderedDataStore(storeName)
		local success, pages = pcall(function()
			return store:GetSortedAsync(false, 50)
		end)

		if success and pages then
			local currentPage = pages:GetCurrentPage()
			local leaderboardList = {}

			for rank, entry in currentPage do
				table.insert(leaderboardList, {
					Rank = rank,
					Username = getUsername(tonumber(entry.key) :: number),
					Value = entry.value,
					UserId = tonumber(entry.key) :: number,
				})
			end

			if boardType == "Playtime" then
				updateTopTimeBoard(leaderboardList)
			elseif boardType == "BoxesOpened" then
				updateTopRollsBoard(leaderboardList)
			elseif boardType == "Money" then
				updateTopMoneyBoard(leaderboardList)
			elseif boardType == "RobuxSpent" then
				updateTopRobuxSpentBoard(leaderboardList)
			end

			leaderboardFolder:SetAttribute(boardType, HttpService:JSONEncode(leaderboardList))
		end
	end
end

function GlobalLeaderboardService.Init()
	leaderboardFolder = ReplicatedStorage:FindFirstChild("GlobalLeaderboards")
	if not leaderboardFolder then
		leaderboardFolder = Instance.new("Folder")
		leaderboardFolder.Name = "GlobalLeaderboards"
		leaderboardFolder.Parent = ReplicatedStorage
	end

	PlayerAddition:BindPlayerRemoving(function(player: Player)
		local replica = PlayerDataService:GetReplica(player)
		if replica then
			saveToOrderedDataStore(player.UserId, replica.Data)
		end
	end)
end

function GlobalLeaderboardService.Start()
	task.spawn(function()
		local lastLeaderboardRefresh = 0

		while true do
			task.wait(UPLOAD_INTERVAL)

			for _, player in Players:GetPlayers() do
				local replica = PlayerDataService:GetReplica(player)
				if replica then
					saveToOrderedDataStore(player.UserId, replica.Data)
				end
			end

			if os.clock() - lastLeaderboardRefresh >= REFRESH_INTERVAL then
				lastLeaderboardRefresh = os.clock()
				refreshGlobalLeaderboardData()
			end
		end
	end)
end

return GlobalLeaderboardService
