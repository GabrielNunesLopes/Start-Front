--!strict
-- Bestiário (monstros comuns). Cada monstro ensina uma mecânica.
-- Modelos: assets/models/<ModelName>.fbx -> ReplicatedStorage.Assets.Mobs.<ModelName>

export type MobAttack = {
	Id: string,
	Shape: string, -- "Circle" | "Cone" | "Line"
	Range: number,
	Width: number?,
	Angle: number?,
	Telegraph: number,
	Damage: number,
	PostureDamage: number?,
	Parryable: boolean,
	ParryRequired: boolean?,
	Dodgeable: boolean,
	Cooldown: number,
	Weight: number,
	Mechanic: string?, -- "StunOnParry" | "Explode" | "LungeThrough" | "ApplyStatus"
	MechanicArgs: { [string]: any }?,
}

export type MobDef = {
	Id: string,
	LocKey: string,
	ModelName: string,
	Level: number,
	MaxHP: number,
	MaxPosture: number,
	WalkSpeed: number,
	-- Aggressive: ataca ao ver · Passive: só se apanhar · Skittish: foge · Stationary: não anda
	Behavior: "Aggressive" | "Passive" | "Skittish" | "Stationary",
	DetectionRadius: number,
	LeashRadius: number,
	GroupSize: { Min: number, Max: number }?,
	Attacks: { MobAttack },
	WeakPoints: { [string]: number },
	XpReward: number,
	Drops: { { ItemId: string, Chance: number, Min: number?, Max: number? } },
	-- Variante rara: substitui um mob comum ao nascer (chance x multiplicador de Ousadia)
	Rare: { ReplacesMob: string, BaseChance: number, BonusDaring: number }?,
	Teaches: string, -- o que o monstro ensina (documentação de design)
	Placeholder: { Size: Vector3, Color: Color3 }, -- usado sem o modelo importado
}

local Mobs: { [string]: MobDef } = {}

-- Tutorial: inimigo fraquíssimo e passivo
Mobs.Mob_BramblePup = {
	Id = "Mob_BramblePup",
	LocKey = "mob.bramble_pup",
	ModelName = "Mob_BramblePup",
	Level = 1,
	MaxHP = 60,
	MaxPosture = 60,
	WalkSpeed = 12,
	Behavior = "Passive",
	DetectionRadius = 20,
	LeashRadius = 50,
	GroupSize = { Min = 1, Max = 2 },
	Attacks = {
		{ Id = "ThornNip", Shape = "Cone", Range = 6, Angle = 70, Telegraph = 0.8, Damage = 4, PostureDamage = 8, Parryable = true, Dodgeable = true, Cooldown = 2, Weight = 1 },
	},
	WeakPoints = {},
	XpReward = 15,
	Drops = { { ItemId = "Mat_Thornfiber", Chance = 0.6, Min = 1, Max = 2 } },
	Teaches = "M1 e combo de 4 golpes",
	Placeholder = { Size = Vector3.new(2.5, 2, 3), Color = Color3.fromRGB(110, 140, 70) },
}

-- Ensina ESQUIVA: bote em linha bem telegrafado
Mobs.Mob_PebbleSerpent = {
	Id = "Mob_PebbleSerpent",
	LocKey = "mob.pebble_serpent",
	ModelName = "Mob_PebbleSerpent",
	Level = 3,
	MaxHP = 180,
	MaxPosture = 120,
	WalkSpeed = 14,
	Behavior = "Aggressive",
	DetectionRadius = 32,
	LeashRadius = 70,
	Attacks = {
		{ Id = "StoneStrike", Shape = "Line", Range = 14, Width = 3, Telegraph = 0.7, Damage = 14, PostureDamage = 15, Parryable = true, Dodgeable = true, Cooldown = 2.5, Weight = 3, Mechanic = "LungeThrough" },
		{ Id = "CoilSweep", Shape = "Circle", Range = 7, Telegraph = 0.9, Damage = 10, Parryable = false, Dodgeable = true, Cooldown = 6, Weight = 1 },
	},
	WeakPoints = { Head = 1.6 },
	XpReward = 45,
	Drops = { { ItemId = "Mat_PebbleScale", Chance = 0.5, Min = 1, Max = 3 }, { ItemId = "Mat_GlowMoss", Chance = 0.25 } },
	Teaches = "Esquiva (Q) e esquiva perfeita",
	Placeholder = { Size = Vector3.new(3, 2.5, 10), Color = Color3.fromRGB(110, 105, 95) },
}

-- Ensina PARRY: a investida só para se for aparada (e aí o javali fica atordoado)
Mobs.Mob_DrumBoar = {
	Id = "Mob_DrumBoar",
	LocKey = "mob.drum_boar",
	ModelName = "Mob_DrumBoar",
	Level = 5,
	MaxHP = 320,
	MaxPosture = 200,
	WalkSpeed = 15,
	Behavior = "Aggressive",
	DetectionRadius = 36,
	LeashRadius = 80,
	Attacks = {
		{ Id = "DrumCharge", Shape = "Line", Range = 24, Width = 5, Telegraph = 1.0, Damage = 22, PostureDamage = 30, Parryable = true, Dodgeable = true, Cooldown = 5, Weight = 3, Mechanic = "StunOnParry", MechanicArgs = { Duration = 3.5 } },
		{ Id = "TuskToss", Shape = "Cone", Range = 7, Angle = 90, Telegraph = 0.6, Damage = 14, PostureDamage = 20, Parryable = true, Dodgeable = true, Cooldown = 2.5, Weight = 2 },
		{ Id = "BellyBoom", Shape = "Circle", Range = 9, Telegraph = 1.1, Damage = 12, Parryable = false, Dodgeable = true, Cooldown = 8, Weight = 1 },
	},
	WeakPoints = { DrumBelly = 1.8, Head = 1.3 },
	XpReward = 90,
	Drops = { { ItemId = "Mat_DrumHide", Chance = 0.45 }, { ItemId = "Mat_BoarTusk", Chance = 0.3 } },
	Teaches = "Parry (F) e quebra de postura",
	Placeholder = { Size = Vector3.new(4, 4, 7), Color = Color3.fromRGB(100, 60, 35) },
}

-- Ensina LUTAR EM GRUPO / área: enxame frágil
Mobs.Mob_KnifeFirefly = {
	Id = "Mob_KnifeFirefly",
	LocKey = "mob.knife_firefly",
	ModelName = "Mob_KnifeFirefly",
	Level = 4,
	MaxHP = 70,
	MaxPosture = 40,
	WalkSpeed = 20,
	Behavior = "Aggressive",
	DetectionRadius = 28,
	LeashRadius = 60,
	GroupSize = { Min = 4, Max = 6 },
	Attacks = {
		{ Id = "BladeDive", Shape = "Line", Range = 12, Width = 2, Telegraph = 0.55, Damage = 7, PostureDamage = 5, Parryable = true, Dodgeable = true, Cooldown = 3, Weight = 1, Mechanic = "LungeThrough" },
	},
	WeakPoints = { Lantern = 2.0 },
	XpReward = 20,
	Drops = { { ItemId = "Mat_LanternDust", Chance = 0.4 } },
	Teaches = "Técnicas de área e uso do companheiro",
	Placeholder = { Size = Vector3.new(2, 1.5, 2.5), Color = Color3.fromRGB(40, 110, 120) },
}

-- Ensina PRIORIDADE DE ALVO: explode se não for morto a tempo
Mobs.Mob_SporeCap = {
	Id = "Mob_SporeCap",
	LocKey = "mob.spore_cap",
	ModelName = "Mob_SporeCap",
	Level = 4,
	MaxHP = 90,
	MaxPosture = 999,
	WalkSpeed = 0,
	Behavior = "Stationary",
	DetectionRadius = 10,
	LeashRadius = 999,
	Attacks = {
		{ Id = "SporeBurst", Shape = "Circle", Range = 10, Telegraph = 2.5, Damage = 30, Parryable = false, Dodgeable = true, Cooldown = 99, Weight = 1, Mechanic = "Explode" },
	},
	WeakPoints = { Cap = 1.5 },
	XpReward = 25,
	Drops = { { ItemId = "Mat_SporePowder", Chance = 0.5, Min = 1, Max = 2 } },
	Teaches = "Matar ameaças prioritárias",
	Placeholder = { Size = Vector3.new(3, 3.5, 3), Color = Color3.fromRGB(120, 50, 140) },
}

-- Raro (substitui javalis): foge do jogador; recompensa Ousadia
Mobs.Mob_HollowAntlerStag = {
	Id = "Mob_HollowAntlerStag",
	LocKey = "mob.hollow_antler_stag",
	ModelName = "Mob_HollowAntlerStag",
	Level = 12,
	MaxHP = 600,
	MaxPosture = 250,
	WalkSpeed = 24,
	Behavior = "Skittish",
	DetectionRadius = 45,
	LeashRadius = 200,
	Attacks = {
		{ Id = "AntlerRake", Shape = "Cone", Range = 8, Angle = 100, Telegraph = 0.5, Damage = 25, PostureDamage = 25, Parryable = true, Dodgeable = true, Cooldown = 4, Weight = 1 },
	},
	WeakPoints = { Antlers = 1.7 },
	XpReward = 600,
	Drops = { { ItemId = "Mat_HollowAntler", Chance = 1.0 }, { ItemId = "Acc_WhisperingStone", Chance = 0.05 } },
	Rare = { ReplacesMob = "Mob_DrumBoar", BaseChance = 0.02, BonusDaring = 25 },
	Teaches = "Perseguição; recompensa a Ousadia",
	Placeholder = { Size = Vector3.new(3, 6, 6), Color = Color3.fromRGB(220, 215, 200) },
}

-- Raiz do Golem de Musgo (fase 3 do Guardião): sem ataques, precisa ser destruída
Mobs.Mob_MossRoot = {
	Id = "Mob_MossRoot",
	LocKey = "mob.moss_root",
	ModelName = "Mob_MossRoot",
	Level = 8,
	MaxHP = 400,
	MaxPosture = 999,
	WalkSpeed = 0,
	Behavior = "Stationary",
	DetectionRadius = 0,
	LeashRadius = 999,
	Attacks = {},
	WeakPoints = {},
	XpReward = 0,
	Drops = {},
	Teaches = "Mecânica de coordenação do Guardião",
	Placeholder = { Size = Vector3.new(2.5, 6, 2.5), Color = Color3.fromRGB(90, 60, 30) },
}

return Mobs
