--!strict
-- Itens referenciados pelos sistemas (recompensas de únicos, equipamento inicial).

export type ItemDef = {
	Id: string,
	LocKey: string,
	Kind: "Weapon" | "Armor" | "Accessory" | "Material" | "Recipe" | "Consumable" | "Key",
	Slot: string?, -- "Head" | "Body" | "Legs" | "Feet" | "MainHand" | "OffHand" | "Accessory"
	WeaponClass: string?,
	BaseDamage: number?,
	Element: string?,
	Stats: { [string]: number }?,
	Unique: boolean?, -- só 1 por jogador, não negociável
	Stackable: boolean?,
}

local Items: { [string]: ItemDef } = {
	Weapon_Starter_ShortBlade = { Id = "Weapon_Starter_ShortBlade", LocKey = "item.starter_short_blade", Kind = "Weapon", Slot = "MainHand", WeaponClass = "ShortBlade", BaseDamage = 8 },
	Weapon_Starter_ShortBlade_Off = { Id = "Weapon_Starter_ShortBlade_Off", LocKey = "item.starter_short_blade", Kind = "Weapon", Slot = "OffHand", WeaponClass = "ShortBlade", BaseDamage = 6 },
	Armor_Starter_Cap = { Id = "Armor_Starter_Cap", LocKey = "item.starter_cap", Kind = "Armor", Slot = "Head", Stats = { Vitality = 2 } },
	Armor_Starter_Vest = { Id = "Armor_Starter_Vest", LocKey = "item.starter_vest", Kind = "Armor", Slot = "Body", Stats = { Vitality = 4, MaxHP = 15 } },

	-- Recompensas exclusivas de Monstros Únicos
	Weapon_TwinUmbra_Pair = { Id = "Weapon_TwinUmbra_Pair", LocKey = "item.twin_umbra", Kind = "Weapon", Slot = "MainHand", WeaponClass = "ShortBlade", BaseDamage = 64, Element = "Shadow", Stats = { CritChance = 0.08, Agility = 10 }, Unique = true },
	Acc_StalkerEye = { Id = "Acc_StalkerEye", LocKey = "item.stalker_eye", Kind = "Accessory", Slot = "Accessory", Stats = { CritDamage = 0.25 }, Unique = true },
	Weapon_GeneralsEdge = { Id = "Weapon_GeneralsEdge", LocKey = "item.generals_edge", Kind = "Weapon", Slot = "MainHand", WeaponClass = "Longsword", BaseDamage = 85, Stats = { ParryWindowBonus = 0.03 }, Unique = true },
	Armor_AshenGreaves = { Id = "Armor_AshenGreaves", LocKey = "item.ashen_greaves", Kind = "Armor", Slot = "Legs", Stats = { Vitality = 12, MoveSpeed = 0.04 } },
	Weapon_TideSplitter_Pair = { Id = "Weapon_TideSplitter_Pair", LocKey = "item.tide_splitter", Kind = "Weapon", Slot = "MainHand", WeaponClass = "ShortBlade", BaseDamage = 96, Element = "Lightning", Stats = { Agility = 14, CritChance = 0.06 }, Unique = true },
	Acc_GillCharm = { Id = "Acc_GillCharm", LocKey = "item.gill_charm", Kind = "Accessory", Slot = "Accessory", Stats = { DodgeWindowBonus = 0.02 } },
	Acc_WhisperingStone = { Id = "Acc_WhisperingStone", LocKey = "item.whispering_stone", Kind = "Accessory", Slot = "Accessory", Stats = { Dexterity = 5 } },

	Mat_EclipseFang = { Id = "Mat_EclipseFang", LocKey = "item.eclipse_fang", Kind = "Material", Stackable = true },
	Mat_AshenSteel = { Id = "Mat_AshenSteel", LocKey = "item.ashen_steel", Kind = "Material", Stackable = true },
	Mat_LeviathanScale = { Id = "Mat_LeviathanScale", LocKey = "item.leviathan_scale", Kind = "Material", Stackable = true },
	Mat_StormPearl = { Id = "Mat_StormPearl", LocKey = "item.storm_pearl", Kind = "Material", Stackable = true },
	Recipe_AncestralTempering = { Id = "Recipe_AncestralTempering", LocKey = "item.recipe_ancestral_tempering", Kind = "Recipe" },
	Key_SunkenBell = { Id = "Key_SunkenBell", LocKey = "item.key_sunken_bell", Kind = "Key" },
	-- Andar 1: materiais de monstros comuns
	Mat_Thornfiber = { Id = "Mat_Thornfiber", LocKey = "item.thornfiber", Kind = "Material", Stackable = true },
	Mat_PebbleScale = { Id = "Mat_PebbleScale", LocKey = "item.pebble_scale", Kind = "Material", Stackable = true },
	Mat_GlowMoss = { Id = "Mat_GlowMoss", LocKey = "item.glow_moss", Kind = "Material", Stackable = true },
	Mat_DrumHide = { Id = "Mat_DrumHide", LocKey = "item.drum_hide", Kind = "Material", Stackable = true },
	Mat_BoarTusk = { Id = "Mat_BoarTusk", LocKey = "item.boar_tusk", Kind = "Material", Stackable = true },
	Mat_LanternDust = { Id = "Mat_LanternDust", LocKey = "item.lantern_dust", Kind = "Material", Stackable = true },
	Mat_SporePowder = { Id = "Mat_SporePowder", LocKey = "item.spore_powder", Kind = "Material", Stackable = true },
	Mat_HollowAntler = { Id = "Mat_HollowAntler", LocKey = "item.hollow_antler", Kind = "Material", Stackable = true },
	Mat_GolemHeartstone = { Id = "Mat_GolemHeartstone", LocKey = "item.golem_heartstone", Kind = "Material", Stackable = true },
	Weapon_MossFang_Pair = { Id = "Weapon_MossFang_Pair", LocKey = "item.moss_fang", Kind = "Weapon", Slot = "MainHand", WeaponClass = "ShortBlade", BaseDamage = 18, Stats = { Agility = 3 }, Unique = true },
	Item_ForgettingDraught = { Id = "Item_ForgettingDraught", LocKey = "item.forgetting_draught", Kind = "Consumable", Stackable = true },
}

return Items
