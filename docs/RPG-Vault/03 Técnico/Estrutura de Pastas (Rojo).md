# Estrutura de Pastas (Rojo)
#técnico

```
projeto-vertice/
├─ default.project.json
├─ src/
│  ├─ server/            → ServerScriptService
│  │  ├─ init.server.luau
│  │  └─ Services/ (DataService.luau, CombatService.luau, ...)
│  ├─ client/            → StarterPlayerScripts
│  │  ├─ init.client.luau
│  │  ├─ Controllers/ (InputController, CombatController, UIController)
│  │  └─ UI/
│  └─ shared/            → ReplicatedStorage.Shared
│     ├─ Config/ (Weapons.luau, Recipes.luau, Mobs.luau, Lineages.luau)
│     └─ Util/
├─ assets/ (modelos .rbxm exportados do Studio)
└─ docs/ (este vault pode morar aqui)
```

## Setup
1. Instalar **Aftman** ou **Rokit** → `rojo`, `selene`, `stylua`
2. `rojo serve` + plugin do Rojo no Studio
3. Git + GitHub desde o primeiro dia
