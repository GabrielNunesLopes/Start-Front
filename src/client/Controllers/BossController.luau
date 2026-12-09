--!strict
-- Lado cliente dos Monstros Únicos:
--   • desenha telegraphs (vermelho = esquive · dourado = APARE · verde = zona segura)
--   • aplica estado da arena: gravidade (VectorForce), modo submerso, clima, visão
--   • efeitos físicos pedidos pelo servidor (puxão)

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Util.Net)

local BossController = {}

local player = Players.LocalPlayer

local COLORS = {
	Dodge = Color3.fromRGB(230, 50, 50),
	Parry = Color3.fromRGB(255, 200, 40),
	Safe = Color3.fromRGB(60, 220, 110),
}

-- Presets de clima locais (troque por assets próprios)
local WEATHER: { [string]: { Ambient: Color3, Brightness: number, FogEnd: number, FogColor: Color3 } } = {
	MoonlessNight = { Ambient = Color3.fromRGB(20, 20, 40), Brightness = 0.5, FogEnd = 400, FogColor = Color3.fromRGB(10, 10, 25) },
	BloodMoon = { Ambient = Color3.fromRGB(70, 10, 10), Brightness = 0.7, FogEnd = 300, FogColor = Color3.fromRGB(60, 0, 0) },
	AshFall = { Ambient = Color3.fromRGB(80, 70, 60), Brightness = 1, FogEnd = 250, FogColor = Color3.fromRGB(90, 80, 70) },
	Deepwater = { Ambient = Color3.fromRGB(10, 50, 90), Brightness = 0.6, FogEnd = 160, FogColor = Color3.fromRGB(10, 40, 80) },
	Thunderstorm = { Ambient = Color3.fromRGB(50, 50, 70), Brightness = 0.8, FogEnd = 500, FogColor = Color3.fromRGB(40, 40, 60) },
}

local saved: { Ambient: Color3, Brightness: number, FogEnd: number, FogColor: Color3 }? = nil
local currentWeather: string? = nil

local function applyWeather(name: string?)
	if name == currentWeather then
		return
	end
	if not saved then
		saved = { Ambient = Lighting.Ambient, Brightness = Lighting.Brightness, FogEnd = Lighting.FogEnd, FogColor = Lighting.FogColor }
	end
	local preset = (name and WEATHER[name]) or saved
	currentWeather = name
	TweenService:Create(Lighting, TweenInfo.new(1.5), preset :: any):Play()
end

---------------------------------------------------------------------------
-- Telegraphs
---------------------------------------------------------------------------
local function groundPart(size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.65
	p.Size = size
	if shape then
		p.Shape = shape
	end
	p.CFrame = cf
	p.Parent = workspace
	return p
end

local function drawTelegraph(data: any)
	local color = if data.Shape == "SafeCircle" then COLORS.Safe elseif data.ParryRequired then COLORS.Parry else COLORS.Dodge
	local base: CFrame = data.CFrame
	local flat = CFrame.new(base.Position.X, base.Position.Y - 2.8, base.Position.Z) * base.Rotation
	local parts: { Part } = {}

	if data.Shape == "Circle" or data.Shape == "Arena" or data.Shape == "SafeCircle" then
		local d = data.Range * 2
		table.insert(parts, groundPart(Vector3.new(0.2, d, d), CFrame.new(flat.Position) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.PartType.Cylinder))
	elseif data.Shape == "Line" then
		local w = data.Width or 4
		table.insert(parts, groundPart(Vector3.new(w, 0.2, data.Range), flat * CFrame.new(0, 0, -data.Range / 2), color))
	elseif data.Shape == "Cone" then
		-- leque de faixas finas
		local angle = data.Angle or 90
		local steps = math.max(3, math.floor(angle / 15))
		for i = 0, steps do
			local a = math.rad(-angle / 2 + angle * i / steps)
			table.insert(parts, groundPart(Vector3.new(1.2, 0.2, data.Range), flat * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -data.Range / 2), color))
		end
	end

	-- Preenche até o impacto
	for _, p in parts do
		TweenService:Create(p, TweenInfo.new(data.Duration, Enum.EasingStyle.Linear), { Transparency = 0.25 }):Play()
		Debris:AddItem(p, data.Duration + 0.15)
	end
end

---------------------------------------------------------------------------
-- Arena: gravidade, submerso, visão
---------------------------------------------------------------------------
local gravityForce: VectorForce? = nil

local function currentArenaBoss(r: BasePart): Instance?
	for _, boss in CollectionService:GetTagged("UniqueBossActive") do
		local center = boss:GetAttribute("Arena_Center")
		local radius = boss:GetAttribute("Arena_Radius")
		if typeof(center) == "Vector3" and type(radius) == "number" and (r.Position - center).Magnitude <= radius then
			return boss
		end
	end
	return nil
end

local function ensureForce(r: BasePart): VectorForce
	if gravityForce and gravityForce.Parent == r then
		return gravityForce
	end
	local att = r:FindFirstChild("ArenaGravityAtt") :: Attachment? or Instance.new("Attachment")
	att.Name = "ArenaGravityAtt"
	att.Parent = r
	local vf = Instance.new("VectorForce")
	vf.Attachment0 = att
	vf.RelativeTo = Enum.ActuatorRelativeTo.World
	vf.ApplyAtCenterOfMass = true
	vf.Force = Vector3.zero
	vf.Parent = r
	gravityForce = vf
	return vf
end

local function stepArena()
	local char = player.Character
	local r = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r or not char then
		return
	end
	local boss = currentArenaBoss(r)
	local vf = ensureForce(r)
	if not boss then
		vf.Force = Vector3.zero
		applyWeather(nil)
		return
	end
	local scale = (boss:GetAttribute("Arena_GravityScale") :: number?) or 1
	local mass = r.AssemblyMass
	-- força para cima compensa (1 - escala) da gravidade; escala negativa = "cai para cima"
	vf.Force = Vector3.new(0, mass * workspace.Gravity * (1 - scale), 0)

	-- Submerso: segurar espaço sobe, velocidade com arrasto
	if boss:GetAttribute("Arena_Submerged") then
		local v = r.AssemblyLinearVelocity
		local up = if UserInputService:IsKeyDown(Enum.KeyCode.Space) then 18 else v.Y
		r.AssemblyLinearVelocity = Vector3.new(v.X * 0.96, math.clamp(up, -20, 20), v.Z * 0.96)
	end

	applyWeather(boss:GetAttribute("Arena_Weather") :: string?)
	local vision = boss:GetAttribute("Arena_VisionRadius") :: number?
	if vision then
		Lighting.FogEnd = vision * 2
	end
end

---------------------------------------------------------------------------
local effects: { [string]: (Instance, any) -> () } = {
	Pull = function(_boss, data)
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			local dir = data.Origin - r.Position
			if dir.Magnitude > 1 then
				r.AssemblyLinearVelocity += dir.Unit * data.Strength
			end
		end
	end,
}

BossController.Listeners = {} :: { (string, Instance, any) -> () } -- UI de chefe escuta aqui

function BossController:Start()
	Net.Event("Boss.Telegraph").OnClientEvent:Connect(function(_boss, data)
		drawTelegraph(data)
	end)
	Net.Event("Boss.Phase").OnClientEvent:Connect(function(boss, index, locKey)
		for _, fn in BossController.Listeners do
			task.spawn(fn, "Phase", boss, { Index = index, LocKey = locKey })
		end
	end)
	Net.Event("Boss.Effect").OnClientEvent:Connect(function(kind, boss, data)
		local fn = effects[kind]
		if fn then
			fn(boss, data)
		end
		for _, l in BossController.Listeners do
			task.spawn(l, kind, boss, data)
		end
	end)
	RunService.Heartbeat:Connect(stepArena)
end

return BossController
