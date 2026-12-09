--!strict
-- Soma de blocos de atributos e fórmulas puras (sem acesso a instâncias),
-- para poder testar fora do Studio.

local Types = require(script.Parent.Types)
type StatBlock = Types.StatBlock

local StatMath = {}

StatMath.STAT_KEYS = {
	"MaxHP", "Strength", "Agility", "Vitality", "Dexterity", "Intellect",
	"MoveSpeed", "CritChance", "CritDamage", "DodgeWindowBonus", "ParryWindowBonus", "ImpetoMax",
}

function StatMath.Add(into: { [string]: number }, block: StatBlock?, scale: number?)
	if not block then
		return
	end
	local s = scale or 1
	for _, key in StatMath.STAT_KEYS do
		local v = (block :: any)[key]
		if v then
			into[key] = (into[key] or 0) + v * s
		end
	end
end

function StatMath.ApplyMultipliers(into: { [string]: number }, mults: { [string]: number }?)
	if not mults then
		return
	end
	for key, m in mults do
		into[key] = (into[key] or 0) * m
	end
end

-- Crítico derivado: cada ponto de Agilidade/Destreza soma um pouco à chance.
function StatMath.DerivedCritChance(stats: { [string]: number }): number
	local c = (stats.CritChance or 0) + (stats.Agility or 0) * 0.0015 + (stats.Dexterity or 0) * 0.001
	return math.clamp(c, 0, 0.85)
end

function StatMath.DerivedCritMultiplier(stats: { [string]: number }, baseMultiplier: number): number
	return baseMultiplier + (stats.CritDamage or 0)
end

-- Mitigação simples por Vitalidade (retorno decrescente).
function StatMath.Mitigation(stats: { [string]: number }): number
	local vit = stats.Vitality or 0
	return vit / (vit + 120)
end

return StatMath
