--!strict
-- Tipos compartilhados entre configs e serviços.

export type StatBlock = {
	MaxHP: number?,
	Strength: number?,
	Agility: number?,
	Vitality: number?,
	Dexterity: number?,
	Intellect: number?,
	MoveSpeed: number?, -- multiplicador aditivo (0.10 = +10%)
	CritChance: number?, -- 0..1
	CritDamage: number?, -- bônus somado ao multiplicador base de crítico
	DodgeWindowBonus: number?, -- segundos extras de i-frame
	ParryWindowBonus: number?, -- segundos extras de parry
	ImpetoMax: number?,
}

export type EquipSlot = "Head" | "Body" | "Legs" | "Feet" | "MainHand" | "OffHand" | "Accessory"

export type ArchetypeDef = {
	Id: string,
	LocKey: string,
	WeaponClass: string,
	AllowedWeapons: { string },
	DualWield: boolean,
	BaseStats: StatBlock,
	GrowthPerLevel: StatBlock,
	StartingTechniques: { string },
	StartingJob: string,
}

export type StatusEffectDef = {
	Id: string,
	LocKey: string,
	Kind: "Curse" | "Buff" | "Debuff",
	Permanent: boolean,
	Duration: number?,
	Hidden: boolean?,
	BlockedSlots: { EquipSlot }?,
	StatMods: StatBlock?,
	-- multiplicadores aplicados por cima da soma (ex.: CritDamage x1.5)
	StatMultipliers: { [string]: number }?,
	Aggro: { WeakEnemyLevelGap: number, WeakEnemyAggroMultiplier: number }?,
	Removable: { ByItem: string?, ByQuest: string? }?,
}

export type AttackShape = "Circle" | "Cone" | "Line" | "Arena"

export type BossAttackDef = {
	Id: string,
	LocKey: string,
	Shape: AttackShape,
	Range: number, -- raio / comprimento em studs
	Width: number?, -- para Line
	Angle: number?, -- graus, para Cone
	Telegraph: number, -- segundos de aviso antes do impacto
	Damage: number,
	PostureDamage: number?,
	Parryable: boolean,
	ParryRequired: boolean?, -- se não aparar: dano x2 + atordoado (não dá para esquivar)
	Dodgeable: boolean,
	Element: string?,
	Cooldown: number,
	Weight: number,
	Mechanic: string?, -- hook opcional executado no BossService
	MechanicArgs: { [string]: any }?,
}

export type BossPhaseDef = {
	Index: number,
	HpThreshold: number, -- fase começa quando HP% <= valor (1.0 = início)
	LocKey: string,
	Attacks: { string },
	OnEnter: { { Mechanic: string, Args: { [string]: any }? } },
	SpeedMultiplier: number?,
	DamageMultiplier: number?,
	TransitionInvuln: number?,
}

export type SpawnConditionDef = {
	Zone: string,
	ClockTime: { Min: number, Max: number }?, -- Lighting.ClockTime (pode cruzar meia-noite)
	Weather: string?,
	MinPlayersInZone: number?,
	MinDaring: number?, -- atributo oculto (ver HiddenStats)
	BaseChancePerCheck: number,
	CheckInterval: number,
	RespawnCooldown: number,
	MaxConcurrent: number,
}

export type RewardDef = {
	Xp: number,
	Gold: number,
	Daring: number,
	Guaranteed: { string },
	Exclusive: { { ItemId: string, Chance: number } },
	FirstKillTitle: string?,
	ApplyStatus: { StatusId: string, Rule: "LastHit" | "AllParticipants" | "SoloOrDuo" }?,
	UnlockQuest: string?,
	UnlockFloor: number?, -- abre o próximo andar para quem participou
}

export type UniqueMonsterDef = {
	Id: string,
	LocKey: string,
	Level: number,
	MaxHP: number,
	MaxPosture: number,
	BaseWalkSpeed: number,
	ModelName: string, -- ReplicatedStorage.Assets.Bosses[ModelName]
	WeakPoints: { [string]: number }, -- nome da peça -> multiplicador de dano
	Resistances: { [string]: number }?,
	ArenaRadius: number,
	Arena: { Submerged: boolean?, GravityScale: number?, Weather: string? }?,
	Phases: { BossPhaseDef },
	Attacks: { [string]: BossAttackDef },
	Spawn: SpawnConditionDef,
	Rewards: RewardDef,
}

return nil
