--!strict
-- Equipar/desequipar com regras de slot, classe de arma do arquétipo e maldições.
-- Inventário: lista de { Guid, ItemId, Count? } no perfil.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Items = require(Shared.Config.Items)
local Characters = require(Shared.Config.Characters)
local Net = require(Shared.Util.Net)
local Registry = require(script.Parent.Registry)

local EquipmentService = {}

local result: RemoteEvent

local function findItem(data: any, guid: string): any?
	for _, entry in data.Inventory do
		if entry.Guid == guid then
			return entry
		end
	end
	return nil
end

function EquipmentService:Init()
	result = Net.Event("Equip.Result")
	Net.OnServer("Equip.Request", 5, function(player, guid)
		if type(guid) ~= "string" then
			return
		end
		local ok, reason = self:Equip(player, guid)
		result:FireClient(player, ok, reason)
	end)
	Net.OnServer("Equip.Unequip", 5, function(player, slot)
		if type(slot) == "string" then
			self:Unequip(player, slot)
		end
	end)
end

function EquipmentService:GiveItem(player: Player, itemId: string, count: number?): boolean
	local data = Registry.Get("DataService"):Get(player)
	local def = Items[itemId]
	if not data or not def then
		return false
	end
	if def.Stackable then
		for _, e in data.Inventory do
			if e.ItemId == itemId then
				e.Count = (e.Count or 1) + (count or 1)
				return true
			end
		end
		table.insert(data.Inventory, { Guid = HttpService:GenerateGUID(false), ItemId = itemId, Count = count or 1 })
		return true
	end
	if def.Unique then
		for _, e in data.Inventory do
			if e.ItemId == itemId then
				return false -- único: já possui
			end
		end
	end
	for _ = 1, count or 1 do
		table.insert(data.Inventory, { Guid = HttpService:GenerateGUID(false), ItemId = itemId })
	end
	return true
end

function EquipmentService:Equip(player: Player, guid: string): (boolean, string?)
	local data = Registry.Get("DataService"):Get(player)
	if not data then
		return false, "NoData"
	end
	local entry = findItem(data, guid)
	if not entry then
		return false, "NotOwned"
	end
	local def = Items[entry.ItemId]
	if not def or not def.Slot then
		return false, "NotEquippable"
	end
	local slot = def.Slot :: any

	local blocked, byStatus = Registry.Get("StatusService"):IsSlotBlocked(player, slot)
	if blocked then
		return false, "BlockedBy:" .. tostring(byStatus)
	end

	if def.WeaponClass then
		local arch = Characters[data.Character.Archetype]
		if arch and not table.find(arch.AllowedWeapons, def.WeaponClass) then
			return false, "WrongWeaponClass"
		end
		-- Mão secundária com arma exige arquétipo de duas armas
		if slot == "OffHand" and arch and not arch.DualWield then
			return false, "NoDualWield"
		end
	end

	data.Equipped[slot] = guid
	Registry.Get("StatService"):Refresh(player)
	return true, nil
end

function EquipmentService:Unequip(player: Player, slot: string)
	local data = Registry.Get("DataService"):Get(player)
	if data and data.Equipped[slot] then
		data.Equipped[slot] = nil
		Registry.Get("StatService"):Refresh(player)
	end
end

-- Usado por maldições: remove sem checagens
function EquipmentService:ForceUnequip(player: Player, slot: string)
	self:Unequip(player, slot)
end

function EquipmentService:GetEquippedDef(player: Player, slot: string): Items.ItemDef?
	local data = Registry.Get("DataService"):Get(player)
	if not data then
		return nil
	end
	local guid = data.Equipped[slot]
	local entry = guid and findItem(data, guid)
	return entry and Items[entry.ItemId] or nil
end

function EquipmentService:GetStatBonus(player: Player): { [string]: number }
	local total: { [string]: number } = {}
	local data = Registry.Get("DataService"):Get(player)
	if not data then
		return total
	end
	for _, guid in data.Equipped do
		local entry = findItem(data, guid)
		local def = entry and Items[entry.ItemId]
		if def and def.Stats then
			for k, v in def.Stats do
				total[k] = (total[k] or 0) + v
			end
		end
	end
	return total
end

-- Dano base da arma (média de main + off se duas armas)
function EquipmentService:GetWeaponDamage(player: Player): (number, string?)
	local main = self:GetEquippedDef(player, "MainHand")
	local off = self:GetEquippedDef(player, "OffHand")
	local dmg = (main and main.BaseDamage or 4)
	if off and off.BaseDamage then
		dmg += off.BaseDamage * 0.6 -- bônus de segunda arma
	end
	return dmg, main and main.Element or nil
end

function EquipmentService:Start()
	-- Kit inicial para perfis novos
	Registry.Get("DataService"):OnLoaded(function(player, data)
		if #data.Inventory == 0 then
			self:GiveItem(player, "Weapon_Starter_ShortBlade")
			self:GiveItem(player, "Weapon_Starter_ShortBlade_Off")
			self:GiveItem(player, "Armor_Starter_Cap")
			self:GiveItem(player, "Armor_Starter_Vest")
			for _, e in data.Inventory do
				self:Equip(player, e.Guid)
			end
		end
	end)
end

return EquipmentService
