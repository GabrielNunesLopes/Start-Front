--!strict
-- Mecânicas de chefes únicos, referenciadas pelo campo "Mechanic" em UniqueMonsters.
--   Phase[nome](enc, args)                -> executa ao entrar na fase
--   Attack[nome](enc, attack, args) -> bool -> true se a mecânica já resolveu o golpe;
--                                              false = BossService faz o golpe padrão
-- "enc" é o encontro criado pelo BossService (ver tipo Encounter lá).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Registry = require(script.Parent.Registry)

local BossMechanics = {
	Phase = {} :: { [string]: (any, { [string]: any }) -> () },
	Attack = {} :: { [string]: (any, any, { [string]: any }) -> boolean },
}

local Phase = BossMechanics.Phase
local Attack = BossMechanics.Attack

---------------------------------------------------------------------------
-- Mecânicas de fase
---------------------------------------------------------------------------
Phase.SetWeather = function(enc, args)
	enc:SetArenaState({ Weather = args.Weather })
end

Phase.SetArenaState = function(enc, args)
	enc:SetArenaState(args)
end

Phase.DarkenArena = function(enc, args)
	enc:SetArenaState({ VisionRadius = args.VisionRadius })
end

Phase.ForceAttack = function(enc, args)
	table.insert(enc.ForcedQueue, args.AttackId)
end

Phase.SpawnPlatforms = function(_enc, args)
	for _, part in CollectionService:GetTagged(args.Tag) do
		if part:IsA("BasePart") then
			part.Transparency = 0
			part.CanCollide = true
		end
	end
end

-- Alterna estados de arena enquanto a fase atual durar
Phase.CycleArenaStates = function(enc, args)
	local phaseAtStart = enc.PhaseIndex
	task.spawn(function()
		local i = 1
		while enc.Alive and enc.PhaseIndex == phaseAtStart do
			task.wait(args.Interval)
			if not enc.Alive then
				break
			end
			i = (i % #args.States) + 1
			enc:SetArenaState(args.States[i])
			enc:Effect("ArenaShift", { State = args.States[i] })
		end
	end)
end

-- Montaria: absorve parte do dano até a "MountHP" zerar; aí derruba e atordoa
Phase.Mount = function(enc, args)
	enc.Mount = { HP = args.MountHP, MaxHP = args.MountHP, DismountStun = args.DismountStun }
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local bosses = assets and assets:FindFirstChild("Bosses")
	local template = bosses and bosses:FindFirstChild(args.MountModel)
	if template and template:IsA("Model") and enc.Root then
		local mount = template:Clone()
		mount.Name = "Mount"
		mount:PivotTo(enc.Root.CFrame * CFrame.new(0, -3, 0))
		for _, p in mount:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = false
				p.CanCollide = false
				p.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = enc.Root
				weld.Part1 = p
				weld.Parent = p
			end
		end
		mount.Parent = enc.Model
	end
	enc.Model:SetAttribute("Mounted", true)
	enc:Effect("Mounted", nil)
end

Phase.Dismount = function(enc, _args)
	local m = enc.Model:FindFirstChild("Mount")
	if m then
		m:Destroy()
	end
	if enc.Mount then
		enc.Mount = nil
		enc.Model:SetAttribute("Mounted", false)
		enc:Effect("Dismounted", nil)
	end
end

-- Clones (uma só cópia real: o chefe troca de lugar com um clone aleatório)
Phase.SummonClones = function(enc, args)
	enc:SummonClones(args.Count, args.CloneHP, args.Lifetime)
end

---------------------------------------------------------------------------
-- Mecânicas de ataque
---------------------------------------------------------------------------
Attack.ApplyStatusOnHit = function(enc, _attack, args)
	enc.NextOnHit = function(target: Model)
		local player = game:GetService("Players"):GetPlayerFromCharacter(target)
		if player then
			Registry.Get("StatusService"):Apply(player, args.StatusId)
		end
	end
	return false
end

Attack.SummonClones = function(enc, _attack, args)
	enc:SummonClones(args.Count, args.CloneHP, args.Lifetime)
	return true
end

-- Várias investidas seguidas em linha, mirando o alvo a cada uma
Attack.MultiDash = function(enc, attack, args)
	for i = 1, args.Dashes do
		if not enc.Alive then
			break
		end
		local target = enc:PickTarget()
		if not target then
			break
		end
		local origin = enc:FaceTowards(target)
		if i > 1 then
			enc:Telegraph(attack, origin, args.Interval)
			task.wait(args.Interval)
		end
		enc:Strike(attack, origin)
		-- o chefe atravessa a linha
		enc.Root.CFrame = origin * CFrame.new(0, 0, -attack.Range)
	end
	return true
end

-- Sequência de golpes que precisam ser aparados (não podem ser esquivados)
Attack.ParryChain = function(enc, attack, args)
	local combat = Registry.Get("CombatService")
	for i = 1, args.Hits do
		if not enc.Alive then
			break
		end
		local target = enc:PickTarget()
		if not target then
			break
		end
		local origin = enc:FaceTowards(target)
		if i > 1 then
			enc:Telegraph(attack, origin, args.Interval)
			task.wait(args.Interval)
		end
		local outcomes = enc:Strike(attack, origin)
		for _, outcome in outcomes do
			if outcome == "Parried" then
				combat:AddPosture(enc.Model, args.BossPostureDamagePerParry, nil)
			end
		end
	end
	return true
end

-- Ataque final de área: sobrevive quem tem um pilar entre si e o chefe, ou apara
Attack.CoverCheck = function(enc, attack, args)
	local combat = Registry.Get("CombatService")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = CollectionService:GetTagged(args.CoverTag)
	for _, player in enc:PlayersInArena() do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if char and root then
			local from = enc.Root.Position
			local covered = workspace:Raycast(from, root.Position - from, params) ~= nil
			if not covered then
				combat:ResolveIncoming(char, enc:MakeIncoming(attack))
			end
		end
	end
	return true
end

-- Ataque em cada jogador (círculo no chão sob cada um)
Attack.TargetEachPlayer = function(enc, attack, _args)
	local origins = {}
	for _, player in enc:PlayersInArena() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local cf = CFrame.new(root.Position)
			table.insert(origins, cf)
			enc:Telegraph(attack, cf, attack.Telegraph)
		end
	end
	task.wait(attack.Telegraph)
	for _, cf in origins do
		enc:Strike(attack, cf)
	end
	return true
end

-- Puxa jogadores para o centro (efeito físico aplicado no cliente) e causa dano
Attack.Pull = function(enc, _attack, args)
	for _, player in enc:PlayersInArena() do
		enc:EffectTo(player, "Pull", { Origin = enc.Root.Position, Strength = args.Strength })
	end
	return false
end

-- Inverte/altera gravidade da arena por um tempo
Attack.GravityShift = function(enc, _attack, args)
	local previous = enc.ArenaState.GravityScale
	enc:SetArenaState({ GravityScale = args.GravityScale })
	task.delay(args.Duration, function()
		if enc.Alive then
			enc:SetArenaState({ GravityScale = previous })
		end
	end)
	return true
end

-- Zonas seguras: quem estiver fora de todas leva o golpe
Attack.SafeZones = function(enc, attack, args)
	local zones = {}
	for _ = 1, args.Zones do
		local angle = math.random() * math.pi * 2
		local dist = math.random() * (enc.Radius - args.ZoneRadius)
		local pos = enc.Center + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
		table.insert(zones, pos)
		enc:TelegraphSafe(pos, args.ZoneRadius, attack.Telegraph)
	end
	task.wait(attack.Telegraph)
	local combat = Registry.Get("CombatService")
	for _, player in enc:PlayersInArena() do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if char and root then
			local safe = false
			for _, z in zones do
				local flat = Vector3.new(root.Position.X - z.X, 0, root.Position.Z - z.Z)
				if flat.Magnitude <= args.ZoneRadius then
					safe = true
					break
				end
			end
			if not safe then
				combat:ResolveIncoming(char, enc:MakeIncoming(attack))
			end
		end
	end
	return true
end

---------------------------------------------------------------------------
-- Mecânicas do Guardião do Andar 1
---------------------------------------------------------------------------
local function summonAdds(enc: any, args: { [string]: any })
	local mobService = Registry.Get("MobService")
	for i = 1, args.Count do
		local angle = (i / args.Count) * math.pi * 2 + math.random()
		local pos = enc.Center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (enc.Radius * 0.5)
		local add = mobService:SpawnMob(args.MobId, CFrame.new(pos), { Summoned = true })
		if add then
			table.insert(enc.Clones, add) -- limpos junto com o chefe
		end
	end
end

Phase.SummonAdds = function(enc, args)
	summonAdds(enc, args)
end

Attack.SummonAdds = function(enc, _attack, args)
	summonAdds(enc, args)
	return true
end

-- Enraíza: invulnerável e regenerando até o grupo destruir todas as raízes.
-- Sucesso: chefe atordoado. Falha (tempo esgotado): cura extra e as raízes somem.
Attack.RootRegen = function(enc, _attack, args)
	local mobService = Registry.Get("MobService")
	local combat = Registry.Get("CombatService")
	local roots: { Model } = {}
	for i = 1, args.Roots do
		local angle = (i / args.Roots) * math.pi * 2
		local pos = enc.Center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (enc.Radius * 0.6)
		local r = mobService:SpawnMob("Mob_MossRoot", CFrame.new(pos), { Summoned = true })
		if r then
			table.insert(roots, r)
		end
	end
	enc.Model:SetAttribute("Invulnerable", true)
	enc:Effect("Rootbind", { Roots = #roots, TimeLimit = args.TimeLimit })

	local deadline = os.clock() + args.TimeLimit
	local success = false
	while enc.Alive and os.clock() < deadline do
		task.wait(0.5)
		enc.Humanoid.Health = math.min(enc.Humanoid.MaxHealth, enc.Humanoid.Health + enc.Humanoid.MaxHealth * args.RegenPerSecond * 0.5)
		local remaining = 0
		for _, r in roots do
			local h = r.Parent and r:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then
				remaining += 1
			end
		end
		enc.Model:SetAttribute("RootsRemaining", remaining)
		if remaining == 0 then
			success = true
			break
		end
	end

	enc.Model:SetAttribute("Invulnerable", false)
	for _, r in roots do
		if r.Parent then
			r:Destroy()
		end
	end
	if not enc.Alive then
		return true
	end
	if success then
		combat:Stun(enc.Model, args.SuccessStun)
		enc:Effect("RootbindBroken", nil)
	else
		enc.Humanoid.Health = math.min(enc.Humanoid.MaxHealth, enc.Humanoid.Health + enc.Humanoid.MaxHealth * args.FailHeal)
		enc:Effect("RootbindFailed", nil)
	end
	return true
end

return BossMechanics
