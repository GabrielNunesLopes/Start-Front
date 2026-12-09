--!strict
-- Missões referenciadas pelos sistemas acima (conteúdo detalhado no QuestService futuro).

export type QuestDef = {
	Id: string,
	LocKey: string,
	Secret: boolean,
	Rewards: { Xp: number?, Gold: number?, SkillPoints: number?, Companion: string?, RemoveStatus: string?, Items: { string }? },
}

local Quests: { [string]: QuestDef } = {
	Quest_LanternDen = { Id = "Quest_LanternDen", LocKey = "quest.lantern_den", Secret = false, Rewards = { Xp = 2500, Companion = "Companion_Glimmer_Fox" } },
	Quest_Secret_WhisperingStone = { Id = "Quest_Secret_WhisperingStone", LocKey = "quest.whispering_stone", Secret = true, Rewards = { SkillPoints = 1, Items = { "Acc_WhisperingStone" } } },
	Quest_Secret_HuntersOath = { Id = "Quest_Secret_HuntersOath", LocKey = "quest.hunters_oath", Secret = true, Rewards = { SkillPoints = 2 } },
	Quest_Secret_ForgeOfFirsts = { Id = "Quest_Secret_ForgeOfFirsts", LocKey = "quest.forge_of_firsts", Secret = true, Rewards = { Items = { "Recipe_AncestralTempering" } } },
	Quest_Secret_SunkenBell = { Id = "Quest_Secret_SunkenBell", LocKey = "quest.sunken_bell", Secret = true, Rewards = { SkillPoints = 2, Items = { "Key_SunkenBell" } } },
	Quest_Secret_BeyondTheTide = { Id = "Quest_Secret_BeyondTheTide", LocKey = "quest.beyond_the_tide", Secret = true, Rewards = { SkillPoints = 3 } },
	Quest_Secret_EclipseRequiem = { Id = "Quest_Secret_EclipseRequiem", LocKey = "quest.eclipse_requiem", Secret = true, Rewards = { RemoveStatus = "Curse_Eclipse_Brand", SkillPoints = 3 } },
}

return Quests
