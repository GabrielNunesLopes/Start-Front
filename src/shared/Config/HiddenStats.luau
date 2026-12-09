--!strict
-- Atributo oculto "Ousadia" (Stat_Daring). Nunca replicado ao cliente como número.
-- Sobe ao vencer inimigos acima do seu nível; aumenta chance de encontros raros
-- e libera missões secretas por limiar.

local HiddenStats = {
	Daring = {
		Id = "Stat_Daring",
		Max = 9999,
		-- Ganho por abate: Base * (diferença de nível) ^ Exponent, só se inimigo > jogador
		MinLevelGap = 1,
		Base = 1.5,
		Exponent = 1.35,
		PerKillCap = 60,
		-- Bônus quando o jogador vence sozinho (sem party) ou sem sofrer dano
		SoloMultiplier = 1.5,
		NoDamageMultiplier = 1.3,
		-- Proteção contra farm: retorno decrescente no mesmo tipo de inimigo por dia
		SameMobDailySoftCap = 25,
		SoftCapMultiplier = 0.2,
		-- Encontros raros: bônus multiplicativo na chance de spawn
		RareChancePerPoint = 0.0008, -- 1000 de Ousadia = +80%
		RareChanceMaxBonus = 1.5,
	},

	-- Limiares de missões secretas
	SecretQuestThresholds = {
		{ Daring = 100, QuestId = "Quest_Secret_WhisperingStone" },
		{ Daring = 250, QuestId = "Quest_Secret_HuntersOath" },
		{ Daring = 400, QuestId = "Quest_Secret_ForgeOfFirsts" },
		{ Daring = 700, QuestId = "Quest_Secret_SunkenBell" },
		{ Daring = 1200, QuestId = "Quest_Secret_BeyondTheTide" },
	},

	-- Dicas sutis (sem número) mostradas ao jogador quando a Ousadia sobe de faixa
	FlavorTiers = {
		{ Daring = 0, LocKey = "daring.tier0" },
		{ Daring = 100, LocKey = "daring.tier1" },
		{ Daring = 400, LocKey = "daring.tier2" },
		{ Daring = 1000, LocKey = "daring.tier3" },
	},
}

return HiddenStats
