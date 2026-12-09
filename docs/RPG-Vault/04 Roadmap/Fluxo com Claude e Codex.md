# Fluxo com Claude + Codex
#roadmap #ia

## Divisão de trabalho
| Ferramenta | Melhor para |
|---|---|
| **Claude (conta A)** | Arquitetura, sistemas complexos (combate, boss, save), revisão de código |
| **Claude (conta B)** | Conteúdo: configs de itens, missões, lore, UI; segunda opinião |
| **Codex** | Tarefas repetitivas, testes, bugs pequenos, refatoração em paralelo |
| **Você** | Studio (mapas, modelos, animações), playtest, decisões de design |

## Regras
1. **Commit antes de cada pedido grande** à IA
2. Um pedido = **uma tarefa pequena** do [[Backlog de Tarefas]]
3. Sempre passe o contexto: link da nota de design + arquivos relevantes
4. Peça testes ou um modo de debug junto com o código
5. Quando bater o limite de uma conta, troque de conta ou de ferramenta e siga o backlog

## Modelo de prompt
```
Contexto: jogo Roblox, Rojo, Luau estrito. Leia 02 Design/Sistema de Combate.md.
Tarefa: implementar ResourceService (Ímpeto) no servidor conforme a nota.
Restrições: validação no servidor, atributos para replicar, sem dependências novas.
Entrega: arquivo(s) + como testar no Studio.
```
