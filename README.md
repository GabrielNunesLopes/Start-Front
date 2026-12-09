# Start-Front · Projeto Vértice

RPG de ação **VRMMO** original para Roblox: torre de andares, combate de habilidade (esquiva perfeita, parry, combos aéreos, pontos fracos), Monstros Únicos raros, profissões e um atributo oculto (Ousadia) que revela segredos para quem desafia inimigos mais fortes.

| Pasta | Conteúdo |
|---|---|
| `src/shared/Config/` | Todos os dados: personagens, mobs, chefes únicos, itens, técnicas, jobs, árvore, Ousadia |
| `src/server/Services/` | Data, Stat, Status, Resource, Equipment, Progression, Combat, Mob, Boss (+Mechanics), Companion, Debug |
| `src/client/Controllers/` | Input, Combat, Boss (telegraphs/arena), Progression, Debug |
| `assets/models/` | Modelos `.fbx` (importar no Studio) + `.blend` (editar) + prévias `.png` |
| `tools/blender/` | Script que gera os modelos no Blender |
| `docs/RPG-Vault/` | **Vault do Obsidian** (design, técnico, roadmap, estudos dos vídeos) |

## Começar no PC de casa
Passo a passo completo: [`docs/RPG-Vault/00 Início/Setup do PC de Casa.md`](docs/RPG-Vault/00%20Início/Setup%20do%20PC%20de%20Casa.md)

```bash
git clone https://github.com/GabrielNunesLopes/Start-Front.git
cd Start-Front
aftman install
wally install
rojo serve
```
No Studio: plugin Rojo → **Connect** → Play → digite `/mob Mob_DrumBoar` no chat.
