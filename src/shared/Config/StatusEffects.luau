--!strict
-- Status, buffs e maldições. Maldições permanentes vivem no perfil do jogador.

local Types = require(script.Parent.Parent.Util.Types)

local StatusEffects: { [string]: Types.StatusEffectDef } = {
	-- Marca deixada pelo Espreitador do Eclipse. Permanente.
	-- Impede capacete e peitoral, monstros fracos evitam o portador,
	-- e concede bônus grande de agilidade e crítico.
	Curse_Eclipse_Brand = {
		Id = "Curse_Eclipse_Brand",
		LocKey = "status.curse_eclipse_brand",
		Kind = "Curse",
		Permanent = true,
		BlockedSlots = { "Head", "Body" },
		StatMods = {
			Agility = 25,
			Dexterity = 8,
			MoveSpeed = 0.10,
			CritChance = 0.12,
			CritDamage = 0.40,
			DodgeWindowBonus = 0.04,
		},
		StatMultipliers = { Agility = 1.20 },
		Aggro = {
			WeakEnemyLevelGap = 8, -- inimigos 8+ níveis abaixo
			WeakEnemyAggroMultiplier = 0.15, -- raio de detecção x0.15 (quase ignoram)
		},
		Removable = { ByQuest = "Quest_Secret_EclipseRequiem" },
	},

	-- Buffs do companheiro (aplicados pelo CompanionService)
	Buff_Glimmer_Haste = {
		Id = "Buff_Glimmer_Haste",
		LocKey = "status.buff_glimmer_haste",
		Kind = "Buff",
		Permanent = false,
		Duration = 12,
		StatMods = { MoveSpeed = 0.15, Agility = 6 },
	},
	Buff_Glimmer_Edge = {
		Id = "Buff_Glimmer_Edge",
		LocKey = "status.buff_glimmer_edge",
		Kind = "Buff",
		Permanent = false,
		Duration = 10,
		StatMods = { CritChance = 0.10, CritDamage = 0.20 },
	},
	Buff_Glimmer_Ward = {
		Id = "Buff_Glimmer_Ward",
		LocKey = "status.buff_glimmer_ward",
		Kind = "Buff",
		Permanent = false,
		Duration = 8,
		StatMods = { Vitality = 30, ParryWindowBonus = 0.03 },
	},

	-- Debuffs de chefes
	Debuff_ShadowBleed = {
		Id = "Debuff_ShadowBleed",
		LocKey = "status.debuff_shadow_bleed",
		Kind = "Debuff",
		Permanent = false,
		Duration = 6,
		StatMods = { MoveSpeed = -0.10 },
	},
	Debuff_Stagger = {
		Id = "Debuff_Stagger",
		LocKey = "status.debuff_stagger",
		Kind = "Debuff",
		Permanent = false,
		Duration = 1.5,
		StatMods = { MoveSpeed = -1 },
	},
	Debuff_Drenched = {
		Id = "Debuff_Drenched",
		LocKey = "status.debuff_drenched",
		Kind = "Debuff",
		Permanent = false,
		Duration = 10,
		StatMods = { MoveSpeed = -0.08, DodgeWindowBonus = -0.03 },
	},
}

return StatusEffects
