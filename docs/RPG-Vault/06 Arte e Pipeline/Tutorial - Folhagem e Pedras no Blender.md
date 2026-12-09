# Tutorial: Folhagem e Pedras estilizadas (Blender → Roblox)
#arte #blender #estudo

> Estudo do vídeo de referência 1 (≈19 min, em inglês). Vídeo original fica só no seu PC (não vai pro Git).
> Ferramentas: **Blender**, **Photopea** (editor de imagem grátis no navegador), **Pixelfix**, **Roblox Studio**.

## 1. Folhagem (arbustos e copas de árvore)
### Textura da folha (Photopea)
1. Novo documento quadrado (ex.: 1024×1024) com **fundo transparente**.
2. Desenhe várias folhas (ovais ou outro formato) espalhadas, todas apontando para o mesmo lado.
3. Deixe as folhas **brancas**: `Ctrl+U` → Lightness no máximo. Branco permite tingir a cor depois no Roblox.
4. *(Opcional)* folhas "fofas": Filtro → Desfoque → **Desfoque gaussiano**. O meio-termo ficou melhor no vídeo.
5. Exporte PNG.

### Forma do arbusto (Blender)
1. Material novo → Base Color → **Image Texture** → escolha a textura da folha (ligue o Alpha).
2. Use **planos** e espalhe/gire até formar o volume do arbusto. Olhe de **todos os lados** para não ter buraco.
3. **Truque das normais (sombra bonita):**
   - Adicione uma **esfera** no meio do arbusto.
   - No arbusto: modificador **Data Transfer** → Source = esfera → marque **Face Corner Data → Custom Normals**.
   - Resultado: as folhas recebem luz como se fossem uma esfera, em vez de cada plano brilhar diferente. Mover a esfera muda o desenho das sombras.
4. Overlay → **Face Orientation**: tudo deve ficar **azul**. Vermelho = selecione → `Alt+N` → **Flip**.
5. Esconda a esfera e exporte **FBX**.

### No Roblox Studio
1. **Import 3D** → o arbusto.
2. No MeshPart: adicione **SurfaceAppearance** → `ColorMap` = textura da folha; ligue **DoubleSided** no MeshPart.
3. **Contorno preto nas bordas transparentes:** arraste o PNG em cima do **Pixelfix.exe**, espere "press any key", reenvie a textura. Vale para **qualquer** textura com transparência. Se o Studio não oferecer reenviar, salve o jogo primeiro.
4. **Cor:** como a folha é branca, mude a cor no `Color` da SurfaceAppearance.
5. **Variante de árvore sem voltar ao Blender:** selecione todas as SurfaceAppearances e troque só o `ColorMap`.
6. Tirar o "brilho" plástico: o vídeo aplica um mapa (asset copiado por ID) que deixa o visual chapado, como desenho.

### Iluminação estilo anime (Lighting)
- `Ambient` e `OutdoorAmbient` → **azul escuro** (sombra azulada, como o céu).
- `ColorShift_Top` → **amarelo** (luz de sol); depois abaixe a intensidade se exagerar.
- Ajuste `EnvironmentDiffuseScale`/`EnvironmentSpecularScale` para **mais sombra**.
- **ColorCorrection**: valores pequenos (~0,05) em cada campo; mais saturação dá ar de anime; compense o brilho se subir a exposição.
- **Segredo do vídeo:** um **PointLight** dentro da copa, com cor puxada para **azul** e `Range` pequeno, "pinta" a sombra das folhas e tira o aspecto apagado.

## 2. Pedras estilizadas
### Forma: dois métodos
- **Manual:** cubo → selecione arestas → `Ctrl+B` (bevel) + mover/extrudar faces até virar pedra.
- **Procedural:** cubo → **Subdivision Surface** (viewport 4) → **Displace** com textura **Voronoi** (size ≈ 1) → aplique ambos → **Decimate** (abaixe o *Ratio* até manter a forma com poucas faces) → em Edit Mode, selecione grupos de vértices de cada face e una **no centro** para **achatar as faces** (look facetado) → *Shade Smooth*/*Auto Smooth*.

### Textura
1. No Photopea: cor base da pedra + manchas de cores próximas espalhadas (variação).
2. Blender: Image Texture na Base Color → em Edit Mode `U` → **Smart UV Project**.
3. Aba **Texture Paint**: sombreamento **Flat**, desligue especular, ligue **Cavity** (mostra as quinas).
4. Pinte **bordas mais claras** em algumas quinas (não todas) e **grama no topo** com cor de grama.
5. ⚠️ **Salve a imagem** (Image → Save): o Blender **não salva textura pintada** junto do `.blend`.
6. Export **FBX** com a textura **na mesma pasta** → Import 3D no Studio já traz a textura.

### O mesmo processo serve para
Cercas de madeira (3 variações de tábua), caixotes, qualquer prop: **modelar → textura base → UV → pintar detalhes por cima**.

## Como usar no Projeto Vértice
- **Andar 1 (Floresta da Névoa):** arbustos/copas com esse método + iluminação azul/amarela = identidade visual do andar.
- **Nossos modelos (`assets/models/`):** hoje só têm cor sólida. Aplicar a etapa de **textura pintada** (bordas claras, musgo no topo) em Serpente-Seixo, Golem de Musgo e Raiz do Golem.
- Textura com transparência (VFX de corte, folhas, partículas): **sempre** passar no Pixelfix.
→ Próximo: [[Tutorial - Cenário no Roblox Studio]] · Visão geral: [[Pipeline de Arte]]
