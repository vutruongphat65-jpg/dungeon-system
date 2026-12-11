-- Tạo chỉ số người chơi và các RemoteEvent dùng chung.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ServerStorage:WaitForChild("DungeonConfig"))

local function makeRemote(name)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = ReplicatedStorage
	return remote
end

local toggleRemote = makeRemote("AutoToggle")
makeRemote("DungeonNotify")
local difficultyRemote = makeRemote("SelectDifficulty")

local AUTO_NAMES = {
	AutoStart = true,
	AutoSkill = true,
	AutoCharge = true,
	AutoForm = true,
	AutoKill = true,
	AutoReplay = true,
	AutoDifficulty = true,
}

-- Chỉ chấp nhận đúng các công tắc hợp lệ, đúng kiểu dữ liệu
toggleRemote.OnServerEvent:Connect(function(player, name, enabled)
	if typeof(name) ~= "string" or not AUTO_NAMES[name] then return end
	if typeof(enabled) ~= "boolean" then return end
	player:SetAttribute(name, enabled)
end)

difficultyRemote.OnServerEvent:Connect(function(player, name)
	if typeof(name) == "string" and Config[name] then
		player:SetAttribute("Difficulty", name)
	end
end)

Players.PlayerAdded:Connect(function(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	stats.Parent = player

	local power = Instance.new("IntValue")
	power.Name = "PowerLevel"
	power.Value = 100
	power.Parent = stats

	local zeni = Instance.new("IntValue")
	zeni.Name = "Zeni"
	zeni.Value = 0
	zeni.Parent = stats

	local ki = Instance.new("NumberValue")
	ki.Name = "Ki"
	ki.Value = 100
	ki.Parent = player

	local maxKi = Instance.new("NumberValue")
	maxKi.Name = "MaxKi"
	maxKi.Value = 100
	maxKi.Parent = player

	player:SetAttribute("Form", "Base")
	player:SetAttribute("Difficulty", "Easy")
	for name in pairs(AUTO_NAMES) do
		player:SetAttribute(name, false)
	end
end)
