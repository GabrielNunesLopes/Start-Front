# Pipeline de Arte
#arte #pipeline

Do zero até o asset funcionando no jogo. Cada etapa tem um tutorial estudado.

| Etapa | Ferramenta | Referência |
|---|---|---|
| 1. Referências e moodboard | Pinterest/PureRef | [[Tutorial - Cenário no Roblox Studio]] (passo "Finding references") |
| 2. Modelo base (blockout) | Blender ou `tools/blender/build_models.py` | `assets/models/*.blend` |
| 3. Forma final estilizada | Blender | [[Tutorial - Folhagem e Pedras no Blender]] (pedras), [[Tutorial - Roupas de Avatar no Blender]] (personagens) |
| 4. Textura pintada | Photopea + Texture Paint do Blender | [[Tutorial - Folhagem e Pedras no Blender]] |
| 5. Transparência sem contorno preto | Pixelfix | idem |
| 6. Export | FBX + textura na mesma pasta | idem |
| 7. Import | Roblox Studio → Import 3D | [[Setup do PC de Casa]] (passo 5) |
| 8. Montagem do cenário | Terrain Tools + kit de props | [[Tutorial - Cenário no Roblox Studio]] |
| 9. Iluminação | Lighting + ColorCorrection + PointLights | [[Tutorial - Folhagem e Pedras no Blender]] |

## Regras do projeto para arte
- **Low-poly:** mobs até ~3 mil triângulos; chefes até ~10 mil; props até ~1 mil.
- **Nomes de peças importam:** `HumanoidRootPart` e peças de **ponto fraco** com o mesmo nome da config (`Head`, `Core`, `DrumBelly`…). O código procura por esses nomes.
- **Escala:** 1 unidade do Blender = 1 stud.
- **Paleta por andar:** Andar 1 = verdes de floresta + sombra azulada + luz amarela.
- **Originalidade:** silhueta e visual próprios ([[Originalidade e IP]]).

## Lista de assets do Andar 1
- [x] Modelos base: 7 mobs + Golem + Raposa (`assets/models/`)
- [ ] Texturas pintadas nos modelos base
- [ ] Rig + animações dos mobs (andar, atacar, morrer)
- [x] Árvore, arbusto e 3 pedras com o método do vídeo 1 (`assets/environment/`, gerador `tools/blender/build_environment.py`)
- [ ] Mais variações de árvore/pedra, cerca (3 tábuas), caixote
- [ ] Refazer os monstros com formas orgânicas (Skin + Subdivision) e cor pintada
- [ ] Kit modular do labirinto (peças 16×16)
- [ ] Roupas dos 3 arquétipos (Duelista, Vanguarda, Arcanista)
