--!strict
-- Ímpeto: recurso das técnicas (100 em 4 cargas, piso 30, decaimento após 12 s).
-- Replicado via atributo "Impeto" no Player.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared.Config.Combat)
local Registry = require(script.Parent.Registry)

local ResourceService = {}

local cfg = CombatConfig.Impeto
local lastGain: { [Player]: number } = {}

local function maxFor(player: Player): number
	return (player:GetAttribute("Stat_ImpetoMax") :: number?) or cfg.Max
end

function ResourceService:Get(player: Player): number
	return (player:GetAttribute("Impeto") :: number?) or 0
end

function ResourceService:Gain(player: Player, amount: number)
	if amount <= 0 then
		return
	end
	player:SetAttribute("Impeto", math.min(maxFor(player), self:Get(player) + amount))
	lastGain[player] = os.clock()
end

function ResourceService:Spend(player: Player, amount: number): boolean
	local cur = self:Get(player)
	if cur < amount then
		return false
	end
	player:SetAttribute("Impeto", cur - amount)
	return true
end

function ResourceService:Start()
	Registry.Get("DataService"):OnLoaded(function(player)
		player:SetAttribute("Impeto", 0)
		lastGain[player] = os.clock()
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastGain[p] = nil
	end)
	-- Decaimento: acima do piso, perde X/s depois de DecayDelay sem ganho
	while true do
		local dt = task.wait(0.5)
		local now = os.clock()
		for player, t in lastGain do
			if now - t >= cfg.DecayDelay then
				local cur = self:Get(player)
				if cur > cfg.Floor then
					player:SetAttribute("Impeto", math.max(cfg.Floor, cur - cfg.DecayPerSecond * dt))
				end
			end
		end
	end
end

return ResourceService
