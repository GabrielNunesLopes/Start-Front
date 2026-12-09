# Sistema de Combate
#design #combate

## Ações
| Input | Ação |
|---|---|
| M1 | Combo leve de 4 golpes (o 4º é finalizador) |
| M1 segurado | Golpe pesado (quebra guarda) |
| F | Bloquear; apertar no timing certo = **parry** (janela ~0,2 s) |
| Q | Esquiva com i-frames (~0,25 s); *esquiva perfeita* se um ataque passar dentro da janela |
| 1–4 | Técnicas (custam Ímpeto) |

## Ímpeto (nosso recurso, inspirado no SP)
- Máx **100**, em **4 cargas** de 25
- Técnica: **25** · Encadear técnica diferente: **15** · Cancelar recuperação com esquiva: **20**
- Ganho: leve +2 · finalizador +4 · pesado +6 · técnica bem executada +12 · parry +15 · esquiva perfeita +15 · quebrar guarda +20
- Decaimento: piso de 30; acima disso, −3/s após 12 s sem ganho

## Postura
Inimigos têm **postura**; golpes pesados e parries enchem a barra, e ao quebrar o inimigo fica atordoado e leva dano extra.

## Cura
- **Tônico**: cura ao longo do tempo, +20 de **Saturação**; em 100 = atordoado 5 s
- **Cristal**: cura instantânea, 1 por vez em combate
- Saturação drena ~3/min e zera ao morrer

## Regras de servidor
- Hitbox calculada **no servidor** (o cliente só manda "quero atacar")
- Janelas de parry e esquiva validadas com timestamp e margem de ping
→ [[Anti-Exploit]]
