--!strict
-- Desenha as hitboxes enviadas pelo servidor quando /hitbox está ligado.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Util.Net)

local DebugController = {}

function DebugController:Start()
	Net.Event("Debug.Hitbox").OnClientEvent:Connect(function(cf: CFrame, size: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.ForceField
		p.Color = Color3.fromRGB(80, 200, 255)
		p.Transparency = 0.4
		p.CFrame = cf
		p.Size = size
		p.Parent = workspace
		Debris:AddItem(p, 0.25)
	end)
end

return DebugController
