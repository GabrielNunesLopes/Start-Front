--!strict
-- Arquétipos jogáveis. Todo texto visível usa LocKey (ver Localization/).

local Types = require(script.Parent.Parent.Util.Types)

local Characters: { [string]: Types.ArchetypeDef } = {
	-- Caçador ágil sem armadura: críticos, velocidade, duas lâminas curtas.
	Archetype_Duelist = {
		Id = "Archetype_Duelist",
		LocKey = "archetype.duelist",
		WeaponClass = "ShortBlade",
		AllowedWeapons = { "ShortBlade", "Dagger" },
		DualWield = true,
		BaseStats = {
			MaxHP = 80,
			Strength = 6,
			Agility = 14,
			Vitality = 4,
			Dexterity = 12,
			Intellect = 3,
			MoveSpeed = 0.12,
			CritChance = 0.10,
			CritDamage = 0.25,
			DodgeWindowBonus = 0.03,
		},
		GrowthPerLevel = { MaxHP = 6, Strength = 0.6, Agility = 1.4, Vitality = 0.4, Dexterity = 1.1, Intellect = 0.3 },
		StartingTechniques = { "Tech_TwinFang", "Tech_RisingCrescent" },
		StartingJob = "Job_Mercenary",
	},

	-- Arquétipos de apoio para outros jogadores (balancear em playtest).
	Archetype_Vanguard = {
		Id = "Archetype_Vanguard",
		LocKey = "archetype.vanguard",
		WeaponClass = "Longsword",
		AllowedWeapons = { "Longsword", "Greatsword", "Shield" },
		DualWield = false,
		BaseStats = { MaxHP = 130, Strength = 12, Agility = 6, Vitality = 12, Dexterity = 6, Intellect = 3, ParryWindowBonus = 0.03 },
		GrowthPerLevel = { MaxHP = 11, Strength = 1.2, Agility = 0.5, Vitality = 1.2, Dexterity = 0.5, Intellect = 0.2 },
		StartingTechniques = { "Tech_IronVerdict" },
		StartingJob = "Job_Swordsman",
	},

	Archetype_Arcanist = {
		Id = "Archetype_Arcanist",
		LocKey = "archetype.arcanist",
		WeaponClass = "Focus",
		AllowedWeapons = { "Focus", "Staff" },
		DualWield = false,
		BaseStats = { MaxHP = 90, Strength = 3, Agility = 8, Vitality = 6, Dexterity = 7, Intellect = 15 },
		GrowthPerLevel = { MaxHP = 7, Strength = 0.2, Agility = 0.7, Vitality = 0.6, Dexterity = 0.7, Intellect = 1.5 },
		StartingTechniques = { "Tech_PrismBolt" },
		StartingJob = "Job_Alchemist",
	},
}

return Characters
