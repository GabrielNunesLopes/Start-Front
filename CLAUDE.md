# Projeto Vértice: instruções para o Claude

RPG de ação estilo VRMMO no Roblox (Rojo + Luau). O vault Obsidian em `docs/RPG-Vault/` é a fonte de verdade do design. Leia a nota relevante antes de mudar um sistema.

## Regras do projeto
- **Originalidade (obrigatório):** mecânicas e gênero podem ser inspirados em VRMMOs (SAO, Shangri-La Frontier, Link Start). Nomes, personagens, monstros, visual, lore e mapas precisam ser **nossos**. Nunca recriar personagens ou monstros de obras existentes, nem renomeados. Ver `docs/RPG-Vault/02 Design - Nosso Jogo/Originalidade e IP.md`.
- **Servidor manda, cliente pede:** dano, HP, Ímpeto, drops, inventário e saves só no servidor. O cliente envia intenção + `workspace:GetServerTimeNow()`.
- **Dados em `src/shared/Config/`:** conteúdo novo (mob, chefe, item, técnica, nó de árvore) é dado, não código. Texto visível usa `LocKey` + `src/shared/Localization/pt_BR.luau`.
- **Ousadia (`data.Hidden.Daring`) nunca vai ao cliente** como número.
- Serviços se acessam via `Registry.Get("Nome")` (evita require circular). Serviço novo: criar em `src/server/Services/` e adicionar à lista `ORDER` em `src/server/init.server.luau`.
- Remotes por domínio via `Shared.Util.Net` (`Net.OnServer(nome, limitePorSegundo, handler)`).
- `--!strict` em todo arquivo Luau; formatar com StyLua; `selene src` sem erros.

## Comandos
- `rojo serve`: sincroniza com o Studio (plugin Rojo)
- `wally install`: baixa ProfileStore para `Packages/` (rodar antes do `rojo serve`)
- `selene src` · `stylua src`
- Modelos: `blender --background --python tools/blender/build_models.py -- assets/models`
- Cenário: `blender --background --python tools/blender/build_environment.py -- assets/environment`
- Arte: siga `docs/RPG-Vault/06 Arte e Pipeline/` (estudos dos tutoriais)

## Testar no Studio
Comandos de chat (DebugService): `/mob <Id> [n]`, `/boss <Id>`, `/killall`, `/daring <n>`, `/level <n>`, `/points <n>`, `/heal`, `/status <Id>`, `/companion`, `/hitbox`, `/time <h>`, `/weather <Nome>`.
