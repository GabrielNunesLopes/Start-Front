--!strict
-- NPCs e companheiros. Companheiros são controlados pelo CompanionService.

export type CompanionAbility = {
	Id: string,
	LocKey: string,
	Kind: "Buff" | "Portal" | "Heal" | "Projectile",
	Cooldown: number,
	Range: number,
	StatusId: string?,
	Amount: number?,
	-- Condição de uso pela IA
	When: "OwnerInCombat" | "OwnerLowHP" | "OwnerFarFromCompanion" | "BossPhaseChange" | "OnRequest",
	Threshold: number?,
}

export type CompanionDef = {
	Id: string,
	LocKey: string,
	Role: "Support" | "Attacker" | "Tank",
	ModelName: string,
	FollowDistance: number,
	MaxHP: number,
	Invulnerable: boolean,
	UnlockQuest: string,
	Abilities: { CompanionAbility },
	PortalAnchors: { string }, -- tags de CollectionService usadas como destino de portal
}

export type NpcDef = {
	Id: string,
	LocKey: string,
	Role: "JobMaster" | "Merchant" | "QuestGiver" | "Smith",
	Zone: string,
	OffersJob: string?,
	Quests: { string }?,
}

local Npcs = {}

Npcs.Companions = {
	-- Raposa-espírito, maga de suporte: portais e buffs de combate.
	Companion_Glimmer_Fox = {
		Id = "Companion_Glimmer_Fox",
		LocKey = "companion.glimmer_fox",
		Role = "Support",
		ModelName = "GlimmerFox",
		FollowDistance = 6,
		MaxHP = 1,
		Invulnerable = true,
		UnlockQuest = "Quest_LanternDen",
		PortalAnchors = { "PortalAnchor_Town", "PortalAnchor_Camp" },
		Abilities = {
			{ Id = "Glimmer_Haste", LocKey = "companion.ability.haste", Kind = "Buff", Cooldown = 25, Range = 30, StatusId = "Buff_Glimmer_Haste", When = "OwnerInCombat" },
			{ Id = "Glimmer_Edge", LocKey = "companion.ability.edge", Kind = "Buff", Cooldown = 30, Range = 30, StatusId = "Buff_Glimmer_Edge", When = "BossPhaseChange" },
			{ Id = "Glimmer_Ward", LocKey = "companion.ability.ward", Kind = "Buff", Cooldown = 40, Range = 30, StatusId = "Buff_Glimmer_Ward", When = "OwnerLowHP", Threshold = 0.35 },
			{ Id = "Glimmer_Mend", LocKey = "companion.ability.mend", Kind = "Heal", Cooldown = 45, Range = 30, Amount = 0.20, When = "OwnerLowHP", Threshold = 0.25 },
			-- Portal de retorno (fora de combate) e portal de reposicionamento (sai da área telegrafada)
			{ Id = "Glimmer_HomePortal", LocKey = "companion.ability.home_portal", Kind = "Portal", Cooldown = 300, Range = 0, When = "OnRequest" },
			{ Id = "Glimmer_Blink", LocKey = "companion.ability.blink", Kind = "Portal", Cooldown = 60, Range = 25, When = "OnRequest" },
		},
	} :: CompanionDef,
}

Npcs.Npcs = {
	Npc_JobMaster_Mercenary = { Id = "Npc_JobMaster_Mercenary", LocKey = "npc.jobmaster_mercenary", Role = "JobMaster", Zone = "Zone_StartTown", OffersJob = "Job_Mercenary" } :: NpcDef,
	Npc_JobMaster_Swordsman = { Id = "Npc_JobMaster_Swordsman", LocKey = "npc.jobmaster_swordsman", Role = "JobMaster", Zone = "Zone_StartTown", OffersJob = "Job_Swordsman" } :: NpcDef,
	Npc_JobMaster_Alchemist = { Id = "Npc_JobMaster_Alchemist", LocKey = "npc.jobmaster_alchemist", Role = "JobMaster", Zone = "Zone_StartTown", OffersJob = "Job_Alchemist" } :: NpcDef,
	Npc_AncestralForge = { Id = "Npc_AncestralForge", LocKey = "npc.ancestral_forge", Role = "Smith", Zone = "Zone_SunkenRuins", OffersJob = "Job_AncestralSmith", Quests = { "Quest_Secret_ForgeOfFirsts" } } :: NpcDef,
	Npc_LanternKeeper = { Id = "Npc_LanternKeeper", LocKey = "npc.lantern_keeper", Role = "QuestGiver", Zone = "Zone_MistForest", Quests = { "Quest_LanternDen" } } :: NpcDef,
}

return Npcs
