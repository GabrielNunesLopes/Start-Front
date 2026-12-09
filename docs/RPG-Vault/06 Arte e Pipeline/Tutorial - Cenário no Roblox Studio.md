# Tutorial: Cenário estilizado no Roblox Studio
#arte #studio #mapa #estudo

> Estudo do vídeo de referência 2 (≈35 min, em inglês, dividido em capítulos). Vídeo original fica só no seu PC.
> Resultado do vídeo: vale com rio, falésias de pedra, trilha de terra, cercas, árvores e plantas, num visual estilizado e vivo.

## 0. Antes de começar
- **Referências:** separe referências de **forma** (o formato do lugar) e de **estilo** (cores, traço). Um bom moodboard comunica a ideia mais rápido que qualquer texto.
- **Kit de assets:** o vídeo usa um pack estilizado (Sketchfab) para pedras, árvores e plantas. **No nosso caso, os assets são os próprios**, feitos pelo [[Tutorial - Folhagem e Pedras no Blender]].
- **Studio:** File → Studio Settings → Rendering → *Editor Quality Level* no máximo (21), para ver o que o jogador vai ver. Lighting → `Technology = Future`.
- **Plugin "Part to Terrain"** (Toolbox): converte Parts em Terrain do material escolhido. É a base do método.

## 1. Ferramentas de Terrain (Terrain Editor)
| Ferramenta | Uso |
|---|---|
| Select + Transform | selecionar região e mudar tamanho |
| **Sculpt** | puxa/empurra os vértices do terreno |
| **Smooth** | suaviza a transição entre superfícies |
| **Flatten** | nivela: *top*, *bottom* ou ambos (corta acima e preenche abaixo da altura do pincel) |
| **Paint** | troca o material (grama, areia, terra, pedra) |
| Orientação do pincel | segue a rotação da seleção |

## 2. Blockout (forma geral)
1. Monte o terreno com **Parts** (modular, como subdividir uma malha) e converta com Part to Terrain. Não funciona em **Unions**.
2. **Não existe linha reta na natureza:** curve tudo.
3. Faça **camadas**: o espaço jogável + um "mundo lá fora" de fundo (morros) para o lugar parecer maior.
4. Escale tudo pensando no jogador: **vai ter espaço para andar e lutar?** (para nós: espaço para esquiva e telegraphs dos chefes!)
5. Pense na lógica do lugar: *de onde vem a água?*
6. Deixe **margem de trabalho** (penhascos recuados) para detalhar depois.

## 3. Materiais do terreno
- Areia nas **partes rasas** do rio, grama nas áreas planas, pedra nos penhascos.
- **"Normalização":** quebre tudo que ficou reto ou repetido (bordas, linhas de areia onduladas, pequenas lombadas).
- **Trilhas:** pinte com *Paint* e crie **galhos** que saem do caminho principal (poucos).
- Materiais customizados: dá para importar texturas PBR próprias para o terreno (MaterialService).

## 4. Pedras (o capítulo mais longo)
- Escale as pedras **para cima**: menos peças grandes funcionam melhor que muitas pequenas.
- **Camadas realistas:** um bloco grande e detalhes menores ao redor.
- **Nunca repita:** cada pedra tem 4 faces diferentes; gire e reescale cada cópia.
- **Gradiente:** pedras maiores perto do penhasco, menores conforme se afastam.
- Pedras dentro d'água como "formações modulares" + **partículas de respingo** (ajustar `Size` em NumberSequence).
- Terreno de grama **por cima** das pedras dá a ilusão de grama cobrindo o topo.

## 5. Cor e atmosfera
- Use um **gerador de paleta** para conferir se as cores conversam.
- **Skybox** muda todo o clima da cena.
- **Atmosphere:** em cena com muita grama, **não** use cor verde na atmosfera; ajuste `Density` sem exagero.
- Não sature demais. Ex.: areia clara demais = abaixe o brilho do material.

## 6. Props e vegetação
- **Cercas e detalhes** ao longo da trilha, sem encher; crie "pontos de interesse" (um cantinho bonito).
- **Árvores:** agrupe em conjuntos, varie escala e rotação; **arbustos ao redor de pedras pequenas**; árvores no fundo para o mundo continuar.
- **Paralaxe:** coisas perto passam rápido e as longe devagar, então ponha detalhe no primeiro plano.
- Plantas pequenas espalhadas deixam mais vivo que só a grama do Roblox, mas cuidado com a **otimização** (muitas peças).

## Como usar no Projeto Vértice
- **Floresta da Névoa (Andar 1):** usar este fluxo para a área externa: vale com rio, trilha até o labirinto, spawners de mobs nas clareiras.
- **Arenas de chefe:** blockout plano e circular com raio = `ArenaRadius` da config (Golem: 55 studs); pilares/pedras viram cobertura (`AshenPillar` no General).
- **Spawners:** clareiras com espaço para 3–6 mobs (`MobSpawner`, `Radius` 25), longe da trilha principal para o novato escolher lutar.
- Ver também: [[Design de Chefes]] (labirinto modular 16×16) · [[Pipeline de Arte]]
