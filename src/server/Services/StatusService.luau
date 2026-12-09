--!strict
-- Status, buffs, debuffs e maldições.
-- - Maldições permanentes: salvas no perfil (data.StatusEffects)
-- - Temporários: em memória, por entidade (Player ou Model de NPC)
-- - Bloqueio de slots de equipamento e redução de aggro de monstros fracos

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StatusEffects = require(Shared.Config.StatusEffects)
local Types = require(Shared.Util.Types)
local Net = require(Shared.Util.Net)
local Registry = require(script.Parent.Registry)

type StatusEffectDef = Types.StatusEffectDef
type Entity = Player | Model

local StatusService = {}

-- [entity][statusId] = expiresAt (os.clock)
local temporary: { [Entity]: { [string]: number } } = {}
local statusChanged: RemoteEvent

local function playerData(player: Player): any?
	return Registry.Get("DataService"):Get(player)
end

local function publish(entity: Entity)
	local ids = {}
	for _, def in StatusService:GetActiveDefs(entity) do
		if not def.Hidden then
			table.insert(ids, def.Id)
		end
	end
	local list = table.concat(ids, ",")
	if typeof(entity) == "Instance" and entity:IsA("Player") then
		entity:SetAttribute("StatusList", list)
		statusChanged:FireClient(entity, ids)
		Registry.Get("StatService"):Refresh(entity)
	else
		(entity :: Model):SetAttribute("StatusList", list)
	end
end

function StatusService:Init()
	statusChanged = Net.Event("Status.Changed")
end

function StatusService:Has(entity: Entity, statusId: string): boolean
	local t = temporary[entity]
	if t and t[statusId] and t[statusId] > os.clock() then
		return true
	end
	if typeof(entity) == "Instance" and entity:IsA("Player") then
		local data = playerData(entity)
		return data ~= nil and data.StatusEffects[statusId] ~= nil
	end
	return false
end

function StatusService:GetActiveDefs(entity: Entity): { StatusEffectDef }
	local out = {}
	local now = os.clock()
	local t = temporary[entity]
	if t then
		for id, expires in t do
			if expires > now and StatusEffects[id] then
				table.insert(out, StatusEffects[id])
			end
		end
	end
	if typeof(entity) == "Instance" and entity:IsA("Player") then
		local data = playerData(entity)
		if data then
			for id in data.StatusEffects do
				local def = StatusEffects[id]
				if def then
					table.insert(out, def)
				end
			end
		end
	end
	return out
end

function StatusService:Apply(entity: Entity, statusId: string, durationOverride: number?): boolean
	local def = StatusEffects[statusId]
	if not def then
		warn("[StatusService] status desconhecido:", statusId)
		return false
	end
	if def.Permanent then
		if not (typeof(entity) == "Instance" and entity:IsA("Player")) then
			return false -- permanentes só em jogadores
		end
		local data = playerData(entity)
		if not data then
			return false
		end
		data.StatusEffects[statusId] = { AppliedAt = os.time() }
		-- Maldição que bloqueia slots: desequipa à força
		if def.BlockedSlots then
			local equipment = Registry.Get("EquipmentService")
			for _, slot in def.BlockedSlots do
				equipment:ForceUnequip(entity, slot)
			end
		end
	else
		local t = temporary[entity]
		if not t then
			t = {}
			temporary[entity] = t
		end
		local duration = durationOverride or def.Duration or 5
		t[statusId] = os.clock() + duration
		task.delay(duration + 0.05, function()
			local tt = temporary[entity]
			if tt and tt[statusId] and tt[statusId] <= os.clock() then
				tt[statusId] = nil
				publish(entity)
			end
		end)
	end
	publish(entity)
	return true
end

function StatusService:Remove(entity: Entity, statusId: string)
	local t = temporary[entity]
	if t then
		t[statusId] = nil
	end
	if typeof(entity) == "Instance" and entity:IsA("Player") then
		local data = playerData(entity)
		if data then
			data.StatusEffects[statusId] = nil
		end
	end
	publish(entity)
end

-- Algum status ativo bloqueia este slot?
function StatusService:IsSlotBlocked(player: Player, slot: Types.EquipSlot): (boolean, string?)
	for _, def in self:GetActiveDefs(player) do
		if def.BlockedSlots and table.find(def.BlockedSlots, slot) then
			return true, def.Id
		end
	end
	return false, nil
end

-- Multiplicador do raio de detecção de um mob de nível mobLevel contra este jogador.
-- Usado pelo MobService/BossService ao escolher alvos.
function StatusService:GetAggroMultiplier(player: Player, mobLevel: number, playerLevel: number): number
	local mult = 1
	for _, def in self:GetActiveDefs(player) do
		local a = def.Aggro
		if a and playerLevel - mobLevel >= a.WeakEnemyLevelGap then
			mult = math.min(mult, a.WeakEnemyAggroMultiplier)
		end
	end
	return mult
end

function StatusService:Start()
	Registry.Get("DataService"):OnLoaded(function(player)
		publish(player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		temporary[p] = nil
	end)
end

-- Limpa temporários de NPCs destruídos
function StatusService:ClearEntity(entity: Entity)
	temporary[entity] = nil
end

return StatusService
