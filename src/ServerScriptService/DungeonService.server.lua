-- Quản lý hàng chờ, các đợt quái, phần thưởng, Auto Start / Auto Replay / chọn độ khó.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ServerStorage:WaitForChild("DungeonConfig"))
local EnemyTemplates = ServerStorage:WaitForChild("DungeonEnemies")
local notify = ReplicatedStorage:WaitForChild("DungeonNotify")

local Arena = workspace:WaitForChild("DungeonArena")
local PlayerSpawn = Arena:WaitForChild("PlayerSpawn")
local EnemySpawns = Arena:WaitForChild("EnemySpawns"):GetChildren()
local ActiveEnemies = workspace:WaitForChild("ActiveEnemies")
local LobbySpawn = workspace:WaitForChild("LobbySpawn")

local DEFAULT_DIFFICULTY = "Easy"
local COUNTDOWN = 5
local MAX_PLAYERS = 4

local running = false
local queue = {}
local inRun = {}
local countdownId = 0

local function teleport(player, part)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		root.CFrame = part.CFrame + Vector3.new(0, 4, 0)
	end
end

local function tell(players, text)
	for _, p in ipairs(players) do
		notify:FireClient(p, text)
	end
end

local function countAlive(players)
	local n = 0
	for _, p in ipairs(players) do
		local hum = p.Parent and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then n += 1 end
	end
	return n
end

local function pickDifficulty(players)
	-- PowerLevel thấp nhất trong nhóm
	local minPower = math.huge
	for _, p in ipairs(players) do
		local stats = p:FindFirstChild("leaderstats")
		local power = stats and stats:FindFirstChild("PowerLevel")
		minPower = math.min(minPower, power and power.Value or 0)
	end

	-- Nếu mọi người đều bật Auto Difficulty: tự chọn mức cao nhất đủ sức
	local allAuto = true
	for _, p in ipairs(players) do
		if not p:GetAttribute("AutoDifficulty") then
			allAuto = false
			break
		end
	end

	if allAuto then
		local bestName, bestLevel = DEFAULT_DIFFICULTY, -1
		for name, cfg in pairs(Config) do
			if minPower >= cfg.MinPower and cfg.Level > bestLevel then
				bestName, bestLevel = name, cfg.Level
			end
		end
		return bestName
	end

	-- Ngược lại: theo lựa chọn của chủ nhóm (người vào hàng chờ đầu tiên)
	local chosen = players[1]:GetAttribute("Difficulty")
	local cfg = Config[chosen]
	if cfg and minPower >= cfg.MinPower then
		return chosen
	end
	return DEFAULT_DIFFICULTY
end

local function startAI(enemy, damage, players)
	local hum = enemy:FindFirstChildOfClass("Humanoid")
	local root = enemy:FindFirstChild("HumanoidRootPart")
	local lastHit = 0

	task.spawn(function()
		while hum.Health > 0 and enemy.Parent do
			local nearest, nearestDist = nil, math.huge
			for _, p in ipairs(players) do
				local c = p.Character
				local r = c and c:FindFirstChild("HumanoidRootPart")
				local h = c and c:FindFirstChildOfClass("Humanoid")
				if r and h and h.Health > 0 then
					local d = (r.Position - root.Position).Magnitude
					if d < nearestDist then
						nearest, nearestDist = c, d
					end
				end
			end

			if nearest then
				hum:MoveTo(nearest.HumanoidRootPart.Position)
				if nearestDist < 6 and os.clock() - lastHit > 1.5 then
					lastHit = os.clock()
					nearest.Humanoid:TakeDamage(damage)
				end
			end
			task.wait(0.2)
		end
	end)
end

local function spawnEnemy(name, cfg, players)
	local template = EnemyTemplates:FindFirstChild(name)
	if not template then
		warn("Không tìm thấy quái: " .. name)
		return nil
	end

	local enemy = template:Clone()
	local hum = enemy:FindFirstChildOfClass("Humanoid")
	hum.MaxHealth = hum.MaxHealth * cfg.HealthScale
	hum.Health = hum.MaxHealth

	local spawnPart = EnemySpawns[math.random(#EnemySpawns)]
	enemy:PivotTo(spawnPart.CFrame + Vector3.new(0, 4, 0))
	enemy.Parent = ActiveEnemies

	startAI(enemy, 10 * cfg.DamageScale, players)
	return hum
end

local function runDungeon(players)
	running = true
	local success = true

	local cfg = Config[pickDifficulty(players)]

	ActiveEnemies:ClearAllChildren()
	for _, p in ipairs(players) do
		inRun[p] = true
		teleport(p, PlayerSpawn)
	end

	tell(players, "Độ khó: " .. cfg.DisplayName)
	task.wait(2)

	for i, wave in ipairs(cfg.Waves) do
		tell(players, ("Đợt %d/%d"):format(i, #cfg.Waves))
		task.wait(2)

		local remaining = wave.Count
		for _ = 1, wave.Count do
			local hum = spawnEnemy(wave.Enemy, cfg, players)
			if hum then
				hum.Died:Once(function()
					remaining -= 1
				end)
			else
				remaining -= 1
			end
		end

		while remaining > 0 and countAlive(players) > 0 do
			task.wait(0.5)
		end

		if countAlive(players) <= 0 then
			success = false
			break
		end
	end

	if success then
		tell(players, "HOÀN THÀNH DUNGEON!")
		for _, p in ipairs(players) do
			local stats = p:FindFirstChild("leaderstats")
			if stats then
				local power = stats:FindFirstChild("PowerLevel")
				local zeni = stats:FindFirstChild("Zeni")
				if power then power.Value += cfg.Reward.Power end
				if zeni then zeni.Value += cfg.Reward.Zeni end
			end
		end
	else
		tell(players, "THẤT BẠI...")
	end

	task.wait(5)
	ActiveEnemies:ClearAllChildren()

	for _, p in ipairs(players) do
		inRun[p] = nil
		if p.Parent then
			local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				teleport(p, LobbySpawn)
			end
			-- AUTO REPLAY: đánh dấu để vòng lặp bên dưới đưa vào hàng chờ lại
			if p:GetAttribute("AutoReplay") then
				p:SetAttribute("ReplayPending", true)
			end
		end
	end

	running = false
end

local function launchQueue()
	countdownId += 1 -- hủy đếm ngược đang chạy
	local group = {}
	for _, p in ipairs(queue) do
		if p.Parent then table.insert(group, p) end
	end
	queue = {}
	if #group > 0 then
		task.spawn(runDungeon, group)
	end
end

local function startCountdown()
	countdownId += 1
	local myId = countdownId
	task.spawn(function()
		for t = COUNTDOWN, 1, -1 do
			if countdownId ~= myId then return end
			tell(queue, "Bắt đầu sau " .. t .. " giây")
			task.wait(1)
		end
		if countdownId == myId then
			launchQueue()
		end
	end)
end

local function enqueue(player)
	if running or inRun[player] or table.find(queue, player) or #queue >= MAX_PLAYERS then
		return false
	end

	table.insert(queue, player)
	tell(queue, ("Hàng chờ: %d/%d"):format(#queue, MAX_PLAYERS))

	if #queue >= MAX_PLAYERS then
		launchQueue() -- đủ người thì vào ngay
	elseif #queue == 1 then
		startCountdown()
	end
	return true
end

-- AUTO START và AUTO REPLAY: thử vào hàng chờ cho tới khi được
task.spawn(function()
	while true do
		task.wait(2)
		for _, p in ipairs(Players:GetPlayers()) do
			if p:GetAttribute("AutoStart") or p:GetAttribute("ReplayPending") then
				if enqueue(p) then
					p:SetAttribute("AutoStart", false) -- Auto Start chỉ vào một lần mỗi lần bật
					p:SetAttribute("ReplayPending", nil)
				end
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	local i = table.find(queue, player)
	if i then table.remove(queue, i) end
	inRun[player] = nil
end)
