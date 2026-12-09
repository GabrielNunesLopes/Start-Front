--!strict
-- Perfis com ProfileStore (sessão travada). Em Studio sem o pacote instalado,
-- cai para perfis em memória (não salvam) e avisa no Output.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DataService = {}

local CURRENT_VERSION = 2
local STORE_NAME = "PlayerData_v1"

-- Template v2 = v1 do vault (docs "Dados e Save") + campos novos
local TEMPLATE = {
	Version = CURRENT_VERSION,
	Character = { Lineage = "", Vocation = "", Archetype = "Archetype_Duelist", Name = "", Appearance = {} },
	Level = 1,
	XP = 0,
	Gold = 0,
	Lives = 3,
	DaysAlive = 0,
	IsNovice = true,
	Inventory = {},
	Equipped = {},
	Bank = {},
	Proficiency = { Smithing = 0, Mining = 0, Woodcutting = 0, Alchemy = 0, Weapon = {} },
	Quests = { Completed = {}, Active = {} },
	Floors = { Unlocked = 1 },
	Rerolls = 1,
	RedeemedCodes = {},
	-- v2
	StatusEffects = {}, -- [statusId] = { AppliedAt = os.time() } (somente permanentes)
	Hidden = { Daring = 0, DaringDaily = {}, DaringDay = 0 },
	Jobs = { Active = "Job_Mercenary", Levels = { Job_Mercenary = 1 }, Xp = {} },
	SkillTree = { Points = 0, Ranks = {} },
	Companions = { Unlocked = {}, Active = "" },
	UniqueKills = {}, -- [bossId] = count
	Titles = {},
}

local function deepCopy<T>(t: T): T
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t :: any do
		out[k] = deepCopy(v)
	end
	return out :: any
end

-- Preenche chaves ausentes (reconcile) sem sobrescrever dados existentes
local function reconcile(data: { [any]: any }, template: { [any]: any })
	for k, v in template do
		if data[k] == nil then
			data[k] = deepCopy(v)
		elseif type(v) == "table" and type(data[k]) == "table" and next(v) ~= nil then
			reconcile(data[k], v)
		end
	end
end

local MIGRATIONS: { [number]: (data: any) -> () } = {
	-- v1 -> v2: campos novos vêm do reconcile; aqui só ajustes de formato
	[1] = function(data)
		data.Character.Archetype = data.Character.Archetype or "Archetype_Duelist"
	end,
}

local function migrate(data: any)
	local v = data.Version or 1
	while v < CURRENT_VERSION do
		local fn = MIGRATIONS[v]
		if fn then
			fn(data)
		end
		v += 1
	end
	data.Version = CURRENT_VERSION
end

local profiles: { [Player]: any } = {}
local loadedListeners: { (Player, any) -> () } = {}
local store: any = nil

function DataService:Init()
	local packages = ReplicatedStorage:FindFirstChild("Packages")
	local mod = packages and packages:FindFirstChild("ProfileStore")
	if mod then
		local ProfileStore = require(mod :: ModuleScript) :: any
		store = ProfileStore.New(STORE_NAME, TEMPLATE)
	else
		warn("[DataService] ProfileStore não encontrado em ReplicatedStorage.Packages; usando perfis em memória (NÃO salvam).")
	end
end

local function finishLoad(player: Player, data: any)
	reconcile(data, TEMPLATE)
	migrate(data)
	for _, fn in loadedListeners do
		task.spawn(fn, player, data)
	end
end

local function onPlayerAdded(player: Player)
	if store then
		local profile = store:StartSessionAsync(tostring(player.UserId), {
			Cancel = function()
				return player.Parent ~= Players
			end,
		})
		if not profile then
			player:Kick("Falha ao carregar seus dados. Tente novamente.")
			return
		end
		profile:AddUserId(player.UserId)
		profile:Reconcile()
		profile.OnSessionEnd:Connect(function()
			profiles[player] = nil
			player:Kick("Sessão encerrada em outro servidor.")
		end)
		if player.Parent ~= Players then
			profile:EndSession()
			return
		end
		profiles[player] = profile
		finishLoad(player, profile.Data)
	else
		local fake = { Data = deepCopy(TEMPLATE), EndSession = function() end }
		profiles[player] = fake
		finishLoad(player, fake.Data)
	end
end

function DataService:Start()
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayerAdded, p)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		profiles[player] = nil
		if profile then
			profile:EndSession()
		end
	end)
	if RunService:IsStudio() and not store then
		print("[DataService] modo memória ativo")
	end
end

-- Dados do perfil (ou nil se ainda carregando)
function DataService:Get(player: Player): any?
	local p = profiles[player]
	return p and p.Data
end

-- Chama fn(player, data) quando o perfil carregar (e para quem já carregou)
function DataService:OnLoaded(fn: (Player, any) -> ())
	table.insert(loadedListeners, fn)
	for player, p in profiles do
		task.spawn(fn, player, p.Data)
	end
end

DataService.Template = TEMPLATE
DataService._reconcile = reconcile
DataService._migrate = migrate

return DataService
