--!strict
-- Sistema de profissões (Job System). Um job ativo por vez; proficiência própria por job.

export type JobDef = {
	Id: string,
	LocKey: string,
	Category: "Combat" | "Craft" | "Hybrid",
	Tier: number,
	Requirements: { Level: number?, Quest: string?, Daring: number?, JobLevels: { [string]: number }? },
	StatGrowth: { [string]: number }, -- somado por nível do job
	MaxJobLevel: number,
	Passives: { { AtLevel: number, Id: string, LocKey: string, Effect: { [string]: number } } },
	SkillBranches: { string }, -- ramos da SkillTree liberados
	ProficiencyCaps: { [string]: number },
}

local Jobs: { [string]: JobDef } = {
	Job_Mercenary = {
		Id = "Job_Mercenary",
		LocKey = "job.mercenary",
		Category = "Combat",
		Tier = 1,
		Requirements = {},
		StatGrowth = { Agility = 0.8, Strength = 0.6, MaxHP = 4 },
		MaxJobLevel = 50,
		Passives = {
			{ AtLevel = 5, Id = "Merc_Bounty", LocKey = "passive.merc_bounty", Effect = { GoldFind = 0.10 } },
			{ AtLevel = 20, Id = "Merc_Opportunist", LocKey = "passive.merc_opportunist", Effect = { BackstabBonus = 0.15 } },
			{ AtLevel = 40, Id = "Merc_GiantSlayer", LocKey = "passive.merc_giant_slayer", Effect = { DamageVsHigherLevel = 0.12 } },
		},
		SkillBranches = { "Branch_Skirmish", "Branch_Survival" },
		ProficiencyCaps = { Smithing = 40, Alchemy = 40, Weapon = 100 },
	},
	Job_Swordsman = {
		Id = "Job_Swordsman",
		LocKey = "job.swordsman",
		Category = "Combat",
		Tier = 1,
		Requirements = { Level = 10 },
		StatGrowth = { Strength = 0.9, Dexterity = 0.7, MaxHP = 5 },
		MaxJobLevel = 50,
		Passives = {
			{ AtLevel = 5, Id = "Sword_Discipline", LocKey = "passive.sword_discipline", Effect = { ParryWindowBonus = 0.02 } },
			{ AtLevel = 25, Id = "Sword_Riposte", LocKey = "passive.sword_riposte", Effect = { ParryCounterDamage = 0.5 } },
		},
		SkillBranches = { "Branch_Blade", "Branch_Aerial" },
		ProficiencyCaps = { Smithing = 50, Alchemy = 30, Weapon = 100 },
	},
	Job_Alchemist = {
		Id = "Job_Alchemist",
		LocKey = "job.alchemist",
		Category = "Hybrid",
		Tier = 1,
		Requirements = { Level = 5 },
		StatGrowth = { Intellect = 1.0, Vitality = 0.4, MaxHP = 3 },
		MaxJobLevel = 50,
		Passives = {
			{ AtLevel = 5, Id = "Alch_Potency", LocKey = "passive.alch_potency", Effect = { HealingPotency = 0.15 } },
			{ AtLevel = 20, Id = "Alch_Tolerance", LocKey = "passive.alch_tolerance", Effect = { SaturationGain = -0.25 } },
		},
		SkillBranches = { "Branch_Alchemy", "Branch_Survival" },
		ProficiencyCaps = { Smithing = 30, Alchemy = 100, Weapon = 60 },
	},
	Job_AncestralSmith = {
		Id = "Job_AncestralSmith",
		LocKey = "job.ancestral_smith",
		Category = "Craft",
		Tier = 2,
		Requirements = { Level = 40, Quest = "Quest_Secret_ForgeOfFirsts", JobLevels = { Job_Mercenary = 20 } },
		StatGrowth = { Strength = 0.7, Vitality = 0.7, MaxHP = 6 },
		MaxJobLevel = 70,
		Passives = {
			{ AtLevel = 1, Id = "Smith_Reforge", LocKey = "passive.smith_reforge", Effect = { CanReforgeUnique = 1 } },
			{ AtLevel = 30, Id = "Smith_MasterTemper", LocKey = "passive.smith_master_temper", Effect = { HighGradeChance = 0.15 } },
		},
		SkillBranches = { "Branch_Forge" },
		ProficiencyCaps = { Smithing = 100, Alchemy = 50, Weapon = 80 },
	},
}

return Jobs
