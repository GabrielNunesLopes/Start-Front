# Arquitetura Roblox
#técnico

## Princípio: servidor manda, cliente pede
- **Server** (`ServerScriptService`): dano, HP, Ímpeto, inventário, drops, crafting, saves
- **Client** (`StarterPlayerScripts`): input, animações, VFX, UI, câmera, previsão visual
- **Shared** (`ReplicatedStorage`): configs (dados de armas, receitas, mobs), tipos, utilitários

## Serviços (módulos de servidor)
| Serviço | Responsabilidade |
|---|---|
| DataService | Carregar e salvar perfil (ProfileStore) |
| CombatService | Hitboxes, dano, parry/esquiva, postura, estado "em perigo" |
| ResourceService | HP, Ímpeto, Saturação, regen e decaimento |
| InventoryService | Itens, equipamento, banco |
| CraftingService | Receitas, chance, proficiência |
| GatheringService | Nós de recurso (rochas, árvores), respawn |
| QuestService | Missões e flags de desbloqueio |
| MobService | Spawn e IA de mobs (máquina de estados) |
| BossService | Fases, ataques, arena |
| PartyService | Grupo, reviver |

## Comunicação
- Use **RemoteEvents** nomeados por domínio (`Combat.RequestAttack`, `Craft.RequestCraft`)
- Uma biblioteca de rede (ex.: um wrapper simples próprio) facilita validação e rate limit
- **Atributos** (`SetAttribute`) para estado simples replicado (HP, Ímpeto) → a UI escuta
