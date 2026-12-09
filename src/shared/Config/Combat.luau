--!strict
-- Constantes de combate. Números do vault (02 Design/Sistema de Combate) + extensões.

local Combat = {
	-- Validação de tempo (servidor): quanto o carimbo do cliente pode estar no passado
	MaxLatencyCompensation = 0.30,

	-- Esquiva (Q)
	Dodge = {
		IFrames = 0.25, -- invulnerabilidade
		PerfectWindow = 0.12, -- golpe que chega nos primeiros X s = esquiva perfeita
		Cooldown = 0.6,
		PerfectImpeto = 15,
		PerfectSlowMoDuration = 0.8, -- "tempo de bala" visual no cliente
		PerfectCounterWindow = 1.0, -- golpe seguinte dentro dessa janela é crítico garantido
		DashDistance = 14,
	},

	-- Bloqueio/Parry (F)
	Parry = {
		Window = 0.20,
		Cooldown = 0.45, -- spam de F é punido
		Impeto = 15,
		BlockDamageMultiplier = 0.35, -- bloqueio fora da janela
		BlockPostureMultiplier = 1.2, -- bloqueio enche sua postura
		FailedRequiredMultiplier = 2.0, -- ataque ParryRequired não aparado
		FailedRequiredStun = 1.5,
	},

	-- M1 / pesado
	Light = { Hits = 4, Damage = { 1.0, 1.0, 1.1, 1.5 }, Range = 7, Width = 6, ComboResetTime = 1.1, MinInterval = 0.22, Impeto = 2, FinisherImpeto = 4 },
	Heavy = { Damage = 2.2, Range = 8, Width = 7, MinInterval = 0.9, Impeto = 6, PostureDamage = 60, GuardBreakImpeto = 20 },

	-- Combos aéreos
	Aerial = {
		LaunchHeight = 18, -- studs
		AirborneTime = 1.4, -- alvo fica suspenso; cada golpe aéreo renova parcialmente
		HitExtendTime = 0.35,
		MaxJuggleHits = 8, -- após isso o alvo cai (anti-loop infinito)
		DamageScaling = { 1.0, 1.05, 1.1, 1.15, 1.2, 1.25, 1.3, 1.35 },
		SlamBonus = 1.8, -- finalizador "golpe para baixo"
		BossLaunchPostureRatio = 0.5, -- chefes só são lançados com postura quebrada
	},

	-- Crítico e pontos fracos
	Crit = {
		BaseMultiplier = 1.5,
		WeakPointCritBonus = 0.20, -- +20% de chance de crítico ao acertar ponto fraco
		WeakPointCritMultiplierBonus = 0.5, -- crítico em ponto fraco: multiplicador +0.5
		BackstabMultiplier = 1.25,
	},

	-- Ímpeto (recurso de técnicas)
	Impeto = { Max = 100, Charges = 4, Floor = 30, DecayDelay = 12, DecayPerSecond = 3 },

	-- Postura dos inimigos
	Posture = { RegenPerSecond = 25, RegenDelay = 3, BreakStun = 4, BreakDamageMultiplier = 1.5 },

	-- Estado "em perigo" (combat log)
	InDangerDuration = 60,
}

return Combat
