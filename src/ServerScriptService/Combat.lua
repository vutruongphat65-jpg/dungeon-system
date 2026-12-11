-- Module chiến đấu: Ki Blast, đánh cận chiến, đổi dạng.
local Debris = game:GetService("Debris")

local Combat = {}

Combat.KI_COST = 20
Combat.SKILL_COOLDOWN = 2
Combat.SKILL_RANGE = 70
Combat.MELEE_RANGE = 8
Combat.MELEE_COOLDOWN = 0.6

local BLAST_SPEED = 120
local FORM_MULT = {Base = 1, Super = 2}
local lastSkill = setmetatable({}, {__mode = "k"})
local lastMelee = setmetatable({}, {__mode = "k"})

local function getParts(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then
		return char, root, hum
	end
end

local function damageOf(player, base)
	local stats = player:FindFirstChild("leaderstats")
	local power = stats and stats:FindFirstChild("PowerLevel")
	local p = power and power.Value or 0
	return (base + p / 20) * (FORM_MULT[player:GetAttribute("Form")] or 1)
end

function Combat.GetNearestEnemy(player, range)
	local _, root = getParts(player)
	local folder = workspace:FindFirstChild("ActiveEnemies")
	if not root or not folder then return nil end

	local best, bestDist = nil, range
	for _, enemy in ipairs(folder:GetChildren()) do
		local hum = enemy:FindFirstChildOfClass("Humanoid")
		local r = enemy:FindFirstChild("HumanoidRootPart")
		if hum and r and hum.Health > 0 then
			local d = (r.Position - root.Position).Magnitude
			if d < bestDist then
				best, bestDist = enemy, d
			end
		end
	end
	return best, bestDist
end

-- Auto Skill: bắn Ki Blast vào quái
function Combat.CastSkill(player, enemy)
	local char, root = getParts(player)
	local eRoot = enemy and enemy:FindFirstChild("HumanoidRootPart")
	if not char or not eRoot then return false end

	local ki = player:FindFirstChild("Ki")
	if not ki or ki.Value < Combat.KI_COST then return false end
	if os.clock() - (lastSkill[player] or 0) < Combat.SKILL_COOLDOWN then return false end

	lastSkill[player] = os.clock()
	ki.Value -= Combat.KI_COST

	local damage = damageOf(player, 10)

	local blast = Instance.new("Part")
	blast.Shape = Enum.PartType.Ball
	blast.Size = Vector3.new(4, 4, 4)
	blast.Material = Enum.Material.Neon
	blast.Color = Color3.fromRGB(0, 170, 255)
	blast.CanCollide = false
	blast.CFrame = root.CFrame * CFrame.new(0, 0, -4)
	blast.Parent = workspace

	local attachment = Instance.new("Attachment")
	attachment.Parent = blast
	local antiGravity = Instance.new("VectorForce")
	antiGravity.Attachment0 = attachment
	antiGravity.RelativeTo = Enum.ActuatorRelativeTo.World
	antiGravity.Force = Vector3.new(0, workspace.Gravity * blast.AssemblyMass, 0)
	antiGravity.Parent = blast

	local direction = (eRoot.Position - blast.Position).Unit
	blast.AssemblyLinearVelocity = direction * BLAST_SPEED
	blast:SetNetworkOwner(nil)

	local done = false
	blast.Touched:Connect(function(hit)
		if done or hit:IsDescendantOf(char) then return end
		local model = hit:FindFirstAncestorOfClass("Model")
		local enemyHum = model and model:FindFirstChildOfClass("Humanoid")
		if enemyHum and model.Parent == workspace:FindFirstChild("ActiveEnemies") then
			done = true
			enemyHum:TakeDamage(damage)
			blast:Destroy()
		elseif hit.CanCollide then
			done = true
			blast:Destroy()
		end
	end)

	Debris:AddItem(blast, 5)
	return true
end

-- Auto Kill: đánh cận chiến, server kiểm tra lại khoảng cách
function Combat.Melee(player, enemy)
	local _, root = getParts(player)
	local eRoot = enemy and enemy:FindFirstChild("HumanoidRootPart")
	local eHum = enemy and enemy:FindFirstChildOfClass("Humanoid")
	if not root or not eRoot or not eHum or eHum.Health <= 0 then return false end
	if (eRoot.Position - root.Position).Magnitude > Combat.MELEE_RANGE then return false end
	if os.clock() - (lastMelee[player] or 0) < Combat.MELEE_COOLDOWN then return false end

	lastMelee[player] = os.clock()
	eHum:TakeDamage(damageOf(player, 5))
	return true
end

-- Auto Form: dạng Super nhân đôi sát thương
function Combat.SetForm(player, form)
	if not FORM_MULT[form] then return end
	player:SetAttribute("Form", form)

	local char = player.Character
	if not char then return end
	local old = char:FindFirstChild("FormAura")
	if old then old:Destroy() end

	if form == "Super" then
		local aura = Instance.new("Highlight")
		aura.Name = "FormAura"
		aura.FillColor = Color3.fromRGB(255, 220, 0)
		aura.FillTransparency = 0.6
		aura.OutlineColor = Color3.fromRGB(255, 255, 150)
		aura.Parent = char
	end
end

return Combat
