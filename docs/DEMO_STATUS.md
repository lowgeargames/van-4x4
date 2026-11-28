# DEMO_STATUS

Atualizado ao fim de cada etapa importante. Regras em `AGENTS.md`; escopo em `DEMO_PLAN.md`.

## Estado atual

- **28/11/2026 · Codex no Windows.** WP-03B implementado em `feat/demo-world-redesign`, a partir de `0b44898`. F5 abre o menu e a sessão de quatro serviços. Para explorar a Serra da Represa, abrir `game/scenes/serra_exploration.tscn` e pressionar F6.
- **Situação da entrega:** fundação e testes técnicos concluídos. O aceite de dirigibilidade, legibilidade e escala cabe ao responsável. O WP-04 segue suspenso.
- [Handoff, testes do WP-03B e roteiro de playtest](#handoff-do-wp-03b)

## Pacotes

| Pacote | Estado |
|---|---|
| WP-01 casca de jogo | Menu e botões testados pelo responsável. Smoke de menu, sessão, pausa, reinício e retorno passou no WP-03B. Seguem os testes manuais de conforto, câmera, controle e exportação seletiva (WP-06). |
| WP-02 áudio | **Fundação implementada, reprodução confirmada, qualidade sonora pendente de refinamento.** |
| WP-03 mundo e serviços | Protótipo funcional. Playtest do responsável com 4/4 serviços, 106,1 s e 799 m. Smoke de regressão passou no WP-03B. |
| WP-03A / WP-03B | Investigação aprovada, estratégia B implementada. Mundo independente de 1 km², circuito de 2,615 km e quatro ramais. Aguarda aceite humano. |

## WP-02: o que existe

- `game_session.tscn`: `VanEngineAudio` filho de `VanPrototype`, barramento `Vehicle`, `engine_enabled = false` na cena.
- `SessionController` (`engine_audio_path`, vazio por padrão = sem motor): **vincula o motor à van em `_ready` com `set_vehicle()`** e, pelo setter de `state`, liga o motor só em COUNTDOWN e RUNNING. Caminho informado e nó ausente gera `push_error`. A referência `vehicle` serializada na cena foi removida: no teste real ela não foi resolvida (motivo não determinado) e o vínculo explícito é a única fonte.
- `default_bus_layout.tres`: Master, Vehicle, SFX, UI (sem efeitos). `GameplaySfx` ganhou `audio_bus = SFX` (ainda não usado).
- `scripts/audio_settings.gd`: volume geral e do veículo em `user://settings.cfg` (ausente ou inválido = 100%). Painel ÁUDIO no menu e na pausa.
- Créditos do menu: seção ÁUDIO · MOTOR V8 (Ford V8 CC BY 3.0 completo; Mustang 1985 e 1969 por cortesia).
- `van_engine_audio.gd` só teve a variável local `scale` renomeada para `interval_scale` (warning); `session_results.gd`: `offset` → `payment_offset`.
- Smoke test: barramentos, volumes, motor vinculado e no barramento `Vehicle`, presença, `EngineIdle` tocando, mudo/volume dos barramentos, câmera ativa, gancho de estado.

## WP-03 — implementação original, anterior ao playtest

- **Mundo** (`game_session.tscn`): `World` = `world_base` (terreno 220×220 m) + `ExtremeExtension` (x −250…−110, z −90…70; lago, lama, vegetação da margem) + `NatureInteractions` (`world_nature`) + `PhysicsProps` (`world/world_props.tscn`). `DistantRidges` usa `background_open_west.res`. A junção do terreno em x = −110 copia altura e tangente da borda (feito na autoria da extensão).
- **Vegetação interativa sem duplicatas:** `world_nature` era subconjunto exato de `mission_nature_interactions`. Em vez de usar as duas, `world_nature` recebeu apenas o que faltava para a extensão: 24 troncos/contatos (índices 66–89), 6 rochas e 6 grupos de cobertura; os vínculos usam `../ExtremeExtension/ShoreVegetation/…`, então **`world_nature` exige um irmão `ExtremeExtension`** (só a GameSession a usa). Total: 90 árvores e 35 rochas, todas em posições únicas. As cenas legadas (`mission_level`, `mission_nature_interactions`, `terrain_showcase`) não foram alteradas.
- **Props:** `world/world_props.tscn` reúne os 39 props do `mission_level` (8 na partida, 21 em `RoadBlock`, 6 em `HilltopProps`, 4 em `LakesideProps`) e substitui os 3 antigos, que duplicavam posições.
- **Serviços** (ordem fixa; todos usam `repair_antenna.gd`, o painel único e o `SessionController` já genérico): 1 Antena (−14, 24, 0) · 2 Bomba (70, 6.8, 10), movida de (38, 6.54, −1) para depois da barricada · 3 Gerador (−190, 25.87, −50), margem norte do lago · 4 Estação (−224, 26.36, 28), margem sul, depois da lama. `repair_generator.tscn` e `repair_station.tscn` herdam a bomba (malhas simples, mesmo estilo).
- **Recuperação:** quedas sem chão voltam ao **último serviço concluído** (`VanController.set_recovery_point`, chamado pelo `SessionController`); o R com chão sob a van continua reposicionando no lugar.
- **Warm-up:** `VisualWarmup` ganhou passes extras (lama, água, jato do lago) no mesmo emissor da van (`apply_surface_for_warmup`/`release_warmup_surface` em `van_surface_particles.gd`) e inclui o respingo do lago em `particle_paths`. Custo esperado: ~2 s a mais na tela "PREPARANDO TERRENO..." (**não medido**).
- **Análise do terreno (script fora do repositório, fórmulas de `tools/build_*.gd`):** altura reproduzida confere com as cenas (rota de 750,6 m; antena em 24,0; lago em 22,95). Vagas planas e livres (inclinação < 9° num raio de 2,5 m, sem tronco/rocha a < 3 m) existem a 2,8 m ou menos dos quatro serviços. Rotas: partida→antena 148 m em linha com subida de até 28°, ou 393 m com ≤ 14°; antena→bomba 85 m em linha; bomba→gerador exige subida de ~21–22° (entrada da extensão); gerador→estação 104 m por terra (≤ 11°) ou 93 m atravessando o lago (44 m na água, até 8 m/s).
- **Smoke test:** checa mundo (extensão, lago, lama, 90 árvores sem duplicatas, 39 props, 4 serviços) e percorre a sequência dos serviços (fora de ordem ignorado, sessão só termina no 4º). Executado no WP-03B.

## Resultados reais do reteste do WP-02 (responsável, Godot 4.7.2, Windows)

- Antes da correção: nenhum som do motor. Causa: referência `vehicle` da cena não resolvida (confirmada pelo aviso do controlador).
- Com o vínculo por código, o diagnóstico temporário confirmou: RUNNING sem pausa, `engine_enabled=true`, veículo ligado, presença 1.00, RPM/marcha/carga variando, `EngineIdle` e `EngineAccel` tocando streams válidos, câmera 3D ativa, barramentos Vehicle e Master sem mudo e recebendo sinal. O motor **reproduz áudio**.
- Os dois warnings `SHADOWED_VARIABLE_BASE_CLASS` desapareceram.
- **Qualidade sonora insatisfatória** segundo o responsável: o motor parece desconectado da condução. Sem recalibração neste pacote (ver backlog).
- Diagnóstico temporário (nó, script e `.uid`) removido. Depois dele, o vínculo foi consolidado no controlador; **essa versão final ainda não foi retestada** (só validação estática).

## Testes anteriores ao WP-03B

- **Responsável:** menu e botões (WP-01); laboratório de áudio no Mac sem erros (anterior); reteste manual do WP-02 acima.
- **Estáticos (VM):** indentação, colchetes, `res://`, `ext_resource`, hierarquia de nós e referências ao probe removido, em 11 arquivos: sem achados. Não substitui o parser da Godot.
- **Estáticos do WP-03 (VM):** `res://` dos 10 arquivos tocados, ids de sub/ext resources, vínculos de árvores (90) e instâncias dos MultiMeshes, unicidade de troncos, altura dos props sobre o terreno, vagas dos serviços: sem achados. Não substitui o parser da Godot.

## Testes manuais pendentes

- WP-01: conferir manualmente pausa, reinício, resultados e T1/T2/T5/T6.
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

## Encaminhamento anterior ao redesign

Responsável: testes pendentes do WP-01, WP-02 e WP-03. WP-04 sob pedido.

## Handoff anterior do WP-03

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

## Mudança de direção aprovada após o playtest do WP-03

- Preservar o cenário atual como protótipo funcional.
- Suspender temporariamente o WP-04.
- Iniciar WP-03A: investigação técnica da nova demo.
- Avaliar novo mapa, escala, direção artística e assets.
- Preservar os sistemas de gameplay existentes.
- Codex realizará a próxima investigação, somente leitura.
- Claude será utilizado posteriormente na implementação.

## Handoff do WP-03B

**28/11/2026 · Codex · Windows · Godot 4.7.2, Jolt, Compatibility.** A branch de redesign entrega a Serra da Represa para avaliação da fundação. O menu oficial continua levando ao protótipo. Na retomada, o estado do Git, os arquivos já escritos, a cena gerada e os logs temporários foram confrontados antes de completar a validação. Nenhuma operação de escrita no Git.

### Mundo entregue

Uma unidade equivale a um metro. O piso ocupa X/Z de −500 a +500. São 25 setores de 200 × 200 m, com grade de 2 m, totalizando 500.000 triângulos no solo em detalhe máximo. A colisão estática usa as faces dessa malha. Dois níveis visuais mais leves, de 4 e 8 m no interior, mantêm os vértices das bordas. O horizonte começa no perímetro físico. O recurso comprimido ocupa cerca de 10,1 MB e carrega pronto. Para expandir o mapa, a autoria deve estender a grade, os limites dos setores e o horizonte em conjunto.

A oficina ocupa o sudoeste. No oeste, a estrada entra na mata e sobe pelos cotovelos até o repetidor. A serra norte atinge cerca de 135 m na estrada, acima do espelho da represa na cota 35 m. A descida oriental leva ao pátio industrial. A estrada do vale liga a mata à captação na margem oeste. O vau passa pelo braço sul e pela margem enlameada a leste. O contorno volta ao circuito por terra. Cada instalação tem um pátio nominal de 34 × 26 m e uma placa de gabarito.

| Guia no recurso | Comprimento medido no piso | Largura nominal | Uso |
|---|---:|---:|---|
| Circuito | 2.615 m | 7,0 m | Volta fechada pela oficina, mata, serra e pátio |
| Vale | 379 m | 6,0 m | Ligação transversal até a captação |
| Vau | 328 m | 4,8 m | Travessia direta captação–pátio |
| Contorno | 193 m | 6,0 m | Ligação seca da captação ao circuito sul, que segue até o pátio |
| CortaSerra | 123 m | 4,2 m | Atalho pela crista, com ressalto de rocha |

Os cinco guias somam 3,64 km. Entre captação e pátio, o percurso seco completo mede 468 m, contra 328 m pelo vau. As cotas extremas do piso são 30,4 e 212,2 m.

Há 1.502 árvores adultas, das quais 86 usam o sistema existente de quebra. Há também 104 rochas sólidas, 732 samambaias e 572 tufos de grama. Os maciços estão distribuídos por 74 células ocupadas de 100 m. Os MultiMeshes compartilham as malhas e os materiais do projeto. A cobertura baixa perde visibilidade a distância e dispensa sombra. Colisão e interação concentram-se nos troncos selecionados e nas rochas. A van, HUD, câmera de seguimento, V8, partículas, recuperação e façanhas são componentes do jogo. A cena F6 apenas prepara a partida e vincula o motor.

### Correções e ensaios executados

- **Fundo do protótipo.** Confirmada na instância da GameSession a referência a `background_open_west.res`. A projeção dos triângulos do fundo antigo cobria os três pontos amostrados no lago, gerador e estação. A malha aplicada teve zero triângulos sobre esses pontos.
- **Warm-up do protótipo.** Entrega diferida dos sinais `finished` e seleção explícita da poeira no início. Primeira preparação e dois reinícios pelo menu de pausa concluíram os quatro passes na ordem poeira, lama, água e jato, em 13,31 s, 7,13 s e 7,15 s. Watchdogs originais ativos, sem timeout.
- **Regressão oficial.** Importação a partir de cópia sem cache, com nova execução após sincronizar o recurso final. Smoke do menu, sessão, sequência de quatro serviços, vínculo do V8, pausa, reinício e retorno ao menu passou com zero falhas. Verificados logs de importação e smoke sem erros de script, erros ou warnings. O smoke aguarda a liberação dos playbacks pelo mixer ao voltar ao menu. Forçar encerramento imediato por CLI com o V8 ativo em um ensaio preliminar produziu aviso de recursos em uso.
- **Terreno.** Teste do recurso distribuído passou com zero falhas. Comparou faces de renderização e colisão nos 25 setores, os 101 pontos de cada uma das 40 bordas internas, os limites do mapa, o fechamento e a inclinação do circuito. Um primeiro ensaio ao volante expôs uma rampa de quase 60° numa transição de pátio. Depois de corrigir as cotas e a concordância longitudinal, a maior inclinação medida no centro do circuito em amostras de 4 m foi 14,8°. O teste de regressão acusa inclinação acima de 20° nesse circuito.
- **Condução.** Ensaio headless em tempo real com entradas de acelerador e direção, física da van e Jolt. Volta de 3 min 18 s, com erro máximo de 2,15 m entre a origem da van e o centro do guia em 3D. Cada ramal foi percorrido em ensaio próprio. O vau levou 39,7 s, ativou água e lama, e o contorno permaneceu seco. Confirmados deslocamento fora da estrada, R após inversão, recuperação na oficina após queda e saída para o menu. Um ensaio acelerado com `--fixed-fps` emitiu aviso de limite de jobs do Jolt. O percurso final em tempo real terminou sem esse aviso.
- **Carregamento.** Cena nova carregada em 0,51 s até `scene_changed`. Do pedido de carga até concluir o preparo gráfico, 17,12 s na primeira entrada e 7,45 s ao recarregar. O V8 estava vinculado. A execução gráfica usou driver de áudio Dummy. A escuta do motor fica no roteiro humano.
- **Floresta.** Em execução gráfica, a van acelerou da estrada contra um tronco interativo. O sistema registrou a quebra de uma árvore pelo contato físico.

### Desempenho medido

RX 9070 XT, 1920 × 1080, OpenGL Compatibility, VSync desligado. Intervalos entre sinais `process_frame` em trechos de 1,6–2,0 s. As duas últimas colunas são medianas dos monitores do renderer e incluem o mundo visível. A contagem de primitivas por quadro pode incluir múltiplos passes. A máquina modesta ainda precisa de medição.

| Trecho | Quadros | P95 | P99 | Máximo | Chamadas de desenho | Primitivas |
|---|---:|---:|---:|---:|---:|---:|
| Estrada | 1.305 | 2,23 ms | 3,09 ms | 5,64 ms | 315 | 400.241 |
| Mata | 919 | 2,24 ms | 4,16 ms | 5,71 ms | 373 | 481.865 |
| Serra | 1.523 | 2,23 ms | 3,48 ms | 6,22 ms | 288 | 329.381 |

**Picos nas superfícies.** Duas passagens pela mesma entrada em cada cena, com preparação concluída. Máximo observado em milissegundos, classificado pelo estado da van no quadro. A lama reproduziu a pausa nos dois mundos. A causa ainda está em aberto.

| Cena e superfície | Primeira passagem | Segunda passagem |
|---|---:|---:|
| Protótipo · seca | 6,5 | 6,5 |
| Protótipo · lama | 389,9 | 419,4 |
| Protótipo · água | 397,6 | 428,5 |
| Serra · seca | 6,1 | 18,8 |
| Serra · lama | 304,1 | 391,1 |
| Serra · água | 5,3 | 5,3 |

### Capturas reais

Sete imagens da Godot em 1920 × 1080. As vistas de estrada, mata e serra usam a câmera de jogo. Nas duas vistas cartográficas, a câmera de inspeção mostra a mata a longa distância e a névoa fica desligada. A rede colorida é a projeção dos cinco guias do recurso.

[1. Mundo inteiro](wp03b/01-mundo.jpg) · [2. Rede e regiões](wp03b/02-rede.jpg) · [3. Estrada](wp03b/03-estrada.jpg) · [4. Floresta](wp03b/04-floresta.jpg) · [5. Serra](wp03b/05-serra.jpg) · [6. Represa](wp03b/06-represa.jpg) · [7. Escala da van](wp03b/07-escala.jpg)

### Execução e aceite manual

1. Na Godot 4.7.x, recarregar do disco a GameSession se estiver aberta. Usar F5 → Jogar, observar o fundo no lago, gerador e estação, atravessar a margem duas vezes e reiniciar pela pausa. Conferir som, contagem e mensagens de preparo.
2. Abrir `game/scenes/serra_exploration.tscn` e usar F6. Sair da oficina, dirigir pela mata até o repetidor e descer até o pátio. Conferir visão das próximas curvas, escala das árvores e espaço para inverter a marcha nos pátios.
3. Ir do pátio à captação pelo vau, voltar pelo contorno e pelo circuito. Repetir a travessia e anotar direção, superfície e duração percebida de eventuais travadas. Experimentar o atalho da serra, dirigir fora da trilha, atingir um tronco junto à estrada e recuperar a van com R.
4. Parar e abrir a cena novamente. Em hardware modesto, registrar resolução, P95/P99, maior pausa e tempo até a van responder. Decidir se escala, leitura da bifurcação e duração das viagens sustentam a demo.

**Autoria e arquivos da entrega.** A cena F6 consome o recurso pronto. Os comandos de execução, geração autorizada e testes estão no [plano, seção WP-03A / WP-03B](DEMO_PLAN.md#wp-03a--wp-03b--redesign-do-mundo--decisão-de-2811).

| Grupo | Arquivos |
|---|---|
| Protótipo e regressão, alterados | `game/scenes/game_session.tscn`, `game/scripts/visual_warmup.gd`, `game/tests/smoke_test.gd` |
| Cena e recurso novos | `game/scenes/serra_exploration.tscn`, `game/assets/environment/serra/serra_world.scn` |
| Scripts novos, cada um com seu `.gd.uid` | `game/scripts/serra_exploration.gd`, `game/tools/build_serra_world.gd`, `game/tools/serra_vegetation.gd`, `game/tests/serra_terrain_test.gd` |
| Documentação e imagens | `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`, sete JPGs em `docs/wp03b/` |

**Próxima decisão.** O responsável avalia a direção, os tempos de preparo e a travessia. Após aprovação e seleção dos modelos, a próxima tarefa recomendada ao Claude é compor primeiro o trajeto oficina–mata–serra e os marcos visuais das bifurcações. Usar os pátios medidos para encaixar as instalações e repetir o mesmo percurso e as medições antes de ampliar a densidade. Para a travada na lama, cabe uma investigação delimitada da transição de partículas, física e renderização com profiler. WP-04 continua aguardando autorização.
