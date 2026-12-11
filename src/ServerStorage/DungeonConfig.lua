-- Cấu hình các độ khó của dungeon.
-- Level càng cao càng khó. MinPower là PowerLevel tối thiểu để được vào.
return {
	Easy = {
		DisplayName = "Dễ",
		Level = 1,
		MinPower = 0,
		HealthScale = 1,
		DamageScale = 1,
		Waves = {
			{Enemy = "Saibaman", Count = 4},
			{Enemy = "Saibaman", Count = 6},
			{Enemy = "Raditz", Count = 1}, -- boss
		},
		Reward = {Power = 500, Zeni = 200},
	},
	Normal = {
		DisplayName = "Thường",
		Level = 2,
		MinPower = 1000,
		HealthScale = 2,
		DamageScale = 1.5,
		Waves = {
			{Enemy = "Saibaman", Count = 6},
			{Enemy = "Saibaman", Count = 10},
			{Enemy = "Raditz", Count = 1},
		},
		Reward = {Power = 1500, Zeni = 600},
	},
	Hard = {
		DisplayName = "Khó",
		Level = 3,
		MinPower = 5000,
		HealthScale = 3,
		DamageScale = 2,
		Waves = {
			{Enemy = "Saibaman", Count = 8},
			{Enemy = "Saibaman", Count = 12},
			{Enemy = "Raditz", Count = 2},
		},
		Reward = {Power = 4000, Zeni = 1500},
	},
}
