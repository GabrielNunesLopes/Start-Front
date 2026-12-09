--!strict
-- Monstros Únicos: condições de spawn, encontro (arena), fases, IA de ataques
-- telegrafados e distribuição de recompensas exclusivas.
--
-- Montagem no Studio:
--   • Ponto de spawn: Part com tag "BossSpawn" e atributo UniqueId = "<Id do chefe>"
--   • Modelo: ReplicatedStorage.Assets.Bosses.<ModelName> (com HumanoidRootPart + Humanoid).
--     Sem o modelo, um placeholder é gerado para teste.
--   • Peças de ponto fraco: mesmo nome das chaves em WeakPoints, ou atributo WeakPoint=<mult>
--   • Clima/hora: Lighting.ClockTime e workspace:GetAttribute("Weather")

local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UniqueMonsters = require(Shared.Config.UniqueMonsters)
local Types = require(Shared.Util.Types)
local Net = require(Shared.Util.Net)
local Shapes = require(Shared.Util.Shapes)
local Registry = require(script.Parent.Registry)
local BossMechanics = require(script.Parent.BossMechanics)

type UniqueMonsterDef = Types.UniqueMonsterDef
type BossAttackDef = Types.BossAttackDef

local BossService = {}

local SELF_TELEGRAPH = { TargetEachPlayer = true, SafeZones = true }
local MIN_CONTRIBUTION = 0.03 -- 3% do dano total para receber recompensa
local LEASH_EMPTY_TIME = 60 -- arena vazia por X s = chefe some

local telegraphEvent: RemoteEvent
local phaseEvent: RemoteEvent
local effectEvent: RemoteEvent

local encounters: { [Model]: any } = {}
local lastDefeatAt: { [string]: number } = {}
local firstKillStore: DataStore? = nil

---------------------------------------------------------------------------
-- Encontro
---------------------------------------------------------------------------
local Encounter = {}
Encounter.__index = Encounter

function Encounter:PlayersInArena(): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 and (root.Position - self.Center).Magnitude <= self.Radius then
			table.insert(out, p)
		end
	end
	return out
end

function Encounter:Effect(kind: string, data: any?)
	for _, p in self:PlayersInArena() do
		effectEvent:FireClient(p, kind, self.Model, data)
	end
end

function Encounter:EffectTo(player: Player, kind: string, data: any?)
	effectEvent:FireClient(player, kind, self.Model, data)
end

-- Estado da arena replicado como atributos nos jogadores presentes (cliente aplica)
function Encounter:SetArenaState(patch: { [string]: any })
	for k, v in patch do
		self.ArenaState[k] = v
	end
	for k, v in self.ArenaState do
		self.Model:SetAttribute("Arena_" .. k, v)
	end
end

-- Alvo: jogador mais próximo; quem tem redução de aggro (ex.: maldição) é preterido
function Encounter:PickTarget(): Model?
	local status = Registry.Get("StatusService")
	local best, bestScore = nil, math.huge
	for _, p in self:PlayersInArena() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local aggro = status:GetAggroMultiplier(p, self.Def.Level, (p:GetAttribute("Level") :: number?) or 1)
			local score = (root.Position - self.Root.Position).Magnitude / math.max(0.05, aggro)
			if score < bestScore then
				best, bestScore = p.Character, score
			end
		end
	end
	return best
end

function Encounter:FaceTowards(target: Model): CFrame
	local tRoot = target:FindFirstChild("HumanoidRootPart") :: BasePart
	local pos = self.Root.Position
	local look = Vector3.new(tRoot.Position.X, pos.Y, tRoot.Position.Z)
	if (look - pos).Magnitude > 0.1 then
		self.Root.CFrame = CFrame.lookAt(pos, look)
	end
	return self.Root.CFrame
end

function Encounter:Telegraph(attack: BossAttackDef, origin: CFrame, duration: number)
	local payload = {
		AttackId = attack.Id,
		LocKey = attack.LocKey,
		Shape = attack.Shape,
		CFrame = origin,
		Range = if attack.Shape == "Arena" then self.Radius else attack.Range,
		Width = attack.Width,
		Angle = attack.Angle,
		Duration = duration,
		ParryRequired = attack.ParryRequired,
		Parryable = attack.Parryable,
	}
	for _, p in self:PlayersInArena() do
		telegraphEvent:FireClient(p, self.Model, payload)
	end
end

function Encounter:TelegraphSafe(position: Vector3, radius: number, duration: number)
	for _, p in self:PlayersInArena() do
		telegraphEvent:FireClient(p, self.Model, { Shape = "SafeCircle", CFrame = CFrame.new(position), Range = radius, Duration = duration })
	end
end

local function inShape(enc: any, attack: BossAttackDef, origin: CFrame, pos: Vector3): boolean
	return Shapes.Contains(attack :: any, origin, pos, enc.Center, enc.Radius)
end

function Encounter:MakeIncoming(attack: BossAttackDef): any
	local phase = self.Def.Phases[self.PhaseIndex]
	return {
		Damage = attack.Damage * (phase.DamageMultiplier or 1),
		PostureDamage = attack.PostureDamage,
		Parryable = attack.Parryable,
		ParryRequired = attack.ParryRequired,
		Dodgeable = attack.Dodgeable,
		Element = attack.Element,
		Attacker = self.Model,
		OnHit = self.NextOnHit,
	}
end

-- Golpe padrão: resolve contra todos os jogadores dentro da forma
function Encounter:Strike(attack: BossAttackDef, origin: CFrame): { string }
	local combat = Registry.Get("CombatService")
	local outcomes = {}
	local incoming = self:MakeIncoming(attack)
	for _, p in self:PlayersInArena() do
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if char and root and inShape(self, attack, origin, root.Position) then
			table.insert(outcomes, combat:ResolveIncoming(char, incoming))
		end
	end
	return outcomes
end

function Encounter:SummonClones(count: number, cloneHP: number, lifetime: number)
	local combat = Registry.Get("CombatService")
	for _ = 1, count do
		local clone = self.Model:Clone()
		clone.Name = self.Model.Name .. "_Clone"
		clone:SetAttribute("UniqueId", nil)
		clone:SetAttribute("Clone", true)
		clone:SetAttribute("Level", self.Def.Level)
		clone:SetAttribute("XpReward", 0)
		local hum = clone:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.MaxHealth = cloneHP
			hum.Health = cloneHP
		end
		local angle = math.random() * math.pi * 2
		local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * math.random(10, math.floor(self.Radius * 0.6))
		clone:PivotTo(CFrame.new(self.Center + offset + Vector3.new(0, 3, 0)))
		clone.Parent = workspace
		table.insert(self.Clones, clone)

		-- IA simples do clone: golpeia o mais próximo com 40% do dano
		task.spawn(function()
			local expires = os.clock() + lifetime
			local cloneAttack = self.Def.Attacks[next(self.Def.Attacks) :: string]
			while clone.Parent and os.clock() < expires and hum and hum.Health > 0 and self.Alive do
				task.wait(2.5)
				local cRoot = clone:FindFirstChild("HumanoidRootPart") :: BasePart?
				local closest, dist = nil, 12
				for _, p in self:PlayersInArena() do
					local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
					if r and cRoot and (r.Position - cRoot.Position).Magnitude < dist then
						closest, dist = p.Character, (r.Position - cRoot.Position).Magnitude
					end
				end
				if closest and cloneAttack then
					local inc = self:MakeIncoming(cloneAttack)
					inc.Damage *= 0.4
					inc.Attacker = clone
					combat:ResolveIncoming(closest, inc)
				end
			end
			if clone.Parent then
				clone:Destroy()
			end
		end)
	end
	-- "Uma só é real": o chefe troca de lugar com um clone aleatório
	local swap = self.Clones[math.random(1, #self.Clones)]
	if swap and swap.Parent then
		local a, b = self.Model:GetPivot(), swap:GetPivot()
		self.Model:PivotTo(b)
		swap:PivotTo(a)
	end
	self:Effect("Clones", { Count = count })
end

---------------------------------------------------------------------------
-- Fases
---------------------------------------------------------------------------
local function applyPhaseSpeed(enc: any)
	local phase = enc.Def.Phases[enc.PhaseIndex]
	enc.Humanoid.WalkSpeed = enc.Def.BaseWalkSpeed * (phase.SpeedMultiplier or 1)
end

local function enterPhase(enc: any, index: number)
	enc.PhaseIndex = index
	local phase = enc.Def.Phases[index]
	enc.Model:SetAttribute("Phase", index)
	applyPhaseSpeed(enc)
	if phase.TransitionInvuln then
		enc.Model:SetAttribute("Invulnerable", true)
		task.delay(phase.TransitionInvuln, function()
			if enc.Alive then
				enc.Model:SetAttribute("Invulnerable", false)
			end
		end)
	end
	for _, p in enc:PlayersInArena() do
		phaseEvent:FireClient(p, enc.Model, index, phase.LocKey)
	end
	for _, entry in phase.OnEnter do
		local fn = BossMechanics.Phase[entry.Mechanic]
		if fn then
			task.spawn(fn, enc, entry.Args or {})
		else
			warn("[BossService] mecânica de fase desconhecida:", entry.Mechanic)
		end
	end
end

local function checkPhase(enc: any)
	local ratio = enc.Humanoid.Health / enc.Humanoid.MaxHealth
	local nextIndex = enc.PhaseIndex + 1
	local nextPhase = enc.Def.Phases[nextIndex]
	if nextPhase and ratio <= nextPhase.HpThreshold then
		enterPhase(enc, nextIndex)
	end
end

---------------------------------------------------------------------------
-- IA
---------------------------------------------------------------------------
local function chooseAttack(enc: any): BossAttackDef?
	local def: UniqueMonsterDef = enc.Def
	while #enc.ForcedQueue > 0 do
		local id = table.remove(enc.ForcedQueue, 1)
		if def.Attacks[id] then
			return def.Attacks[id]
		end
	end
	local phase = def.Phases[enc.PhaseIndex]
	local t = os.clock()
	local pool, total = {}, 0
	for _, id in phase.Attacks do
		local a = def.Attacks[id]
		if a and (enc.ReadyAt[id] or 0) <= t then
			table.insert(pool, a)
			total += a.Weight
		end
	end
	if total <= 0 then
		return nil
	end
	local roll = math.random() * total
	for _, a in pool do
		roll -= a.Weight
		if roll <= 0 then
			return a
		end
	end
	return pool[#pool]
end

local function approach(enc: any, target: Model, range: number)
	local tRoot = target:FindFirstChild("HumanoidRootPart") :: BasePart?
	local deadline = os.clock() + 3
	while tRoot and enc.Alive and os.clock() < deadline do
		if (tRoot.Position - enc.Root.Position).Magnitude <= range then
			break
		end
		enc.Humanoid:MoveTo(tRoot.Position)
		task.wait(0.15)
	end
	enc.Humanoid:MoveTo(enc.Root.Position)
end

local function runAI(enc: any)
	local combat = Registry.Get("CombatService")
	local emptySince: number? = nil
	while enc.Alive do
		task.wait(0.1)
		if combat:IsStunned(enc.Model) then
			continue
		end
		local target = enc:PickTarget()
		if not target then
			emptySince = emptySince or os.clock()
			if os.clock() - (emptySince :: number) > LEASH_EMPTY_TIME then
				BossService:Despawn(enc, "Leash")
				return
			end
			continue
		end
		emptySince = nil

		local attack = chooseAttack(enc)
		if not attack then
			continue
		end
		local phase = enc.Def.Phases[enc.PhaseIndex]
		local speed = phase.SpeedMultiplier or 1

		if attack.Shape ~= "Arena" and not SELF_TELEGRAPH[attack.Mechanic or ""] then
			approach(enc, target, math.max(6, attack.Range * 0.8))
		end
		if not enc.Alive or combat:IsStunned(enc.Model) then
			continue
		end

		enc.ReadyAt[attack.Id] = os.clock() + attack.Cooldown
		enc.NextOnHit = nil
		local origin = if attack.Shape == "Arena" then CFrame.new(enc.Center) else enc:FaceTowards(target)
		local mech = attack.Mechanic and BossMechanics.Attack[attack.Mechanic]

		if not SELF_TELEGRAPH[attack.Mechanic or ""] then
			local tele = attack.Telegraph / speed
			enc:Telegraph(attack, origin, tele)
			task.wait(tele)
			if not enc.Alive or combat:IsStunned(enc.Model) then
				continue -- atordoado durante o aviso cancela o golpe
			end
		end

		local handled = false
		if mech then
			handled = mech(enc, attack, attack.MechanicArgs or {})
		end
		if not handled then
			enc:Strike(attack, origin)
		end
		task.wait(0.6 / speed) -- recuperação (janela de punição)
	end
end

---------------------------------------------------------------------------
-- Spawn / despawn / recompensas
---------------------------------------------------------------------------
local function buildPlaceholder(def: UniqueMonsterDef): Model
	local model = Instance.new("Model")
	model.Name = def.ModelName
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(6, 8, 6)
	root.Color = Color3.fromRGB(60, 30, 80)
	root.Parent = model
	for name in def.WeakPoints do
		local wp = Instance.new("Part")
		wp.Name = name
		wp.Size = Vector3.new(2, 2, 2)
		wp.Color = Color3.fromRGB(255, 80, 80)
		wp.Massless = true
		wp.CanCollide = false
		wp.CFrame = root.CFrame * CFrame.new(math.random(-2, 2), math.random(1, 3), -3)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = wp
		weld.Parent = wp
		wp.Parent = model
	end
	local hum = Instance.new("Humanoid")
	hum.Parent = model
	model.PrimaryPart = root
	return model
end

function BossService:GetDef(id: string): UniqueMonsterDef?
	return UniqueMonsters[id]
end

function BossService:Spawn(def: UniqueMonsterDef, at: CFrame): Model
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Bosses")
	local template = folder and folder:FindFirstChild(def.ModelName)
	local model: Model = if template and template:IsA("Model") then template:Clone() else buildPlaceholder(def)
	model:PivotTo(at + Vector3.new(0, 5, 0))
	model:SetAttribute("UniqueId", def.Id)
	model:SetAttribute("Level", def.Level)
	model:SetAttribute("MaxPosture", def.MaxPosture)
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.MaxHealth = def.MaxHP
	hum.Health = def.MaxHP
	hum.BreakJointsOnDeath = false
	model.Parent = workspace
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root:SetNetworkOwner(nil) -- física do chefe no servidor

	local enc = setmetatable({
		Def = def,
		Model = model,
		Humanoid = hum,
		Root = root,
		Center = at.Position,
		Radius = def.ArenaRadius,
		PhaseIndex = 1,
		Alive = true,
		Participants = {} :: { [Player]: number },
		ReadyAt = {} :: { [string]: number },
		ForcedQueue = {} :: { string },
		Clones = {} :: { Model },
		ArenaState = {} :: { [string]: any },
		Mount = nil :: any,
		NextOnHit = nil :: any,
	}, Encounter)
	encounters[model] = enc

	if def.Arena then
		enc:SetArenaState({ Submerged = def.Arena.Submerged or false, GravityScale = def.Arena.GravityScale or 1, Weather = def.Arena.Weather })
	end
	model:SetAttribute("Arena_Radius", def.ArenaRadius)
	model:SetAttribute("Arena_Center", at.Position)
	CollectionService:AddTag(model, "UniqueBossActive")

	hum.Died:Once(function()
		self:OnDefeated(enc)
	end)
	enterPhase(enc, 1)
	task.spawn(runAI, enc)
	return model
end

function BossService:Despawn(enc: any, _reason: string)
	enc.Alive = false
	for _, c in enc.Clones do
		if c.Parent then
			c:Destroy()
		end
	end
	encounters[enc.Model] = nil
	Registry.Get("StatusService"):ClearEntity(enc.Model)
	enc.Model:Destroy()
end

-- Chamado pelo CombatService a cada dano em chefe
function BossService:OnBossDamaged(model: Model, player: Player, amount: number)
	local enc = encounters[model]
	if not enc then
		return
	end
	enc.Participants[player] = (enc.Participants[player] or 0) + amount
	-- Montaria absorve metade do dano até cair
	if enc.Mount then
		enc.Mount.HP -= amount
		enc.Humanoid.Health = math.min(enc.Humanoid.MaxHealth, enc.Humanoid.Health + amount * 0.5)
		model:SetAttribute("MountHP", math.max(0, enc.Mount.HP) / enc.Mount.MaxHP)
		if enc.Mount.HP <= 0 then
			local stun = enc.Mount.DismountStun
			BossMechanics.Phase.Dismount(enc, {})
			Registry.Get("CombatService"):Stun(model, stun)
		end
	end
	checkPhase(enc)
end

local function tryFirstKill(bossId: string): boolean
	if not firstKillStore then
		return false
	end
	local store = firstKillStore :: DataStore
	local first = false
	local ok = pcall(function()
		store:UpdateAsync(bossId, function(old)
			if old then
				return nil -- já existe: não altera
			end
			first = true
			return os.time()
		end)
	end)
	return ok and first
end

function BossService:OnDefeated(enc: any)
	if not enc.Alive then
		return
	end
	enc.Alive = false
	local def: UniqueMonsterDef = enc.Def
	local r = def.Rewards
	lastDefeatAt[def.Id] = os.clock()

	local total = 0
	for _, dmg in enc.Participants do
		total += dmg
	end
	local eligible: { Player } = {}
	for player, dmg in enc.Participants do
		if player.Parent and dmg / math.max(1, total) >= MIN_CONTRIBUTION then
			table.insert(eligible, player)
		end
	end

	local progression = Registry.Get("ProgressionService")
	local equipment = Registry.Get("EquipmentService")
	local status = Registry.Get("StatusService")
	local isFirst = r.FirstKillTitle ~= nil and tryFirstKill(def.Id)

	for _, player in eligible do
		local data = Registry.Get("DataService"):Get(player)
		if data then
			progression:AddXp(player, r.Xp)
			data.Gold += r.Gold
			progression:AddDaring(player, r.Daring)
			data.UniqueKills[def.Id] = (data.UniqueKills[def.Id] or 0) + 1
			local drops = {}
			for _, itemId in r.Guaranteed do
				equipment:GiveItem(player, itemId)
				table.insert(drops, itemId)
			end
			for _, ex in r.Exclusive do
				if math.random() < ex.Chance and equipment:GiveItem(player, ex.ItemId) then
					table.insert(drops, ex.ItemId)
				end
			end
			if isFirst and r.FirstKillTitle then
				data.Titles[r.FirstKillTitle] = true
			end
			if r.UnlockQuest then
				progression:UnlockQuest(player, r.UnlockQuest)
			end
			if r.UnlockFloor then
				data.Floors.Unlocked = math.max(data.Floors.Unlocked, r.UnlockFloor)
			end
			effectEvent:FireClient(player, "BossDefeated", enc.Model, { Drops = drops, FirstKill = isFirst })
		end
	end

	-- Status concedido pela vitória (ex.: maldição permanente)
	if r.ApplyStatus then
		local rule = r.ApplyStatus.Rule
		local targets: { Player } = {}
		if rule == "AllParticipants" or (rule == "SoloOrDuo" and #eligible <= 2) then
			targets = eligible
		elseif rule == "LastHit" then
			local best, bestDmg = nil, -1
			for p, dmg in enc.Participants do
				if dmg > bestDmg then
					best, bestDmg = p, dmg
				end
			end
			if best then
				targets = { best }
			end
		end
		for _, p in targets do
			status:Apply(p, r.ApplyStatus.StatusId)
		end
	end

	task.delay(5, function()
		self:Despawn(enc, "Defeated")
	end)
end

---------------------------------------------------------------------------
-- Loop de condições de spawn
---------------------------------------------------------------------------
local function clockInRange(range: { Min: number, Max: number }?): boolean
	if not range then
		return true
	end
	local c = Lighting.ClockTime
	if range.Min <= range.Max then
		return c >= range.Min and c <= range.Max
	end
	return c >= range.Min or c <= range.Max -- cruza meia-noite
end

local function activeCount(id: string): number
	local n = 0
	for _, enc in encounters do
		if enc.Def.Id == id and enc.Alive then
			n += 1
		end
	end
	return n
end

local function evaluateSpawn(def: UniqueMonsterDef, point: BasePart)
	local sp = def.Spawn
	if activeCount(def.Id) >= sp.MaxConcurrent then
		return
	end
	if lastDefeatAt[def.Id] and os.clock() - lastDefeatAt[def.Id] < sp.RespawnCooldown then
		return
	end
	if not clockInRange(sp.ClockTime) then
		return
	end
	if sp.Weather and workspace:GetAttribute("Weather") ~= sp.Weather then
		return
	end
	local progression = Registry.Get("ProgressionService")
	local inZone, bestMult = 0, 0
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - point.Position).Magnitude <= def.ArenaRadius * 2 then
			inZone += 1
			if progression:GetDaring(p) >= (sp.MinDaring or 0) then
				bestMult = math.max(bestMult, progression:GetRareChanceMultiplier(p))
			end
		end
	end
	if inZone < (sp.MinPlayersInZone or 1) or bestMult <= 0 then
		return
	end
	if math.random() < sp.BaseChancePerCheck * bestMult then
		BossService:Spawn(def, point.CFrame)
	end
end

function BossService:Init()
	telegraphEvent = Net.Event("Boss.Telegraph")
	phaseEvent = Net.Event("Boss.Phase")
	effectEvent = Net.Event("Boss.Effect")
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore("UniqueFirstKills_v1")
	end)
	if ok then
		firstKillStore = store
	end
end

function BossService:Start()
	-- Um loop por chefe, com o intervalo do próprio chefe
	for id, def in UniqueMonsters do
		task.spawn(function()
			while true do
				task.wait(def.Spawn.CheckInterval)
				for _, point in CollectionService:GetTagged("BossSpawn") do
					if point:IsA("BasePart") and point:GetAttribute("UniqueId") == id then
						evaluateSpawn(def, point)
					end
				end
			end
		end)
	end
end

return BossService
