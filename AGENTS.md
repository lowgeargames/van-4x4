# AGENTS.md — regras compartilhadas (Claude, Codex e demais agentes)

Fonte única das regras do repositório. `CLAUDE.md` apenas aponta para este arquivo e registra particularidades do ambiente do Claude. Não duplique regras em outros lugares.

## 1. O projeto

**Van 4x4** — jogo 3D de direção off-road arcade, low-poly, da equipe Low Gear Games (UFPel, Jogos Digitais). Desenvolvimento individual.

- Godot 4.7.x (família 4.7; o patch do executável não é fixado), GDScript, Jolt Physics, renderizador **Compatibility** (OpenGL).
- Projeto Godot em `game/`. Documentação em `docs/` (GDD e TDD em HTML). Ferramentas de áudio em `tools/audio/`.
- Branch oficial: `release/demo-v0.1` (gameplay de `feat/game-flow` + áudio de `feat/audio-foundation`).
- Meta: **Demo v0.1 em 02/12/2026** (marco intermediário); entrega final em 09/12/2026.
- Pilares: direção divertida e responsiva, game feel, identidade low-poly, desempenho (60 FPS em máquina modesta, 144+ onde der), código compreensível, escopo de projeto individual.

## 2. Ordem de leitura ao iniciar uma sessão

1. Este arquivo.
2. `docs/DEMO_STATUS.md` — estado atual, bloco **Handoff** e próxima tarefa.
3. O pacote (WP) em andamento em `docs/DEMO_PLAN.md`.
4. Só então os arquivos de código relevantes ao pacote.

Não leia o GDD/TDD inteiros (HTML de ~200 KB) nem os PDFs de `output/`. Consulte seções pontuais quando precisar de uma intenção de design. GDD/TDD só são atualizados no WP-06.

## 3. Regras de Git (valem para todos os agentes)

- O responsável faz commits, pushes e merges manualmente pelo GitHub Desktop.
- Agentes usam Git **somente para leitura**: `git --no-optional-locks status|diff|log|show`. Nunca `commit`, `push`, `merge`, `checkout`, `switch`, `reset`, `stash`, `clean`, `rebase`.
- Nunca descarte nem reescreva alterações que o responsável já tenha feito.
- Seis arquivos de `tools/audio/` aparecem como modificados por diferença de fim de linha (CRLF no Windows, LF no índice). Ignore-os; não normalize fins de linha em massa nem gere diffs artificiais.
- Arquivos novos em `game/` usam LF (`game/.gitattributes`).

## 4. Regras de engenharia

- Preserve a arquitetura existente e os parâmetros aprovados da van (física, suspensão, turbo, façanhas). Não reescreva sistema funcional sem problema demonstrado.
- Sem dependências externas, sem plugins, sem frameworks de teste, sem abstrações prematuras. Evite "AI slop": cada linha precisa ter propósito.
- GDScript: indentação com **tabs**, tipagem explícita, comentários curtos em português explicando o porquê, `@export var x_path: NodePath` para ligar nós, sinais locais, `process_physics_priority` para ordenar a física (controlador da sessão 200, rastreador de props 150, monitor de façanhas 100). Nomes de arquivo em `snake_case`.
- Cenas oficiais da demo: `scenes/main_menu.tscn` (cena principal) e `scenes/game_session.tscn` (base da demo). Um único controlador de sessão: `scripts/session_controller.gd`.
- **Legado a preservar** (não editar sem necessidade e não exportar): `driving_test`, `mission_level`, `session_trial`, `terrain_showcase`, `van_cinematic`, `main.tscn`, `service_sequence.gd`, `audio/demo/`, `game/tools/*.gd` (geradores que gravam arquivos), `valley_scenery`, `mission_route_nature`.
- Não rode geradores de `game/tools/`, importações da Godot nem nada que escreva no projeto sem autorização explícita do responsável.
- Não modifique assets binários sem necessidade.

### Edição de cenas (`.tscn`) e `project.godot`

O editor Godot costuma estar aberto no Windows e pode sobrescrever o que o agente escrever.

- Prefira montar UI e ligações por script; mantenha cada `.tscn` novo ou editado pequeno.
- Ao editar um `.tscn` existente, altere só o necessário (novo `ext_resource`, novo nó, propriedade). Não reserialize a cena inteira.
- Peça ao responsável para fechar a cena (ou recarregar do disco) depois de edições de agente.
- `project.godot`: edite só as chaves necessárias; mantenha o formato do editor.

## 5. Validação — o que cada agente pode afirmar

- Implementado ≠ testado ≠ divertido. Nunca declare "corrigido" um problema visual, de física ou de áudio sem teste real; registre como **implementado, aguardando teste manual**.
- Claude Code e Codex, quando locais, podem executar a Godot com autorização do responsável para a tarefa (detalhes do Claude em `CLAUDE.md`). Num ambiente sem Godot, a validação é só estática.
- Smoke test (Windows, PowerShell, na raiz do repositório):
  `godot --headless --path game --script res://tests/smoke_test.gd 2>&1 | Tee-Object smoke.log`
  Código de saída 0 **não basta**: confira também o log por `ERROR`, `SCRIPT ERROR` e `WARNING`. O teste não substitui a validação manual (headless não renderiza, não valida warm-up gráfico nem sensação de jogo).
- Anote em `docs/DEMO_STATUS.md` apenas testes realmente executados, com data e quem executou.

## 6. Definição de pronto de um WP

1. Todos os itens do pacote implementados ou explicitamente adiados (com motivo).
2. Revisão estática feita (referências, caminhos, sinais, tipos, `get_node` e `@onready`).
3. Testes automatizados disponíveis rodados (ou listados como pendentes).
4. Roteiro de teste manual entregue ao responsável.
5. `docs/DEMO_STATUS.md` atualizado.
6. O WP só vira **validado** depois que o responsável executa o roteiro manual.

## 7. Protocolo de handoff (cota próxima do limite ou sessão interrompida)

Ao notar que a cota está acabando:

1. Não inicie etapa nova. Termine ou reverta a edição em curso; nunca deixe `.tscn`, `project.godot` ou script pela metade.
2. Atualize o bloco **Handoff** de `docs/DEMO_STATUS.md`: o que está parcial, como verificar e o próximo passo concreto, mais a lista de arquivos tocados na sessão.
3. Avise o responsável para fazer um commit de checkpoint no GitHub Desktop (ex.: `wip(WP-01): ...`).

Ao assumir uma sessão: leia as seções do item 2, rode `git --no-optional-locks status` e compare com a lista do handoff. Se a sessão anterior morreu sem handoff, reconstrua o estado pelo diff **antes** de editar qualquer coisa. Não repita auditorias.
