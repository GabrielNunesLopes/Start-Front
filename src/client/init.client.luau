--!strict
-- Bootstrap do cliente: Init() e Start() de cada controller.

local ORDER = { "CombatController", "InputController", "BossController", "ProgressionController", "DebugController" }

local controllers = {}
for _, name in ORDER do
	controllers[name] = require(script.Controllers:WaitForChild(name)) :: any
end
for _, name in ORDER do
	if controllers[name].Init then
		controllers[name]:Init(controllers)
	end
end
for _, name in ORDER do
	if controllers[name].Start then
		task.spawn(controllers[name].Start, controllers[name])
	end
end
