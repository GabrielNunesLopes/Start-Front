--!strict
-- Banco de dados dos Monstros Únicos. Cada entrada: fases, ataques, spawn e recompensas.
-- Mecânicas (campo Mechanic) são implementadas em server/Services/BossMechanics.luau.

local Types = require(script.Parent.Parent.Util.Types)

local UniqueMonsters: { [string]: Types.UniqueMonsterDef } = {}

---------------------------------------------------------------------------
-- 01 · Espreitador do Eclipse: chefe noturno, sombra, velocidade extrema, clones
---------------------------------------------------------------------------
UniqueMonsters.Unique_Eclipse_Stalker = {
	Id = "Unique_Eclipse_Stalker",
	LocKey = "unique.eclipse_stalker",
	Level = 60,
	MaxHP = 42000,
	MaxPosture = 900,
	BaseWalkSpeed = 34,
	ModelName = "EclipseStalker",
	WeakPoints = { Head = 1.8, Core = 2.5, Tail = 1.3 },
	Resistances = { Shadow = 0.5, Light = 1.5 },
	ArenaRadius = 90,
	Arena = { Weather = "MoonlessNight" },
	Attacks = {
		ShadowLunge = { Id = "ShadowLunge", LocKey = "attack.shadow_lunge", Shape = "Line", Range = 40, Width = 6, Telegraph = 0.55, Damage = 38, PostureDamage = 20, Parryable = true, Dodgeable = true, Element = "Shadow", Cooldown = 3, Weight = 4 },
		CrescentClaw = { Id = "CrescentClaw", LocKey = "attack.crescent_claw", Shape = "Cone", Range = 14, Angle = 110, Telegraph = 0.4, Damage = 30, PostureDamage = 25, Parryable = true, Dodgeable = true, Cooldown = 2, Weight = 5 },
		UmbralBurst = { Id = "UmbralBurst", LocKey = "attack.umbral_burst", Shape = "Circle", Range = 18, Telegraph = 1.2, Damage = 55, Parryable = false, Dodgeable = true, Element = "Shadow", Cooldown = 9, Weight = 2, Mechanic = "ApplyStatusOnHit", MechanicArgs = { StatusId = "Debuff_ShadowBleed" } },
		Mirage = { Id = "Mirage", LocKey = "attack.mirage", Shape = "Arena", Range = 0, Telegraph = 0.8, Damage = 0, Parryable = false, Dodgeable = true, Cooldown = 20, Weight = 2, Mechanic = "SummonClones", MechanicArgs = { Count = 3, CloneHP = 1500, Lifetime = 18, OnlyOneReal = true } },
		EclipseRush = { Id = "EclipseRush", LocKey = "attack.eclipse_rush", Shape = "Line", Range = 70, Width = 10, Telegraph = 0.9, Damage = 70, PostureDamage = 40, Parryable = false, Dodgeable = true, Element = "Shadow", Cooldown = 14, Weight = 2, Mechanic = "MultiDash", MechanicArgs = { Dashes = 4, Interval = 0.45 } },
	},
	Phases = {
		{ Index = 1, HpThreshold = 1.0, LocKey = "phase.stalker_1", Attacks = { "ShadowLunge", "CrescentClaw", "UmbralBurst" }, OnEnter = {} },
		{ Index = 2, HpThreshold = 0.6, LocKey = "phase.stalker_2", Attacks = { "ShadowLunge", "CrescentClaw", "UmbralBurst", "Mirage" }, SpeedMultiplier = 1.2, TransitionInvuln = 2, OnEnter = { { Mechanic = "SetWeather", Args = { Weather = "BloodMoon" } }, { Mechanic = "SummonClones", Args = { Count = 2, CloneHP = 1200, Lifetime = 15, OnlyOneReal = true } } } },
		{ Index = 3, HpThreshold = 0.25, LocKey = "phase.stalker_3", Attacks = { "ShadowLunge", "CrescentClaw", "Mirage", "EclipseRush" }, SpeedMultiplier = 1.45, DamageMultiplier = 1.25, TransitionInvuln = 2.5, OnEnter = { { Mechanic = "DarkenArena", Args = { VisionRadius = 30 } } } },
	},
	Spawn = {
		Zone = "Zone_MistForest",
		ClockTime = { Min = 22, Max = 4 }, -- só à noite (cruza meia-noite)
		MinPlayersInZone = 1,
		MinDaring = 150,
		BaseChancePerCheck = 0.015,
		CheckInterval = 60,
		RespawnCooldown = 60 * 60 * 6,
		MaxConcurrent = 1,
	},
	Rewards = {
		Xp = 60000,
		Gold = 12000,
		Daring = 220,
		Guaranteed = { "Mat_EclipseFang" },
		Exclusive = {
			{ ItemId = "Weapon_TwinUmbra_Pair", Chance = 0.25 },
			{ ItemId = "Acc_StalkerEye", Chance = 0.10 },
		},
		FirstKillTitle = "Title_EclipseBreaker",
		ApplyStatus = { StatusId = "Curse_Eclipse_Brand", Rule = "SoloOrDuo" },
		UnlockQuest = "Quest_Secret_EclipseRequiem",
	},
}

---------------------------------------------------------------------------
-- 02 · General das Cinzas: guerreiro morto-vivo de armadura, 3 fases,
-- aparar obrigatório, montaria mecânica e ataque final de área
---------------------------------------------------------------------------
UniqueMonsters.Unique_Ashen_General = {
	Id = "Unique_Ashen_General",
	LocKey = "unique.ashen_general",
	Level = 75,
	MaxHP = 68000,
	MaxPosture = 1400,
	BaseWalkSpeed = 18,
	ModelName = "AshenGeneral",
	WeakPoints = { CrackedHelm = 2.0, Spine = 1.6, MountCore = 2.2 },
	Resistances = { Physical = 0.85, Holy = 1.6 },
	ArenaRadius = 70,
	Arena = { Weather = "AshFall" },
	Attacks = {
		DrawCut = { Id = "DrawCut", LocKey = "attack.draw_cut", Shape = "Line", Range = 28, Width = 4, Telegraph = 0.35, Damage = 42, PostureDamage = 30, Parryable = true, Dodgeable = true, Cooldown = 2.5, Weight = 5 },
		-- Sequência que DEVE ser aparada: não pode ser esquivada
		VerdictChain = { Id = "VerdictChain", LocKey = "attack.verdict_chain", Shape = "Cone", Range = 12, Angle = 140, Telegraph = 0.6, Damage = 35, PostureDamage = 0, Parryable = true, ParryRequired = true, Dodgeable = false, Cooldown = 12, Weight = 3, Mechanic = "ParryChain", MechanicArgs = { Hits = 5, Interval = 0.55, BossPostureDamagePerParry = 160 } },
		GraveSweep = { Id = "GraveSweep", LocKey = "attack.grave_sweep", Shape = "Circle", Range = 15, Telegraph = 0.9, Damage = 50, PostureDamage = 35, Parryable = false, Dodgeable = true, Cooldown = 7, Weight = 3 },
		MountedCharge = { Id = "MountedCharge", LocKey = "attack.mounted_charge", Shape = "Line", Range = 60, Width = 12, Telegraph = 1.0, Damage = 65, Parryable = false, Dodgeable = true, Cooldown = 8, Weight = 4 },
		IronHooves = { Id = "IronHooves", LocKey = "attack.iron_hooves", Shape = "Circle", Range = 12, Telegraph = 0.7, Damage = 45, Parryable = false, Dodgeable = true, Cooldown = 5, Weight = 3 },
		LanceVolley = { Id = "LanceVolley", LocKey = "attack.lance_volley", Shape = "Circle", Range = 8, Telegraph = 1.1, Damage = 40, Parryable = true, Dodgeable = true, Cooldown = 10, Weight = 2, Mechanic = "TargetEachPlayer" },
		-- Ataque final de área: só sobrevive quem está atrás de um pilar ou apara o golpe final
		LastRites = { Id = "LastRites", LocKey = "attack.last_rites", Shape = "Arena", Range = 0, Telegraph = 4.0, Damage = 9999, Parryable = true, ParryRequired = true, Dodgeable = false, Cooldown = 45, Weight = 1, Mechanic = "CoverCheck", MechanicArgs = { CoverTag = "AshenPillar" } },
	},
	Phases = {
		{ Index = 1, HpThreshold = 1.0, LocKey = "phase.general_1", Attacks = { "DrawCut", "VerdictChain", "GraveSweep" }, OnEnter = {} },
		-- Fase 2: chama a montaria (construto); ganha investidas. Quebrar MountCore derruba.
		{ Index = 2, HpThreshold = 0.66, LocKey = "phase.general_2", Attacks = { "MountedCharge", "IronHooves", "LanceVolley", "VerdictChain" }, SpeedMultiplier = 1.6, TransitionInvuln = 3, OnEnter = { { Mechanic = "Mount", Args = { MountModel = "AshenSteed", MountHP = 9000, DismountStun = 6 } } } },
		-- Fase 3: a pé, mais rápido, e usa Últimos Ritos
		{ Index = 3, HpThreshold = 0.3, LocKey = "phase.general_3", Attacks = { "DrawCut", "VerdictChain", "GraveSweep", "LastRites" }, SpeedMultiplier = 1.25, DamageMultiplier = 1.3, TransitionInvuln = 3, OnEnter = { { Mechanic = "Dismount", Args = {} }, { Mechanic = "ForceAttack", Args = { AttackId = "LastRites" } } } },
	},
	Spawn = {
		Zone = "Zone_AshenGraveyard",
		MinPlayersInZone = 1,
		MinDaring = 300,
		BaseChancePerCheck = 0.02,
		CheckInterval = 90,
		RespawnCooldown = 60 * 60 * 8,
		MaxConcurrent = 1,
	},
	Rewards = {
		Xp = 95000,
		Gold = 20000,
		Daring = 300,
		Guaranteed = { "Mat_AshenSteel" },
		Exclusive = {
			{ ItemId = "Weapon_GeneralsEdge", Chance = 0.20 },
			{ ItemId = "Armor_AshenGreaves", Chance = 0.30 },
			{ ItemId = "Recipe_AncestralTempering", Chance = 0.08 },
		},
		FirstKillTitle = "Title_LastRitesDefied",
		UnlockQuest = "Quest_Secret_ForgeOfFirsts",
	},
}

---------------------------------------------------------------------------
-- 03 · Leviatã da Tempestade: combate submerso/aéreo, gravidade e clima mudam
---------------------------------------------------------------------------
UniqueMonsters.Unique_Tempest_Leviathan = {
	Id = "Unique_Tempest_Leviathan",
	LocKey = "unique.tempest_leviathan",
	Level = 90,
	MaxHP = 120000,
	MaxPosture = 2000,
	BaseWalkSpeed = 22,
	ModelName = "TempestLeviathan",
	WeakPoints = { Eye = 2.4, GillLeft = 1.7, GillRight = 1.7, TentacleRoot = 1.4 },
	Resistances = { Water = 0.2, Lightning = 1.4 },
	ArenaRadius = 120,
	Arena = { Submerged = true, GravityScale = 0.35, Weather = "Deepwater" },
	Attacks = {
		TentacleSlam = { Id = "TentacleSlam", LocKey = "attack.tentacle_slam", Shape = "Line", Range = 35, Width = 8, Telegraph = 0.8, Damage = 55, PostureDamage = 30, Parryable = true, Dodgeable = true, Cooldown = 3, Weight = 5 },
		Undertow = { Id = "Undertow", LocKey = "attack.undertow", Shape = "Circle", Range = 30, Telegraph = 1.0, Damage = 25, Parryable = false, Dodgeable = true, Element = "Water", Cooldown = 10, Weight = 3, Mechanic = "Pull", MechanicArgs = { Strength = 80 } },
		InkCloud = { Id = "InkCloud", LocKey = "attack.ink_cloud", Shape = "Circle", Range = 25, Telegraph = 0.6, Damage = 10, Parryable = false, Dodgeable = true, Cooldown = 15, Weight = 2, Mechanic = "ApplyStatusOnHit", MechanicArgs = { StatusId = "Debuff_Drenched" } },
		Maelstrom = { Id = "Maelstrom", LocKey = "attack.maelstrom", Shape = "Arena", Range = 0, Telegraph = 2.0, Damage = 0, Parryable = false, Dodgeable = true, Cooldown = 30, Weight = 1, Mechanic = "GravityShift", MechanicArgs = { GravityScale = -0.25, Duration = 8 } },
		StormBreach = { Id = "StormBreach", LocKey = "attack.storm_breach", Shape = "Circle", Range = 22, Telegraph = 1.4, Damage = 80, Parryable = false, Dodgeable = true, Element = "Lightning", Cooldown = 9, Weight = 3 },
		SkyfallCoil = { Id = "SkyfallCoil", LocKey = "attack.skyfall_coil", Shape = "Cone", Range = 30, Angle = 90, Telegraph = 0.9, Damage = 60, PostureDamage = 40, Parryable = true, Dodgeable = true, Cooldown = 5, Weight = 4 },
		Typhoon = { Id = "Typhoon", LocKey = "attack.typhoon", Shape = "Arena", Range = 0, Telegraph = 3.0, Damage = 90, Parryable = false, Dodgeable = true, Element = "Lightning", Cooldown = 35, Weight = 1, Mechanic = "SafeZones", MechanicArgs = { Zones = 3, ZoneRadius = 10 } },
	},
	Phases = {
		-- Fase 1: arena submersa (gravidade baixa, movimento de nado)
		{ Index = 1, HpThreshold = 1.0, LocKey = "phase.leviathan_1", Attacks = { "TentacleSlam", "Undertow", "InkCloud" }, OnEnter = {} },
		-- Fase 2: o leviatã drena a arena e sobe ao céu de tempestade (combate aéreo)
		{ Index = 2, HpThreshold = 0.6, LocKey = "phase.leviathan_2", Attacks = { "StormBreach", "SkyfallCoil", "Maelstrom" }, TransitionInvuln = 5, OnEnter = {
			{ Mechanic = "SetArenaState", Args = { Submerged = false, GravityScale = 0.6 } },
			{ Mechanic = "SetWeather", Args = { Weather = "Thunderstorm" } },
			{ Mechanic = "SpawnPlatforms", Args = { Tag = "LeviathanSkyPlatform" } },
		} },
		-- Fase 3: alterna gravidade e clima a cada ~20 s
		{ Index = 3, HpThreshold = 0.25, LocKey = "phase.leviathan_3", Attacks = { "TentacleSlam", "StormBreach", "SkyfallCoil", "Typhoon", "Maelstrom" }, SpeedMultiplier = 1.2, DamageMultiplier = 1.2, TransitionInvuln = 4, OnEnter = {
			{ Mechanic = "CycleArenaStates", Args = { Interval = 20, States = {
				{ Submerged = true, GravityScale = 0.35, Weather = "Deepwater" },
				{ Submerged = false, GravityScale = 0.6, Weather = "Thunderstorm" },
			} } },
		} },
	},
	Spawn = {
		Zone = "Zone_StormReach",
		Weather = "Thunderstorm",
		MinPlayersInZone = 2,
		MinDaring = 500,
		BaseChancePerCheck = 0.03,
		CheckInterval = 120,
		RespawnCooldown = 60 * 60 * 12,
		MaxConcurrent = 1,
	},
	Rewards = {
		Xp = 180000,
		Gold = 40000,
		Daring = 450,
		Guaranteed = { "Mat_LeviathanScale", "Mat_StormPearl" },
		Exclusive = {
			{ ItemId = "Weapon_TideSplitter_Pair", Chance = 0.15 },
			{ ItemId = "Acc_GillCharm", Chance = 0.25 },
		},
		FirstKillTitle = "Title_StormSovereign",
	},
}

---------------------------------------------------------------------------
-- Guardião do Andar 1 · Golem de Musgo (docs: "Design de Chefes")
-- Fase 1: pisão em cone + golpe de braço (dá parry) · Fase 2: invoca cogumelos
-- explosivos · Fase 3: se enraíza e regenera; o grupo quebra 4 raízes em 20 s
---------------------------------------------------------------------------
UniqueMonsters.Guardian_MossGolem = {
	Id = "Guardian_MossGolem",
	LocKey = "unique.moss_golem",
	Level = 10,
	MaxHP = 9000,
	MaxPosture = 500,
	BaseWalkSpeed = 10,
	ModelName = "Guardian_MossGolem",
	WeakPoints = { Core = 2.0, RootKnot = 1.6 },
	Resistances = { Fire = 1.5, Water = 0.7 },
	ArenaRadius = 55,
	Attacks = {
		ConeStomp = { Id = "ConeStomp", LocKey = "attack.cone_stomp", Shape = "Cone", Range = 16, Angle = 80, Telegraph = 1.0, Damage = 28, PostureDamage = 20, Parryable = false, Dodgeable = true, Cooldown = 5, Weight = 3 },
		ArmSlam = { Id = "ArmSlam", LocKey = "attack.arm_slam", Shape = "Line", Range = 14, Width = 5, Telegraph = 0.8, Damage = 24, PostureDamage = 25, Parryable = true, Dodgeable = true, Cooldown = 3, Weight = 4 },
		Quake = { Id = "Quake", LocKey = "attack.quake", Shape = "Circle", Range = 12, Telegraph = 1.4, Damage = 32, Parryable = false, Dodgeable = true, Cooldown = 10, Weight = 2 },
		SporeCall = { Id = "SporeCall", LocKey = "attack.spore_call", Shape = "Arena", Range = 0, Telegraph = 0.8, Damage = 0, Parryable = false, Dodgeable = true, Cooldown = 18, Weight = 2, Mechanic = "SummonAdds", MechanicArgs = { MobId = "Mob_SporeCap", Count = 3 } },
		Rootbind = { Id = "Rootbind", LocKey = "attack.rootbind", Shape = "Arena", Range = 0, Telegraph = 1.5, Damage = 0, Parryable = false, Dodgeable = true, Cooldown = 40, Weight = 1, Mechanic = "RootRegen", MechanicArgs = { Roots = 4, TimeLimit = 20, RegenPerSecond = 0.02, FailHeal = 0.15, SuccessStun = 8 } },
	},
	Phases = {
		{ Index = 1, HpThreshold = 1.0, LocKey = "phase.golem_1", Attacks = { "ConeStomp", "ArmSlam" }, OnEnter = {} },
		{ Index = 2, HpThreshold = 0.66, LocKey = "phase.golem_2", Attacks = { "ConeStomp", "ArmSlam", "SporeCall", "Quake" }, TransitionInvuln = 2, OnEnter = { { Mechanic = "SummonAdds", Args = { MobId = "Mob_SporeCap", Count = 3 } } } },
		{ Index = 3, HpThreshold = 0.33, LocKey = "phase.golem_3", Attacks = { "ArmSlam", "Quake", "SporeCall", "Rootbind" }, SpeedMultiplier = 1.15, DamageMultiplier = 1.2, TransitionInvuln = 2, OnEnter = { { Mechanic = "ForceAttack", Args = { AttackId = "Rootbind" } } } },
	},
	Spawn = {
		Zone = "Zone_Floor1_Labyrinth",
		MinPlayersInZone = 1,
		BaseChancePerCheck = 1.0, -- sempre aparece na sala do chefe
		CheckInterval = 10,
		RespawnCooldown = 300,
		MaxConcurrent = 1,
	},
	Rewards = {
		Xp = 4000,
		Gold = 800,
		Daring = 40,
		Guaranteed = { "Mat_GolemHeartstone" },
		Exclusive = { { ItemId = "Weapon_MossFang_Pair", Chance = 0.2 } },
		FirstKillTitle = "Title_FirstGuardianFallen",
		UnlockFloor = 2,
	},
}

return UniqueMonsters
