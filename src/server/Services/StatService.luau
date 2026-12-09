--!strict
-- Calcula os atributos finais do jogador:
-- arquétipo + crescimento por nível + job + passivas + árvore + equipamento + status.
-- Resultado em cache; UI recebe atributos públicos (Ousadia nunca é exposta).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Characters = require(Shared.Config.Characters)
local Jobs = require(Shared.Config.Jobs)
local SkillTree = require(Shared.Config.SkillTree)
local StatMath = require(Shared.Util.StatMath)
local Registry = require(script.Parent.Registry)

local StatService = {}

local BASE_WALKSPEED = 16

type Computed = { Stats: { [string]: number }, Flags: { [string]: number }, Extras: { [string]: number } }
local cache: { [Player]: Computed } = {}

function StatService:Compute(player: Player): Computed
	local data = Registry.Get("DataService"):Get(player)
	local stats: { [string]: number } = {}
	local flags: { [string]: number } = {}
	local extras: { [string]: number } = {} -- efeitos de passivas que não são atributos (GoldFind etc.)
	if not data then
		return { Stats = stats, Flags = flags, Extras = extras }
	end

	local arch = Characters[data.Character.Archetype] or Characters.Archetype_Duelist
	StatMath.Add(stats, arch.BaseStats)
	StatMath.Add(stats, arch.GrowthPerLevel, (data.Level or 1) - 1)

	-- Job ativo
	local job = Jobs[data.Jobs.Active]
	if job then
		local jobLevel = data.Jobs.Levels[job.Id] or 1
		StatMath.Add(stats, job.StatGrowth :: any, jobLevel - 1)
		for _, passive in job.Passives do
			if jobLevel >= passive.AtLevel then
				for k, v in passive.Effect do
					if table.find(StatMath.STAT_KEYS, k) then
						stats[k] = (stats[k] or 0) + v
					else
						extras[k] = (extras[k] or 0) + v
					end
				end
			end
		end
	end

	-- Árvore de habilidades
	local active = job and job.SkillBranches or {}
	for nodeId, rank in data.SkillTree.Ranks do
		local n = SkillTree.Nodes[nodeId]
		if n and rank > 0 then
			local branchActive = n.Persistent
				or table.find(active, n.Branch) ~= nil
				or table.find(SkillTree.AlwaysUnlockedBranches, n.Branch) ~= nil
			if branchActive then
				StatMath.Add(stats, n.StatPerRank :: any, rank)
				for _, f in n.Flags or {} do
					flags[f] = (flags[f] or 0) + rank
				end
			end
		end
	end

	-- Equipamento
	local equipment = Registry.Get("EquipmentService")
	StatMath.Add(stats, equipment:GetStatBonus(player))

	-- Status (maldições permanentes + buffs/debuffs)
	local status = Registry.Get("StatusService")
	local mults: { [string]: number } = {}
	for _, def in status:GetActiveDefs(player) do
		StatMath.Add(stats, def.StatMods)
		for k, m in def.StatMultipliers or {} do
			mults[k] = (mults[k] or 1) * m
		end
	end
	StatMath.ApplyMultipliers(stats, mults)

	local result = { Stats = stats, Flags = flags, Extras = extras }
	cache[player] = result
	return result
end

function StatService:Get(player: Player): Computed
	return cache[player] or self:Compute(player)
end

-- Recalcula e aplica no Humanoid + atributos públicos para a UI
function StatService:Refresh(player: Player)
	local c = self:Compute(player)
	local s = c.Stats
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if hum then
		local ratio = if hum.MaxHealth > 0 then hum.Health / hum.MaxHealth else 1
		hum.MaxHealth = math.max(1, s.MaxHP or 100)
		hum.Health = hum.MaxHealth * ratio
		hum.WalkSpeed = math.max(0, BASE_WALKSPEED * (1 + (s.MoveSpeed or 0)))
	end
	player:SetAttribute("Stat_Agility", math.floor(s.Agility or 0))
	player:SetAttribute("Stat_Strength", math.floor(s.Strength or 0))
	player:SetAttribute("Stat_CritChance", StatMath.DerivedCritChance(s))
	player:SetAttribute("Stat_ImpetoMax", 100 + (s.ImpetoMax or 0))
end

function StatService:Start()
	Registry.Get("DataService"):OnLoaded(function(player)
		self:Refresh(player)
		player.CharacterAdded:Connect(function()
			task.defer(self.Refresh, self, player)
		end)
		if player.Character then
			self:Refresh(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		cache[p] = nil
	end)
end

return StatService
