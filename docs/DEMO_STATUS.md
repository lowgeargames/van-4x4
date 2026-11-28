# DEMO_STATUS

Atualizado ao fim de cada etapa importante. Regras em `AGENTS.md`; escopo em `DEMO_PLAN.md`.

## Estado atual

- **Branch:** `release/demo-v0.1` · **base:** `76a1a3f` (merge de `feat/audio-foundation`, 28/11/2026). Nada commitado pelo agente.
- **Pacote:** WP-01 — casca de jogo e base técnica. **Código completo; aguardando testes manuais do responsável.**
- **Última atualização:** 28/11/2026, Claude (VM Linux, sem Godot).

### Etapas do WP-01

| Etapa | Descrição | Estado |
|---|---|---|
| A | Arquivos de contexto compartilhado | feita |
| B | Câmera/interpolação, queda do mundo, gamepad (separável) | implementada, aguardando teste |
| C | Menu principal | implementada, aguardando teste |
| D | Pausa, reinício, menu a partir dos resultados | implementada, aguardando teste |
| E | Preset de exportação, `.gitignore`, smoke test | escritos, não validados |
| F | Revisão estática e fechamento | feita (só estática) |

## Funcionalidades

**Implementadas e validadas:** nenhuma. Nada foi executado na Godot.

**Implementadas, aguardando teste manual:**
- T1 judder em alta taxa de atualização (interpolação de física + câmera lendo o transform interpolado).
- T2 inversão brusca de yaw da câmera em capotamentos.
- T5 recuperação ao cair do mundo (`y < -30`, reaproveita `reset_vehicle`).
- T6 controle Xbox (jogo e navegação de UI), sem alterar os controles existentes.
- Menu principal (Jogar, Controles, Créditos, Sair), cena inicial do projeto.
- Pausa (Esc/Start): Continuar, Reiniciar, Menu principal, Sair.
- Resultados: botões "JOGAR DE NOVO" e "MENU PRINCIPAL".

## Alterações do WP-01

- **Contexto:** `AGENTS.md`, `CLAUDE.md`, `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`.
- **Etapa B (revertível isoladamente):** `project.godot` (interpolação, eventos de gamepad, ação `pause`), `camera_follow.gd`, `van_controller.gd` (`fall_recovery_height`, `is_reset_pending()`), `stunt_monitor.gd`, `session_controller.gd` e `prop_impact_tracker.gd` (usam `is_reset_pending()`), `mud_zone.gd` (prints removidos), `nature_interactions.gd`, `van_surface_particles.gd`, `van_cinematic.gd` (interpolação desligada onde há movimento em `_process`/Tween), `antenna_mission_ui.gd` (dica X/E).
- **Etapa C:** `scenes/main_menu.tscn`, `scripts/main_menu.gd`, `scripts/arcade_ui.gd` (tema), `scripts/menu_backdrop.gd`; `run/main_scene` → menu.
- **Etapa D:** `scripts/pause_menu.gd`, nó `PauseMenu` em `game_session.tscn`, `session_results.gd/.tscn` (sinal `menu_requested`, botão Menu), `session_controller.gd` (`_return_to_menu`).
- **Etapa E:** `game/export_presets.cfg`, `.gitignore` (`/build/`, `*.exe`, `*.pck`…), `game/tests/smoke_test.gd`.
- Os `.uid` dos scripts novos são gerados pela Godot ao abrir o projeto; commitá-los junto.

## Testes executados

- **Estáticos (VM, sem Godot):** verificação própria de indentação por tabs, balanceamento de colchetes, referências `res://`, ids de `ext_resource` e hierarquia de nós nos 21 arquivos alterados/novos: sem achados. Isso **não** substitui o parser da Godot.
- Nenhum teste de execução.

## Testes manuais pendentes

Roteiro entregue no relatório final do WP-01 (menu, pausa, reinício, resultados, câmera a 144 Hz, capotamento, queda do mundo, gamepad, smoke test e exportação).

## Bugs conhecidos

- Seis arquivos de `tools/audio/` aparecem modificados só por fim de linha (CRLF no Windows); não commitar.
- Recuperação de queda volta ao spawn original, não à última posição segura, e sem aviso na tela.
- `export_presets.cfg` foi escrito à mão e não foi validado; se o editor reclamar, recriar o preset (procedimento no relatório).
- Créditos de áudio (inclui atribuição CC BY 3.0 do V8) entram no WP-02, quando o áudio for integrado.

## Decisões técnicas aprovadas

Ver `DEMO_PLAN.md` (lista de 10 decisões).

## Próxima tarefa

Responsável executa os testes manuais do WP-01 e reporta falhas. Só então o WP-01 é marcado como validado. Não iniciar o WP-02 sem pedido.

## Handoff

- Primeiro passo na Windows: abrir o projeto na Godot 4.7.x, deixar importar, conferir o painel de erros e rodar o smoke test.
- Se a câmera ou a recuperação de queda falharem, reverter só a Etapa B (lista acima).

## Validação manual — 28/11/2026

- Godot 4.7.2: projeto aberto e menu principal testado.
- Botões testados sem bugs identificados até o momento.
- Templates de exportação Windows x86_64 instalados.
- Preset Windows Desktop recriado pelo editor.
- Exportação seletiva falhou ao carregar main_menu.gd,
  apresentando aviso de UID inválido e File not found.
- Exportação de todos os recursos resolveu a falha de
  inicialização do executável.
- Primeira build Windows abriu corretamente.
- Saída: build/windows/Van4x4.exe e Van4x4.pck.
- Manter exportação completa temporariamente.
- Investigar dependências e exportação seletiva no WP-06.
- Refinar a identidade visual do menu no pacote de polimento.
- Smoke test e demais regressões não confirmadas permanecem
  pendentes de validação.
- Próximo pacote: WP-02 — Integração do motor V8.