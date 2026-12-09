# Setup do PC de Casa (Windows)
#técnico #setup

## 1. Instalar (uma vez)
| Programa | Para quê | Onde |
|---|---|---|
| **Git** | baixar/enviar o projeto | git-scm.com (opções padrão) |
| **GitHub Desktop** *(opcional)* | Git com botões | desktop.github.com |
| **Roblox Studio** | o jogo | create.roblox.com |
| **VS Code** | editar o código Luau | code.visualstudio.com, depois aceite as extensões recomendadas ao abrir a pasta |
| **Aftman** | instala rojo, selene, stylua e wally nas versões do `aftman.toml` | github.com/LPGhatguy/aftman (baixe o `.exe`, rode `aftman self-install`) |
| **Obsidian** | abrir este vault | obsidian.md |
| **Blender 5.3.1** | modelos (já está nos seus Downloads: `blender-5.3.1-windows-x64.msi`) | |

## 2. Baixar o projeto
```bash
git clone https://github.com/GabrielNunesLopes/Start-Front.git
cd Start-Front
aftman install
wally install
rojo plugin install
```
`wally install` cria a pasta `Packages/` com o ProfileStore. Ela não vai para o Git.

## 3. Rodar
1. `rojo serve` no terminal, dentro da pasta.
2. Studio → abra um place → aba **Plugins** → **Rojo** → **Connect**.
3. Studio → Game Settings → Security → ligue **Enable Studio Access to API Services** (para salvar dados).
4. **Play** e teste no chat: `/mob Mob_DrumBoar 3`, `/boss Guardian_MossGolem`, `/hitbox`.

## 4. Abrir o vault
Obsidian → **Open folder as vault** → `Start-Front/docs/RPG-Vault`.

## 5. Importar os modelos
1. Studio → **Avatar** → **Import 3D** → `assets/models/<Nome>.fbx`.
2. No Model importado: deixe a peça `HumanoidRootPart` com Transparency 1 e adicione um **Humanoid**.
3. Coloque em `ReplicatedStorage/Assets/Mobs` (mobs), `Assets/Bosses` (chefes e Golem) ou `Assets/Companions` (raposa).
4. Sem o modelo, o jogo usa um bloco colorido no lugar, então dá para testar antes.

## 6. Montar o andar no Studio (tags)
Tags pelo painel **Properties → Tags** (ou Tag Editor):
| Tag | Onde | Atributos |
|---|---|---|
| `MobSpawner` | Part invisível no chão | `MobId`, `MaxAlive`, `Radius`, `RespawnTime` |
| `BossSpawn` | Part no centro da arena | `UniqueId` |
| `JobMaster` | Model do NPC | `NpcId` |
| `AshenPillar` | pilares da arena do General | |
| `LeviathanSkyPlatform` | plataformas do Leviatã | |
| `PortalAnchor_Town` | ponto de retorno do portal | |

## 7. Rotina diária
```bash
git pull
```
… trabalhar …
```bash
git add .
git commit -m "o que mudou"
git push
```
Regra do [[Fluxo com Claude e Codex]]: **commit antes de cada pedido grande à IA**.

## 8. Gerar/editar modelos pelo script
```bash
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python tools\blender\build_models.py -- assets\models
```
Ou abra o `.blend` em `assets/models/` e edite à mão.
