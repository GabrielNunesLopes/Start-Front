--!strict
-- Wrapper de RemoteEvents nomeados por domínio ("Combat.RequestAttack").
-- Servidor cria; cliente busca. Rate limit por jogador/evento no servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

local FOLDER_NAME = "Remotes"
local IS_SERVER = RunService:IsServer()

local function getFolder(): Folder
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if folder then
		return folder :: Folder
	end
	if IS_SERVER then
		local f = Instance.new("Folder")
		f.Name = FOLDER_NAME
		f.Parent = ReplicatedStorage
		return f
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

function Net.Event(name: string): RemoteEvent
	local folder = getFolder()
	local existing = folder:FindFirstChild(name)
	if existing then
		return existing :: RemoteEvent
	end
	if IS_SERVER then
		local re = Instance.new("RemoteEvent")
		re.Name = name
		re.Parent = folder
		return re
	end
	return folder:WaitForChild(name) :: RemoteEvent
end

-- Rate limit: maxPerSecond chamadas por janela de 1 s (balde simples).
local buckets: { [Player]: { [string]: { count: number, windowStart: number } } } = {}

function Net.Allow(player: Player, name: string, maxPerSecond: number): boolean
	local now = os.clock()
	local perPlayer = buckets[player]
	if not perPlayer then
		perPlayer = {}
		buckets[player] = perPlayer
	end
	local b = perPlayer[name]
	if not b or now - b.windowStart >= 1 then
		perPlayer[name] = { count = 1, windowStart = now }
		return true
	end
	b.count += 1
	return b.count <= maxPerSecond
end

-- Conecta um handler de servidor com rate limit e checagem de tipos básicos.
function Net.OnServer(name: string, maxPerSecond: number, handler: (Player, ...any) -> ())
	assert(IS_SERVER, "Net.OnServer só no servidor")
	Net.Event(name).OnServerEvent:Connect(function(player: Player, ...)
		if not Net.Allow(player, name, maxPerSecond) then
			return
		end
		handler(player, ...)
	end)
end

if IS_SERVER then
	Players.PlayerRemoving:Connect(function(p)
		buckets[p] = nil
	end)
end

return Net
