--!strict
-- Combate técnico, 100% validado no servidor.
--   • Esquiva com i-frames + esquiva perfeita (recompensa Ímpeto e abre contra-ataque crítico)
--   • Parry por janela de tempo, bloqueio fora da janela, ataques de "parry obrigatório"
--   • Combos aéreos: lançadores, golpes no ar com escala, limite de malabarismo, finalizador
--   • Crítico com bônus em pontos fracos (peças com atributo WeakPoint ou tabela do chefe)
--   • Postura: quebrar postura atordoa e libera lançamento em chefes
-- O cliente só envia intenções + carimbo de tempo; o servidor decide tudo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.Combat)
local Techniques = require(Shared.Config.Techniques)
local StatMath = require(Shared.Util.StatMath)
local Net = require(Shared.Util.Net)
local Registry = require(script.Parent.Registry)

local CombatService = {}

export type IncomingAttack = {
	Damage: number,
	PostureDamage: number?,
	Parryable: boolean,
	ParryRequired: boolean?,
	Dodgeable: boolean,
	Element: string?,
	Attacker: Model?,
	OnHit: ((target: Model) -> ())?,
}

export type Outcome = "PerfectDodge" | "Dodged" | "Parried" | "Blocked" | "Hit" | "FailedRequired" | "Invulnerable"

type State = {
	DodgeAt: number,
	ParryAt: number,
	Blocking: boolean,
	InvulnUntil: number,
	PerfectCounterUntil: number,
	ComboIndex: number,
	LastLightAt: number,
	LastHeavyAt: number,
	TechReadyAt: { [string]: number },
	StunnedUntil: number,
	-- como alvo
	AirborneUntil: number,
	JuggleHits: number,
	Posture: number,
	PostureHitAt: number,
	Contributors: { [Player]: number },
}

local states: { [Model]: State } = {}
local deathHooked: { [Model]: boolean } = {}
local killListeners: { (Model, { [Player]: number }) -> () } = {}
local feedback: RemoteEvent

local function now(): number
	return workspace:GetServerTimeNow()
end

local function getState(model: Model): State
	local s = states[model]
	if not s then
		s = {
			DodgeAt = -math.huge,
			ParryAt = -math.huge,
			Blocking = false,
			InvulnUntil = 0,
			PerfectCounterUntil = 0,
			ComboIndex = 0,
			LastLightAt = -math.huge,
			LastHeavyAt = -math.huge,
			TechReadyAt = {},
			StunnedUntil = 0,
			AirborneUntil = 0,
			JuggleHits = 0,
			Posture = 0,
			PostureHitAt = 0,
			Contributors = {},
		}
		states[model] = s
		model.Destroying:Connect(function()
			states[model] = nil
			deathHooked[model] = nil
		end)
	end
	return s
end

-- Carimbo do cliente limitado à compensação máxima de latência
local function validatedTime(clientTime: any): number
	local t = now()
	if type(clientTime) ~= "number" or clientTime ~= clientTime then
		return t
	end
	return math.clamp(clientTime, t - Config.MaxLatencyCompensation, t)
end

local function rootOf(model: Model): BasePart?
	return model:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function playerOf(model: Model): Player?
	return Players:GetPlayerFromCharacter(model)
end

local function isAirborne(model: Model): boolean
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		local st = hum:GetState()
		if st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping then
			return true
		end
	end
	local root = rootOf(model)
	if not root then
		return false
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { model }
	params.FilterType = Enum.RaycastFilterType.Exclude
	return workspace:Raycast(root.Position, Vector3.new(0, -6, 0), params) == nil
end

local function send(player: Player?, kind: string, data: any?)
	if player then
		feedback:FireClient(player, kind, data)
	end
end

local function markInDanger(player: Player)
	player:SetAttribute("InDangerUntil", now() + Config.InDangerDuration)
end

local function playerLevel(player: Player): number
	local data = Registry.Get("DataService"):Get(player)
	return data and data.Level or 1
end

---------------------------------------------------------------------------
-- DEFESA: ataques recebidos (de chefes/mobs) passam por aqui
---------------------------------------------------------------------------
function CombatService:ResolveIncoming(target: Model, attack: IncomingAttack): Outcome
	local hum = target:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return "Invulnerable"
	end
	local s = getState(target)
	local t = now()
	local player = playerOf(target)
	local stats = player and Registry.Get("StatService"):Get(player).Stats or {}
	local flags = player and Registry.Get("StatService"):Get(player).Flags or {}

	if s.InvulnUntil > t then
		return "Invulnerable"
	end

	-- Esquiva (ataques com ParryRequired não podem ser esquivados)
	local iframes = Config.Dodge.IFrames + (stats.DodgeWindowBonus or 0)
	if attack.Dodgeable and t - s.DodgeAt <= iframes then
		if t - s.DodgeAt <= Config.Dodge.PerfectWindow + (stats.DodgeWindowBonus or 0) * 0.5 then
			local counter = Config.Dodge.PerfectCounterWindow * (if (flags.PerfectDodgeCounter or 0) > 0 then 2 else 1)
			s.PerfectCounterUntil = t + counter
			if player then
				Registry.Get("ResourceService"):Gain(player, Config.Dodge.PerfectImpeto)
				send(player, "PerfectDodge", { SlowMo = Config.Dodge.PerfectSlowMoDuration, CounterWindow = counter })
			end
			return "PerfectDodge"
		end
		return "Dodged"
	end

	-- Parry
	local parryWindow = Config.Parry.Window + (stats.ParryWindowBonus or 0)
	if attack.Parryable and t - s.ParryAt <= parryWindow then
		if player then
			Registry.Get("ResourceService"):Gain(player, Config.Parry.Impeto)
			send(player, "Parry", nil)
		end
		if attack.Attacker then
			self:AddPosture(attack.Attacker, (attack.PostureDamage or 20) * 1.5 + 20, player)
			-- Passiva de contra-ataque (ex.: Espadachim)
			local extras = player and Registry.Get("StatService"):Get(player).Extras
			if extras and (extras.ParryCounterDamage or 0) > 0 then
				self:DealDamage(player :: Player, attack.Attacker, attack.Damage * extras.ParryCounterDamage, nil, { Source = "ParryCounter" })
			end
		end
		return "Parried"
	end

	local damage = attack.Damage
	local outcome: Outcome = "Hit"

	if attack.ParryRequired then
		damage *= Config.Parry.FailedRequiredMultiplier
		s.StunnedUntil = t + Config.Parry.FailedRequiredStun
		if player then
			Registry.Get("StatusService"):Apply(player, "Debuff_Stagger", Config.Parry.FailedRequiredStun)
		end
		outcome = "FailedRequired"
	elseif s.Blocking and attack.Parryable then
		damage *= Config.Parry.BlockDamageMultiplier
		s.Posture += (attack.PostureDamage or 15) * Config.Parry.BlockPostureMultiplier
		if s.Posture >= 100 then
			s.Posture = 0
			s.Blocking = false
			s.StunnedUntil = t + 1.5
			send(player, "GuardBroken", nil)
		end
		outcome = "Blocked"
	end

	damage *= 1 - StatMath.Mitigation(stats)
	hum:TakeDamage(damage)
	if player then
		markInDanger(player)
		send(player, "Hurt", { Damage = damage, Outcome = outcome })
	end
	if attack.OnHit then
		attack.OnHit(target)
	end
	return outcome
end

---------------------------------------------------------------------------
-- POSTURA (inimigos)
---------------------------------------------------------------------------
function CombatService:AddPosture(model: Model, amount: number, by: Player?)
	local s = getState(model)
	local maxPosture = (model:GetAttribute("MaxPosture") :: number?) or 150
	s.Posture += amount
	s.PostureHitAt = now()
	if s.Posture >= maxPosture then
		s.Posture = 0
		s.StunnedUntil = now() + Config.Posture.BreakStun
		model:SetAttribute("PostureBroken", true)
		task.delay(Config.Posture.BreakStun, function()
			if model.Parent then
				model:SetAttribute("PostureBroken", false)
			end
		end)
		if by then
			Registry.Get("ResourceService"):Gain(by, Config.Heavy.GuardBreakImpeto)
			send(by, "PostureBreak", { Target = model })
		end
	end
	model:SetAttribute("Posture", s.Posture)
end

function CombatService:Stun(model: Model, duration: number)
	local s = getState(model)
	s.StunnedUntil = math.max(s.StunnedUntil, now() + duration)
	model:SetAttribute("PostureBroken", true)
	task.delay(duration, function()
		if model.Parent and s.StunnedUntil <= now() then
			model:SetAttribute("PostureBroken", false)
		end
	end)
end

function CombatService:IsStunned(model: Model): boolean
	return getState(model).StunnedUntil > now()
end

---------------------------------------------------------------------------
-- ATAQUE: hitbox, pontos fracos, crítico, aéreo
---------------------------------------------------------------------------

-- Multiplicador de ponto fraco de uma peça: atributo WeakPoint na peça ou tabela do chefe
local function weakPointMultiplier(target: Model, part: BasePart): number
	local attr = part:GetAttribute("WeakPoint")
	if type(attr) == "number" then
		return attr
	end
	local bossId = target:GetAttribute("UniqueId")
	if type(bossId) == "string" then
		local def = Registry.Get("BossService"):GetDef(bossId)
		if def and def.WeakPoints[part.Name] then
			return def.WeakPoints[part.Name]
		end
	end
	return 1
end

-- Caixa à frente do atacante; retorna { [Model] = maior multiplicador de ponto fraco }
local function queryHitbox(attacker: Model, range: number, width: number, height: number): { [Model]: number }
	local root = rootOf(attacker)
	local hits: { [Model]: number } = {}
	if not root then
		return hits
	end
	local cf = root.CFrame * CFrame.new(0, 0, -range / 2)
	local owner = playerOf(attacker)
	if owner and owner:GetAttribute("DebugHitbox") then
		Net.Event("Debug.Hitbox"):FireClient(owner, cf, Vector3.new(width, height, range))
	end
	local params = OverlapParams.new()
	params.FilterDescendantsInstances = { attacker }
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.MaxParts = 80
	for _, part in workspace:GetPartBoundsInBox(cf, Vector3.new(width, height, range), params) do
		local model = part:FindFirstAncestorOfClass("Model")
		while model and not model:FindFirstChildOfClass("Humanoid") do
			model = model:FindFirstAncestorOfClass("Model")
		end
		if model and model ~= attacker and not playerOf(model) and not model:GetAttribute("Companion") then
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				local wp = weakPointMultiplier(model, part)
				hits[model] = math.max(hits[model] or 1, wp)
			end
		end
	end
	return hits
end

local function hookDeath(model: Model)
	if deathHooked[model] then
		return
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	deathHooked[model] = true
	hum.Died:Once(function()
		local s = states[model]
		local contributors = s and s.Contributors or {}
		for _, fn in killListeners do
			task.spawn(fn, model, contributors)
		end
	end)
end

export type HitContext = {
	Source: string?, -- "Light" | "Heavy" | "Technique" | "ParryCounter"
	WeakPoint: number?,
	CritBonus: number?,
	Aerial: boolean?,
	Slam: boolean?,
}

-- Calcula e aplica dano de jogador -> alvo. Retorna dano final e se foi crítico.
function CombatService:DealDamage(player: Player, target: Model, base: number, element: string?, ctx: HitContext): (number, boolean)
	local hum = target:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or target:GetAttribute("Invulnerable") then
		return 0, false
	end
	local attacker = player.Character
	local computed = Registry.Get("StatService"):Get(player)
	local stats, flags, extras = computed.Stats, computed.Flags, computed.Extras
	local s = getState(target)
	local t = now()

	local dmg = base * (1 + (stats.Strength or 0) * 0.01 + (stats.Dexterity or 0) * 0.005)

	-- Ponto fraco
	local wp = ctx.WeakPoint or 1
	dmg *= wp

	-- Crítico
	local critChance = StatMath.DerivedCritChance(stats) + (ctx.CritBonus or 0)
	if wp > 1 then
		critChance += Config.Crit.WeakPointCritBonus
	end
	local attackerState = attacker and getState(attacker)
	local guaranteed = attackerState ~= nil and attackerState.PerfectCounterUntil > t
	local isCrit = guaranteed or math.random() < critChance
	if isCrit then
		local mult = StatMath.DerivedCritMultiplier(stats, Config.Crit.BaseMultiplier)
		if wp > 1 then
			mult += Config.Crit.WeakPointCritMultiplierBonus
		end
		dmg *= mult
		if guaranteed and attackerState then
			attackerState.PerfectCounterUntil = 0 -- consome o contra-ataque
		end
	end

	-- Ataque pelas costas
	local aRoot, tRoot = attacker and rootOf(attacker), rootOf(target)
	if aRoot and tRoot then
		local toAttacker = (aRoot.Position - tRoot.Position).Unit
		if tRoot.CFrame.LookVector:Dot(toAttacker) < -0.5 then
			dmg *= Config.Crit.BackstabMultiplier + (extras.BackstabBonus or 0)
		end
	end

	-- Inimigo mais forte que o jogador (passiva Mercenário / nó secreto Azarão)
	local targetLevel = (target:GetAttribute("Level") :: number?) or 1
	local pLevel = playerLevel(player)
	if targetLevel > pLevel then
		dmg *= 1 + (extras.DamageVsHigherLevel or 0)
		if (flags.UnderdogFury or 0) > 0 then
			dmg *= 1 + math.min(0.5, (targetLevel - pLevel) * 0.02)
		end
	end

	-- Combo aéreo
	if ctx.Aerial and s.AirborneUntil > t then
		s.JuggleHits += 1
		local scaling = Config.Aerial.DamageScaling
		dmg *= scaling[math.min(s.JuggleHits, #scaling)]
	end
	if ctx.Slam then
		dmg *= Config.Aerial.SlamBonus
	end

	-- Postura quebrada
	if s.StunnedUntil > t then
		dmg *= Config.Posture.BreakDamageMultiplier
	end

	-- Resistências do alvo (chefes)
	local bossId = target:GetAttribute("UniqueId")
	if type(bossId) == "string" and element then
		local def = Registry.Get("BossService"):GetDef(bossId)
		local res = def and def.Resistances and def.Resistances[element]
		if res then
			dmg *= res
		end
	end

	dmg = math.max(1, math.floor(dmg))
	hookDeath(target)
	s.Contributors[player] = (s.Contributors[player] or 0) + dmg
	hum:TakeDamage(dmg)
	markInDanger(player)

	if type(bossId) == "string" then
		Registry.Get("BossService"):OnBossDamaged(target, player, dmg)
	end

	send(player, "DamageDealt", { Target = target, Amount = dmg, Crit = isCrit, WeakPoint = wp > 1 })
	return dmg, isCrit
end

-- Lança o alvo (início de combo aéreo). Chefes só com postura quebrada.
function CombatService:Launch(player: Player, target: Model): boolean
	local s = getState(target)
	local t = now()
	if target:GetAttribute("UniqueId") and s.StunnedUntil <= t then
		return false
	end
	local root = rootOf(target)
	if not root then
		return false
	end
	s.AirborneUntil = t + Config.Aerial.AirborneTime
	s.JuggleHits = 0

	-- Segura o alvo no ar com AlignPosition enquanto estiver suspenso
	local att = Instance.new("Attachment")
	att.Name = "JuggleAttachment"
	att.Parent = root
	local align = Instance.new("AlignPosition")
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.MaxForce = 1e6
	align.Responsiveness = 60
	align.Position = root.Position + Vector3.new(0, Config.Aerial.LaunchHeight, 0)
	align.Parent = root

	task.spawn(function()
		while target.Parent and getState(target).AirborneUntil > now() do
			task.wait(0.1)
		end
		align:Destroy()
		att:Destroy()
		if states[target] then
			states[target].JuggleHits = 0
		end
	end)

	send(player, "Launch", { Target = target, Height = Config.Aerial.LaunchHeight })
	return true
end

-- Golpe aéreo: estende suspensão até o limite de malabarismo
local function extendJuggle(player: Player, target: Model)
	local s = getState(target)
	local t = now()
	if s.AirborneUntil <= t then
		return
	end
	local flags = Registry.Get("StatService"):Get(player).Flags
	local maxHits = Config.Aerial.MaxJuggleHits + (flags.ExtraJuggle or 0) * 2
	if s.JuggleHits >= maxHits then
		s.AirborneUntil = 0 -- cai
	else
		s.AirborneUntil = math.min(t + Config.Aerial.AirborneTime, s.AirborneUntil + Config.Aerial.HitExtendTime)
	end
end

local function canAct(model: Model): boolean
	local s = getState(model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and s.StunnedUntil <= now()
end

---------------------------------------------------------------------------
-- Handlers de rede
---------------------------------------------------------------------------
local function onLight(player: Player, clientTime: any)
	local char = player.Character
	if not char or not canAct(char) then
		return
	end
	local s = getState(char)
	local t = validatedTime(clientTime)
	if t - s.LastLightAt < Config.Light.MinInterval then
		return
	end
	if t - s.LastLightAt > Config.Light.ComboResetTime then
		s.ComboIndex = 0
	end
	s.LastLightAt = t
	s.ComboIndex = (s.ComboIndex % Config.Light.Hits) + 1
	local isFinisher = s.ComboIndex == Config.Light.Hits

	local weaponDmg, element = Registry.Get("EquipmentService"):GetWeaponDamage(player)
	local airborne = isAirborne(char)
	local height = if airborne then 14 else 7
	local anyHit = false
	for target, wp in queryHitbox(char, Config.Light.Range, Config.Light.Width, height) do
		local aerial = airborne and getState(target).AirborneUntil > now()
		CombatService:DealDamage(player, target, weaponDmg * Config.Light.Damage[s.ComboIndex], element, { Source = "Light", WeakPoint = wp, Aerial = aerial })
		CombatService:AddPosture(target, if isFinisher then 20 else 6, player)
		if aerial then
			extendJuggle(player, target)
		end
		anyHit = true
	end
	if anyHit then
		Registry.Get("ResourceService"):Gain(player, if isFinisher then Config.Light.FinisherImpeto else Config.Light.Impeto)
	end
	send(player, "ComboStep", { Index = s.ComboIndex, Hit = anyHit })
end

local function onHeavy(player: Player, clientTime: any)
	local char = player.Character
	if not char or not canAct(char) then
		return
	end
	local s = getState(char)
	local t = validatedTime(clientTime)
	if t - s.LastHeavyAt < Config.Heavy.MinInterval then
		return
	end
	s.LastHeavyAt = t
	s.ComboIndex = 0
	local weaponDmg, element = Registry.Get("EquipmentService"):GetWeaponDamage(player)
	local anyHit = false
	for target, wp in queryHitbox(char, Config.Heavy.Range, Config.Heavy.Width, 7) do
		CombatService:DealDamage(player, target, weaponDmg * Config.Heavy.Damage, element, { Source = "Heavy", WeakPoint = wp })
		CombatService:AddPosture(target, Config.Heavy.PostureDamage, player)
		anyHit = true
	end
	if anyHit then
		Registry.Get("ResourceService"):Gain(player, Config.Heavy.Impeto)
	end
end

local function onDodge(player: Player, clientTime: any)
	local char = player.Character
	if not char or not canAct(char) then
		return
	end
	local s = getState(char)
	local t = validatedTime(clientTime)
	if t - s.DodgeAt < Config.Dodge.Cooldown then
		return
	end
	s.DodgeAt = t
	s.Blocking = false
	send(player, "DodgeAccepted", { IFrames = Config.Dodge.IFrames })
end

local function onParry(player: Player, clientTime: any)
	local char = player.Character
	if not char or not canAct(char) then
		return
	end
	local s = getState(char)
	local t = validatedTime(clientTime)
	-- Spam de F não renova a janela
	if t - s.ParryAt < Config.Parry.Cooldown then
		s.Blocking = true
		return
	end
	s.ParryAt = t
	s.Blocking = true
end

local function onBlockRelease(player: Player)
	local char = player.Character
	if char then
		getState(char).Blocking = false
	end
end

local function onTechnique(player: Player, techId: any, clientTime: any)
	if type(techId) ~= "string" then
		return
	end
	local tech = Techniques[techId]
	local char = player.Character
	if not tech or not char or not canAct(char) then
		return
	end
	-- Precisa ter a técnica liberada (arquétipo inicial ou árvore)
	if not Registry.Get("ProgressionService"):HasTechnique(player, techId) then
		return
	end
	local main = Registry.Get("EquipmentService"):GetEquippedDef(player, "MainHand")
	if not main or not table.find(tech.WeaponClasses, main.WeaponClass or "") then
		return
	end
	local s = getState(char)
	local t = validatedTime(clientTime)
	if (s.TechReadyAt[techId] or 0) > t then
		return
	end
	local airborne = isAirborne(char)
	if tech.AirOnly and not airborne then
		return
	end
	if not Registry.Get("ResourceService"):Spend(player, tech.ImpetoCost) then
		return
	end
	s.TechReadyAt[techId] = t + tech.Cooldown
	if tech.IFramesOnCast then
		s.InvulnUntil = now() + tech.IFramesOnCast
	end
	send(player, "TechniqueCast", { Id = techId, Dash = tech.Dash })

	local weaponDmg, element = Registry.Get("EquipmentService"):GetWeaponDamage(player)
	local height = if airborne then 16 else 8
	local gainedHitBonus = false
	task.spawn(function()
		for i, mult in tech.Hits do
			if i > 1 then
				task.wait(0.12)
			end
			if not char.Parent then
				return
			end
			for target, wp in queryHitbox(char, tech.Range, tech.Width, height) do
				local ts = getState(target)
				local aerial = airborne and ts.AirborneUntil > now()
				local isLast = i == #tech.Hits
				CombatService:DealDamage(player, target, weaponDmg * mult, element, {
					Source = "Technique",
					WeakPoint = wp,
					CritBonus = tech.CritBonus,
					Aerial = aerial,
					Slam = tech.Slam and isLast,
				})
				CombatService:AddPosture(target, tech.PostureDamage / #tech.Hits, player)
				if tech.Launcher and isLast then
					CombatService:Launch(player, target)
				elseif tech.Slam and isLast then
					ts.AirborneUntil = 0
				elseif aerial then
					extendJuggle(player, target)
				end
				if not gainedHitBonus then
					gainedHitBonus = true
					Registry.Get("ResourceService"):Gain(player, 12)
				end
			end
		end
	end)
end

---------------------------------------------------------------------------
function CombatService:Init()
	feedback = Net.Event("Combat.Feedback")
	Net.OnServer("Combat.Light", 10, onLight)
	Net.OnServer("Combat.Heavy", 4, onHeavy)
	Net.OnServer("Combat.Dodge", 4, onDodge)
	Net.OnServer("Combat.Parry", 6, onParry)
	Net.OnServer("Combat.BlockRelease", 10, onBlockRelease)
	Net.OnServer("Combat.Technique", 6, onTechnique)
end

-- Inscreve um ouvinte de abate: fn(modeloMorto, { [Player] = dano })
function CombatService:OnKill(fn: (Model, { [Player]: number }) -> ())
	table.insert(killListeners, fn)
end

function CombatService:Start()
	-- Regeneração de postura dos inimigos
	while true do
		local dt = task.wait(0.25)
		local t = now()
		for model, s in states do
			if s.Posture > 0 and t - s.PostureHitAt >= Config.Posture.RegenDelay then
				s.Posture = math.max(0, s.Posture - Config.Posture.RegenPerSecond * dt)
				model:SetAttribute("Posture", s.Posture)
			end
		end
	end
end

return CombatService
