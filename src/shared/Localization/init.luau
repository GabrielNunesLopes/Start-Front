--!strict
-- Localização por chave. Idioma padrão pt-BR; chave ausente retorna a própria chave.
-- Para Roblox LocalizationTable: exporte estas tabelas como CSV (Key, pt-br, en-us...).

local Localization = {}

local tables: { [string]: { [string]: string } } = {
	["pt-br"] = require(script.pt_BR),
}

Localization.Locale = "pt-br"

function Localization.Get(key: string): string
	local t = tables[Localization.Locale]
	return (t and t[key]) or key
end

return Localization
