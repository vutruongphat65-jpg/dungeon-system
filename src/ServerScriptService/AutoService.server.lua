-- Vòng lặp xử lý Auto Skill, Auto Kill, Auto Charge, Auto Form.
local Players = game:GetService("Players")
local Combat = require(script.Parent:WaitForChild("Combat"))

local TICK = 0.25
local KI_REGEN = 2        -- Ki hồi mỗi giây
local CHARGE_RATE = 15    -- Ki hồi thêm mỗi giây khi đang Charge
local FORM_DRAIN = 3      -- Ki tốn mỗi giây ở dạng Super
local CHARGE_START = 0.3  -- Ki dưới 30% thì bắt đầu Charge
local CHARGE_STOP = 0.9   -- Ki đạt 90% thì dừng Charge
local FORM_ON = 0.6       -- Ki từ 60% thì biến hình
local FORM_OFF = 0.15     -- Ki dưới 15% thì trở lại dạng thường

local charging = setmetatable({}, {__mode = "k"})

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		charging[player] = nil
		Combat.SetForm(player, "Base")
	end)
end)

while true do
	task.wait(TICK)

	for _, player in ipairs(Players:GetPlayers()) do
		local ki = player:FindFirstChild("Ki")
		local maxKi = player:FindFirstChild("MaxKi")
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		if ki and maxKi and hum and hum.Health > 0 then
			-- Hồi Ki tự nhiên, tốn Ki khi ở dạng Super
			ki.Value = math.min(ki.Value + KI_REGEN * TICK, maxKi.Value)
			if player:GetAttribute("Form") == "Super" then
				ki.Value = math.max(ki.Value - FORM_DRAIN * TICK, 0)
			end

			local ratio = ki.Value / maxKi.Value

			-- AUTO FORM
			local form = player:GetAttribute("Form")
			local autoForm = player:GetAttribute("AutoForm")
			if autoForm and form == "Base" and ratio >= FORM_ON then
				Combat.SetForm(player, "Super")
			elseif form == "Super" and (not autoForm or ratio <= FORM_OFF) then
				Combat.SetForm(player, "Base")
			end

			-- AUTO CHARGE
			if player:GetAttribute("AutoCharge") then
				if not charging[player] and ratio <= CHARGE_START then
					charging[player] = true
				elseif charging[player] and ratio >= CHARGE_STOP then
					charging[player] = nil
				end
			else
				charging[player] = nil
			end

			if charging[player] then
				ki.Value = math.min(ki.Value + CHARGE_RATE * TICK, maxKi.Value)
			end
			hum.WalkSpeed = charging[player] and 0 or 16 -- đứng yên khi nạp Ki
			player:SetAttribute("Charging", charging[player] == true)

			-- AUTO SKILL
			if player:GetAttribute("AutoSkill") and not charging[player] then
				local enemy = Combat.GetNearestEnemy(player, Combat.SKILL_RANGE)
				if enemy then
					Combat.CastSkill(player, enemy)
				end
			end

			-- AUTO KILL (client lo việc chạy tới quái, server lo sát thương)
			if player:GetAttribute("AutoKill") then
				local enemy = Combat.GetNearestEnemy(player, Combat.MELEE_RANGE)
				if enemy then
					Combat.Melee(player, enemy)
				end
			end
		end
	end
end
