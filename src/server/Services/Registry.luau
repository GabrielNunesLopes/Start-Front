--!strict
-- Registro simples de serviços (evita require circular entre serviços).

local Registry = {}
local services: { [string]: any } = {}

function Registry.Register(name: string, svc: any)
	services[name] = svc
end

function Registry.Get(name: string): any
	local svc = services[name]
	assert(svc, "Serviço não registrado: " .. name)
	return svc
end

return Registry
