# Backlog de Tarefas
#roadmap

## Próximas (ordem sugerida)
- [ ] Setup no PC de casa + primeiro teste no Studio ([[Setup do PC de Casa]])
- [ ] Importar os 9 modelos de `assets/models/` e colocar em `ReplicatedStorage/Assets`
- [ ] HUD: HP, Ímpeto (4 cargas), Saturação, banner "Em perigo", barra de chefe (fase/postura/montaria)
- [ ] Números de dano flutuantes (crítico/ponto fraco em cores diferentes), usando `CombatController.Listeners`
- [ ] Tela da árvore de habilidades usando `ProgressionController.Tree`
- [ ] Party (até 4) + reviver + vidas
- [ ] QuestService: missões de NPC, recompensas, missões secretas (já destravadas pela Ousadia)
- [ ] Coleta + forja ([[Economia e Crafting]])
- [ ] Cidade inicial e área do andar 1 ([[Tutorial - Cenário no Roblox Studio]])
- [ ] Labirinto modular + sala do Golem com porta que tranca

## Precisa de arte (você)
- [ ] Animações: 4 golpes M1, pesado, parry, esquiva, técnicas
- [ ] Refinar os modelos base (`assets/models/*.blend`), adicionar rig e animação aos mobs
- [ ] Folhagem/pedras estilizadas ([[Tutorial - Folhagem e Pedras no Blender]])
- [ ] Roupas/acessórios dos arquétipos ([[Tutorial - Roupas de Avatar no Blender]])

## Feito
- [x] `default.project.json` do Rojo · DataService · configs · ResourceService (Ímpeto)
- [x] CombatService (hitbox no servidor, parry, esquiva, aéreo, pontos fracos)
- [x] InputController (M1, pesado, F, Q, 1–4, E/H)
- [x] MobService + bestiário do andar 1 · BossService + 4 chefes · CompanionService · DebugService
