-- Giao diện công tắc Auto, nút chọn độ khó, thông báo dungeon và Auto Kill (di chuyển).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local toggleRemote = ReplicatedStorage:WaitForChild("AutoToggle")
local notifyRemote = ReplicatedStorage:WaitForChild("DungeonNotify")
local difficultyRemote = ReplicatedStorage:WaitForChild("SelectDifficulty")

local FEATURES = {
	{attr = "AutoStart", label = "Auto Start Dungeon"},
	{attr = "AutoSkill", label = "Auto Skill"},
	{attr = "AutoCharge", label = "Auto Charge"},
	{attr = "AutoForm", label = "Auto Form"},
	{attr = "AutoKill", label = "Auto Kill"},
	{attr = "AutoReplay", label = "Auto Replay"},
	{attr = "AutoDifficulty", label = "Auto Difficulty"},
}

local DIFFICULTIES = {
	{name = "Easy", label = "Dễ"},
	{name = "Normal", label = "Thường"},
	{name = "Hard", label = "Khó"},
}

local COLOR_ON = Color3.fromRGB(40, 140, 70)
local COLOR_OFF = Color3.fromRGB(60, 60, 70)
local ROWS = #FEATURES + 1

local gui = Instance.new("ScreenGui")
gui.Name = "AutoMenu"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(220, 10 + ROWS * 40)
frame.Position = UDim2.new(0, 20, 0.5, -((10 + ROWS * 40) / 2))
frame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
frame.Parent = gui

local function refresh(button, feature)
	local on = player:GetAttribute(feature.attr) == true
	button.Text = feature.label .. ": " .. (on and "BẬT" or "TẮT")
	button.BackgroundColor3 = on and COLOR_ON or COLOR_OFF
end

for i, feature in ipairs(FEATURES) do
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, -20, 0, 32)
	button.Position = UDim2.fromOffset(10, 10 + (i - 1) * 40)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Parent = frame

	button.MouseButton1Click:Connect(function()
		local on = player:GetAttribute(feature.attr) == true
		toggleRemote:FireServer(feature.attr, not on)
	end)

	-- Giao diện luôn theo trạng thái thật của server
	player:GetAttributeChangedSignal(feature.attr):Connect(function()
		refresh(button, feature)
	end)
	refresh(button, feature)
end

-- Nút chọn độ khó (xoay vòng)
local diffButton = Instance.new("TextButton")
diffButton.Size = UDim2.new(1, -20, 0, 32)
diffButton.Position = UDim2.fromOffset(10, 10 + #FEATURES * 40)
diffButton.BackgroundColor3 = Color3.fromRGB(70, 70, 120)
diffButton.TextColor3 = Color3.new(1, 1, 1)
diffButton.Parent = frame

local function refreshDifficulty()
	local current = player:GetAttribute("Difficulty") or "Easy"
	for _, d in ipairs(DIFFICULTIES) do
		if d.name == current then
			diffButton.Text = "Độ khó: " .. d.label
		end
	end
end

diffButton.MouseButton1Click:Connect(function()
	local current = player:GetAttribute("Difficulty") or "Easy"
	local index = 1
	for i, d in ipairs(DIFFICULTIES) do
		if d.name == current then index = i end
	end
	local nextDifficulty = DIFFICULTIES[index % #DIFFICULTIES + 1]
	difficultyRemote:FireServer(nextDifficulty.name)
end)

player:GetAttributeChangedSignal("Difficulty"):Connect(refreshDifficulty)
refreshDifficulty()

-- Thông báo dungeon
local label = Instance.new("TextLabel")
label.Size = UDim2.fromOffset(400, 40)
label.Position = UDim2.new(0.5, -200, 0, 20)
label.BackgroundTransparency = 0.4
label.BackgroundColor3 = Color3.new(0, 0, 0)
label.TextColor3 = Color3.new(1, 1, 1)
label.TextScaled = true
label.Visible = false
label.Parent = gui

notifyRemote.OnClientEvent:Connect(function(text)
	label.Text = text
	label.Visible = true
	task.delay(3, function()
		if label.Text == text then
			label.Visible = false
		end
	end)
end)

-- Auto Kill: tự chạy tới quái gần nhất (server vẫn kiểm tra khoảng cách khi tính sát thương)
task.spawn(function()
	while true do
		task.wait(0.2)
		if player:GetAttribute("AutoKill") and not player:GetAttribute("Charging") then
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local folder = workspace:FindFirstChild("ActiveEnemies")

			if hum and root and hum.Health > 0 and folder then
				local best, bestDist = nil, 150
				for _, enemy in ipairs(folder:GetChildren()) do
					local eHum = enemy:FindFirstChildOfClass("Humanoid")
					local eRoot = enemy:FindFirstChild("HumanoidRootPart")
					if eHum and eRoot and eHum.Health > 0 then
						local d = (eRoot.Position - root.Position).Magnitude
						if d < bestDist then
							best, bestDist = eRoot, d
						end
					end
				end
				if best then
					hum:MoveTo(best.Position)
				end
			end
		end
	end
end)
