# DEMO_STATUS

Atualizado ao fim de cada etapa importante. Regras em `AGENTS.md`; escopo em `DEMO_PLAN.md`.

## Estado atual

- **Branch:** `release/demo-v0.1` (WP-01 e WP-02 commitados; WP-03 com alterações ainda não commitadas).
- **Última atualização:** 28/11/2026, Claude (VM Linux, sem Godot).
- **Próximo pacote:** WP-04, **só sob pedido do responsável**. WP-03 aguarda teste manual no Windows.

## Pacotes

| Pacote | Estado |
|---|---|
| WP-01 casca de jogo | Menu e botões testados pelo responsável, sem bugs. **Pendentes:** pausa/reinício/resultados, T1 (judder), T2 (yaw), T5 (queda), T6 (gamepad) e smoke test. Exportação funciona com `export_filter="all_resources"` (preset recriado à mão); a seletiva falhou (UID inválido, `main_menu.gd` ausente) e fica para o WP-06. |
| WP-02 áudio | **Fundação implementada, reprodução confirmada, qualidade sonora pendente de refinamento.** |
| WP-03 mundo e serviços | **Implementado e revisado estaticamente; nada executado na Godot.** Mundo completo e 4 serviços na `game_session.tscn`. Aguarda o roteiro manual (abaixo). |

## WP-02: o que existe

- `game_session.tscn`: `VanEngineAudio` filho de `VanPrototype`, barramento `Vehicle`, `engine_enabled = false` na cena.
- `SessionController` (`engine_audio_path`, vazio por padrão = sem motor): **vincula o motor à van em `_ready` com `set_vehicle()`** e, pelo setter de `state`, liga o motor só em COUNTDOWN e RUNNING. Caminho informado e nó ausente gera `push_error`. A referência `vehicle` serializada na cena foi removida: no teste real ela não foi resolvida (motivo não determinado) e o vínculo explícito é a única fonte.
- `default_bus_layout.tres`: Master, Vehicle, SFX, UI (sem efeitos). `GameplaySfx` ganhou `audio_bus = SFX` (ainda não usado).
- `scripts/audio_settings.gd`: volume geral e do veículo em `user://settings.cfg` (ausente ou inválido = 100%). Painel ÁUDIO no menu e na pausa.
- Créditos do menu: seção ÁUDIO · MOTOR V8 (Ford V8 CC BY 3.0 completo; Mustang 1985 e 1969 por cortesia).
- `van_engine_audio.gd` só teve a variável local `scale` renomeada para `interval_scale` (warning); `session_results.gd`: `offset` → `payment_offset`.
- Smoke test: barramentos, volumes, motor vinculado e no barramento `Vehicle`, presença, `EngineIdle` tocando, mudo/volume dos barramentos, câmera ativa, gancho de estado.

## WP-03: o que existe (só validação estática; nenhuma execução)

- **Mundo** (`game_session.tscn`): `World` = `world_base` (terreno 220×220 m) + `ExtremeExtension` (x −250…−110, z −90…70; lago, lama, vegetação da margem) + `NatureInteractions` (`world_nature`) + `PhysicsProps` (`world/world_props.tscn`). `DistantRidges` usa `background_open_west.res`. A junção do terreno em x = −110 copia altura e tangente da borda (feito na autoria da extensão).
- **Vegetação interativa sem duplicatas:** `world_nature` era subconjunto exato de `mission_nature_interactions`. Em vez de usar as duas, `world_nature` recebeu apenas o que faltava para a extensão: 24 troncos/contatos (índices 66–89), 6 rochas e 6 grupos de cobertura; os vínculos usam `../ExtremeExtension/ShoreVegetation/…`, então **`world_nature` exige um irmão `ExtremeExtension`** (só a GameSession a usa). Total: 90 árvores e 35 rochas, todas em posições únicas. As cenas legadas (`mission_level`, `mission_nature_interactions`, `terrain_showcase`) não foram alteradas.
- **Props:** `world/world_props.tscn` reúne os 39 props do `mission_level` (8 na partida, 21 em `RoadBlock`, 6 em `HilltopProps`, 4 em `LakesideProps`) e substitui os 3 antigos, que duplicavam posições.
- **Serviços** (ordem fixa; todos usam `repair_antenna.gd`, o painel único e o `SessionController` já genérico): 1 Antena (−14, 24, 0) · 2 Bomba (70, 6.8, 10), movida de (38, 6.54, −1) para depois da barricada · 3 Gerador (−190, 25.87, −50), margem norte do lago · 4 Estação (−224, 26.36, 28), margem sul, depois da lama. `repair_generator.tscn` e `repair_station.tscn` herdam a bomba (malhas simples, mesmo estilo).
- **Recuperação:** quedas sem chão voltam ao **último serviço concluído** (`VanController.set_recovery_point`, chamado pelo `SessionController`); o R com chão sob a van continua reposicionando no lugar.
- **Warm-up:** `VisualWarmup` ganhou passes extras (lama, água, jato do lago) no mesmo emissor da van (`apply_surface_for_warmup`/`release_warmup_surface` em `van_surface_particles.gd`) e inclui o respingo do lago em `particle_paths`. Custo esperado: ~2 s a mais na tela "PREPARANDO TERRENO..." (**não medido**).
- **Análise do terreno (script fora do repositório, fórmulas de `tools/build_*.gd`):** altura reproduzida confere com as cenas (rota de 750,6 m; antena em 24,0; lago em 22,95). Vagas planas e livres (inclinação < 9° num raio de 2,5 m, sem tronco/rocha a < 3 m) existem a 2,8 m ou menos dos quatro serviços. Rotas: partida→antena 148 m em linha com subida de até 28°, ou 393 m com ≤ 14°; antena→bomba 85 m em linha; bomba→gerador exige subida de ~21–22° (entrada da extensão); gerador→estação 104 m por terra (≤ 11°) ou 93 m atravessando o lago (44 m na água, até 8 m/s).
- **Smoke test:** checa mundo (extensão, lago, lama, 90 árvores sem duplicatas, 39 props, 4 serviços) e percorre a sequência dos serviços (fora de ordem ignorado, sessão só termina no 4º). Não foi executado.

## Resultados reais do reteste do WP-02 (responsável, Godot 4.7.2, Windows)

- Antes da correção: nenhum som do motor. Causa: referência `vehicle` da cena não resolvida (confirmada pelo aviso do controlador).
- Com o vínculo por código, o diagnóstico temporário confirmou: RUNNING sem pausa, `engine_enabled=true`, veículo ligado, presença 1.00, RPM/marcha/carga variando, `EngineIdle` e `EngineAccel` tocando streams válidos, câmera 3D ativa, barramentos Vehicle e Master sem mudo e recebendo sinal. O motor **reproduz áudio**.
- Os dois warnings `SHADOWED_VARIABLE_BASE_CLASS` desapareceram.
- **Qualidade sonora insatisfatória** segundo o responsável: o motor parece desconectado da condução. Sem recalibração neste pacote (ver backlog).
- Diagnóstico temporário (nó, script e `.uid`) removido. Depois dele, o vínculo foi consolidado no controlador; **essa versão final ainda não foi retestada** (só validação estática).

## Testes executados

- **Responsável:** menu e botões (WP-01); laboratório de áudio no Mac sem erros (anterior); reteste manual do WP-02 acima.
- **Estáticos (VM):** indentação, colchetes, `res://`, `ext_resource`, hierarquia de nós e referências ao probe removido, em 11 arquivos: sem achados. Não substitui o parser da Godot.
- **Estáticos do WP-03 (VM):** `res://` dos 10 arquivos tocados, ids de sub/ext resources, vínculos de árvores (90) e instâncias dos MultiMeshes, unicidade de troncos, altura dos props sobre o terreno, vagas dos serviços: sem achados. Não substitui o parser da Godot.
- Smoke test: **não executado**.

## Testes manuais pendentes

- WP-01: pausa, reinício, resultados, T1/T2/T5/T6, smoke test.
- WP-02: confirmar que o vínculo final no controlador funciona (som volta sem aviso); silêncio na pausa; fade nos resultados; reinício sem som duplicado; silêncio no menu; sliders de volume e persistência; Créditos; jogo exportado.

- WP-03 (roteiro na entrega): abrir a GameSession; percurso completo dos 4 serviços; subida da entrada da extensão (declives de até ~33° em 4 m, **não confirmado que a van sobe**); lago e lama; árvores e caixas; recuperação por R e por queda; reinício; resultados com 4/4; tempo da tela de preparo; FPS.

## Bugs e pendências conhecidos

- Seis arquivos de `tools/audio/` aparecem modificados só por fim de linha; não commitar.
- **Procedência do idle:** o repositório só tem o MP3 do Pixabay de "Ford Mustang Engine (1985)" (lmbubec). O WAV CC0 do Freesound não está disponível; trocar exige o responsável baixá-lo e regenerar `v8_idle_loop.wav` (ver `game/audio/CREDITS.md`). Pendente.
- Texto "textura gerada por IA (imagegen)" nos Créditos vem do README do terreno; confirmar.
- Export "todos os recursos" inclui `audio/demo/`, WAVs sintéticos antigos e `tests/`; limpar no WP-06. Conferir `default_bus_layout.tres` na exportação seletiva.
- Recuperação sem chão volta ao último serviço concluído (ou à partida), sem aviso.
- `docs/tdd` ainda descreve a extensão como sem composição no mundo final; atualizar depois do teste.
- Terreno e vegetação não foram regenerados (nenhum `tools/build_*.gd` executado). Se o teste pedir ajuste de relevo, será preciso rodar a ferramenta com autorização.
- `scripts/luciano.gd` é um "Hello World" avulso, fora de qualquer cena.

## Backlog de polimento (pós loop principal; não iniciar antes)

Decisão aprovada: **primeiro o jogo completo, depois o polimento audiovisual.**

- **Sound design integrado:** calibrar motor V8, transmissão e espacialização; pneus e superfícies; patinação, deslizamento e derrapagem; suspensão, chassi, pedras e cascalho; impactos, pousos e capotamentos; árvores, água e lama; vento, natureza e atmosfera; manutenções e interfaces; mixagem e equilíbrio entre camadas.
- **Menu:** funciona, mas tem aparência genérica; precisa de direção de arte própria, baseada em referências de jogos reais.
- **Eventos que alimentarão os efeitos (WP-05):** `NatureInteractions.tree_broken`, `StuntMonitor.stunt_landed`, `PropImpactTracker.prop_hit` (uma vez por prop), `RepairAntenna.repair_completed`, `pressed` dos botões. `GameplaySfx` já usa o barramento `SFX`; sem gravações aprovadas não toca.

## Próxima tarefa

Responsável: testes pendentes do WP-01, WP-02 e WP-03. WP-04 sob pedido.

## Handoff

- Abrir o projeto na Godot 4.7.x, conferir o painel de erros e rodar o smoke test.
- Ao mexer no som, os parâmetros do `van_engine_audio.gd` estão no relatório do WP-02; nada exige alterar a física.
- Arquivos do WP-02: `game/default_bus_layout.tres`, `scripts/{audio_settings,arcade_ui,main_menu,pause_menu,session_controller,session_results}.gd`, `scenes/game_session.tscn`, `audio/{van_engine_audio,gameplay_sfx}.gd`, `audio/{README,CREDITS}.md`, `tests/smoke_test.gd`.
- Arquivos do WP-03: `scenes/{game_session,world/world_nature}.tscn` (alterados); `scenes/{repair_generator,repair_station,world/world_props}.tscn` (novos); `scripts/{van_controller,session_controller,visual_warmup,van_surface_particles}.gd`; `tests/smoke_test.gd`.

## Playtest WP-03 — 28/11/2026

- Sessão completa concluída: 4/4 serviços.
- Tempo registrado: 106,1 segundos.
- Distância percorrida: 799 metros.
- 180 FPS observados na tela de resultados.
- Warning em visual_warmup.gd:249:
  emissor SurfaceParticles/RearRight não concluiu
  dentro do tempo limite.
- Montanhas de fundo sobrepondo a região jogável
  do lago, gerador e estação.
- Experiência de gameplay considerada insatisfatória.
- Escala e proporções do cenário insatisfatórias.
- Equipamentos de manutenção com aparência provisória.
- Identidade visual do mundo precisa ser repensada.

## Mudança de direção

- Preservar o cenário atual como protótipo funcional.
- Suspender temporariamente o WP-04.
- Iniciar WP-03A: investigação técnica da nova demo.
- Avaliar novo mapa, escala, direção artística e assets.
- Preservar os sistemas de gameplay existentes.
- Codex realizará a próxima investigação, somente leitura.
- Claude será utilizado posteriormente na implementação.