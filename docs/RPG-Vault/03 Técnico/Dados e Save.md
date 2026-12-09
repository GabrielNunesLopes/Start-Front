# Dados e Save
#técnico

Use **ProfileStore** (sessão travada, evita duplicação de item).

```lua
-- Template de perfil (v1)
{
  Version = 1,
  Character = { Lineage = "", Vocation = "", Name = "", Appearance = {} },
  Level = 1, XP = 0, Gold = 0,
  Lives = 3, DaysAlive = 0, IsNovice = true,
  Inventory = {}, Equipped = {}, Bank = {},
  Proficiency = { Smithing = 0, Mining = 0, Woodcutting = 0, Weapon = {} },
  Quests = { Completed = {}, Active = {} },
  Floors = { Unlocked = 1 },
  Rerolls = 1, RedeemedCodes = {},
}
```
- **Version** no perfil → funções de migração quando o formato mudar
- Itens com ID único (GUID) para rastrear duplicação
