--!strict
-- Progressão: XP/nível, jobs, árvore de habilidades/artes marciais e o atributo
-- oculto Ousadia (Stat_Daring).
--
-- Ousadia NUNCA é enviada ao cliente como número. O jogador só percebe por:
--   • mensagens de "faixa" (FlavorTiers) quando sobe de faixa
--   • missões secretas que aparecem
--   • nós secretos da árvore que passam a ser listados
--   • encontros raros mais frequentes

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HiddenStats = require(Shared.Config.HiddenStats)
local SkillTree = require(Shared.Config.SkillTree)
local Jobs = require(Shared.Config.Jobs)
local Characters = require(Shared.Config.Characters)
local Quests = require(Shared.Config.Quests)
local Npcs = require(Shared.Config.Npcs)
local Net = require(Shared.Util.Net)
local Registry = require(script.Parent.Registry)

local ProgressionService = {}

local D = HiddenStats.Daring
local MAX_LEVEL = 100

local notify: RemoteEvent
local treeEvent: RemoteEvent

local function data(player: Player): any?
	return Registry.Get("DataService"):Get(player)
end

---------------------------------------------------------------------------
-- Fórmulas puras (exportadas para testes)
---------------------------------------------------------------------------
function ProgressionService.XpToNext(level: number): number
	return math.floor(100 * level ^ 1.6)
end

function ProgressionService.DaringForKill(enemyLevel: number, playerLevel: number, solo: boolean, noDamage: boolean, sameMobKillsToday: number): number
	local gap = enemyLevel - playerLevel
	if gap < D.MinLevelGap then
		return 0
	end
	local gain = math.min(D.PerKillCap, D.Base * gap ^ D.Exponent)
	if solo then
		gain *= D.SoloMultiplier
	end
	if noDamage then
		gain *= D.NoDamageMultiplier
	end
	if sameMobKillsToday >= D.SameMobDailySoftCap then
		gain *= D.SoftCapMultiplier
	end
	return gain
end

---------------------------------------------------------------------------
-- Ousadia
---------------------------------------------------------------------------
local function flavorTierIndex(value: number): number
	local idx = 1
	for i, tier in HiddenStats.FlavorTiers do
		if value >= tier.Daring then
			idx = i
		end
	end
	return idx
end

function ProgressionService:GetDaring(player: Player): number
	local d = data(player)
	return d and d.Hidden.Daring or 0
end

function ProgressionService:AddDaring(player: Player, amount: number)
	local d = data(player)
	if not d or amount <= 0 then
		return
	end
	local before = d.Hidden.Daring
	local after = math.min(D.Max, before + amount)
	d.Hidden.Daring = after

	-- Faixa nova: só texto de ambientação
	if flavorTierIndex(after) > flavorTierIndex(before) then
		notify:FireClient(player, "DaringTier", HiddenStats.FlavorTiers[flavorTierIndex(after)].LocKey)
	end

	-- Missões secretas por limiar
	for _, th in HiddenStats.SecretQuestThresholds do
		if before < th.Daring and after >= th.Daring then
			self:UnlockQuest(player, th.QuestId)
		end
	end
end

-- Multiplicador aplicado à chance de spawn de encontros raros/únicos
function ProgressionService:GetRareChanceMultiplier(player: Player): number
	return 1 + math.min(D.RareChanceMaxBonus, self:GetDaring(player) * D.RareChancePerPoint)
end

local function today(): number
	return math.floor(os.time() / 86400)
end

function ProgressionService:OnEnemyDefeated(player: Player, enemyLevel: number, mobKey: string, solo: boolean)
	local d = data(player)
	if not d then
		return
	end
	local hidden = d.Hidden
	if hidden.DaringDay ~= today() then
		hidden.DaringDay = today()
		hidden.DaringDaily = {}
	end
	local count = hidden.DaringDaily[mobKey] or 0
	hidden.DaringDaily[mobKey] = count + 1

	-- "Sem dano" aproximado: vida cheia no momento do abate
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local noDamage = hum ~= nil and hum.Health >= hum.MaxHealth
	self:AddDaring(player, ProgressionService.DaringForKill(enemyLevel, d.Level, solo, noDamage, count))
end

---------------------------------------------------------------------------
-- XP / nível / job
---------------------------------------------------------------------------
function ProgressionService:AddXp(player: Player, amount: number)
	local d = data(player)
	if not d or amount <= 0 then
		return
	end
	d.XP += amount
	local leveled = false
	while d.Level < MAX_LEVEL and d.XP >= ProgressionService.XpToNext(d.Level) do
		d.XP -= ProgressionService.XpToNext(d.Level)
		d.Level += 1
		d.SkillTree.Points += SkillTree.PointsPerLevel + (if d.Level % SkillTree.BonusPointsEvery == 0 then 1 else 0)
		leveled = true
	end

	-- XP de job (metade)
	local job = Jobs[d.Jobs.Active]
	if job then
		local jl = d.Jobs.Levels[job.Id] or 1
		local jx = (d.Jobs.Xp[job.Id] or 0) + amount * 0.5
		while jl < job.MaxJobLevel and jx >= ProgressionService.XpToNext(jl) do
			jx -= ProgressionService.XpToNext(jl)
			jl += 1
			leveled = true
		end
		d.Jobs.Levels[job.Id] = jl
		d.Jobs.Xp[job.Id] = jx
	end

	player:SetAttribute("Level", d.Level)
	if leveled then
		Registry.Get("StatService"):Refresh(player)
		notify:FireClient(player, "LevelUp", { Level = d.Level, JobLevel = d.Jobs.Levels[d.Jobs.Active], Points = d.SkillTree.Points })
	end
end

local function meetsJobRequirements(d: any, job: Jobs.JobDef): (boolean, string?)
	local r = job.Requirements
	if r.Level and d.Level < r.Level then
		return false, "Level"
	end
	if r.Quest and not d.Quests.Completed[r.Quest] then
		return false, "Quest"
	end
	if r.Daring and d.Hidden.Daring < r.Daring then
		return false, "Hidden" -- não revela o motivo real
	end
	for jobId, lvl in r.JobLevels or {} do
		if (d.Jobs.Levels[jobId] or 0) < lvl then
			return false, "JobLevel"
		end
	end
	return true, nil
end

-- Troca de job: precisa estar perto de um NPC (tag "JobMaster", atributo NpcId) que ofereça o job
function ProgressionService:ChangeJob(player: Player, jobId: string): (boolean, string?)
	local d = data(player)
	local job = Jobs[jobId]
	if not d or not job then
		return false, "Invalid"
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local nearMaster = false
	for _, npc in CollectionService:GetTagged("JobMaster") do
		local npcDef = Npcs.Npcs[npc:GetAttribute("NpcId") :: string]
		local pivot = (npc :: any):GetPivot()
		if npcDef and npcDef.OffersJob == jobId and root and (pivot.Position - root.Position).Magnitude < 14 then
			nearMaster = true
			break
		end
	end
	if not nearMaster then
		return false, "NoMaster"
	end
	local ok, reason = meetsJobRequirements(d, job)
	if not ok then
		return false, reason
	end
	d.Jobs.Active = jobId
	d.Jobs.Levels[jobId] = d.Jobs.Levels[jobId] or 1
	Registry.Get("StatService"):Refresh(player)
	return true, nil
end

---------------------------------------------------------------------------
-- Árvore de habilidades
---------------------------------------------------------------------------
local function branchAvailable(d: any, branch: string): boolean
	if table.find(SkillTree.AlwaysUnlockedBranches, branch) then
		return true
	end
	local job = Jobs[d.Jobs.Active]
	return job ~= nil and table.find(job.SkillBranches, branch) ~= nil
end

local function nodeVisible(d: any, node: SkillTree.SkillNode): boolean
	return node.MinHiddenDaring == nil or d.Hidden.Daring >= node.MinHiddenDaring
end

function ProgressionService:PurchaseNode(player: Player, nodeId: string): (boolean, string?)
	local d = data(player)
	local node = SkillTree.Nodes[nodeId]
	if not d or not node or not nodeVisible(d, node) then
		return false, "Invalid"
	end
	local rank = d.SkillTree.Ranks[nodeId] or 0
	if rank >= node.MaxRank then
		return false, "MaxRank"
	end
	if not branchAvailable(d, node.Branch) then
		return false, "BranchLocked"
	end
	if node.MinLevel and d.Level < node.MinLevel then
		return false, "Level"
	end
	for _, req in node.Requires do
		if (d.SkillTree.Ranks[req] or 0) < 1 then
			return false, "Requires"
		end
	end
	if d.SkillTree.Points < node.Cost then
		return false, "Points"
	end
	d.SkillTree.Points -= node.Cost
	d.SkillTree.Ranks[nodeId] = rank + 1
	Registry.Get("StatService"):Refresh(player)
	return true, nil
end

-- Respec: consome o item e devolve todos os pontos
function ProgressionService:Respec(player: Player): boolean
	local d = data(player)
	if not d then
		return false
	end
	for i, e in d.Inventory do
		if e.ItemId == SkillTree.RespecItem then
			e.Count = (e.Count or 1) - 1
			if e.Count <= 0 then
				table.remove(d.Inventory, i)
			end
			for nodeId, rank in d.SkillTree.Ranks do
				local n = SkillTree.Nodes[nodeId]
				if n then
					d.SkillTree.Points += n.Cost * rank
				end
			end
			d.SkillTree.Ranks = {}
			Registry.Get("StatService"):Refresh(player)
			return true
		end
	end
	return false
end

-- Lista de nós que o cliente pode ver (nós secretos sem Ousadia ficam de fora)
function ProgressionService:GetVisibleTree(player: Player): any
	local d = data(player)
	if not d then
		return nil
	end
	local nodes = {}
	for id, n in SkillTree.Nodes do
		if nodeVisible(d, n) then
			nodes[id] = {
				Branch = n.Branch,
				Cost = n.Cost,
				MaxRank = n.MaxRank,
				Requires = n.Requires,
				MinLevel = n.MinLevel,
				LocKey = n.LocKey,
				Rank = d.SkillTree.Ranks[id] or 0,
				Available = branchAvailable(d, n.Branch),
			}
		end
	end
	return { Points = d.SkillTree.Points, Nodes = nodes }
end

function ProgressionService:HasTechnique(player: Player, techId: string): boolean
	local d = data(player)
	if not d then
		return false
	end
	local arch = Characters[d.Character.Archetype]
	if arch and table.find(arch.StartingTechniques, techId) then
		return true
	end
	for nodeId, rank in d.SkillTree.Ranks do
		local n = SkillTree.Nodes[nodeId]
		if n and rank > 0 and n.UnlockTechnique == techId and (n.Persistent or branchAvailable(d, n.Branch)) then
			return true
		end
	end
	return false
end

---------------------------------------------------------------------------
-- Missões (gancho mínimo até existir um QuestService)
---------------------------------------------------------------------------
function ProgressionService:UnlockQuest(player: Player, questId: string)
	local d = data(player)
	local q = Quests[questId]
	if not d or not q or d.Quests.Completed[questId] or d.Quests.Active[questId] then
		return
	end
	d.Quests.Active[questId] = true
	notify:FireClient(player, if q.Secret then "SecretQuest" else "Quest", q.LocKey)
end

function ProgressionService:CompleteQuest(player: Player, questId: string)
	local d = data(player)
	local q = Quests[questId]
	if not d or not q or not d.Quests.Active[questId] then
		return
	end
	d.Quests.Active[questId] = nil
	d.Quests.Completed[questId] = true
	local r = q.Rewards
	if r.Xp then
		self:AddXp(player, r.Xp)
	end
	if r.Gold then
		d.Gold += r.Gold
	end
	if r.SkillPoints then
		d.SkillTree.Points += r.SkillPoints
	end
	if r.Companion then
		d.Companions.Unlocked[r.Companion] = true
	end
	if r.RemoveStatus then
		Registry.Get("StatusService"):Remove(player, r.RemoveStatus)
	end
	for _, itemId in r.Items or {} do
		Registry.Get("EquipmentService"):GiveItem(player, itemId)
	end
end

---------------------------------------------------------------------------
function ProgressionService:Init()
	notify = Net.Event("Progression.Notify")
	treeEvent = Net.Event("Skill.Tree")

	Net.OnServer("Skill.RequestTree", 2, function(player)
		treeEvent:FireClient(player, self:GetVisibleTree(player))
	end)
	Net.OnServer("Skill.Purchase", 4, function(player, nodeId)
		if type(nodeId) ~= "string" then
			return
		end
		local ok, reason = self:PurchaseNode(player, nodeId)
		notify:FireClient(player, "SkillPurchase", { Ok = ok, Reason = reason, Node = nodeId })
		treeEvent:FireClient(player, self:GetVisibleTree(player))
	end)
	Net.OnServer("Skill.Respec", 1, function(player)
		if self:Respec(player) then
			treeEvent:FireClient(player, self:GetVisibleTree(player))
		end
	end)
	Net.OnServer("Job.Change", 1, function(player, jobId)
		if type(jobId) ~= "string" then
			return
		end
		local ok, reason = self:ChangeJob(player, jobId)
		notify:FireClient(player, "JobChange", { Ok = ok, Reason = reason, Job = jobId })
	end)
end

function ProgressionService:Start()
	Registry.Get("DataService"):OnLoaded(function(player, d)
		player:SetAttribute("Level", d.Level)
	end)

	-- Abates de mobs comuns (chefes únicos são tratados no BossService)
	Registry.Get("CombatService"):OnKill(function(model: Model, contributors: { [Player]: number })
		-- Chefes únicos: BossService. Clones de chefe: sem recompensa (evita farm).
		if model:GetAttribute("UniqueId") or model:GetAttribute("Clone") or model:GetAttribute("Summoned") then
			return
		end
		local level = (model:GetAttribute("Level") :: number?) or 1
		local xp = (model:GetAttribute("XpReward") :: number?) or level * 20
		local mobKey = (model:GetAttribute("MobId") :: string?) or model.Name
		local total, count = 0, 0
		for _, dmg in contributors do
			total += dmg
			count += 1
		end
		for player, dmg in contributors do
			if player.Parent then
				self:AddXp(player, math.floor(xp * (0.5 + 0.5 * dmg / math.max(1, total))))
				self:OnEnemyDefeated(player, level, mobKey, count == 1)
			end
		end
	end)
end

return ProgressionService
