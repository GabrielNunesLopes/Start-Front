# Bestiário: Andar 1
#design #mobs

Config: `src/shared/Config/Mobs.luau` · Modelos: `assets/models/` · IA: `MobService`

| Id | Nome | Nv | Comportamento | Ensina | Ponto fraco | Drop |
|---|---|---|---|---|---|---|
| Mob_BramblePup | Filhote de Espinheiro | 1 | Passivo | M1 e combo | — | Fibra de espinho |
| Mob_PebbleSerpent | Serpente-Seixo | 3 | Agressivo | **Esquiva** (bote em linha) | Head | Escama de seixo, Musgo brilhante |
| Mob_DrumBoar | Javali-Tambor | 5 | Agressivo | **Parry**: a investida aparada atordoa o javali por 3,5 s | DrumBelly, Head | Couro de tambor, Presa |
| Mob_KnifeFirefly | Vagalume-Faca | 4 | Enxame (4–6) | Técnicas de área, companheiro | Lantern | Pó de lanterna |
| Mob_SporeCap | Cogumelo-Esporo | 4 | Parado, explode | Prioridade de alvo | Cap | Pó de esporo |
| Mob_HollowAntlerStag | Cervo de Galhos Ocos | 12 | **Raro**, foge | Perseguição; +25 de Ousadia | Antlers | Chifre oco |
| Mob_MossRoot | Raiz do Golem | 8 | Parado | Coordenação no Guardião | — | — |

## Guardião: Golem de Musgo (`Guardian_MossGolem`)
| Fase | HP | Mecânica |
|---|---|---|
| 1 | 100% | Pisão em cone (esquivar) · Golpe de braço (dá parry) |
| 2 | 66% | Invoca 3 Cogumelos-Esporo: matar antes de explodirem · Terremoto |
| 3 | 33% | **Enraizar**: fica invulnerável e regenera. O grupo tem 20 s para quebrar 4 raízes. Sucesso = atordoado 8 s; falha = cura 15% |

Recompensa: abre o **Andar 2** para quem participou + título de primeira vitória.

## Testar no Studio
`/mob Mob_DrumBoar 3` · `/boss Guardian_MossGolem` · `/hitbox` · `/daring 500` (veja [[Setup do PC de Casa]])
