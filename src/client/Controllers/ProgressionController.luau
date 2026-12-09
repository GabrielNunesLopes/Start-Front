--!strict
-- Recebe notificações de progressão (nível, faixa de Ousadia, missões secretas,
-- árvore de habilidades) e repassa à UI. A Ousadia chega só como LocKey de texto.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Util.Net)
local Loc = require(Shared.Localization)

local ProgressionController = {}

ProgressionController.Tree = nil :: any
ProgressionController.Listeners = {} :: { (string, any) -> () }

function ProgressionController:RequestTree()
	Net.Event("Skill.RequestTree"):FireServer()
end

function ProgressionController:Purchase(nodeId: string)
	Net.Event("Skill.Purchase"):FireServer(nodeId)
end

function ProgressionController:ChangeJob(jobId: string)
	Net.Event("Job.Change"):FireServer(jobId)
end

function ProgressionController:Start()
	Net.Event("Progression.Notify").OnClientEvent:Connect(function(kind: string, payload: any)
		if kind == "DaringTier" or kind == "SecretQuest" or kind == "Quest" then
			print("[Progressão]", Loc.Get(payload))
		end
		for _, fn in ProgressionController.Listeners do
			task.spawn(fn, kind, payload)
		end
	end)
	Net.Event("Skill.Tree").OnClientEvent:Connect(function(tree)
		ProgressionController.Tree = tree
		for _, fn in ProgressionController.Listeners do
			task.spawn(fn, "Tree", tree)
		end
	end)
	self:RequestTree()
end

return ProgressionController
