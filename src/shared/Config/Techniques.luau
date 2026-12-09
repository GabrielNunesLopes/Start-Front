--!strict
-- Técnicas (artes marciais) que custam Ímpeto. Liberadas pela árvore de habilidades.

export type TechniqueDef = {
	Id: string,
	LocKey: string,
	WeaponClasses: { string },
	ImpetoCost: number,
	Cooldown: number,
	Hits: { number }, -- multiplicador por golpe
	Range: number,
	Width: number,
	PostureDamage: number,
	Launcher: boolean?, -- lança o alvo (inicia combo aéreo)
	AirOnly: boolean?, -- só utilizável no ar
	Slam: boolean?, -- derruba alvo no chão (finalizador aéreo)
	IFramesOnCast: number?,
	CritBonus: number?,
	Dash: number?, -- studs de avanço
}

local Techniques: { [string]: TechniqueDef } = {
	Tech_TwinFang = { Id = "Tech_TwinFang", LocKey = "tech.twin_fang", WeaponClasses = { "ShortBlade", "Dagger" }, ImpetoCost = 25, Cooldown = 4, Hits = { 0.9, 0.9, 1.4 }, Range = 8, Width = 6, PostureDamage = 40, CritBonus = 0.10 },
	Tech_RisingCrescent = { Id = "Tech_RisingCrescent", LocKey = "tech.rising_crescent", WeaponClasses = { "ShortBlade", "Dagger", "Longsword" }, ImpetoCost = 25, Cooldown = 6, Hits = { 1.3 }, Range = 7, Width = 6, PostureDamage = 30, Launcher = true },
	Tech_SkyRend = { Id = "Tech_SkyRend", LocKey = "tech.sky_rend", WeaponClasses = { "ShortBlade", "Dagger" }, ImpetoCost = 15, Cooldown = 3, Hits = { 0.7, 0.7, 0.7, 0.7 }, Range = 7, Width = 7, PostureDamage = 20, AirOnly = true },
	Tech_MeteorDive = { Id = "Tech_MeteorDive", LocKey = "tech.meteor_dive", WeaponClasses = { "ShortBlade", "Dagger", "Longsword", "Greatsword" }, ImpetoCost = 25, Cooldown = 8, Hits = { 2.4 }, Range = 10, Width = 10, PostureDamage = 70, AirOnly = true, Slam = true },
	Tech_PhantomStep = { Id = "Tech_PhantomStep", LocKey = "tech.phantom_step", WeaponClasses = { "ShortBlade", "Dagger" }, ImpetoCost = 25, Cooldown = 10, Hits = { 1.8 }, Range = 6, Width = 5, PostureDamage = 25, IFramesOnCast = 0.4, Dash = 18, CritBonus = 0.25 },
	Tech_ThousandCuts = { Id = "Tech_ThousandCuts", LocKey = "tech.thousand_cuts", WeaponClasses = { "ShortBlade", "Dagger" }, ImpetoCost = 50, Cooldown = 20, Hits = { 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 1.6 }, Range = 9, Width = 9, PostureDamage = 120 },
	Tech_IronVerdict = { Id = "Tech_IronVerdict", LocKey = "tech.iron_verdict", WeaponClasses = { "Longsword", "Greatsword" }, ImpetoCost = 25, Cooldown = 6, Hits = { 2.0 }, Range = 9, Width = 6, PostureDamage = 90 },
	Tech_CounterOath = { Id = "Tech_CounterOath", LocKey = "tech.counter_oath", WeaponClasses = { "Longsword", "ShortBlade" }, ImpetoCost = 15, Cooldown = 5, Hits = { 2.5 }, Range = 7, Width = 6, PostureDamage = 100, IFramesOnCast = 0.3 },
	Tech_PrismBolt = { Id = "Tech_PrismBolt", LocKey = "tech.prism_bolt", WeaponClasses = { "Focus", "Staff" }, ImpetoCost = 25, Cooldown = 3, Hits = { 1.6 }, Range = 40, Width = 3, PostureDamage = 15 },
}

return Techniques
