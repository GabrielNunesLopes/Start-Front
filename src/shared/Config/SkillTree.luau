--!strict
-- Árvore de habilidades / artes marciais. Nós custam Pontos de Habilidade (SP de árvore).
-- Ramos são liberados pelo job ativo (Jobs.SkillBranches); nós já comprados continuam
-- valendo ao trocar de job se Persistent = true.

export type SkillNode = {
	Id: string,
	LocKey: string,
	Branch: string,
	Cost: number,
	MaxRank: number,
	Requires: { string }, -- todos os nós listados precisam estar comprados
	MinLevel: number?,
	MinHiddenDaring: number?, -- nós secretos: só aparecem com Ousadia suficiente
	Persistent: boolean,
	StatPerRank: { [string]: number }?,
	UnlockTechnique: string?,
	Flags: { string }?, -- capacidades especiais lidas pelo CombatService
}

local Nodes: { [string]: SkillNode } = {}

local function node(n: SkillNode)
	Nodes[n.Id] = n
end

-- Ramo Escaramuça (lâminas curtas, crítico)
node({ Id = "Skirmish_KeenEdge", LocKey = "skill.keen_edge", Branch = "Branch_Skirmish", Cost = 1, MaxRank = 5, Requires = {}, Persistent = true, StatPerRank = { CritChance = 0.01 } })
node({ Id = "Skirmish_TwinFang", LocKey = "skill.twin_fang", Branch = "Branch_Skirmish", Cost = 1, MaxRank = 1, Requires = {}, Persistent = true, UnlockTechnique = "Tech_TwinFang" })
node({ Id = "Skirmish_Lethality", LocKey = "skill.lethality", Branch = "Branch_Skirmish", Cost = 2, MaxRank = 5, Requires = { "Skirmish_KeenEdge" }, Persistent = true, StatPerRank = { CritDamage = 0.06 } })
node({ Id = "Skirmish_Anatomy", LocKey = "skill.anatomy", Branch = "Branch_Skirmish", Cost = 3, MaxRank = 1, Requires = { "Skirmish_Lethality" }, MinLevel = 20, Persistent = true, Flags = { "WeakPointSense" } })
node({ Id = "Skirmish_PhantomStep", LocKey = "skill.phantom_step", Branch = "Branch_Skirmish", Cost = 3, MaxRank = 1, Requires = { "Skirmish_TwinFang" }, MinLevel = 15, Persistent = true, UnlockTechnique = "Tech_PhantomStep" })
node({ Id = "Skirmish_ThousandCuts", LocKey = "skill.thousand_cuts", Branch = "Branch_Skirmish", Cost = 5, MaxRank = 1, Requires = { "Skirmish_PhantomStep", "Skirmish_Anatomy" }, MinLevel = 40, Persistent = true, UnlockTechnique = "Tech_ThousandCuts" })

-- Ramo Sobrevivência (esquiva)
node({ Id = "Survival_Footwork", LocKey = "skill.footwork", Branch = "Branch_Survival", Cost = 1, MaxRank = 3, Requires = {}, Persistent = true, StatPerRank = { DodgeWindowBonus = 0.01, MoveSpeed = 0.02 } })
node({ Id = "Survival_AfterImage", LocKey = "skill.after_image", Branch = "Branch_Survival", Cost = 3, MaxRank = 1, Requires = { "Survival_Footwork" }, MinLevel = 15, Persistent = true, Flags = { "PerfectDodgeCounter" } })
node({ Id = "Survival_SecondWind", LocKey = "skill.second_wind", Branch = "Branch_Survival", Cost = 2, MaxRank = 3, Requires = { "Survival_Footwork" }, Persistent = true, StatPerRank = { MaxHP = 15 } })

-- Ramo Lâmina (parry)
node({ Id = "Blade_Guard", LocKey = "skill.guard", Branch = "Branch_Blade", Cost = 1, MaxRank = 3, Requires = {}, Persistent = true, StatPerRank = { ParryWindowBonus = 0.01 } })
node({ Id = "Blade_CounterOath", LocKey = "skill.counter_oath", Branch = "Branch_Blade", Cost = 3, MaxRank = 1, Requires = { "Blade_Guard" }, MinLevel = 15, Persistent = true, UnlockTechnique = "Tech_CounterOath" })
node({ Id = "Blade_IronVerdict", LocKey = "skill.iron_verdict", Branch = "Branch_Blade", Cost = 2, MaxRank = 1, Requires = {}, Persistent = true, UnlockTechnique = "Tech_IronVerdict" })

-- Ramo Aéreo
node({ Id = "Aerial_RisingCrescent", LocKey = "skill.rising_crescent", Branch = "Branch_Aerial", Cost = 1, MaxRank = 1, Requires = {}, Persistent = true, UnlockTechnique = "Tech_RisingCrescent" })
node({ Id = "Aerial_SkyRend", LocKey = "skill.sky_rend", Branch = "Branch_Aerial", Cost = 2, MaxRank = 1, Requires = { "Aerial_RisingCrescent" }, Persistent = true, UnlockTechnique = "Tech_SkyRend" })
node({ Id = "Aerial_Juggler", LocKey = "skill.juggler", Branch = "Branch_Aerial", Cost = 2, MaxRank = 2, Requires = { "Aerial_SkyRend" }, Persistent = true, Flags = { "ExtraJuggle" } })
node({ Id = "Aerial_MeteorDive", LocKey = "skill.meteor_dive", Branch = "Branch_Aerial", Cost = 4, MaxRank = 1, Requires = { "Aerial_SkyRend" }, MinLevel = 25, Persistent = true, UnlockTechnique = "Tech_MeteorDive" })

-- Ramos de profissão
node({ Id = "Alchemy_Distill", LocKey = "skill.distill", Branch = "Branch_Alchemy", Cost = 1, MaxRank = 5, Requires = {}, Persistent = false, Flags = { "AlchemyYield" } })
node({ Id = "Alchemy_PrismBolt", LocKey = "skill.prism_bolt", Branch = "Branch_Alchemy", Cost = 2, MaxRank = 1, Requires = {}, Persistent = true, UnlockTechnique = "Tech_PrismBolt" })
node({ Id = "Forge_UniqueTemper", LocKey = "skill.unique_temper", Branch = "Branch_Forge", Cost = 3, MaxRank = 3, Requires = {}, Persistent = false, Flags = { "UniqueMaterialCrafting" } })

-- Ramo secreto: só aparece com Ousadia alta (ver HiddenStats)
node({ Id = "Daring_Defiance", LocKey = "skill.defiance", Branch = "Branch_Daring", Cost = 3, MaxRank = 3, Requires = {}, MinHiddenDaring = 250, Persistent = true, StatPerRank = { CritDamage = 0.08, Agility = 3 } })
node({ Id = "Daring_Underdog", LocKey = "skill.underdog", Branch = "Branch_Daring", Cost = 5, MaxRank = 1, Requires = { "Daring_Defiance" }, MinHiddenDaring = 600, Persistent = true, Flags = { "UnderdogFury" } })

local SkillTree = {
	Nodes = Nodes,
	PointsPerLevel = 1,
	BonusPointsEvery = 10, -- +1 ponto extra a cada 10 níveis
	AlwaysUnlockedBranches = { "Branch_Daring" }, -- liberado por Ousadia, não por job
	RespecItem = "Item_ForgettingDraught",
}

return SkillTree
