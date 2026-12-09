--!strict
-- Bootstrap do servidor: carrega todos os serviços, chama Init() e depois Start().

local Registry = require(script.Services.Registry)

local ORDER = {
	"DataService",
	"StatService",
	"StatusService",
	"ResourceService",
	"EquipmentService",
	"ProgressionService",
	"CombatService",
	"MobService",
	"BossService",
	"CompanionService",
	"DebugService",
}

for _, name in ORDER do
	local module = script.Services:FindFirstChild(name)
	assert(module, "Serviço não encontrado: " .. name)
	Registry.Register(name, require(module) :: any)
end

for _, name in ORDER do
	local svc = Registry.Get(name)
	if svc.Init then
		svc:Init()
	end
end

for _, name in ORDER do
	local svc = Registry.Get(name)
	if svc.Start then
		task.spawn(svc.Start, svc)
	end
end

print("[Server] serviços iniciados:", table.concat(ORDER, ", "))
