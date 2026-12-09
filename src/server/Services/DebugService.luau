--!strict
-- Comandos de teste no chat. Ativos no Studio ou para UserIds em Config/Debug.Admins.
--   /boss <Id>            chefe único 30 studs à frente
--   /mob <Id> [qtd]       monstros comuns à frente
--   /killall              remove mobs e chefes
--   /daring <n>           define a Ousadia (oculta) · /daring mostra o valor no Output
--   /level <n>            define o nível · /points <n> pontos de habilidade
--   /heal                 vida e Ímpeto cheios
--   /status <Id>          aplica status · /unstatus <Id> remove
--   /companion <Id>       libera e invoca companheiro
--   /hitbox               liga/desliga desenho das hitboxes do jogador
--   /time <h>             Lighting.ClockTime · /weather <Nome> clima global

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DebugConfig = require(Shared.Config.Debug)
local Mobs = require(Shared.Config.Mobs)
local UniqueMonsters = require(Shared.Config.UniqueMonsters)
local Net = require(Shared.Util.Net)
local Registry = require(script.Parent.Registry)

local DebugService = {}

local function allowed(p: Player): boolean
	return RunService:IsStudio() or table.find(DebugConfig.Admins, p.UserId) ~= nil
end

local function ahead(p: Player, dist: number): CFrame?
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root and root.CFrame * CFrame.new(0, 0, -dist)
end

local commands: { [string]: (Player, { string }) -> string? } = {}

commands.boss = function(p, a)
	local def = UniqueMonsters[a[1] or ""]
	local at = ahead(p, 30)
	if not def or not at then
		return "Ids: Unique_Eclipse_Stalker, Unique_Ashen_General, Unique_Tempest_Leviathan, Guardian_MossGolem"
	end
	Registry.Get("BossService"):Spawn(def, at)
	return "chefe: " .. def.Id
end

commands.mob = function(p, a)
	local id = a[1] or ""
	local at = ahead(p, 15)
	if not Mobs[id] or not at then
		local ids = {}
		for k in Mobs do
			table.insert(ids, k)
		end
		return "Ids: " .. table.concat(ids, ", ")
	end
	for i = 1, math.clamp(tonumber(a[2]) or 1, 1, 20) do
		Registry.Get("MobService"):SpawnMob(id, at * CFrame.new((i - 1) * 4, 0, 0))
	end
	return "mob: " .. id
end

commands.killall = function()
	Registry.Get("MobService"):DespawnAll()
	for _, boss in CollectionService:GetTagged("UniqueBossActive") do
		boss:Destroy()
	end
	return "limpo"
end

commands.daring = function(p, a)
	local data = Registry.Get("DataService"):Get(p)
	if not data then
		return nil
	end
	local n = tonumber(a[1])
	if n then
		data.Hidden.Daring = 0
		Registry.Get("ProgressionService"):AddDaring(p, n) -- dispara limiares/missões
	end
	return "Ousadia = " .. tostring(data.Hidden.Daring)
end

commands.level = function(p, a)
	local data = Registry.Get("DataService"):Get(p)
	local n = tonumber(a[1])
	if data and n then
		data.Level = math.clamp(math.floor(n), 1, 100)
		p:SetAttribute("Level", data.Level)
		Registry.Get("StatService"):Refresh(p)
	end
	return "nível " .. tostring(data and data.Level)
end

commands.points = function(p, a)
	local data = Registry.Get("DataService"):Get(p)
	if data then
		data.SkillTree.Points += tonumber(a[1]) or 10
	end
	return "pontos " .. tostring(data and data.SkillTree.Points)
end

commands.heal = function(p)
	local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Health = hum.MaxHealth
	end
	p:SetAttribute("Impeto", (p:GetAttribute("Stat_ImpetoMax") :: number?) or 100)
	return "curado"
end

commands.status = function(p, a)
	return if Registry.Get("StatusService"):Apply(p, a[1] or "") then "aplicado" else "status inválido"
end

commands.unstatus = function(p, a)
	Registry.Get("StatusService"):Remove(p, a[1] or "")
	return "removido"
end

commands.companion = function(p, a)
	local data = Registry.Get("DataService"):Get(p)
	local id = a[1] or "Companion_Glimmer_Fox"
	if data then
		data.Companions.Unlocked[id] = true
	end
	return if Registry.Get("CompanionService"):Summon(p, id) then "invocado" else "companheiro inválido"
end

commands.hitbox = function(p)
	p:SetAttribute("DebugHitbox", not p:GetAttribute("DebugHitbox"))
	return "hitbox " .. tostring(p:GetAttribute("DebugHitbox"))
end

commands.time = function(_p, a)
	Lighting.ClockTime = tonumber(a[1]) or 0
	return "hora " .. Lighting.ClockTime
end

commands.weather = function(_p, a)
	workspace:SetAttribute("Weather", a[1])
	return "clima " .. tostring(a[1])
end

local function onChat(p: Player, msg: string)
	if not allowed(p) or msg:sub(1, 1) ~= "/" then
		return
	end
	local parts = string.split(msg:sub(2), " ")
	local name = table.remove(parts, 1)
	local fn = name and commands[name:lower()]
	if fn then
		local ok, result = pcall(fn, p, parts)
		print(("[Debug] %s /%s -> %s"):format(p.Name, tostring(name), tostring(if ok then result else "erro: " .. tostring(result))))
	end
end

function DebugService:Init()
	Net.Event("Debug.Hitbox") -- cria o remote
end

function DebugService:Start()
	local function hook(p: Player)
		p.Chatted:Connect(function(msg)
			onChat(p, msg)
		end)
	end
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	Players.PlayerAdded:Connect(hook)
end

return DebugService
