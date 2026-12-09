--!strict
-- Companheiro de suporte (ex.: Companion_Glimmer_Fox): segue o dono, aplica buffs
-- automaticamente por condição e abre portais sob pedido (validados no servidor).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Npcs = require(Shared.Config.Npcs)
local Net = require(Shared.Util.Net)
local Registry = require(script.Parent.Registry)

local CompanionService = {}

type Active = {
	Def: Npcs.CompanionDef,
	Model: Model,
	Owner: Player,
	ReadyAt: { [string]: number },
	LastBossPhase: number,
}

local active: { [Player]: Active } = {}
local feedback: RemoteEvent

local function ownerRoot(player: Player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function buildModel(def: Npcs.CompanionDef): Model
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Companions")
	local template = folder and folder:FindFirstChild(def.ModelName)
	if template and template:IsA("Model") then
		return template:Clone()
	end
	local model = Instance.new("Model")
	model.Name = def.ModelName
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(2, 2, 2)
	body.Material = Enum.Material.Neon
	body.Color = Color3.fromRGB(255, 210, 120)
	body.Anchored = true
	body.CanCollide = false
	body.Parent = model
	model.PrimaryPart = body
	return model
end

function CompanionService:Summon(player: Player, companionId: string): boolean
	local data = Registry.Get("DataService"):Get(player)
	local def = Npcs.Companions[companionId]
	if not data or not def or not data.Companions.Unlocked[companionId] then
		return false
	end
	self:Dismiss(player)
	local model = buildModel(def)
	model:SetAttribute("Companion", true)
	model:SetAttribute("CompanionId", companionId)
	model:SetAttribute("OwnerUserId", player.UserId)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
		end
	end
	local root = ownerRoot(player)
	if root then
		model:PivotTo(root.CFrame * CFrame.new(2, 2, 3))
	end
	model.Parent = workspace
	data.Companions.Active = companionId
	active[player] = { Def = def, Model = model, Owner = player, ReadyAt = {}, LastBossPhase = 0 }
	return true
end

function CompanionService:Dismiss(player: Player)
	local a = active[player]
	if a then
		a.Model:Destroy()
		active[player] = nil
	end
end

local function useAbility(a: Active, ability: Npcs.CompanionAbility, arg: any?): boolean
	local now = os.clock()
	if (a.ReadyAt[ability.Id] or 0) > now then
		return false
	end
	local owner = a.Owner
	local root = ownerRoot(owner)
	local hum = owner.Character and owner.Character:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then
		return false
	end
	if ability.Range > 0 and (a.Model:GetPivot().Position - root.Position).Magnitude > ability.Range then
		return false
	end
	local inDanger = ((owner:GetAttribute("InDangerUntil") :: number?) or 0) > workspace:GetServerTimeNow()

	if ability.Kind == "Buff" and ability.StatusId then
		Registry.Get("StatusService"):Apply(owner, ability.StatusId)
	elseif ability.Kind == "Heal" and ability.Amount then
		hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * ability.Amount)
	elseif ability.Kind == "Portal" then
		if ability.Id == "Glimmer_HomePortal" then
			-- Portal de retorno: proibido "em perigo" (anti fuga de combate)
			if inDanger then
				return false
			end
			local best: BasePart? = nil
			for _, tag in a.Def.PortalAnchors do
				for _, anchor in CollectionService:GetTagged(tag) do
					if anchor:IsA("BasePart") then
						best = best or anchor
					end
				end
			end
			if not best then
				return false
			end
			owner.Character:PivotTo(best.CFrame + Vector3.new(0, 4, 0))
		else
			-- Blink: reposiciona o dono na direção pedida (limitado e sem atravessar paredes)
			if typeof(arg) ~= "Vector3" then
				return false
			end
			local dir = Vector3.new(arg.X, 0, arg.Z)
			if dir.Magnitude < 0.1 then
				return false
			end
			dir = dir.Unit * ability.Range
			local params = RaycastParams.new()
			params.FilterDescendantsInstances = { owner.Character, a.Model }
			params.FilterType = Enum.RaycastFilterType.Exclude
			local hit = workspace:Raycast(root.Position, dir, params)
			local dest = if hit then hit.Position - dir.Unit * 2 else root.Position + dir
			owner.Character:PivotTo(CFrame.new(dest) * root.CFrame.Rotation)
		end
	end
	a.ReadyAt[ability.Id] = now + ability.Cooldown
	feedback:FireClient(owner, "CompanionAbility", { Id = ability.Id, LocKey = ability.LocKey, Cooldown = ability.Cooldown })
	return true
end

-- Fase do chefe mais próximo (para a condição BossPhaseChange)
local function nearbyBossPhase(root: BasePart): number
	for _, boss in CollectionService:GetTagged("UniqueBossActive") do
		local center = boss:GetAttribute("Arena_Center")
		local radius = boss:GetAttribute("Arena_Radius")
		if typeof(center) == "Vector3" and type(radius) == "number" and (root.Position - center).Magnitude <= radius then
			return (boss:GetAttribute("Phase") :: number?) or 0
		end
	end
	return 0
end

local function think(a: Active)
	local owner = a.Owner
	local root = ownerRoot(owner)
	local hum = owner.Character and owner.Character:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end
	local hpRatio = hum.Health / math.max(1, hum.MaxHealth)
	local inDanger = ((owner:GetAttribute("InDangerUntil") :: number?) or 0) > workspace:GetServerTimeNow()
	local phase = nearbyBossPhase(root)
	local phaseChanged = phase > a.LastBossPhase and a.LastBossPhase > 0
	a.LastBossPhase = phase

	for _, ability in a.Def.Abilities do
		local w = ability.When
		local should = (w == "OwnerInCombat" and inDanger)
			or (w == "OwnerLowHP" and hpRatio <= (ability.Threshold or 0.3))
			or (w == "BossPhaseChange" and phaseChanged)
		if should then
			useAbility(a, ability, nil)
		end
	end
end

function CompanionService:Init()
	feedback = Net.Event("Companion.Feedback")
	Net.OnServer("Companion.Summon", 1, function(player, id)
		if type(id) == "string" then
			self:Summon(player, id)
		end
	end)
	Net.OnServer("Companion.Dismiss", 1, function(player)
		self:Dismiss(player)
	end)
	Net.OnServer("Companion.Request", 3, function(player, abilityId, arg)
		local a = active[player]
		if not a or type(abilityId) ~= "string" then
			return
		end
		for _, ability in a.Def.Abilities do
			if ability.Id == abilityId and ability.When == "OnRequest" then
				useAbility(a, ability, arg)
			end
		end
	end)
end

function CompanionService:Start()
	Registry.Get("DataService"):OnLoaded(function(player, data)
		if data.Companions.Active ~= "" then
			player.CharacterAdded:Wait()
			self:Summon(player, data.Companions.Active)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		self:Dismiss(p)
	end)

	-- Seguir o dono (suave) + IA a cada 0.5 s
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		local thinkNow = acc >= 0.5
		if thinkNow then
			acc = 0
		end
		for _, a in active do
			local root = ownerRoot(a.Owner)
			if root and a.Model.Parent then
				local goal = root.CFrame * CFrame.new(a.Def.FollowDistance * 0.4, 2.5, a.Def.FollowDistance * 0.6)
				a.Model:PivotTo(a.Model:GetPivot():Lerp(goal, math.min(1, dt * 6)))
				if thinkNow then
					task.spawn(think, a)
				end
			end
		end
	end)
end

return CompanionService
