--!strict
-- Mapeia entradas -> intenções de combate (ver docs: Sistema de Combate).
-- M1 leve · M1 segurado pesado · F bloquear/parry · Q esquiva · 1-4 técnicas
-- E: Blink do companheiro (direção da câmera) · H: portal de retorno

local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Util.Net)

local InputController = {}

local HEAVY_HOLD = 0.35
-- Técnicas nos slots 1-4 (a UI de loadout pode reescrever esta tabela)
InputController.TechniqueSlots = { "Tech_TwinFang", "Tech_RisingCrescent", "Tech_SkyRend", "Tech_MeteorDive" }

local combat: any
local m1DownAt: number? = nil

function InputController:Init(controllers)
	combat = controllers.CombatController
end

local SLOT_KEYS = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
}

function InputController:Start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			m1DownAt = os.clock()
		elseif input.KeyCode == Enum.KeyCode.F then
			combat:Parry()
		elseif input.KeyCode == Enum.KeyCode.Q then
			combat:Dodge()
		elseif input.KeyCode == Enum.KeyCode.E then
			local cam = workspace.CurrentCamera
			Net.Event("Companion.Request"):FireServer("Glimmer_Blink", cam.CFrame.LookVector)
		elseif input.KeyCode == Enum.KeyCode.H then
			Net.Event("Companion.Request"):FireServer("Glimmer_HomePortal")
		elseif SLOT_KEYS[input.KeyCode] then
			local id = self.TechniqueSlots[SLOT_KEYS[input.KeyCode]]
			if id then
				combat:Technique(id)
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 and m1DownAt then
			local held = os.clock() - m1DownAt
			m1DownAt = nil
			if held >= HEAVY_HOLD then
				combat:Heavy()
			else
				combat:Light()
			end
		elseif input.KeyCode == Enum.KeyCode.F then
			combat:BlockRelease()
		end
	end)
end

return InputController
