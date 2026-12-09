--!strict
-- Monstros comuns: spawners, variantes raras (Ousadia), IA por estados e drops.
--
-- Montagem no Studio:
--   • Part com tag "MobSpawner" e atributos:
--       MobId (string) · MaxAlive (num, padrão 3) · Radius (num, padrão 25) · RespawnTime (num, padrão 20)
--   • Modelos em ReplicatedStorage.Assets.Mobs.<ModelName> (sem modelo = bloco placeholder)
--
-- Estados: Idle → Chase → Attack(Telegraph→Strike→Recover) → Return · Flee (Skittish)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Mobs = require(Shared.Config.Mobs)
local Shapes = require(Shared.Util.Shapes)
local Net = require(Shared.Util.Net)
local Registry = require(script.Parent.Registry)

local MobService = {}

type MobDef = Mobs.MobDef
type Mob = {
	Def: MobDef,
	Model: Model,
	Humanoid: Humanoid,
	Root: BasePart,
	Home: Vector3,
	ReadyAt: { [string]: number },
	Provoked: boolean,
	Alive: boolean,
	Summoned: boolean,
	SpawnerKey: BasePart?,
}

local mobs: { [Model]: Mob } = {}
local aliveBySpawner: { [BasePart]: number } = {}
local telegraphEvent: RemoteEvent

local TELEGRAPH_RANGE = 80 -- jogadores a esta distância veem o aviso

---------------------------------------------------------------------------
-- Construção do modelo
---------------------------------------------------------------------------
local function buildPlaceholder(def: MobDef): Model
	local model = Instance.new("Model")
	model.Name = def.ModelName
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = def.Placeholder.Size
	root.Color = def.Placeholder.Color
	root.Material = Enum.Material.SmoothPlastic
	root.Parent = model
	for name in def.WeakPoints do
		local wp = Instance.new("Part")
		wp.Name = name
		wp.Size = Vector3.new(1, 1, 1) * math.max(1, def.Placeholder.Size.X * 0.4)
		wp.Color = Color3.fromRGB(255, 90, 90)
		wp.Material = Enum.Material.Neon
		wp.CanCollide = false
		wp.Massless = true
		wp.CFrame = root.CFrame * CFrame.new(0, def.Placeholder.Size.Y * 0.3, -def.Placeholder.Size.Z * 0.45)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = wp
		weld.Parent = wp
		wp.Parent = model
	end
	local hum = Instance.new("Humanoid")
	hum.HipHeight = def.Placeholder.Size.Y * 0.5
	hum.Parent = model
	model.PrimaryPart = root
	return model
end

local function buildModel(def: MobDef): Model
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Mobs")
	local template = folder and folder:FindFirstChild(def.ModelName)
	if template and template:IsA("Model") then
		return template:Clone()
	end
	return buildPlaceholder(def)
end

---------------------------------------------------------------------------
-- Utilidades de IA
---------------------------------------------------------------------------
local function playerLevel(p: Player): number
	return (p:GetAttribute("Level") :: number?) or 1
end

local function aliveRoot(p: Player): BasePart?
	local char = p.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return nil
	end
	return char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Alvo mais próximo dentro do raio de detecção (raio reduzido por maldições de aggro)
local function findTarget(mob: Mob): (Player?, BasePart?)
	local status = Registry.Get("StatusService")
	local best: Player?, bestRoot: BasePart?, bestDist = nil, nil, math.huge
	for _, p in Players:GetPlayers() do
		local r = aliveRoot(p)
		if r then
			local radius = mob.Def.DetectionRadius * status:GetAggroMultiplier(p, mob.Def.Level, playerLevel(p))
			if mob.Provoked then
				radius = math.max(radius, mob.Def.DetectionRadius * 1.5)
			end
			local d = (r.Position - mob.Root.Position).Magnitude
			if d <= radius and d < bestDist then
				best, bestRoot, bestDist = p, r, d
			end
		end
	end
	return best, bestRoot
end

local function face(mob: Mob, pos: Vector3): CFrame
	local p = mob.Root.Position
	local look = Vector3.new(pos.X, p.Y, pos.Z)
	if (look - p).Magnitude > 0.1 then
		mob.Root.CFrame = CFrame.lookAt(p, look)
	end
	return mob.Root.CFrame
end

local function sendTelegraph(mob: Mob, attack: Mobs.MobAttack, origin: CFrame, duration: number)
	local payload = {
		AttackId = attack.Id,
		Shape = attack.Shape,
		CFrame = origin,
		Range = attack.Range,
		Width = attack.Width,
		Angle = attack.Angle,
		Duration = duration,
		Parryable = attack.Parryable,
		ParryRequired = attack.ParryRequired,
	}
	for _, p in Players:GetPlayers() do
		local r = aliveRoot(p)
		if r and (r.Position - mob.Root.Position).Magnitude <= TELEGRAPH_RANGE then
			-- Canal genérico de telegraph (o cliente desenha igual para mob e chefe)
			telegraphEvent:FireClient(p, mob.Model, payload)
		end
	end
end

local function chooseAttack(mob: Mob, dist: number): Mobs.MobAttack?
	local t = os.clock()
	local pool, total = {}, 0
	for _, a in mob.Def.Attacks do
		if (mob.ReadyAt[a.Id] or 0) <= t and dist <= a.Range * 0.9 + 2 then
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

local function strike(mob: Mob, attack: Mobs.MobAttack, origin: CFrame)
	local combat = Registry.Get("CombatService")
	local incoming = {
		Damage = attack.Damage,
		PostureDamage = attack.PostureDamage,
		Parryable = attack.Parryable,
		ParryRequired = attack.ParryRequired,
		Dodgeable = attack.Dodgeable,
		Attacker = mob.Model,
		OnHit = nil :: any,
	}
	if attack.Mechanic == "ApplyStatus" and attack.MechanicArgs then
		local statusId = attack.MechanicArgs.StatusId
		incoming.OnHit = function(target: Model)
			local p = Players:GetPlayerFromCharacter(target)
			if p then
				Registry.Get("StatusService"):Apply(p, statusId)
			end
		end
	end

	local parried = false
	for _, p in Players:GetPlayers() do
		local r = aliveRoot(p)
		if r and p.Character and Shapes.Contains(attack :: any, origin, r.Position) then
			if combat:ResolveIncoming(p.Character, incoming) == "Parried" then
				parried = true
			end
		end
	end

	-- Mecânicas pós-golpe
	if attack.Mechanic == "StunOnParry" and parried then
		combat:Stun(mob.Model, (attack.MechanicArgs and attack.MechanicArgs.Duration) or 3)
	elseif attack.Mechanic == "LungeThrough" then
		mob.Root.CFrame = origin * CFrame.new(0, 0, -attack.Range * 0.85)
	elseif attack.Mechanic == "Explode" then
		mob.Model:SetAttribute("XpReward", 0) -- explodir não dá recompensa
		mob.Model:SetAttribute("NoDrops", true)
		mob.Humanoid.Health = 0
	end
end

---------------------------------------------------------------------------
-- Loop de IA
---------------------------------------------------------------------------
local function runAI(mob: Mob)
	local combat = Registry.Get("CombatService")
	local def = mob.Def
	local fleeingSince: number? = nil

	while mob.Alive and mob.Model.Parent do
		task.wait(0.2)
		if combat:IsStunned(mob.Model) then
			continue
		end

		local fromHome = (mob.Root.Position - mob.Home).Magnitude
		if fromHome > def.LeashRadius then
			-- Volta para casa e recupera a vida (evita "puxar" mobs pelo mapa)
			mob.Provoked = false
			mob.Humanoid:MoveTo(mob.Home)
			mob.Humanoid.MoveToFinished:Wait()
			mob.Humanoid.Health = mob.Humanoid.MaxHealth
			continue
		end

		local target, tRoot = findTarget(mob)

		if def.Behavior == "Skittish" then
			if tRoot then
				fleeingSince = fleeingSince or os.clock()
				local away = (mob.Root.Position - tRoot.Position)
				away = Vector3.new(away.X, 0, away.Z)
				if away.Magnitude > 0.1 then
					mob.Humanoid:MoveTo(mob.Root.Position + away.Unit * 20)
				end
				-- Encurralado (perto e provocado): contra-ataca
				local dist = (tRoot.Position - mob.Root.Position).Magnitude
				local attack = mob.Provoked and chooseAttack(mob, dist)
				if attack then
					mob.ReadyAt[attack.Id] = os.clock() + attack.Cooldown
					local origin = face(mob, tRoot.Position)
					sendTelegraph(mob, attack, origin, attack.Telegraph)
					task.wait(attack.Telegraph)
					if mob.Alive and not combat:IsStunned(mob.Model) then
						strike(mob, attack, origin)
					end
				end
				-- Fugiu tempo demais: some
				if os.clock() - (fleeingSince :: number) > 30 then
					mob.Model:SetAttribute("NoDrops", true)
					MobService:Despawn(mob)
					return
				end
			else
				fleeingSince = nil
			end
			continue
		end

		if def.Behavior == "Passive" and not mob.Provoked then
			target, tRoot = nil, nil
		end

		if not target or not tRoot then
			if def.WalkSpeed > 0 and fromHome > 4 then
				mob.Humanoid:MoveTo(mob.Home)
			end
			continue
		end

		local dist = (tRoot.Position - mob.Root.Position).Magnitude
		local attack = chooseAttack(mob, dist)
		if not attack then
			if def.WalkSpeed > 0 then
				mob.Humanoid:MoveTo(tRoot.Position)
			end
			continue
		end

		-- Ataque: para, mira, avisa, golpeia, recupera
		mob.Humanoid:MoveTo(mob.Root.Position)
		mob.ReadyAt[attack.Id] = os.clock() + attack.Cooldown
		local origin = face(mob, tRoot.Position)
		sendTelegraph(mob, attack, origin, attack.Telegraph)
		task.wait(attack.Telegraph)
		if not mob.Alive or combat:IsStunned(mob.Model) then
			continue -- atordoado durante o aviso cancela o golpe
		end
		strike(mob, attack, origin)
		task.wait(0.5) -- janela de punição
	end
end

---------------------------------------------------------------------------
-- Spawn / despawn
---------------------------------------------------------------------------
local function forget(mob: Mob)
	if not mobs[mob.Model] then
		return
	end
	mob.Alive = false
	mobs[mob.Model] = nil
	if mob.SpawnerKey then
		aliveBySpawner[mob.SpawnerKey] = math.max(0, (aliveBySpawner[mob.SpawnerKey] or 1) - 1)
	end
	Registry.Get("StatusService"):ClearEntity(mob.Model)
end

export type SpawnOptions = { Summoned: boolean?, Spawner: BasePart? }

function MobService:SpawnMob(mobId: string, at: CFrame, opts: SpawnOptions?): Model?
	local def = Mobs[mobId]
	if not def then
		warn("[MobService] mob desconhecido:", mobId)
		return nil
	end
	local o = opts or {}
	local model = buildModel(def)
	model:PivotTo(at + Vector3.new(0, def.Placeholder.Size.Y * 0.5 + 1, 0))
	model:SetAttribute("MobId", def.Id)
	model:SetAttribute("Level", def.Level)
	model:SetAttribute("MaxPosture", def.MaxPosture)
	model:SetAttribute("XpReward", if o.Summoned then 0 else def.XpReward)
	if o.Summoned then
		model:SetAttribute("Summoned", true)
	end
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.MaxHealth = def.MaxHP
	hum.Health = def.MaxHP
	hum.WalkSpeed = def.WalkSpeed
	hum.BreakJointsOnDeath = false
	model.Parent = workspace
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	if def.WalkSpeed <= 0 then
		root.Anchored = true
	else
		root:SetNetworkOwner(nil)
	end
	CollectionService:AddTag(model, "Mob")

	local mob: Mob = {
		Def = def,
		Model = model,
		Humanoid = hum,
		Root = root,
		Home = at.Position,
		ReadyAt = {},
		Provoked = false,
		Alive = true,
		Summoned = o.Summoned == true,
		SpawnerKey = o.Spawner,
	}
	mobs[model] = mob
	if o.Spawner then
		aliveBySpawner[o.Spawner] = (aliveBySpawner[o.Spawner] or 0) + 1
	end

	-- Apanhou: fica provocado (Passive/Skittish passam a reagir)
	local lastHealth = hum.Health
	hum.HealthChanged:Connect(function(h)
		if h < lastHealth then
			mob.Provoked = true
		end
		lastHealth = h
	end)
	-- Destruído por fora (ex.: chefe limpando adds): só atualiza a contagem
	model.Destroying:Connect(function()
		forget(mob)
	end)
	hum.Died:Once(function()
		mob.Alive = false
		task.delay(3, function()
			MobService:Despawn(mob)
		end)
	end)
	task.spawn(runAI, mob)
	return model
end

function MobService:Despawn(mob: Mob)
	forget(mob)
	if mob.Model.Parent then
		mob.Model:Destroy()
	end
end

function MobService:DespawnAll()
	for _, mob in mobs do
		self:Despawn(mob)
	end
end

-- Escolhe o mob a nascer num spawner: pode virar a variante rara (Ousadia aumenta a chance)
local function rollSpawnId(baseId: string, spawner: BasePart): string
	local progression = Registry.Get("ProgressionService")
	local mult = 1
	for _, p in Players:GetPlayers() do
		local r = aliveRoot(p)
		if r and (r.Position - spawner.Position).Magnitude <= 120 then
			mult = math.max(mult, progression:GetRareChanceMultiplier(p))
		end
	end
	for id, def in Mobs do
		if def.Rare and def.Rare.ReplacesMob == baseId and math.random() < def.Rare.BaseChance * mult then
			return id
		end
	end
	return baseId
end

local function runSpawner(spawner: BasePart)
	local respawnAt = 0
	while spawner.Parent do
		task.wait(2)
		local mobId = spawner:GetAttribute("MobId")
		if type(mobId) ~= "string" or not Mobs[mobId] then
			continue
		end
		local def = Mobs[mobId]
		local maxAlive = (spawner:GetAttribute("MaxAlive") :: number?) or 3
		local radius = (spawner:GetAttribute("Radius") :: number?) or 25
		local respawnTime = (spawner:GetAttribute("RespawnTime") :: number?) or 20
		local alive = aliveBySpawner[spawner] or 0
		if alive >= maxAlive or os.clock() < respawnAt then
			continue
		end
		respawnAt = os.clock() + respawnTime
		local id = rollSpawnId(mobId, spawner)
		local group = if id == mobId and def.GroupSize then math.random(def.GroupSize.Min, def.GroupSize.Max) else 1
		for _ = 1, math.min(group, maxAlive - alive) do
			local angle = math.random() * math.pi * 2
			local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * math.random() * radius
			MobService:SpawnMob(id, CFrame.new(spawner.Position + offset), { Spawner = spawner })
		end
	end
end

---------------------------------------------------------------------------
function MobService:Init()
	telegraphEvent = Net.Event("Boss.Telegraph")
end

function MobService:Start()
	-- Drops e bônus de Ousadia de raros (XP e Ousadia base ficam no ProgressionService)
	Registry.Get("CombatService"):OnKill(function(model: Model, contributors: { [Player]: number })
		local mobId = model:GetAttribute("MobId")
		local def = type(mobId) == "string" and Mobs[mobId] or nil
		if not def or model:GetAttribute("NoDrops") or model:GetAttribute("Summoned") then
			return
		end
		local equipment = Registry.Get("EquipmentService")
		local progression = Registry.Get("ProgressionService")
		for player in contributors do
			if player.Parent then
				for _, drop in def.Drops do
					if math.random() < drop.Chance then
						equipment:GiveItem(player, drop.ItemId, math.random(drop.Min or 1, drop.Max or 1))
					end
				end
				if def.Rare then
					progression:AddDaring(player, def.Rare.BonusDaring)
				end
			end
		end
	end)

	for _, spawner in CollectionService:GetTagged("MobSpawner") do
		if spawner:IsA("BasePart") then
			task.spawn(runSpawner, spawner)
		end
	end
	CollectionService:GetInstanceAddedSignal("MobSpawner"):Connect(function(spawner)
		if spawner:IsA("BasePart") then
			task.spawn(runSpawner, spawner)
		end
	end)
end

return MobService
