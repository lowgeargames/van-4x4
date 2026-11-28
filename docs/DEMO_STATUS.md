# DEMO_STATUS

Atualizado ao fim de cada etapa importante. Regras em `AGENTS.md`; escopo em `DEMO_PLAN.md`.

## Estado atual

- **Branch:** `release/demo-v0.1` (WP-01 commitado e publicado; WP-02 com alterações ainda não commitadas).
- **Última atualização:** 28/11/2026, Claude (VM Linux, sem Godot).
- **Próximo pacote:** WP-03 (mundo e mais chamados), **só sob pedido do responsável**.

## Pacotes

| Pacote | Estado |
|---|---|
| WP-01 casca de jogo | Menu e botões testados pelo responsável, sem bugs. **Pendentes:** pausa/reinício/resultados, T1 (judder), T2 (yaw), T5 (queda), T6 (gamepad) e smoke test. Exportação funciona com `export_filter="all_resources"` (preset recriado à mão); a seletiva falhou (UID inválido, `main_menu.gd` ausente) e fica para o WP-06. |
| WP-02 áudio | **Fundação implementada, reprodução confirmada, qualidade sonora pendente de refinamento.** |

## WP-02: o que existe

- `game_session.tscn`: `VanEngineAudio` filho de `VanPrototype`, barramento `Vehicle`, `engine_enabled = false` na cena.
- `SessionController` (`engine_audio_path`, vazio por padrão = sem motor): **vincula o motor à van em `_ready` com `set_vehicle()`** e, pelo setter de `state`, liga o motor só em COUNTDOWN e RUNNING. Caminho informado e nó ausente gera `push_error`. A referência `vehicle` serializada na cena foi removida: no teste real ela não foi resolvida (motivo não determinado) e o vínculo explícito é a única fonte.
- `default_bus_layout.tres`: Master, Vehicle, SFX, UI (sem efeitos). `GameplaySfx` ganhou `audio_bus = SFX` (ainda não usado).
- `scripts/audio_settings.gd`: volume geral e do veículo em `user://settings.cfg` (ausente ou inválido = 100%). Painel ÁUDIO no menu e na pausa.
- Créditos do menu: seção ÁUDIO · MOTOR V8 (Ford V8 CC BY 3.0 completo; Mustang 1985 e 1969 por cortesia).
- `van_engine_audio.gd` só teve a variável local `scale` renomeada para `interval_scale` (warning); `session_results.gd`: `offset` → `payment_offset`.
- Smoke test: barramentos, volumes, motor vinculado e no barramento `Vehicle`, presença, `EngineIdle` tocando, mudo/volume dos barramentos, câmera ativa, gancho de estado.

## Resultados reais do reteste do WP-02 (responsável, Godot 4.7.2, Windows)

- Antes da correção: nenhum som do motor. Causa: referência `vehicle` da cena não resolvida (confirmada pelo aviso do controlador).
- Com o vínculo por código, o diagnóstico temporário confirmou: RUNNING sem pausa, `engine_enabled=true`, veículo ligado, presença 1.00, RPM/marcha/carga variando, `EngineIdle` e `EngineAccel` tocando streams válidos, câmera 3D ativa, barramentos Vehicle e Master sem mudo e recebendo sinal. O motor **reproduz áudio**.
- Os dois warnings `SHADOWED_VARIABLE_BASE_CLASS` desapareceram.
- **Qualidade sonora insatisfatória** segundo o responsável: o motor parece desconectado da condução. Sem recalibração neste pacote (ver backlog).
- Diagnóstico temporário (nó, script e `.uid`) removido. Depois dele, o vínculo foi consolidado no controlador; **essa versão final ainda não foi retestada** (só validação estática).

## Testes executados

- **Responsável:** menu e botões (WP-01); laboratório de áudio no Mac sem erros (anterior); reteste manual do WP-02 acima.
- **Estáticos (VM):** indentação, colchetes, `res://`, `ext_resource`, hierarquia de nós e referências ao probe removido, em 11 arquivos: sem achados. Não substitui o parser da Godot.
- Smoke test: **não executado**.

## Testes manuais pendentes

- WP-01: pausa, reinício, resultados, T1/T2/T5/T6, smoke test.
- WP-02: confirmar que o vínculo final no controlador funciona (som volta sem aviso); silêncio na pausa; fade nos resultados; reinício sem som duplicado; silêncio no menu; sliders de volume e persistência; Créditos; jogo exportado.

## Bugs e pendências conhecidos

- Seis arquivos de `tools/audio/` aparecem modificados só por fim de linha; não commitar.
- **Procedência do idle:** o repositório só tem o MP3 do Pixabay de "Ford Mustang Engine (1985)" (lmbubec). O WAV CC0 do Freesound não está disponível; trocar exige o responsável baixá-lo e regenerar `v8_idle_loop.wav` (ver `game/audio/CREDITS.md`). Pendente.
- Texto "textura gerada por IA (imagegen)" nos Créditos vem do README do terreno; confirmar.
- Export "todos os recursos" inclui `audio/demo/`, WAVs sintéticos antigos e `tests/`; limpar no WP-06. Conferir `default_bus_layout.tres` na exportação seletiva.
- Recuperação de queda volta ao spawn original, sem aviso.

## Backlog de polimento (pós loop principal; não iniciar antes)

Decisão aprovada: **primeiro o jogo completo, depois o polimento audiovisual.**

- **Sound design integrado:** calibrar motor V8, transmissão e espacialização; pneus e superfícies; patinação, deslizamento e derrapagem; suspensão, chassi, pedras e cascalho; impactos, pousos e capotamentos; árvores, água e lama; vento, natureza e atmosfera; manutenções e interfaces; mixagem e equilíbrio entre camadas.
- **Menu:** funciona, mas tem aparência genérica; precisa de direção de arte própria, baseada em referências de jogos reais.
- **Eventos que alimentarão os efeitos (WP-05):** `NatureInteractions.tree_broken`, `StuntMonitor.stunt_landed`, `PropImpactTracker.prop_hit` (uma vez por prop), `RepairAntenna.repair_completed`, `pressed` dos botões. `GameplaySfx` já usa o barramento `SFX`; sem gravações aprovadas não toca.

## Próxima tarefa

Responsável: testes pendentes do WP-01 e do WP-02. WP-03 sob pedido.

## Handoff

- Abrir o projeto na Godot 4.7.x, conferir o painel de erros e rodar o smoke test.
- Ao mexer no som, os parâmetros do `van_engine_audio.gd` estão no relatório do WP-02; nada exige alterar a física.
- Arquivos do WP-02: `game/default_bus_layout.tres`, `scripts/{audio_settings,arcade_ui,main_menu,pause_menu,session_controller,session_results}.gd`, `scenes/game_session.tscn`, `audio/{van_engine_audio,gameplay_sfx}.gd`, `audio/{README,CREDITS}.md`, `tests/smoke_test.gd`.
