--!strict
-- Envia intenções com carimbo de tempo do servidor e dá o retorno visual imediato
-- (dash da esquiva, impulso de lançamento, câmera lenta na esquiva perfeita).
-- Nada aqui decide dano: o servidor valida tudo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Util.Net)
local Config = require(Shared.Config.Combat)

local CombatController = {}

local player = Players.LocalPlayer

local function stamp(): number
	return workspace:GetServerTimeNow()
end

local function root(): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function CombatController:Light()
	Net.Event("Combat.Light"):FireServer(stamp())
end

function CombatController:Heavy()
	Net.Event("Combat.Heavy"):FireServer(stamp())
end

function CombatController:Parry()
	Net.Event("Combat.Parry"):FireServer(stamp())
end

function CombatController:BlockRelease()
	Net.Event("Combat.BlockRelease"):FireServer()
end

function CombatController:Technique(id: string)
	Net.Event("Combat.Technique"):FireServer(id, stamp())
end

function CombatController:Dodge()
	Net.Event("Combat.Dodge"):FireServer(stamp())
	-- Previsão local: o dash acontece já; os i-frames são do servidor
	local r = root()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if r and hum then
		local dir = if hum.MoveDirection.Magnitude > 0.1 then hum.MoveDirection else -r.CFrame.LookVector
		r.AssemblyLinearVelocity = dir.Unit * (Config.Dodge.DashDistance / 0.2) + Vector3.new(0, 2, 0)
	end
end

-- Efeito de "tempo de bala" (visual, só no cliente)
local function slowMo(duration: number)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = -0.6
	cc.Contrast = 0.2
	cc.Parent = Lighting
	local cam = workspace.CurrentCamera
	local fov = cam.FieldOfView
	TweenService:Create(cam, TweenInfo.new(0.1), { FieldOfView = fov - 8 }):Play()
	task.delay(duration, function()
		TweenService:Create(cam, TweenInfo.new(0.25), { FieldOfView = fov }):Play()
		cc:Destroy()
	end)
end

local handlers: { [string]: (any) -> () } = {
	PerfectDodge = function(data)
		slowMo(data.SlowMo)
	end,
	Launch = function(data)
		-- Sobe junto com o alvo para continuar o combo aéreo
		local r = root()
		if r then
			r.AssemblyLinearVelocity = Vector3.new(0, math.sqrt(2 * workspace.Gravity * data.Height), 0)
		end
	end,
	TechniqueCast = function(data)
		local r = root()
		if r and data.Dash then
			r.AssemblyLinearVelocity = r.CFrame.LookVector * (data.Dash / 0.2)
		end
	end,
}

-- Outros módulos (UI) podem escutar todos os eventos de feedback
CombatController.Listeners = {} :: { (string, any) -> () }

function CombatController:Start()
	Net.Event("Combat.Feedback").OnClientEvent:Connect(function(kind: string, data: any)
		local h = handlers[kind]
		if h then
			h(data)
		end
		for _, fn in CombatController.Listeners do
			task.spawn(fn, kind, data)
		end
	end)
end

return CombatController
