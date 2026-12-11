-- Lưu cài đặt người chơi bằng DataStore (độ khó, Auto Difficulty).
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ServerStorage:WaitForChild("DungeonConfig"))
local store = DataStoreService:GetDataStore("PlayerSettings_v1")

-- Cài đặt nào được lưu và kiểu dữ liệu của nó
local SAVED = {
	Difficulty = "string",
	AutoDifficulty = "boolean",
}

local AUTOSAVE_INTERVAL = 120
local loaded = {} -- [player] = true khi đã tải xong

local function withRetry(fn, tries)
	for i = 1, tries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn("DataStore lỗi:", result)
		task.wait(i)
	end
	return false
end

local function load(player)
	-- Chờ PlayerStats tạo xong giá trị mặc định
	repeat task.wait() until player:GetAttribute("Difficulty") ~= nil or not player.Parent
	if not player.Parent then return end

	local ok, data = withRetry(function()
		return store:GetAsync("Player_" .. player.UserId)
	end, 3)

	if ok and typeof(data) == "table" then
		for name, kind in pairs(SAVED) do
			local value = data[name]
			if typeof(value) == kind then
				-- Độ khó phải còn tồn tại trong Config
				if name ~= "Difficulty" or Config[value] then
					player:SetAttribute(name, value)
				end
			end
		end
	end

	-- Chỉ cho phép lưu khi tải thành công, để lỗi mạng không ghi đè dữ liệu cũ
	if ok then
		loaded[player] = true
	end
end

local function save(player)
	if not loaded[player] then return end

	local data = {}
	for name in pairs(SAVED) do
		data[name] = player:GetAttribute(name)
	end

	withRetry(function()
		store:SetAsync("Player_" .. player.UserId, data)
	end, 3)
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(load, player)
end)

-- Người chơi đã có mặt trước khi script chạy (khi test trong Studio)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(load, player)
end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	loaded[player] = nil
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(save, player)
	end
	task.wait(3)
end)

-- Tự lưu định kỳ
task.spawn(function()
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for _, player in ipairs(Players:GetPlayers()) do
			task.spawn(save, player)
		end
	end
end)
