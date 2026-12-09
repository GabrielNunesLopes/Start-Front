# Sistemas Avançados (Únicos, Ousadia, Jobs, Combate técnico)
#design #combate #chefe

Implementado em `src/` (ver [[Arquitetura Roblox]]). Tudo é dirigido por dados em `src/shared/Config/`.

## Arquivos
| Config (shared) | Serviço (server) | Assunto |
|---|---|---|
| Characters.luau | StatService | Arquétipos (Archetype_Duelist = caçador ágil, sem armadura, 2 lâminas) |
| StatusEffects.luau | StatusService | Curse_Eclipse_Brand (bloqueia Head/Body, aggro baixo de fracos, +AGI/crítico) |
| Npcs.luau | CompanionService | Companion_Glimmer_Fox (suporte: buffs, portal de retorno, blink) |
| UniqueMonsters.luau | BossService + BossMechanics | 3 Monstros Únicos: fases, ataques, spawn, recompensas |
| Combat.luau / Techniques.luau | CombatService / ResourceService | Esquiva perfeita, parry, aéreo, pontos fracos, Ímpeto |
| HiddenStats.luau | ProgressionService | Ousadia (Stat_Daring), atributo oculto |
| Jobs.luau / SkillTree.luau | ProgressionService | Mercenário, Espadachim, Alquimista, Ferreiro Ancestral + árvore |

## Monstros Únicos
| Id | Tema | Fases | Mecânicas-chave | Spawn |
|---|---|---|---|---|
| Unique_Eclipse_Stalker | Fera de sombra noturna | 3 | Velocidade extrema, clones (só 1 real), investidas múltiplas, escurece a arena | Floresta da Névoa, 22h–4h, Ousadia ≥ 150 |
| Unique_Ashen_General | Guerreiro morto-vivo de armadura | 3 | Corrente do Veredito (aparar obrigatório), montaria com HP própria, Últimos Ritos (pilar ou parry) | Cemitério das Cinzas, Ousadia ≥ 300 |
| Unique_Tempest_Leviathan | Leviatã do mar e da tempestade | 3 | Submerso → aéreo, gravidade alterada/invertida, clima cíclico, zonas seguras | Alcance da Tempestade com tempestade, 2+ jogadores, Ousadia ≥ 500 |

## Combate técnico
- **Esquiva**: 0,25 s de i-frames; golpe nos primeiros 0,12 s = **esquiva perfeita** (+15 Ímpeto, câmera lenta, próximo golpe crítico garantido)
- **Parry**: janela de 0,2 s; F spam não renova a janela; ataques **ParryRequired** não podem ser esquivados (falhar = dano x2 + atordoado)
- **Aéreo**: técnica lançadora → alvo suspenso; golpes no ar escalam dano (até x1,35), limite de 8 golpes; Mergulho Meteoro finaliza (x1,8). Chefes só sobem com postura quebrada
- **Pontos fracos**: peça com nome da tabela `WeakPoints` ou atributo `WeakPoint`; somam +20% de chance de crítico e +0,5 no multiplicador crítico

## Ousadia (oculta)
- Sobe só ao vencer inimigos **acima do seu nível**: `1,5 × diferença^1,35` (teto 60/abate), x1,5 solo, x1,3 sem dano, retorno decrescente após 25 abates do mesmo mob por dia
- Efeitos: chance de encontros raros (até +150%), missões secretas em 100/250/400/700/1200, ramo secreto da árvore em 250/600
- Nunca é enviada ao cliente; o jogador só recebe frases de ambientação por faixa

## Montagem no Studio
- Part com tag `BossSpawn` + atributo `UniqueId`
- Modelos em `ReplicatedStorage.Assets.Bosses` / `Assets.Companions` (sem modelo = placeholder)
- Pilares do General: tag `AshenPillar`; plataformas do Leviatã: tag `LeviathanSkyPlatform`
- NPC de job: tag `JobMaster` + atributo `NpcId`
- Teste: no Studio, digite `/boss Unique_Ashen_General` no chat
