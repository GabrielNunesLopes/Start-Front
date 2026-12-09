# Tutorial: Roupas de personagem sobre o boneco do Roblox (Blender)
#arte #blender #personagem #estudo

> Estudo do vídeo de referência 3 (≈55 min, em inglês). O exemplo do vídeo é um personagem de anime existente. **Para nós vale só a técnica**: nossos arquétipos têm roupas próprias ([[Originalidade e IP]], [[Elenco e Lore]]).
> Estilo do vídeo: unidades de "tower defense" (corpo de blocos do Roblox + roupa em camadas por cima, com dobras exageradas).

## 1. Referências
- Junte imagens de **frente e lado** e várias **variações de dobra** do tecido (manga, calça, faixa).
- Decida o nível de estilização antes: dobras **afiadas** (mais anime) ou **arredondadas**.

## 2. Base
- Use o **rig de blocos do Roblox** como manequim (o autor modela em cima de um rig aberto).
- Modele **um braço e uma perna** só, com modificador **Mirror** (e **Subdivision** para prever o resultado). Desligue a Subdivision enquanto edita para ver a malha de verdade.
- **X-ray** (`Alt+Z`) ligado para alinhar a roupa ao corpo.

## 3. Comandos que o vídeo usa o tempo todo
| Atalho | O que faz |
|---|---|
| `Ctrl+R` | loop cut (adiciona anel de arestas) |
| `G G` | edge slide (desliza o anel sem deformar) |
| `Alt+E` → *Extrude Faces Along Normals* | engrossar/estufar faces (gola, punho, faixa) |
| `Ctrl+B` | bevel pequeno nas quinas |
| `Shift+E` | crease (quina dura mesmo com Subdivision) |
| *Mark Sharp* | quina "chapada" no shading |
| `F3` → *Bridge Edge Loops* | une dois anéis (ex.: perna → sandália) |
| `X` → *Faces* | apagar faces internas que ninguém vê (**otimização**) |

## 4. Peça por peça
- **Manga:** selecione o anel do braço → escale para fora = manga larga; mais um anel = **braçadeira**; faces do punho estufadas.
- **Gola:** anéis moldados em volta da cabeça; abra a frente se for aberta. Zíper e costuras **vão na textura**, não na malha.
- **Calça larga:** escale os anéis do meio, adicione loops e **deslize** para criar **dobras**; cheque sempre a **vista lateral** para não ficar chata; dobras de cima descendo.
- **Sandália/pé:** *bridge edge loops* da perna até a sola, bevel e *mark sharp* na sola; **meia e tiras na textura**.
- **Corda/faixa trançada:** modele **um segmento** retorcido (6 lados já basta para otimizar) → **Array** → **Curve** (siga uma curva) → aplique → *Merge by Distance*. Mexer a curva muda o caminho da corda.

## 5. Acabamento
- Textura com **gradientes e sombras suaves pintadas** (mesmo método de pintura do [[Tutorial - Folhagem e Pedras no Blender]]).
- Linhas pretas de contorno nas dobras dão o visual "anime".
- Exporte FBX e importe como acessório/roupa em camadas no Studio.

## Como usar no Projeto Vértice
| Arquétipo | Roupa (original) | Peças-chave do tutorial |
|---|---|---|
| **Duelista** | sem armadura: túnica curta, calça larga com faixas nas canelas, lenço longo, bainhas cruzadas nas costas | calça com dobras, faixa trançada (Array+Curve), lenço com loops |
| **Vanguarda** | casaco longo sobre cota leve, ombreira única | manga larga + braçadeira, gola alta |
| **Arcanista** | manto com capuz, mangas largas que cobrem as mãos, cinto de frascos | manga larga, gola, corda com curva |
- A **Marca do Eclipse** bloqueia elmo e peitoral → o Duelista amaldiçoado precisa ficar bonito **só com a roupa base**.
→ [[Pipeline de Arte]]
