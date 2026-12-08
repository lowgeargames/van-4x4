# DEMO_STATUS

Atualizado ao fim de cada etapa importante. Regras em `AGENTS.md`; escopo em `DEMO_PLAN.md`.

## Estado atual

- **28/11/2026 · Codex no Windows.** WP-03B implementado em `feat/demo-world-redesign`, a partir de `0b44898`. F5 abre o menu e a sessão de quatro serviços. Para explorar a Serra da Represa, abrir `game/scenes/serra_exploration.tscn` e pressionar F6.
- **Situação da entrega:** fundação e testes técnicos concluídos. O aceite de dirigibilidade, legibilidade e escala cabe ao responsável. O WP-04 segue suspenso.
- **28/11/2026 · WP-03C (fundação artística) implementado sem Godot, publicado e testado pelo responsável.** Escala aprovada; playtest apontou luz estourada, grama fluorescente, manchas nas montanhas, câmera entrando no relevo, árvores atravessáveis, oficina com cara de miniatura e warning de UID. [Handoff do WP-03C](#handoff-do-wp-03c)
- **28/11/2026 · Claude Code local (Windows) · WP-03C.1 implementado e testado com a Godot 4.7.2.** O playtest do responsável aprovou a evolução artística como fundação e a escala de 1 km², e apontou travadas na troca de superfície, queda fora do mapa, câmera alta nas subidas, uma vala artificial, manchas nas montanhas, letreiro desalinhado, áreas vazias e gabaritos visíveis. [Handoff do WP-03C.1](#handoff-do-wp-03c1)
- **29/11/2026 · WP-03C.2 implementado e testado com a Godot 4.7.2. Aguarda reteste manual.** Alterações dos dois pacotes ainda sem commit. F5 abre o menu com a Serra e o protótipo. [Handoff do WP-03C.2](#handoff-do-wp-03c2)
- **29/11/2026 · Responsável:** WP-03C.1 e WP-03C.2 commitados e publicados. No playtest, as travadas recorrentes nas trocas de partículas estavam resolvidas; evolução visual e técnica aprovada para continuar, com polimentos pendentes.
- **29/11/2026 · WP-03D implementado e testado com a Godot 4.7.2. Aguarda playtest; sem commit.** Captação, repetidor e pátio industrial nos locais reservados. [Handoff do WP-03D](#handoff-do-wp-03d)
- **29/11/2026 · WP-03D commitado pelo responsável** (`9d21a5e`).
- **29/11/2026 · Claude Code local · WP-03E (Plantão da Serra) implementado e testado com a Godot 4.7.2. Aguarda playtest humano; sem commit.** F5 → `Plantão da Serra`. [Handoff do WP-03E](#handoff-do-wp-03e)
- **30/11/2026 · Claude Code local · WP-04A (dirigibilidade arcade) implementado e testado com a Godot 4.7.2, sobre o WP-03E ainda sem commit. Aguarda playtest humano.** Estacionamento em rampa, velocidade sem teto artificial, árvores que não zeram o embalo. [Handoff do WP-04A](#handoff-do-wp-04a)
- **30/11/2026 · Responsável:** WP-03E e WP-04A commitados.
- **30/11/2026 · Claude Code local · Redesign visual da van LG-01 implementado e conferido por capturas na Godot 4.7.2. Aguarda aprovação artística; sem commit.** [Handoff](#handoff-do-redesign-da-van)
- **30/11/2026 · Responsável:** redesign da van aprovado.
- **30/11/2026 · Claude Code local · WP-04B (game feel e efeitos) implementado e testado com a Godot 4.7.2.** [Handoff do WP-04B](#handoff-do-wp-04b)
- **30/11/2026 · Responsável:** WP-04B aprovado e commitado (`6d68a69`).
- **30/11/2026 · Claude Code local · WP-04C (câmera, façanhas e combos) implementado e testado por automação com a Godot 4.7.2.** [Handoff do WP-04C](#handoff-do-wp-04c)
- **30/11/2026 · Responsável:** WP-04C commitado (`7fe45cc`).
- **30/11/2026 · Claude Code local · WP-05 (redesign do áudio) implementado e conferido tecnicamente na Godot 4.7.2.** [Handoff do WP-05](#handoff-do-wp-05)
- **30/11/2026 · Responsável:** playtest do WP-05; experiência sonora geral aprovada (motor, turbo, condução e superfícies, saltos e impactos, destruição, ambiente). Pediu ajustes na interface.
- **30/11/2026 · Claude Code local · WP-05.1 (interface) implementado e testado; aguarda escuta e decisão de licença; sem commit.** [Handoff do WP-05.1](#handoff-do-wp-051)
- **30/11/2026 · Responsável:** playtest do WP-05 e do WP-05.1 aprovado; os dois commitados (`203bd28`). A pendência de licença do Pixabay continua aberta.
- **30/11/2026 · Claude Code local · WP-06 (redesign da interface) implementado, testado por automação e conferido por capturas na Godot 4.7.2. Aguarda playtest e aprovação artística; sem commit.** [Handoff do WP-06](#handoff-do-wp-06)
- **30/11/2026 · Responsável:** WP-06 aprovado no playtest e commitado (`cb31154`).
- **30/11/2026 · Claude Code local · WP-06.1 (ruído da oficina, apresentação da van e exibição) implementado e testado na Godot 4.7.2 e numa exportação Windows. Aguarda playtest e escuta; sem commit.** [Handoff do WP-06.1](#handoff-do-wp-061)
- **01/12/2026 · Responsável:** WP-06.1 aprovado e commitado (`e84c198`).
- **01/12/2026 · Claude Code local · WP-07 (missão com cabo de reboque e pressurização, e telemetria de playtest) implementado e testado na Godot 4.7.2 e numa exportação Windows. Aguarda playtest; sem commit.** [Handoff do WP-07](#handoff-do-wp-07)
- **01/12/2026 · Responsável:** o playtest parou duas vezes antes da primeira etapa, com erro de execução na telemetria ao fim de uma façanha.
- **01/12/2026 · Claude Code local · Hotfix da telemetria implementado e testado na Godot 4.7.2. Playtest a retomar; sem commit.** [Hotfix do WP-07](#hotfix-do-wp-07--telemetria)
- **01/12/2026 · Responsável:** WP-07 e hotfix aprovados no playtest, commitados e publicados (`ab87902`).
- **01/12/2026 · Claude Code local · WP-08A (turbo no ar, rampas e destruição) implementado e testado na Godot 4.7.2. Aguarda playtest e escuta; sem commit.** [Handoff do WP-08A](#handoff-do-wp-08a)
- **01/12/2026 · Responsável:** WP-08A aprovado no playtest e commitado (`36fbb32`).
- **01/12/2026 · Claude Code local · WP-08C (duas capturas promocionais, 3840×2160) entregues fora do repositório; nada no Git mudou.**
- **01/12/2026 · Claude Code local · WP-08B (auditoria geral, limpeza e otimização) concluído: correções seguras aplicadas, recomendações aguardam a revisão do responsável; sem commit.** [Handoff do WP-08B](#handoff-do-wp-08b)
- **02/12/2026 · Responsável:** WP-08B aprovado, commitado e publicado (`5087ca9`).
- **02/12/2026 · Claude Code local · WP-09 (release `0.1.0-beta.1`: presets Windows e Linux, pacotes em `Van4x4-Beta`) executado; executável Windows validado por automação; aguarda a validação humana; sem commit.** [Handoff do WP-09](#handoff-do-wp-09)
- **06/12/2026 · Claude Code local · WP-11A (terreno: lama em toda a margem da represa e sete rampas naturais moldadas no próprio chão da Serra; mundo regerado) implementado e testado por automação, com a van de verdade, na Godot 4.7.2. Aguarda playtest humano (aparência da lama e das rampas, sensação dos saltos); sem commit.** [Handoff do WP-11A](#handoff-do-wp-11a)
- **06/12/2026 · Responsável (playtest do WP-11A):** lama e distribuição das superfícies aprovadas; algumas rampas naturais estão em lugares que não são os ideais e quase todas são pequenas demais. O responsável vai escolher os novos locais; as rampas e o terreno ficam como estão até lá.
- **06/12/2026 · Claude Code local · WP-11A.1 (ferramenta temporária de marcação do mapa) feita fora do repositório, na pasta `Van4x4-MapDesign` da Área de Trabalho; gravação, desfazer, preservação de registros e condução conferidos na Godot 4.7.2 com teclas injetadas dentro do motor (as teclas físicas ainda não foram testadas). Os pontos ficam em `Van4x4-MapDesign\pontos.json` e são a entrada do próximo ajuste das rampas.**
- **06/12/2026 · Claude Code local · WP-11A.2 (quatro ramponas nos locais marcados pelo responsável, duas de aço e duas de terra; elevações indevidas retiradas; mundo regerado) implementado e testado por automação, com a van de verdade, na Godot 4.7.2. Aguarda playtest humano; sem commit.** [Handoff do WP-11A.2](#handoff-do-wp-11a2)
- **06/12/2026 · Responsável (playtest do WP-11A.2):** as quatro ramponas estão aprovadas; pedidas quatro correções de cenário (três rampas antigas e os tanques do pátio).
- **06/12/2026 · Claude Code local · WP-11A.3 (rampas `contorno`, `patio` e `represa` retiradas; tanques do pátio e do repetidor corrigidos) implementado e testado por automação na Godot 4.7.2. Aguarda conferência visual; sem commit.** [Handoff do WP-11A.3](#handoff-do-wp-11a3)
- **07/12/2026 · Claude Code local · entrega do gerador mais permissiva (vaga maior, qualquer rumo) implementada e testada por automação. Aguarda playtest; sem commit.** [Handoff](#handoff-da-correção-da-entrega-do-gerador)
- **07/12/2026 · Responsável (playtest do WP-12E.2):** aprovado.
- **07/12/2026 · Claude Code local · WP-12E.2 (revelação das estatísticas em ritmo de encerramento e créditos sem painel) implementado e testado por automação na Godot 4.7.2. Aguarda playtest visual; sem commit.** [Handoff do WP-12E.2](#handoff-do-wp-12e2)
- **07/12/2026 · Responsável (playtest do WP-12E.1):** as quatro correções e a trilha sonora aprovadas.
- **07/12/2026 · Claude Code local · WP-12E.1 (menu sem saltos, nova notificação LG FM, água recolhida no relatório e medidor de pressão duplicado retirado) implementado e testado por automação na Godot 4.7.2. Aguarda playtest humano; sem commit.** [Handoff do WP-12E.1](#handoff-do-wp-12e1)
- **07/12/2026 · Responsável (playtest do WP-12E):** seleção musical, playlist, música do menu e do encerramento aprovadas; pedidas quatro correções.
- **07/12/2026 · Claude Code local · WP-12E (trilha sonora, rádio LG FM, relatório final com créditos e dicas de condução) implementado e testado por automação na Godot 4.7.2.** [Handoff do WP-12E](#handoff-do-wp-12e)
- **07/12/2026 · Responsável:** WP-12D aprovado no playtest e commitado (`9d21b21`). A campanha está completa.
- **07/12/2026 · Claude Code local · WP-12D (captação reformulada, instalação do módulo, câmera da pressurização e cinematográfica final) implementado e testado por automação na Godot 4.7.2.** [Handoff do WP-12D](#handoff-do-wp-12d)
- **07/12/2026 · Responsável:** WP-12C aprovado no playtest e commitado (`f6d543f`).
- **07/12/2026 · Claude Code local · WP-12C (complexo industrial no lugar do pátio, nova área de carga com a caçamba e carregamento do módulo por ponte rolante) implementado e testado por automação na Godot 4.7.2.** [Handoff do WP-12C](#handoff-do-wp-12c)
- **07/12/2026 · Responsável:** WP-12B aprovado no playtest e commitado (`60536e2`).
- **07/12/2026 · Claude Code local · WP-12B (campanha de quatro etapas, resgate do gerador, central do repetidor refeita, puzzle de energia e sequência em câmeras reais) implementado e testado por automação na Godot 4.7.2. Aguarda playtest humano; sem commit.** [Handoff do WP-12B](#handoff-do-wp-12b)
- **07/12/2026 · Responsável:** WP-12A e WP-12A.1 aprovados, commitados e publicados (`1998aa9`).
- **07/12/2026 · Claude Code local · WP-12A.1 (engate traseiro sob o para-choque; cinta saindo dele) implementado e testado na Godot 4.7.2. Aguarda conferência do responsável; sem commit.** [Handoff do WP-12A.1](#handoff-do-wp-12a1)
- **07/12/2026 · Responsável (playtest do WP-12A):** expansão, pântano, lama e poças, vegetação morta, modelo e peso da carretinha e condução no reboque aprovados; pedido só o ajuste do engate.
- **07/12/2026 · Claude Code local · WP-12A (expansão da Serra, Pântano da Serra e carretinha geradora) implementado e validado por automação na Godot 4.7.2. Aguarda playtest humano; sem commit.** [Handoff do WP-12A](#handoff-do-wp-12a)
- **07/12/2026 · Responsável:** WP-11B e WP-11B.1 aprovados e commitados (`ee8cab4`).
- **07/12/2026 · Responsável (playtest do WP-11B):** complexo de drift aprovado (traçado, superfície, objetos e composição); pedido só o ajuste do áudio no asfalto.
- **07/12/2026 · Claude Code local · WP-11B.1 (áudio no asfalto: sem terra na arrancada, rolagem grave e discreta, canto de pneu na derrapagem) implementado e testado por automação na Godot 4.7.2. Aguarda escuta; sem commit.** [Handoff do WP-11B.1](#handoff-do-wp-11b1)
- **07/12/2026 · Claude Code local · WP-11B (complexo de drift na faixa sul: asfalto, circuito, pátio, cerca e destrutíveis; rampa da oficina retirada; mundo regerado) implementado e testado por automação na Godot 4.7.2. Aguarda playtest humano; sem commit.** [Handoff do WP-11B](#handoff-do-wp-11b)
- **06/12/2026 · Claude Code local · WP-10.2 (polimento final das recompensas: topo central a 11% da altura, só número, multiplicador, estrelas e uma onomatopeia; chamas e raios novos; correção de três avisos da Godot) implementado e testado por automação na Godot 4.7.2. Aguarda playtest humano; sem commit.** [Handoff do WP-10.2](#handoff-do-wp-102)
- **06/12/2026 · Claude Code local · WP-10.1 (ajuste fino do drift e recomposição da recompensa visual: freio de mão que preserva o embalo, seis níveis graduais, composição no topo central) implementado e testado por automação na Godot 4.7.2. Aguarda playtest humano; sem commit.** [Handoff do WP-10.1](#handoff-do-wp-101)
- **06/12/2026 · Claude Code local · WP-10 (gameplay, controles e recompensas: legenda de controles, drift, níveis de recompensa, estrelas, resultados e telemetria) implementado e testado por automação na Godot 4.7.2. Aguarda playtest humano; sem commit.** [Handoff do WP-10](#handoff-do-wp-10)
- **08/12/2026 · Claude Code local · WP-13.2 (travadas da fumaça do gerador e dos créditos eliminadas, carga e reinício ~3 s mais curtos) implementado e medido na Godot 4.7.2, só no PC com RX 9070 XT. Aguarda playtest e medição no Acer; sem commit.** [Handoff do WP-13.2](#handoff-do-wp-132)
- **08/12/2026 · Claude Code local · WP-13.3 (árvores em blocos de 100 m e qualidade gráfica Muito baixo/Baixo/Médio/Alto na página Exibição) implementado; testes e medições só no PC com RX 9070 XT. Aguarda playtest e a medição no Acer; sem commit.** [Handoff do WP-13.3](#handoff-do-wp-133)
- **08/12/2026 · WP-13.3 aprovado no playtest, commitado (`f5f1252`) e medido no Acer (responsável).**
- **08/12/2026 · Claude Code local · WP-13.4 (zero avisos do analisador, telemetria desligada por padrão, testes frágeis corrigidos) implementado e testado por automação só no PC com RX 9070 XT. Aguarda playtest; sem commit.** [Handoff do WP-13.4](#handoff-do-wp-134)
- **08/12/2026 · Responsável:** WP-13.4 commitado (`fb88834`). WP-13.4A (florestas e horizonte) cancelado definitivamente; WP-13.5 (benchmarks) substituído pela validação manual das builds finais.
- **08/12/2026 · Claude Code local · versão `1.0.0-rc.1` exportada para Windows e Linux (menu "VERSÃO 1.0"), para testes locais. Aguarda teste manual; sem commit; nada publicado.** [Handoff da 1.0.0-rc.1](#handoff-da-versão-100-rc1)
- [Handoff, testes do WP-03B e roteiro de playtest](#handoff-do-wp-03b)

## Pacotes

| Pacote | Estado |
|---|---|
| WP-01 casca de jogo | Menu e botões testados pelo responsável. Smoke de menu, sessão, pausa, reinício e retorno passou no WP-03B. Seguem os testes manuais de conforto, câmera, controle e exportação seletiva (WP-06). |
| WP-02 áudio | **Fundação implementada, reprodução confirmada, qualidade sonora pendente de refinamento.** |
| WP-03 mundo e serviços | Protótipo funcional. Playtest do responsável com 4/4 serviços, 106,1 s e 799 m. Smoke de regressão passou no WP-03B. |
| WP-03A / WP-03B | Investigação aprovada, estratégia B implementada. Mundo independente de 1 km², circuito de 2,615 km e quatro ramais. Aguarda aceite humano. |
| WP-03C arte da Serra | Publicado. Terreno, vegetação, atmosfera, água e primeira oficina em camada de execução (`ArtLayer`). Defeitos do primeiro playtest tratados no WP-03C.1. |
| WP-03C.1 refinamento | Fundação artística aprovada no playtest; defeitos tratados no WP-03C.2. Câmera em descidas aprovada. |
| WP-03C.2 estabilização | Playtest de 29/11: travadas de troca de superfície resolvidas e evolução aprovada para continuar; polimentos pendentes. |
| WP-03D instalações | Commitado (`9d21a5e`). Captação, repetidor e pátio industrial, com pontos de serviço marcados. |
| WP-03E plantão | **Implementado e testado por automação na Godot; playtest humano pendente.** Plantão completo de três etapas, entrada principal do menu. |
| WP-04A dirigibilidade | **Implementado e testado por automação na Godot; sensação de condução pendente do playtest.** Física da van e quebra de árvores. |
| Visual da van | Aprovado pelo responsável. Carroceria, rodas, rack, emblema, plaqueta e escapamento. |
| WP-04B game feel | Aprovado pelo responsável (`6d68a69`). Rodas, lama, água, escapamento, velocidade, campo de visão e árvores. |
| WP-04C câmera e façanhas | Commitado (`7fe45cc`). Câmera de acrobacia, janela de visão, sequências até o fim, combos, impacto de pouso e três warnings. |
| WP-05 áudio | Aprovado no playtest de 30/11 e commitado (`203bd28`). Licença do Pixabay pendente. |
| WP-05.1 interface | Aprovado e commitado (`203bd28`). |
| WP-06 interface | Aprovado no playtest e commitado (`cb31154`). Identidade visual oficial. |
| WP-06.1 abertura e exibição | Aprovado e commitado (`e84c198`). Ruído da oficina, apresentação da van, tela cheia e Exibição. |
| WP-07 gameplay e telemetria | Aprovado no playtest, com o hotfix, e commitado (`ab87902`). Cabo de reboque, baia travada, pressurização na captação e registro local de playtest. |
| WP-08A diversão pelo caminho | Aprovado no playtest e commitado (`36fbb32`). Turbo no ar, seis rampas, caixas destrutíveis, barris e cones; resultado e telemetria. |
| WP-08B auditoria e limpeza | Aprovado e commitado (`5087ca9`). Nenhuma mudança de jogo. |
| WP-09 release `0.1.0-beta.1` | **Builds Windows e Linux geradas; Windows validado por automação; aguarda a validação humana; sem commit.** |
| WP-10 / 10.1 / 10.2 gameplay e recompensas | Aprovados e publicados pelo responsável. |
| WP-11A terreno, lama e rampas naturais | **Implementado e testado por automação; aguarda playtest humano; sem commit.** Pendências registradas: capturas 2 e 3 do playtest de 06/12 (rampas artificiais) → WP-11B; captura 4 (câmera do dosador da captação) → melhorias nas missões existentes. |
| WP-11A.2 revisão do terreno e ramponas | **Ramponas aprovadas pelo responsável no playtest; sem commit.** |
| WP-11A.3 limpeza pontual do cenário | **Implementado e testado por automação; aguarda conferência visual; sem commit.** |
| WP-12A expansão, pântano e carretinha | Aprovado e commitado (`1998aa9`). |
| WP-12A.1 engate traseiro | Aprovado e commitado (`1998aa9`). |
| WP-12B gerador e energia do repetidor | Aprovado e commitado (`60536e2`). |
| WP-12C complexo industrial e carregamento | Aprovado e commitado (`f6d543f`). |
| WP-12D captação e conclusão da campanha | Aprovado e commitado (`9d21b21`). |
| WP-12E trilha, resultados, créditos e dicas | Músicas aprovadas no playtest; sem commit. |
| WP-12E.1 polimento do menu, rádio e encerramento | Aprovado no playtest; sem commit. |
| WP-12E.2 apresentação final e créditos | Aprovado no playtest; sem commit. |
| Correção: entrega do gerador | **Implementada e testada por automação; aguarda playtest; sem commit.** |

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
- **Carga da Serra:** 15–18 s até liberar a van nas medições automatizadas, quase tudo no preparo gráfico (igual ao WP-03C.1; numa bateria de navegação o preparo levou ~5 s, diferença não investigada).
- Travada na lama e engasgos do circuito: causas confirmadas e corrigidas no WP-03C.2.

## Backlog de polimento (pós loop principal; não iniciar antes)

Decisão aprovada: **primeiro o jogo completo, depois o polimento audiovisual.**

- **Sound design:** base aprovada no playtest do WP-05. Música continua por decidir.
- **Sons das missões (observação do responsável, 30/11):** um pouco agudos e barulhentos. Reformular junto com a dinâmica e a apresentação das missões (inclui rever se o plantão precisa de um chamado sonoro, removido no WP-05.1). Os sons das façanhas ficam como estão por enquanto.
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

## Handoff do WP-03C

**Identidade artística.** Low-poly estilizado e acolhedor, sem fotorrealismo: verdes variados e levemente amarelados, terra quente avermelhada nas estradas, algumas árvores amarelas e laranja em manchas, rocha cinza quente, água verde-azulada, luz solar quente com sombra azulada e bruma suave que separa os planos. O tom evita saturação máxima e o cinza chapado.

### Estratégia: camada de execução, sem regerar o mundo

Sem Godot disponível, o recurso binário `serra_world.scn` **não foi tocado** e nenhum gerador de `game/tools/` foi executado. A arte entra na cena `serra_exploration.tscn` por um nó `ArtLayer` (`game/scripts/serra_art.gd`), que ao carregar troca materiais e acrescenta decoração determinística. Para reverter, desmarcar as caixas do `ArtLayer` (`terrain_materials`, `water_material`, `vegetation_materials`, `tree_variety`, `roadside_dressing`) ou remover o nó. A cena antiga e as demais cenas não dependem dele.

| Etapa | O que mudou |
|---|---|
| A · terreno | `serra_terrain.gdshader` em `material_override` de cada `Ground`. Sete camadas Poly Haven (pasto, solo florestal, terra batida, cascalho, lama, solo rochoso, encosta rochosa) tingidas por paleta, transições irregulares por ruído de seno, encostas facetadas, margem úmida e leito submerso. Os pesos vêm do vértice reproduzindo as fórmulas de `build_serra_world.gd` (se o gerador mudar, atualizar as constantes marcadas "gerador"). Sem deslocamento. |
| B · vegetação | Materiais próprios (`serra_foliage`, `serra_bark`, `serra_rock`) aplicados por duplicação das malhas dos MultiMeshes existentes, com cor por instância (verdes variados, manchas outonais coerentes com o pasto dourado) e balanço leve de vento. `serra_dressing.gd` substitui 60% das árvores não interativas por outras espécies (pinheiros 2/3/4, árvores 1/4/5), em células de 250 m, e acrescenta nas margens das estradas capins, trevos, samambaias, plantas, arbustos, flores, cogumelos, pedregulhos e grupos de rochas com colisão convexa, em células de 100 m. Densidade total no corredor oficina → mata oeste → serra (cerca de 1 km do circuito até o repetidor) e 30% no restante. A arquitetura de MultiMesh, os contatos de `NatureInteractions` e a vegetação interativa foram preservados (troncos substituídos ficam ocultos por escala, mesmo recurso do jogo). |
| C · atmosfera | `serra_sky.gdshader` (gradiente, nuvens fbm estáticas, halo do sol), `Environment` com tonemap Filmic, ambiente azulado, névoa azul clara de baixa densidade, contraste/saturação leves, sol quente rotacionado (-32°, -42°) com sombra até 110 m. Serra distante com `serra_ridge.gdshader` (facetas, estratos, bruma). Só Compatibility. Sem clima dinâmico nem ciclo dia/noite. |
| D · represa | `serra_water.gdshader`: profundidade pela cor de vértice (fundo escuro, margem rasa clara), três ondas de normal, transparência de 0,62 a 0,90, reflexo barato (rugosidade 0,12) e espuma discreta na borda. Margem com terra úmida e leito esverdeado pelo shader do terreno. `Area3D`, volume de água e lama do WP-03B continuam os mesmos. |
| E · oficina | `game/scenes/world/oficina_serra.tscn`, gerada por `tools/art/build_oficina_scene.py`: 26 instâncias Kenney recoloridas (garagem, escritório, galpão, caixa-d'água, contêineres, tanques, duto, silo, compressor, caixas, placas, cones, barreiras) e 11 colisores de caixa, mais o letreiro "OFICINA 4X4". Posicionada no marcador `World/Sites/Oficina`; o script verifica distância às estradas (mín. 4,3 m para sólidos, 3,6 m para leves), limites do pátio e sobreposições. A área da partida e a saída NW da van ficam livres. |

### Arquivos

| Grupo | Arquivos |
|---|---|
| Alterado | `game/scenes/serra_exploration.tscn` (ArtLayer, Oficina, céu, ambiente, sol), `game/assets/environment/quaternius_nature/ASSET_MANIFEST.md`, `README.md`, `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md` |
| Novos, scripts | `game/scripts/serra_art.gd`, `serra_dressing.gd`, `oficina_serra.gd` (cada um ganhará `.gd.uid` na Godot) |
| Novos, shaders | `game/assets/environment/serra/shaders/` (7 `.gdshader`) |
| Novos, recursos | `serra/textures/` (7 JPG, ~724 KB), `serra/workshop/` (24 GLB Kenney + colormaps recoloridos + licenças), 17 modelos `.gltf/.bin` e `Mushrooms.png` em `quaternius_nature/`, `serra/ART_ASSETS.md` |
| Novos, cena e ferramentas | `game/scenes/world/oficina_serra.tscn`, `tools/art/prepare_serra_art_assets.py`, `tools/art/build_oficina_scene.py` |
| Intocados | `serra_world.scn`, `build_serra_world.gd`, `serra_vegetation.gd`, `game_session.tscn`, originais em `Documents\Assets`, branch `release/demo-v0.1` |

Origem, autores e licenças (todos CC0) estão em `game/assets/environment/serra/ART_ASSETS.md`. Redistribuição permitida.

### Validações realmente executadas

Somente **estáticas, na VM sem Godot**: `res://` e ids de `ext_resource`, existência de modelos referenciados, tabs e balanceamento de blocos nos GDScripts, revisão linha a linha dos sete shaders (corrigido um `smoothstep` com limites invertidos no céu), verificação geométrica da oficina pelo script gerador ("verificacoes ok") e `git diff` da cena. **Não substitui o compilador da Godot.** Nenhum teste headless, F6, captura ou medição de FPS foi feito.

### Riscos e limitações

- Erros de compilação de shader ou de tipagem do GDScript são possíveis e só aparecerão ao abrir o projeto; um erro de parse num dos scripts impede o `ArtLayer` de carregar (o mundo do WP-03B continua jogável sem ele), e um shader com erro deixa só o material correspondente inválido. Conferir o painel de erros.
- Custo de desenho não medido: seis espécies de árvore com duas superfícies por célula de 250 m e cerca de 14 modelos de plantas por célula de 100 m somam chamadas de desenho. Tempo de carga da decoração estimado em até ~1 s, **não medido**.
- Portas da garagem Kenney assumem a frente em +Z; pode ser necessário girar a instância.
- Aparência da paleta, do tonemap e do contraste é julgamento visual do responsável.
- Mundo e shaders duplicam fórmulas do gerador. Solução definitiva: assar pesos e decoração no gerador e regerar `serra_world.scn` (exige autorização).
- Rochas decorativas e árvores substituídas não alteram os contatos interativos existentes.
- Fora do escopo e intocado: jogabilidade, física da van, câmera, HUD, áudio, clima dinâmico, noite.

### Decisões que dependem do responsável

1. Aprovar o rumo visual (paleta, névoa, saturação) depois de ver na Godot.
2. Aprovar o plano de regerar o recurso do mundo para fixar a arte no `.scn` (e remover a camada de execução).
3. Ampliar a oficina (peças Kenney já copiadas e não usadas) e decidir o estilo do letreiro.

### Execução e roteiro de aceite (Windows)

```powershell
# 1) Abrir o projeto para importar os assets novos (gera .import e .gd.uid) e ler o painel de erros
godot --editor --path game
# 2) Cena de exploração
godot --path game res://scenes/serra_exploration.tscn
# 3) Regressões do WP-03B
godot --headless --path game --script res://tests/serra_terrain_test.gd
godot --headless --path game --script res://tests/smoke_test.gd
```

Roteiro: (a) abrir a Godot e anotar qualquer erro de shader/script; (b) F6 em `serra_exploration.tscn`, anotar o tempo até a van responder e a rodagem ao longo de 60 s; (c) pátio da oficina: conferir escala da van, manobra, portas, letreiro e saída NW; (d) corredor oficina → mata oeste → serra: densidade, clareiras, árvores amarelas/laranja, estrada com margens vegetadas, desempenho; (e) vau, represa e lama: cor da água, margem, transparência, física inalterada, anotar **travadas**; (f) olhar para o horizonte: céu, nuvens, névoa, silhueta da serra; (g) desligar cada caixa do `ArtLayer` para comparar com o WP-03B; (h) em máquina modesta, registrar P95/P99 e maior pausa; (i) bater em árvores e rochas e confirmar quebra/colisão.

**Agrupamento sugerido de commits** (a serem feitos pelo responsável no GitHub Desktop; commitar também os `.import`/`.gd.uid` gerados):
1. `assets: texturas Poly Haven derivadas, modelos Quaternius extras e kits Kenney da oficina` (`serra/textures`, `serra/workshop`, `quaternius_nature`, `ART_ASSETS.md`, `tools/art/prepare_serra_art_assets.py`)
2. `art: shaders da Serra` (`serra/shaders`)
3. `art: camada de execução e decoração da Serra` (`serra_art.gd`, `serra_dressing.gd`)
4. `world: oficina da Serra` (`oficina_serra.tscn`, `oficina_serra.gd`, `build_oficina_scene.py`)
5. `scene: ArtLayer, céu e ambiente na serra_exploration` (`serra_exploration.tscn`)
6. `docs: WP-03C` (`DEMO_PLAN.md`, `DEMO_STATUS.md`)

**Próximo passo recomendado.** Abrir no editor, corrigir erros e avaliar a aparência. Se a direção for aprovada, assar a arte no gerador e regerar o recurso (autorizado), e só então avançar. O WP-03D não foi iniciado.

## Handoff do WP-03C.1

**28/11/2026 · Claude Code local · Windows 11 · Godot 4.7.2 · RX 9070 XT, i5-14600KF.** Partiu de `a14197a` em `feat/demo-world-redesign`, árvore limpa. Sem operações de escrita no Git. A geometria do mundo (`serra_world.scn`), a física da van, o HUD, o áudio e o código do protótipo de serviços não foram alterados. A câmera é compartilhada e mudou também no protótipo.

### Causas confirmadas e soluções

| Problema | Causa | Solução |
|---|---|---|
| Superfícies brancas | No Compatibility a luz com sombra entra num passe somado à parte, que estoura. Sem a sombra, os pixels estourados caíam de 50% para 13% (oficina) e de 52% para 2% (horizonte). Sol 1,3, ambiente 0,85 e névoa clara agravavam | Sol 0,62, ambiente 0,8, tonemap linear, névoa mais escura, sem ajuste de contraste e saturação |
| Grama fluorescente | Paleta saturada somada à luz | Paletas de terreno, folhagem, água e serra distante refeitas |
| Manchas redondas | Bordas e rocha de altitude decididas por um ruído de senos (grade de ~7,5 m) | Rocha pela inclinação, altitude em gradiente, bordas por textura `FastNoiseLite` gerada na carga |
| Câmera no relevo | `camera_follow.gd` não consultava a física | Sobe o braço conforme o relevo, encurta se algo sólido corta a visão e mantém a pose original quando livre |
| Árvores atravessáveis | Só as 86 árvores de beira de estrada tinham colisão; as 1.416 decorativas, trocadas ou não pela arte, nunca tiveram | `serra_trees.gd`: todas entram no `NatureInteractions` existente (sólidas, quebram a partir de 7 m/s), cápsula medida na casca do modelo, um corpo e um sensor por célula de 50 m; só os sensores vizinhos da van ficam ativos |
| Árvores sumiam ao recarregar a cena (achado) | A troca de espécie alterava o MultiMesh em cache | Cópia própria antes de alterar |
| Oficina em miniatura | O gerador media os GLB sem as escalas internas (contêineres com um quarto do tamanho, flutuando); portas viradas para fora do pátio | Nova composição gerada por `tools/art/build_oficina_scene.gd`, conferida contra as estradas; material de reboco, chapa enferrujada e poeira |
| Engasgo de ~1 s na saída (criado e corrigido neste pacote) | O material padrão dos cogumelos compilava quando o primeiro entrava no alcance | Cogumelos usam o shader dos troncos |
| `invalid UID` em `serra_exploration.tscn:11` | `.uid` criado fora do editor não constava no cache local `.godot/uid_cache.bin` | `--import` registra. Reproduzido numa cópia com script novo (avisa antes, não avisa depois). Importação limpa de uma cópia sem `.godot`: zero avisos. Regra registrada no `CLAUDE.md` |

Composição: três clareiras (árvores decorativas retiradas), cinco marcos com copas douradas, pinheiros altos e rochas, vegetação baixa em moitas e um anel de transição ao redor do pátio. A mata passa a ter 1.513 árvores adultas, todas com colisão. A camada artística continua em execução: custa ~0,35 s na carga e os troncos ~0,05 s, o que não justifica regerar o recurso agora.

### Testes executados (automação, na Godot)

- `serra_terrain_test.gd`: 0 falhas. `smoke_test.gd`: 78 verificações, 0 falhas, sem `ERROR` ou `WARNING`. Ambos repetidos numa cópia importada do zero, onde a cena da Serra também abriu com janela sem avisos.
- **Direção com piloto automático** (ações de acelerar e esterçar, física real) no circuito de 2.615 m, Vale, Vau, Contorno e CortaSerra nos dois sentidos: todos concluídos, sem travamento, desvio máximo de 1,9 m, nenhum quadro com a câmera sob o relevo.
- **Câmera**, antes → depois, quadros ou poses sob o relevo: descidas e subidas fora da estrada em movimento, 23.330 de 50.547 → 0 de 41.703; poses estáticas descendo encostas, 360 de 592 → 0; protótipo, 33 de 325 → 0, com 272 poses idênticas à câmera original. Nas estradas, 0 antes e depois.
- **Árvores:** 26 impactos a 12 m/s, 25 derrubaram; no restante a van chegou ao tronco a 2 m/s por obstrução no caminho. 14 toques a 5 m/s, todos pararam no tronco. Colisor a 1 m do chão (medido antes das clareiras, 1.502 árvores): desvio do centro mediano de 5 mm, P95 de 2 cm, máximo de 18 cm. A recarga da cena restaura todas as árvores.
- O teste de câmera em poses e em movimento rodou antes do último reposicionamento da garagem; a direção pelos trajetos rodou depois dele.

### Desempenho (1920 × 1080, VSync desligado, duas rodadas, antes → depois)

Percursos de 8 s com a van movida a 18 m/s pelo circuito. Medidos antes do último reposicionamento da garagem.

| Trecho | P95 (ms) | P99 (ms) | Desenhos | Primitivas |
|---|---:|---:|---:|---:|
| Estrada | 2,05 → 2,14 | 2,26 → 2,38 | 464 → 491 | 580 mil → 607 mil |
| Mata | 2,02 → 2,02 | 2,29 → 2,27 | 370 → 378 | 491 mil → 491 mil |
| Serra | 1,22 → 1,18 | 1,42 → 1,38 | 298 → 315 | 412 mil → 429 mil |
| Descida | 1,34 → 1,26 | 1,56 → 1,51 | 332 → 333 | 413 mil → 418 mil |
| Represa | 1,04 → 0,95 | 1,17 → 1,11 | 313 → 306 | 399 mil → 388 mil |

- Passo de física (média, dirigindo): 0,18 → 0,24 ms. Com todos os sensores ativos chegava a 2 ms, por isso a ativação por vizinhança.
- Formas de colisão 346 → 3.227; corpos estáticos 45 → 211; áreas 3 → 162 (no máximo 9 de árvores ativas). Memória estática 116 → 126 MB; VRAM 94 → 79 MB.
- Liberação da van: 15,8–18,0 s antes, 16,8–17,9 s depois.
- Circuito dirigido: 4 quadros acima de 50 ms antes e depois, nos mesmos pontos. No vau, os picos da lama permanecem.

### Capturas reais (esquerda antes, direita depois)

[Partida](wp03c1/01-oficina-partida.jpg) · [Pátio](wp03c1/02-oficina-patio.jpg) · [Estrada](wp03c1/03-estrada.jpg) · [Floresta](wp03c1/04-floresta.jpg) · [Serra](wp03c1/05-serra.jpg) · [Montanha](wp03c1/06-montanha.jpg) · [Horizonte](wp03c1/07-horizonte.jpg) · [Represa](wp03c1/08-represa.jpg) · [Câmera na descida](wp03c1/09-camera-descida.jpg)

### Não validado e riscos

- Nenhum playtest humano deste pacote: aprovação visual, conforto da câmera e condução entre árvores todas sólidas.
- A câmera encurta na hora ao encontrar um obstáculo (até ~0,2 m num quadro) e sobe até 8 m em encostas fortes.
- Derrubar árvore na cena da Serra não pontua nem avisa: nada ali consome `tree_broken`.
- Áudio não foi ouvido (driver Dummy). Máquina modesta não medida.
- Faces de rocha opostas ao sol e a mata ficaram mais escuras; julgar na tela do responsável.
- O antigo `tools/art/build_oficina_scene.py` foi removido com aprovação do responsável; a oficina é gerada só por `build_oficina_scene.gd`. `prepare_serra_art_assets.py` ainda exige Python, ausente nesta máquina.

### Roteiro de playtest

1. `godot --headless --path game --import`, depois abrir `serra_exploration.tscn` e F6. Conferir o painel de erros.
2. Oficina: luz, cores, tamanho das portas, manobra no pátio e saída noroeste.
3. Oficina → mata → serra: leitura da estrada, clareiras, marcos dourados e rochas.
4. Descer encostas fora da estrada, dar ré contra um morro, saltar e capotar: observar a câmera.
5. Derrubar árvores rápido, encostar devagar, atravessar arbustos, recuperar com R.
6. Vau e represa: cor da água e travadas. Em máquina modesta, anotar FPS.
7. F5 → Jogar: câmera no protótipo.

### Commits sugeridos (31 arquivos)

Não foram feitos antes do WP-03C.2; use o [agrupamento atualizado](#commits-sugeridos-para-os-dois-pacotes).

1. `fix(camera): keep the follow camera out of terrain and obstacles` — `game/scripts/camera_follow.gd`
2. `art(workshop): rebuild the Serra workshop at van scale` — `game/scenes/world/oficina_serra.tscn`, `game/scripts/oficina_serra.gd`, `game/assets/environment/serra/shaders/serra_workshop.gdshader` e `.uid`, `tools/art/build_oficina_scene.gd`, `tools/art/build_oficina_scene.py` (removido)
3. `feat(serra): add solid breakable forest and refine lighting, terrain and composition` — `game/scripts/{nature_interactions,serra_art,serra_dressing,serra_trees}.gd`, `game/scripts/serra_trees.gd.uid`, `game/assets/environment/serra/shaders/serra_{foliage,ridge,terrain,water}.gdshader`, `game/scenes/serra_exploration.tscn`
4. `docs: record WP-03C.1 validation and local tooling` — `AGENTS.md`, `CLAUDE.md`, `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`, `docs/wp03c1/`, `game/assets/environment/serra/ART_ASSETS.md`

### Próximo passo

Playtest humano. Aprovado o rumo, o WP-03D monta captação, repetidor e pátio industrial com o mesmo gerador verificado e o mesmo material da oficina, uma instalação por vez (começar pela captação, junto ao vau), conferindo condução e desempenho a cada uma. O WP-03D e o WP-04 não foram iniciados.

## Handoff do WP-03C.2

**29/11/2026 · Claude Code local · Windows 11 · Godot 4.7.2 · RX 9070 XT.** Partiu do WP-03C.1 ainda sem commit, em `feat/demo-world-redesign` (`a14197a`). Sem operações de escrita no Git. `project.godot`, a cena do protótipo, a van (`van_prototype.tscn`) e os parâmetros de condução não mudaram. O editor da Godot ficou aberto durante o trabalho: recarregue o projeto antes do reteste e não salve cenas abertas antigas.

### Playtest do WP-03C.1 (responsável)

Fundação artística e 1 km² aprovados; câmera em descidas aprovada. Problemas: travadas de ~0,5 s entre terra e lama, queda pelas bordas do mapa, câmera sobre o teto nas subidas, vala angular, manchas nas montanhas, letreiro desalinhado, áreas vazias, gabaritos visíveis, Serra fora do menu.

### Causas confirmadas e soluções

| Problema | Causa confirmada | Solução |
|---|---|---|
| Travada a cada troca de superfície | A poeira usava curva de escala e lama e água não: shaders de processo diferentes, e a Godot descarta o que fica sem uso e recompila na volta. Sem o nó de partículas não travava | Curva constante em lama e água: um só shader. Efeitos iguais |
| Travadas únicas no passeio (~0,3 a 0,5 s) | Primeiro desenho dos textos "GABARITO" e do espelho da represa | Gabaritos ocultos no jogo (`show_site_boards` para diagnóstico); o preparo gráfico desenha a represa uma vez (`preview_paths`) |
| Queda no vazio | O mapa não tinha limite | `serra_limits.gd`: parede invisível a 491 m com linha de rochas e pinheiros; recuperação para o último ponto seguro fora de 495 m, abaixo do piso, com a van tombada junto à borda por 4 s ou com um segundo R sem sair do lugar. Usa o reposicionamento do R (`recover_to_point`) |
| Câmera alta nas subidas | A lente não acompanhava o aclive | O braço gira para baixo e o olhar sobe pela rampa conforme o relevo 7–15 m à frente; sem aclive, igual |
| Vala angular | O gerador usava a cota só do trecho de estrada mais próximo: paredes onde ele trocava (entroncamentos, atalho, cotovelos) | Cota ponderada entre trechos e suavização dos cortes onde o morro natural é suave; mundo regerado |
| Manchas nas montanhas | Normal facetada invertida no Compatibility: a rocha apagava com borda dura | Normal alinhada à suave, rocha repintada com variação e transição para o campo |
| Letreiro desalinhado | Centrado na caixa do modelo, que inclui arbusto e cano | Placa pintada centrada na cumeeira, calculada pelo gerador |
| Áreas vazias | Sem composição fora do corredor oeste | 30 bosques, moitas e afloramentos em pontos escolhidos e manchas de solo no terreno (1.513 → 1.702 árvores, todas sólidas) |
| Serra fora do menu | | `Explorar a Serra` e `Protótipo de serviços`; a pausa existente funciona sem controlador de sessão |
| Controle não confirmava menus (achado, anterior ao pacote) | As ações de interface não incluíam A e B | Acrescentados em execução (`arcade_ui.gd`) |
| Botões do menu na largura da tela (anterior) | Coluna esticada | Coluna na largura dos botões, com a ilustração visível |

Regeneração do mundo: o gerador anterior reproduziu o recurso entregue sem nenhuma diferença antes da mudança. Depois dela mudaram 28.134 de 251.001 cotas (3.093 em mais de 1 m, máximo 8,6 m); rotas variaram até 17 cm no plano e 36 cm em altura; locais, posições da vegetação e as 86 árvores originais não mudaram. Células acima de 55° caíram de 2.074 para 1.705; as íngremes restantes são encostas naturais.

### Testes executados (automação, na Godot)

- Importação limpa sem avisos nem arquivos reescritos; `serra_terrain_test.gd` com 0 falhas; `smoke_test.gd` com 98 verificações e 0 falhas (agora cobre menu, Serra, pausa, reinício e retorno). Menu e Serra com janela na cópia limpa, sem avisos.
- **Superfícies**, 24 trocas na Serra e 24 no protótipo com a física real. Antes: quadros de ~235 ms em metade das trocas na Serra e em 18 de 24 no protótipo. Depois: pior quadro por troca de 2,3 ms na Serra e 1,8 ms no protótipo. Na Serra, uma rodada teve dois quadros de 41 e 50 ms fora das trocas; a repetição teve máximo de 32,7 ms.
- **Limites:** 60 aproximações nos quatro lados e cantos (turbo real, empurrão a 40 m/s e saltos): coordenada máxima 491,9 m, nunca abaixo do piso. Das que terminaram junto à borda, 11 saíram de ré, 4 com um R, 3 com o segundo R e nenhuma ficou presa. Fora do mapa, sob o terreno e abaixo do vale: recuperadas sem pontos. Salto interrompido por teleporte não pontuou. Nos trajetos normais, nenhuma recuperação indevida.
- **Câmera**, 120 poses por categoria, antes → depois: em subidas, pontos do chão visíveis à frente 67% → 77%, alcance médio 35 → 44 m, lente de 15° para baixo a 7° para cima; plano, descida e lateral idênticos. Nenhum quadro sob o relevo.
- **Piloto automático** (circuito, Vale, Vau, Contorno, CortaSerra nos dois sentidos): concluídos sem travar; pior quadro 33 ms, nenhum acima de 50 ms (no WP-03C.1: 511 ms no circuito, 238 ms no vau).
- **Árvores:** 26 impactos rápidos derrubaram, 13 toques lentos pararam; reinício restaura todas.
- **Navegação** com eventos de teclado e de controle (menu → Serra → pausa → reiniciar → menu → protótipo → menu → Serra): 0 falhas.

### Desempenho (1920 × 1080, VSync desligado, duas rodadas, WP-03C.1 → WP-03C.2)

| Trecho | P95 (ms) | P99 (ms) | Desenhos |
|---|---:|---:|---:|
| Estrada | 2,14 → 2,28 | 2,38 → 2,50 | 491 → 494 |
| Mata | 2,01 → 2,09 | 2,26 → 2,32 | 378 → 397 |
| Serra | 1,18 → 1,25 | 1,40 → 1,45 | 315 → 321 |
| Descida | 1,27 → 1,37 | 1,53 → 1,60 | 333 → 349 |
| Represa | 0,95 → 1,25 | 1,09 → 1,39 | 306 → 386 |

Custo das composições e da borda, visível sobretudo na represa. Formas de colisão 3.227 → 3.675; memória estática 127 → 136 MB; VRAM 79 → 82 MB. O pico de ~0,56 s do percurso de estrada sumiu (uma das rodadas teve um quadro isolado de 59 ms). Máquina modesta não medida.

### Capturas (esquerda antes, direita depois)

[Vala](wp03c2/01-relevo-vala.jpg) · [Montanha de perto](wp03c2/02-montanha-perto.jpg) · [Montanhas ao longe](wp03c2/03-montanha-longe.jpg) · [Câmera na subida](wp03c2/04-camera-subida.jpg) · [Letreiro](wp03c2/05-letreiro.jpg) · [Campo sul](wp03c2/06-campo-sul.jpg)

### Não validado e riscos

- Aprovação visual, sensação da câmera nas subidas e dos limites, áudio e controle físico (só eventos simulados).
- Bater em turbo na borda pode tombar a van; R resolve.
- Dois R em menos de 6 s, parado ou tombado e no mesmo lugar, voltam a van ao último ponto seguro.
- Sem janela, a Godot não devolve as poses dos MultiMeshes: colisões da mata só se testam com janela.
- Carga de 15–18 s; derrubar árvore na Serra continua sem pontuação.

### Roteiro de reteste

1. Recarregar o projeto no editor. F5 → `Explorar a Serra`.
2. Atravessar vau e lama várias vezes, ida e volta.
3. Dirigir até as quatro bordas e um canto, com turbo; capotar ali; testar R e R duas vezes.
4. Subir e descer encostas, parar perto do topo, saltar.
5. Seguir a estrada da oficina até o atalho, onde estava a vala; olhar as montanhas de perto e de longe.
6. Conferir o letreiro, os campos do sul e do leste e a ausência de "GABARITO".
7. Pausa (Esc e Start): reiniciar, áudio, menu. Entrar no `Protótipo de serviços`. Repetir com controle.

### Commits sugeridos para os dois pacotes

Os arquivos dos dois pacotes se sobrepõem; os grupos são por assunto (49 arquivos).

1. `fix(camera): keep the follow camera clear and look ahead uphill` — `game/scripts/camera_follow.gd`
2. `fix(effects): remove surface-change and first-draw stalls` — `game/scripts/{van_surface_particles,visual_warmup}.gd`
3. `fix(world): blend road grading and regenerate the Serra terrain` — `game/tools/build_serra_world.gd`, `game/assets/environment/serra/serra_world.scn`
4. `art(workshop): rebuild the Serra workshop at van scale` — `game/scenes/world/oficina_serra.tscn`, `game/scripts/oficina_serra.gd`, `game/assets/environment/serra/shaders/serra_workshop.gdshader` e `.uid`, `tools/art/build_oficina_scene.gd`, `tools/art/build_oficina_scene.py` (removido)
5. `feat(serra): add solid forest, map limits, composition and menu access` — `game/scripts/{arcade_ui,main_menu,nature_interactions,pause_menu,serra_art,serra_dressing,serra_exploration,serra_limits,serra_trees,van_controller}.gd`, `game/scripts/{serra_limits,serra_trees}.gd.uid`, `game/assets/environment/serra/shaders/serra_{foliage,ridge,terrain,water}.gdshader`, `game/scenes/serra_exploration.tscn`, `game/tests/smoke_test.gd`
6. `docs: record WP-03C.1 and WP-03C.2 validation` — `AGENTS.md`, `CLAUDE.md`, `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`, `docs/wp03c1/`, `docs/wp03c2/`, `game/assets/environment/serra/ART_ASSETS.md`

### Próximos passos para o WP-03D

Após o reteste: captação, repetidor e pátio industrial nos locais reservados (posições mantidas, gabaritos no editor), um por vez, com o gerador verificado e o material da oficina; começar pela captação, junto ao vau. Depois, levar os quatro serviços para a Serra reutilizando o `SessionController`, já que o protótipo é temporário. WP-03D e WP-04 não foram iniciados.

## Handoff do WP-03D

**29/11/2026 · Claude Code local · Windows 11 · Godot 4.7.2 · RX 9070 XT.** `feat/demo-world-redesign`, partindo de `d8fb4d1` com a árvore limpa. Sem operações de escrita no Git. Terreno, `serra_world.scn`, estradas, física, câmera, áudio, partículas, limites, menu e `project.godot` não mudaram, e nenhuma cena existente foi editada. O editor da Godot ficou aberto: importação e testes rodaram numa cópia do projeto. **Recarregue o projeto antes do playtest.**

### O que foi construído

| Local | Composição | Equipamento do futuro serviço |
|---|---|---|
| Captação | Casa de bombas, caixa elevada, reservatório, conjunto de bombeamento, adutora de uns 40 m até uma passarela com válvula na represa, cercado, contêiner de manutenção, tubos de reposição | `BombaPrincipal` |
| Repetidor | Torre treliçada de 34 m em faixas, com antenas, parabólicas, escada e luz; abrigo técnico, eletrocalha, gerador com tanque, painéis solares, compound cercado com portão largo | `QuadroTransmissao` |
| Pátio industrial | Usina de três chaminés, chaminé alta, silo com correia, galpão de carga, tanques e tubulações, gerador, depósito de contêineres com guindaste, área demarcada para obstáculos, cones e barris soltos, perímetro aberto nas estradas | `GeradorPatio` |

Cada local tem `PontoServico` (grupo `serra_service_point`, metadados `servico` e `equipamento`), vaga pintada, equipamento em amarelo e um poste de luz âmbar visível por cima da van. O pátio tem também o marcador `AreaObstaculos`. Não há interação nem missão ligada a eles.

### Ajuste das placas (29/11, após o playtest do responsável)

O playtest apontou duas placas no pátio e a placa confusa do vau. Agora há **uma placa baixa por local**, à beira da chegada principal: pátio antes do portão norte, captação na estrada do Vale e repetidor na chegada pelo oeste, sem encobrir construções. Saíram `VAU - ÁGUA` e a segunda placa do pátio. Mudou só a posição, a altura e a quantidade das placas (gerador, três cenas e três malhas `_estrutura`). Testado por automação: gerador com saída 0, capturas pela câmera de jogo nas chegadas, `smoke_test.gd` com 105 verificações e 0 falhas, e a validação física das instalações com 0 falhas. **Aguarda conferência visual.** As capturas em `wp03d/` são anteriores a este ajuste.

### Como funciona

- `tools/art/build_serra_installations.gd` gera as três cenas de `scenes/world/` a partir de peças Kenney e de estruturas feitas por código. Cada local vira de 5 a 8 malhas fundidas (cerca de 33 mil triângulos nos três), com um só shader (`serra_installation.gdshader`) e paleta própria: azul-esverdeado na captação, branco e vermelho no repetidor, ferrugem com contêineres azulados no pátio.
- Colisões em caixas (223 nos três). Cercas, postes, guarda-corpo e tubos baixos ficam num corpo do grupo `camera_ignore`. Os tubos baixos têm caixa alta para a van parar neles em vez de subir.
- O gerador falha se uma peça ficar a menos de 1 m da borda de uma estrada (0,6 m para props), encravada em mais de 1,9 m, sobreposta, sobre árvore ou rocha do mundo, ou no acesso a um ponto de serviço.
- `serra_art.gd` coloca as cenas sobre os marcadores `Sites/*` na carga (`installations` desliga). A vegetação criada em execução não nasce nas áreas ocupadas; o filtro age depois dos sorteios, então o resto da composição é idêntico (119 plantas e rochas retiradas, todas a menos de 60 m dos locais, nenhuma nova). No editor, as instalações aparecem ao abrir as cenas delas, não na `serra_exploration`.
- O preparo gráfico desenha uma vez os materiais novos e o texto das placas (`warmup_nodes`).

### Problemas achados na validação e corrigidos

- Com os materiais novos, a primeira entrada passava do prazo de 6 s do preparo, que liberava a van com compilações pendentes. O prazo agora recomeça depois do desenho das prévias (`visual_warmup.gd`).
- A van subia na adutora e atravessava o guarda-corpo e postes finos: ganharam colisão.
- A van encostava no equipamento ao parar nas vagas e no portão do repetidor: vagas afastadas e portão alargado.

### Testes executados (automação, na Godot)

- Cópia limpa sem cache: importação sem erros, avisos ou arquivos reescritos; gerador com saída 0; `smoke_test.gd` com 105 verificações e 0 falhas (agora confere instalações e pontos de serviço); `serra_terrain_test.gd` com 0 falhas.
- **Física com a van real:** os 14 props ficam dormindo e parados; nenhum colisor sem apoio; 6 chegadas aos pontos de serviço (duas por local) param a menos de 0,8 m da vaga e saem de ré sem encostar em nada; 22 batidas em turbo em cercas e construções param no obstáculo, sem a van passar sob o piso nem ficar presa; barril atingido se desloca sem comportamento anômalo.
- **Piloto automático** (circuito, Vale, Vau, Contorno, CortaSerra nos dois sentidos), no estado final: tudo concluído sem travar e sem resgates, pior quadro 35 ms, nenhum acima de 50 ms. Em rodadas repetidas do circuito surgiram quadros isolados de até 56 ms (antes do pacote, até 50 ms), em lugares diferentes a cada vez e sem relação com as instalações.
- Preparo gráfico concluído com sucesso na primeira entrada e no reinício; pior quadro nos 120 seguintes à liberação: 6,6 ms.

### Desempenho (1920 × 1080, VSync desligado, mediana de três rodadas, antes → depois)

Câmera de jogo com a van parada.

| Ponto | P95 (ms) | P99 (ms) | Desenhos |
|---|---:|---:|---:|
| Captação, chegada | 1,46 → 1,48 | 1,60 → 1,66 | 419 → 482 |
| Captação, perto | 1,68 → 1,67 | 1,83 → 1,86 | 466 → 528 |
| Captação, do vau | 1,92 → 1,91 | 2,10 → 2,04 | 469 → 497 |
| Repetidor, chegada | 1,60 → 1,52 | 1,74 → 1,75 | 454 → 503 |
| Repetidor, perto | 1,61 → 1,56 | 1,78 → 1,72 | 435 → 437 |
| Torre a partir do vale | 2,39 → 2,36 | 2,54 → 2,52 | 522 → 524 |
| Pátio, chegada | 1,26 → 1,22 | 1,39 → 1,36 | 353 → 434 |
| Pátio, perto | 1,12 → 1,05 | 1,22 → 1,22 | 341 → 393 |
| Pátio, do vau | 1,29 → 1,24 | 1,41 → 1,39 | 389 → 469 |
| Represa | 1,45 → 1,50 | 1,64 → 1,64 | 420 → 483 |
| Serra | 1,55 → 1,58 | 1,73 → 1,75 | 443 → 496 |
| Oficina | 1,92 → 1,91 | 2,06 → 2,06 | 474 → 474 |

Estrada, mata e descida variaram até 0,04 ms. Memória estática 135,8 → 137,6 MB; VRAM 82,2 → 84,6 MB. Preparo gráfico 16,8 → 17,3 s na primeira entrada e 8,7 → 9,2 s no reinício. Uma rodada final, após o destaque dos pontos de serviço, ficou igual (até 3 desenhos a mais). O editor estava aberto durante as medições. Máquina modesta não medida.

### Capturas reais (chegada à esquerda, perto à direita)

[Captação](wp03d/01-captacao.jpg) · [Repetidor](wp03d/02-repetidor.jpg) · [Pátio industrial](wp03d/03-patio-industrial.jpg) · [Pontos de serviço](wp03d/04-pontos-de-servico.jpg) · [À distância](wp03d/05-a-distancia.jpg) · [Vistas aéreas](wp03d/06-vistas-aereas.jpg)

### Limitações e pendências

- Aprovação visual, escala percebida em movimento, sensação das manobras, controle físico e áudio dependem do playtest.
- A adutora fecha a passagem fora de estrada entre o pátio da captação e a margem nordeste.
- A passarela da tomada é cercada em três lados; o quarto, por onde entra o tubo, fica aberto.
- Usina, galpão, chaminé e tanque do pátio entram até 1,1 m na encosta; caixa elevada e um contêiner têm base de concreto de 0,7 m.
- Cercas e construções não quebram; barris e cones voltam ao lugar só no reinício.
- A borda reta da represa perto da tomada já existia e não foi alterada.

### Roteiro de playtest

1. Recarregar o projeto no editor, sem salvar cenas antigas abertas. F5 → `Explorar a Serra`; observar a carga.
2. Subir ao repetidor pela estrada e voltar pelo corta-serra, olhando a torre de longe. Entrar de frente na vaga e sair de ré.
3. Descer ao pátio, parar ao lado do gerador, passar por cones e barris e olhar a câmera junto aos prédios e sob o braço do guindaste.
4. Ir à captação pelo vau e voltar pelo contorno; parar nas bombas e seguir o tubo até a represa.
5. Bater com turbo em cercas e construções; usar R se preciso.
6. Julgar escala, cores e identidade de cada local e anotar qualquer travada, com o lugar.

### Commits sugeridos (61 arquivos)

1. `assets(serra): add CC0 industrial models for the installations` — dez modelos novos e seus `.import` em `game/assets/environment/serra/workshop/{city,factory}/` (20)
2. `art(serra): generate intake, repeater and industrial yard scenes` — `tools/art/build_serra_installations.gd`, `game/assets/environment/serra/shaders/serra_installation.gdshader` e `.uid`, `game/assets/environment/serra/installations/`, `game/scenes/world/{captacao,repetidor,patio_industrial}_serra.tscn` (27)
3. `feat(serra): place installations and prewarm their materials` — `game/scripts/{serra_art,serra_dressing,serra_exploration,visual_warmup}.gd`, `game/tests/smoke_test.gd` (5)
4. `docs: record WP-03D installations` — `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`, `docs/wp03d/`, `game/assets/environment/serra/ART_ASSETS.md` (9)

### Próximo passo

Playtest do responsável. Com ele, decidir os serviços na Serra (usando os três pontos marcados e o `SessionController` existente) e os polimentos. Nenhum pacote seguinte foi iniciado.

## Handoff do WP-03E

**29/11/2026 · Claude Code local · Windows 11 · Godot 4.7.2 · RX 9070 XT.** `feat/demo-world-redesign`, a partir de `9d21a5e` com a árvore limpa. Sem operações de escrita no Git. Terreno, `serra_exploration.tscn`, instalações, física, câmera, van, turbo, partículas, limites e `project.godot` não mudaram; nenhum asset novo. O editor ficou aberto: importação e testes rodaram em cópias. **Recarregue o projeto antes de jogar.**

### O plantão

| Momento | O que acontece |
|---|---|
| Preparo | "A captação parou de responder. Suba ao repetidor para ler a falha." sobre a tela de preparo; a van é liberada logo depois, sem contagem |
| Repetidor | Passagem pelo acesso do portão: diagnóstico em movimento, lâmpada do poste vira verde, mensagem da falha |
| Pátio | Parar na vaga do gerador (até 1,2 m/s por 0,6 s): módulo embarca, a bancada perde o módulo e a luz; "Módulo a bordo" e, na saída, a dica das duas passagens |
| Captação | Parar (até 0,8 m/s) e segurar E/X por 1,5 s: barra no HUD e manômetro enchendo; interrupção explicada; ao concluir, manômetro cheio e lâmpada verde por 3,5 s |
| Relatório | Abastecimento, tempo de atendimento (sem preparo nem pausa), distância válida, maior salto se houve, sugestão neutra da outra passagem; `Repetir plantão` (focado) e `Menu` |

Volumes: repetidor, retângulo de 9,2 × 9 m alinhado ao portão; pátio e captação, círculos de 3,8 m. Teleporte, R e resgate não concedem progresso: a passagem exige entrar de fora e a parada exige voltar a dirigir. O `MapLimits` continua dono da recuperação.

### Como funciona e arquivos

- `scenes/serra_plantao.tscn` herda `serra_exploration.tscn`. Novos: `scripts/plantao_{mission,point,effects,hud,results}.gd` e `tests/plantao_test.gd`.
- Alterados: `session_controller.gd` (três opções, com o padrão antigo: `manage_recovery`, `countdown_seconds`, `results_delay`), `serra_exploration.gd` (`session_controller_path`: com controlador, ele comanda entrada, estado e motor), `repair_antenna.gd` (malha e área opcionais), `main_menu.gd` (plantão como entrada principal), `smoke_test.gd`.
- Os efeitos usam o shader das instalações, já preparado no aquecimento; nenhum material compartilhado mudou.

### Testes executados (automação, na Godot)

- Cópia limpa: importação sem erros ou avisos; `smoke_test.gd` 107 verificações e 0 falhas (antes: 105); `serra_terrain_test.gd` 0 falhas (antes: 0); `plantao_test.gd` 54 verificações e 0 falhas (ordem, três ações, cancelamento e retomada, conclusão única, pausa, R, reinício, resgate, relatório, segunda partida limpa e menu). Nenhum `ERROR` ou `WARNING` nos logs.
- **Viagens completas pelo menu, dirigidas pelo piloto automático com as ações do jogo e a tecla E** (1920 × 1080, VSync ligado, 165 Hz). Rodada final, no código entregue, sem nenhum reposicionamento: **vau** (ida pela estrada ao repetidor) 3 min 38 s, 2,37 km; **contorno pela estrada sul** (ida pelo corta-serra) 3 min 10 s, 2,31 km. Três etapas, um só V8, van liberada 18,3–18,4 s após o clique (menos de 20 ms depois do preparo), pior quadro 6,9 ms. `Repetir plantão` abriu uma segunda partida limpa em rodadas anteriores.
- Rodadas anteriores concluíram com um reposicionamento do piloto na saída do repetidor (o roteiro automático não dava ré); duas delas tiveram quadros isolados de 73–85 ms. Medição à parte, em seis partidas: em torno de cada interação (diagnóstico, embarque, dica, instalação e relatório) o pior quadro ficou em 3,3 ms, com um de 29 ms num relatório.
- **Casos com janela** (`1920 × 1080` e `1280 × 720`), 22 verificações, 0 falhas: cena aberta direto; destino atrás da câmera; primeira troca de lama e água (pior quadro 6,8 ms); R; árvore; salto (provocado pelo teste, entra no relatório); borda em turbo; repetidor pelo leste; pausa e reinício na etapa 2; pátio e captação fora do eixo; saída no meio da instalação; retomada; um só V8. Entre os casos a van foi reposicionada pelo teste.
- **Controle:** apenas eventos simulados (menu, X para instalar, direcional e A no relatório). Controle físico não testado. Áudio em driver Dummy: sem escuta humana.

### Ajustes feitos durante a validação

- Chegando ao repetidor pelo leste, a van prendia no poste direito do portão antes de alcançar o volume: o volume foi ampliado até a beira da estrada, sem passar para o lado de fora da cerca.
- O módulo sumia atrás da van na vaga: ganhou haste com luz, que apaga no embarque.
- Margens do menu reduzidas para caber o novo botão.

### Desempenho (1920 × 1080, VSync desligado, três passagens dirigidas, antes → depois)

"Antes" é a exploração em `9d21a5e`; "depois", o plantão em andamento.

| Trecho | P95 (ms) | P99 (ms) | Máximos (ms) | Desenhos |
|---|---:|---:|---|---:|
| Estrada | 2,24 → 2,35 | 2,45 → 2,54 | 4 / 3 / 29 → 4 / 3 / 3 | 497 → 505 |
| Mata | 2,46 → 2,54 | 2,85 → 2,89 | 4 / 3 / 4 → 4 / 32 / 4 | 462 → 470 |
| Instalação (pátio) | 1,26 → 1,34 | 1,42 → 1,50 | 3 / 11 / 64 → 4 / 2 / 3 | 425 → 434 |
| Travessia (vau e lama) | 1,41 → 1,48 | 1,58 → 1,65 | 3 / 3 / 5 → 3 / 25 / 3 | 420 → 432 |

Pior alta de P95: 6% (cerca de 0,1 ms). Nenhum quadro acima de 50 ms depois. Carga 18,6 → 18,6 s; reinício 9,9 → 9,3 s. A exploração, medida de novo, ficou igual à base. Editor aberto durante as medições. Máquina modesta não medida.

### Exportação Windows

Exportação release com o preset `Windows Desktop` existente para uma pasta fora do repositório, sem erros nem avisos: `Van4x4.exe` (104 MB) e `Van4x4.pck` (21 MB). O executável abriu no menu e fechou sem erros. O plantão **dentro do pacote** foi aberto pelo botão usando o binário do editor com `--main-pack`: preparo concluído, três pontos e van liberada. O template oficial não aceita abrir uma cena pela linha de comando, então jogar o plantão no `.exe` fica para o teste humano. O preset ainda exporta `tests/` e `audio/demo/` (WP-06). A apresentação também pode ser feita pelo editor (F5).

```powershell
godot --headless --path game --export-release "Windows Desktop" "<pasta externa>\Van4x4.exe"
```

### Capturas reais

[Partida](wp03e/01-partida.jpg) · [Torre e repetidor](wp03e/02-repetidor.jpg) · [Coleta no pátio](wp03e/03-coleta.jpg) · [Escolha da margem](wp03e/04-escolha.jpg) · [Bomba antes e depois](wp03e/05-bomba.jpg) · [Resultado](wp03e/06-resultado.jpg)

### Pendências e limitações

- Diversão, clareza, conforto, áudio e controle físico dependem do playtest humano.
- O relatório não nomeia o caminho tomado (cortado por decisão do pacote); a sugestão é neutra.
- Depois de ler a falha em velocidade, a van fica dentro do cercado do repetidor, com a torre à frente: é preciso curvar ou dar ré.
- Sem janela, colisões da mata não valem: árvore, borda e travessia foram testadas com janela.
- Carga de cerca de 18 s no primeiro plantão (igual à exploração).
- A distância das viagens inclui as manobras do piloto automático; tempos humanos serão outros.

### Roteiro de playtest (2 a 3 pessoas, sem orientar)

1. Recarregar o projeto; F5 → `Plantão da Serra`. Anotar o tempo até a pessoa entender o problema e o primeiro destino (meta: 15 s depois de assumir a van).
2. Observar: primeira hesitação, pedidos de ajuda, se termina sozinha e o tempo total.
3. Perguntar: o que mudou na bomba? Qual margem escolheu e qual tentaria agora?
4. Registrar se pede para repetir sem ser perguntada.
5. Responsável: conforto da câmera, som do motor na parada e no fim, e uma volta com controle físico.

### Commits sugeridos

1. `feat(session): allow no countdown, delayed results and external recovery` — `game/scripts/{session_controller,serra_exploration,repair_antenna}.gd` (3)
2. `feat(shift): add the Serra water-supply shift` — `game/scenes/serra_plantao.tscn`, `game/scripts/plantao_{mission,point,effects,hud,results}.gd` e `.uid` (11)
3. `feat(menu): open the shift from the main menu and cover it with tests` — `game/scripts/main_menu.gd`, `game/tests/{smoke_test,plantao_test}.gd`, `plantao_test.gd.uid` (4)
4. `docs: record WP-03E` — `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`, `docs/wp03e/` (8)

Comandos dos testes, na raiz: `godot --headless --path game --script res://tests/<smoke_test|plantao_test|serra_terrain_test>.gd`.

### Próximo passo

Playtest humano em 01/12, um ajuste principal, regressão, exportação e congelamento. Nenhum outro pacote foi iniciado.

## Handoff do WP-04A

**30/11/2026 · Claude Code local (Windows, Godot 4.7.2, Compatibility, RX 9070 XT).** Branch `feat/demo-world-redesign`, HEAD `9d21a5e`, sobre as alterações do WP-03E, que seguem sem commit e foram preservadas. Editor aberto: importação e testes em cópias isoladas; **recarregar o projeto antes de jogar**. Pedido a partir de três gravações do responsável (van deslizando em encosta; patamar de 86/129 km/h; árvores que quase param a van).

### Causas confirmadas no código e medidas antes de mudar

| Sintoma | Causa |
|---|---|
| Van não para em encosta | Sem comando só havia arrasto `0,12·v`; nada compensava a gravidade no plano. De lado, o equilíbrio era `g·sen θ / 7` de deslizamento permanente |
| Espaço piorava | O freio de mão trocava a aderência lateral de 7 para 1,4 em qualquer velocidade: de lado, o deslizamento ficava 5 vezes maior. À frente, o freio de 3,6 m/s² perdia para rampas acima de ~22° e, abaixo disso, deixava um rastejo |
| 86 e 129 km/h cravados | `move_toward` levava a velocidade a um alvo fixo (24 e 36 m/s). Acima do alvo (fim do turbo, descida) o controlador **freava** com até 13 m/s² |
| Derrapagem longa capotava | Ao soltar o freio, a aderência voltava de uma vez: até 133 m/s² laterais, aplicados abaixo do centro de massa |
| Árvores quase paravam a van | O tronco sólido resolvia o contato antes de o sensor (folga de 9 cm; a van anda 40 a 60 cm por passo) avisar a quebra. A árvore caía, mas o embalo já tinha sumido |

### O que mudou

- **Estacionamento** (`van_controller.gd`): sem acelerador, ou com freio de mão, abaixo de 2,5 m/s (3,5 com o freio) e com a van apoiada, um atrito estático anula velocidade no plano, gravidade e suspensão, limitado por `atrito × força normal`. Rampa além do limite, batida, ar e capotamento continuam dinâmicos. Nada é congelado.
- **Motor por curva:** empurrão forte na saída, `1 - (v/topo)³`, igual à resistência na velocidade nominal e nulo 12% acima. Resistência seca `0,6 + 0,0022·v²`. Turbo entra em 0,25 s e sai em 0,5 s. Trava de segurança em 55 m/s.
- **Derrapagem:** aderência reduzida só em movimento (2 a 7 m/s), volta em ~0,45 s; força lateral limitada a 26 m/s², dos quais até 13 inclinam a carroceria.
- **Pisos** (`serra_surfaces.gd`, novo): terra, pasto e rocha pela mesma conta que pinta o terreno; consulta fixa por passo. Antes só lama e água diferiam. Protótipo e cenas sem a consulta tratam tudo como terra.
- **Árvores** (`nature_interactions.gd`): a forma da van é projetada 1,6 passo à frente numa camada só de troncos; com velocidade suficiente o tronco sai antes do contato e a van paga uma fração do embalo, com pequeno desvio e balanço. Devagar nada muda. Rochas, prédios, cercas e limites não foram tocados.

### Parâmetros

| Parâmetro | Antes | Depois |
|---|---|---|
| `acceleration` | 9,0 constante | 10,5 na saída, decrescente |
| `max_speed` | 24 m/s, teto | 26,4 m/s, equilíbrio na terra |
| `turbo_multiplier` / `turbo_max_speed` | 2,0 / 36 m/s | 1,5 / 38 m/s |
| Resistência seca | `0,12·v` | `0,6 + 0,0022·v²` (novos `rolling_resistance`, `air_drag`) |
| Freio de mão, desaceleração | 3,6 m/s² | 7,2 em baixa, 3,6 acima de 10 m/s |
| Atrito de estacionamento | não existia | 0,55 sem comando; 0,75 com freio; lama ×0,45; água ×0,75 |
| Pasto (topo / rolamento / aderência) | igual à terra | ×0,91 / +0,45 / ×0,78 |
| Rocha (topo / rolamento / aderência) | igual à terra | ×0,87 / +0,25 / ×1,15 |
| Lama e água | potência 0,78 e 0,6; arrasto 0,42 e 0,8 | **preservados** |
| Árvore: velocidade mantida (nova) | só o que sobrava do choque | 90% (fina) a 78% (grossa); até 96% de raspão; sequência cobra metade |
| `break_speed` | 7 m/s | 7 m/s |

### Resultados (antes → depois)

**Repouso, 10 s** (relevo real, 5 pontos por faixa de 0 a 25°; zonas de lama e vau):

| Situação | Antes | Depois |
|---|---|---|
| Sem comando, 0 a 25° | 6,6 a 156 m | ≤ 3 mm, velocidade residual ≤ 0,001 m/s |
| Freio de mão, 0 a 25° | 0,3 a 21 m | ≤ 3 mm |
| Lama e vau | até 8 m | 0 |
| Rampa sintética 15° de lado, freio de mão | 18 m | 0 |
| Rampa sintética 35°, freio de mão | 52 m | 0 |
| Frear em 12° e 22° e soltar (5 s depois) | descia 28 a 52 m | 0 |
| Extremos | escorregava | continua: sem comando acima de ~29°, freio acima de ~37°, lama sem comando acima de ~14° |
| Partida em subida de 25°, 3 s | 15,7 m | 24,4 m |

**Aceleração** (plano sintético):

| Medida | Antes | Depois |
|---|---|---|
| 0–30 / 0–60 / 0–80 km/h | 1,00 / 2,12 / 2,94 s | 0,88 / 1,84 / 2,86 s |
| Cruzeiro / pico do turbo | 86,2 / 129,3 km/h | 95,0 / 136,1 km/h |
| Pior desaceleração ao acabar o turbo | -13,3 m/s² | -3,6 m/s² |
| 15 s sem acelerador a partir do cruzeiro | 86 → 14 km/h | 95 → 30 km/h |
| Descida de 8° / 15° acelerando | 86 / 86 km/h | 101 / 106 km/h |
| Descida de 15° sem acelerar (8 s) | 75 km/h | 93 km/h |
| Subida de 10 / 20 / 30° | 86 / 86 / 80 km/h | 89 / 82 / 74 km/h |
| Cruzeiro terra / pasto / rocha | 86 em todos | 95 / 85 / 82 km/h |
| Lama: cruzeiro / pico do turbo | 59,8 / 108,7 | 60,0 / 108,8 km/h |
| Água: cruzeiro / pico do turbo | 21,2 / 35,5 | 21,3 / 34,5 km/h |
| Freio de mão 1,5 s a 22 e 34 m/s: inclinação | 96° e 145° (capotava) | 4° e 4° |
| Curva a fundo a 36 m/s: inclinação | 104° (capotava) | 4° |
| Recuperar aderência após soltar | 0,3 a 0,4 s, em tranco | 0,5 a 0,6 s |

**Árvores** (mata real, 9 troncos finos, médios e grossos; velocidade horizontal mantida 0,33 s após o contato):

| Impacto | Antes | Depois |
|---|---|---|
| Frontal 12 a 36 m/s | maioria 2 a 21% (alguns 91 a 98%, quando o sensor chegava antes) | 74 a 87% |
| Frontal ~8 m/s | maioria 5 a 21% | 73 a 86% quando chega acima de 7 m/s |
| De raspão, 12 a 36 m/s | 10 a 98% | 80 a 88% |
| Van de lado, 12 a 36 m/s | 1 a 39% | 17 a 67% (a maior perda é dos pneus) |
| Devagar (até ~7 m/s) | para no tronco | para no tronco; 6 de 6 saíram de ré |
| Corredor de 6 árvores, 75 m, entrando a 12 m/s | mínimo 10 km/h, não terminou em 6 s | mínimo 43 km/h, 4,2 s |
| Idem a 24 m/s | mínimo 6 km/h, não terminou | mínimo 58 km/h, 3,7 s |
| Idem com turbo | mínimo 5 km/h, não terminou | mínimo 82 km/h, 2,7 s |

Nenhum caso atravessou árvore intacta nem ganhou velocidade no impacto.

### Testes executados (automação, na Godot)

- `smoke_test` 107/0, `serra_terrain_test` 0 falhas, `plantao_test` 54/0 e o novo `driving_feel_test` 13/0, sem `ERROR` nem `WARNING`. O teste novo reprova 7 verificações no código anterior.
- **Plantão completo por piloto automático, com janela:** vau 217 s / 2,36 km; contorno 189 s / 2,29 km; 3/3, sem reposicionar; paradas no pátio e na captação a 0,00 m/s. Na primeira rodada cada trajeto precisou de um reposicionamento: o piloto saía do repetidor ainda de ré, girava com o volante no batente e raspava no cercado. Corrigi a manobra **do script** (matar o embalo da ré antes de seguir); o jogo não mudou entre as rodadas.
- **Bordas do plantão:** 22 verificações, 0 falhas (limite, R, salto provocado, pausa, reinício, chegadas tortas, instalação interrompida, controle simulado). A van é reposicionada entre os casos.
- **Marchas do motor** (áudio não alterado): as mesmas 3 trocas nos mesmos instantes; as velocidades acompanham o novo topo. Não houve escuta.
- Bancadas próprias de rampa, relevo real, árvores e marchas ficaram fora do repositório.

### Desempenho (1920 × 1080, VSync desligado, três passagens dirigidas)

A máquina ficou mais lenta durante a sessão (o código antigo passou de P95 2,45 para 3,78 ms na estrada, e a carga de 19 para 29 s; causa não identificada). A comparação válida é a das rodadas feitas em sequência.

| Trecho | P95 antes → depois (2 rodadas) | P99 antes → depois |
|---|---|---|
| Estrada | 3,78 → 3,57 e 4,09 ms | 6,21 → 5,22 e 6,28 ms |
| Mata | 4,17 → 3,82 e 3,97 ms | 6,11 → 5,76 e 6,03 ms |
| Instalação | 3,15 → 2,95 e 3,10 ms | 5,41 → 3,55 e 4,82 ms |
| Travessia | 2,87 → 2,79 e 2,92 ms | 4,71 → 4,37 e 5,01 ms |

Medianas por trecho. Máximo 17 → 22 ms, nenhum quadro acima de 50 ms; mesmas chamadas de desenho; carga 29,0 → 28,7 e 28,3 s. A leitura de piso custa ~3 µs por passo (8 a 18 ms na montagem); a consulta de troncos só roda acima de 7 m/s.

### Limitações e pendências

- Diversão, controle a 95–137 km/h, conforto da câmera, som e controle físico **não validados**; máquina modesta não medida.
- O piloto automático dirige o plantão a até 15 m/s: alta velocidade nas curvas da Serra só foi exercitada em bancada e no corredor de árvores.
- Capotar só no volante ou na derrapagem em terreno plano praticamente acabou; relevo e saltos continuam capotando. Reverter: `ROLL_LATERAL`.
- Subidas fortes ficaram mais lentas no topo (30°: 80 → 74 km/h), embora a arrancada nelas esteja mais forte.
- Soltar o acelerador abaixo de ~9 km/h agora freia e estaciona.
- No controle, o gatilho pela metade agora dá meio empurrão (antes qualquer toque acelerava a fundo).
- Protótipo de serviços e cenas legadas herdam a nova física e a quebra de árvores.
- `serra_surfaces.gd` repete as fórmulas de cor do terreno: mudar o gerador exige atualizar os dois.
- Exportação Windows não refeita neste pacote.

### Roteiro de playtest (curto)

1. Recarregar o projeto, F5 → `Explorar a Serra`.
2. Na encosta ao lado da oficina: soltar tudo; segurar Espaço; rolar devagar e segurar Espaço; derrapar rápido e soltar.
3. Em reta e descida: acelerar até estabilizar, turbo, soltar o turbo, soltar tudo. O embalo convence?
4. Mata: encostar devagar numa árvore e sair de ré; atravessar várias em alta e com turbo. Diverte ou ainda pune?
5. Comparar estrada, pasto, pedra, lama e vau; fazer curvas fechadas acima de 100 km/h.
6. Completar o `Plantão da Serra`, parando no pátio e na captação. Conferir som do motor e controle físico.

### Arquivos do WP-04A

`game/scripts/van_controller.gd`, `game/scripts/nature_interactions.gd`, `game/scripts/serra_exploration.gd` (3 linhas; o resto é do WP-03E), `game/scripts/serra_surfaces.gd` (+`.uid`), `game/tests/driving_feel_test.gd` (+`.uid`), `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`.

### Commits sugeridos

Fazer antes os do WP-03E. Em `serra_exploration.gd`, deixar fora do commit do WP-03E o `const Surfaces` e a atribuição de `surface_source` (seleção de linhas no GitHub Desktop); os documentos podem ir juntos no último.

1. `feat(driving): park on slopes, keep momentum and soften drift recovery` — `van_controller.gd`
2. `feat(driving): tell grass and rock apart from the dirt road` — `serra_surfaces.gd` e `.uid`, `serra_exploration.gd` (depois do 1)
3. `feat(trees): break trunks before contact and keep part of the speed` — `nature_interactions.gd`
4. `test: cover parking, speed curve and tree impacts` — `driving_feel_test.gd` e `.uid`
5. `docs: record WP-03E and WP-04A` — `docs/`

Teste novo, na raiz: `godot --headless --path game --script res://tests/driving_feel_test.gd`.

### Próximo passo

Playtest humano do roteiro acima e um ajuste de calibração. Nenhum outro pacote foi iniciado.

## Handoff do redesign da van

**30/11/2026 · Claude Code local (Windows, Godot 4.7.2, Compatibility, RX 9070 XT).** Branch `feat/demo-world-redesign`, a partir de `7f47823` (árvore limpa). Editor aberto: geração, importação e testes em cópias isoladas; **recarregar o projeto antes de jogar**. Referências enviadas pelo responsável usadas só como inspiração; nenhum asset externo.

### Por que a van lia como jipe

Rodas grandes e saltadas para fora; assoalho a 0,64 m do chão; carroceria curta (4,1 m) e alta; laterais lisas, sem janelas; rack preto grosso 22 cm acima do teto; capô quadrado sem grade característica; letreiro “24/7 REPAIRS” grande nas laterais.

### O que mudou

| Item | Antes | Depois |
|---|---|---|
| Comprimento desenhado | ~4,14 m | ~4,50 m |
| Silhueta | caixas separadas de cabine, baú e capô | casca única com capô baixo, para-brisa inclinado, teto abaulado e quinas chanfradas |
| Altura | assoalho a ~0,64 m, rack a ~2,2 m do chão | assoalho a ~0,50 m, saia dianteira e estribos mais baixos, rack a ~2,0 m |
| Rodas | cilindro com cubo e tacos retos, face externa a 1,20 m do eixo | pneu com flanco cheio, ombro, duas fileiras de garras, roda de aço creme e calota; recolhida 17 cm |
| Rack | moldura e escada grossas | dois trilhos finos e quatro travessas rentes ao teto |
| Pintura | creme e azul com filete laranja | vinho e creme em duas cores, frisos cromados, ferrugem leve nos arcos, soleira e calha, poeira embaixo |
| Janelas | vidros só na cabine | cabine com quebra-vento, duas laterais traseiras e duas nas portas de trás |
| Frente | grade escura simples | grade cromada, quatro faróis retangulares empilhados, para-choque com garras e engrenagem amarela no centro |
| Traseira | duas lanternas e plaqueta | portas duplas com dobradiças, lanternas em pé, plaqueta `Van LG-01` no canto inferior direito e escapamento aparente |
| Textos | “24/7 REPAIRS” e LG-01 nas laterais | laterais sem texto |

**Técnica:** `tools/art/build_van_meshes.gd` gera `van_body.res` (5.782 triângulos) e `van_wheel.res` (1.320, compartilhada pelas quatro rodas), com cor por vértice. Um só shader (`van_paint.gdshader`, sem especular, como o das instalações) faz ferrugem, desbotamento e poeira por posição; os ajustes ficam em `van_paint.tres`. Sem textura nova: o texto da plaqueta é geometria feita com a Barlow Condensed do projeto. Em `van_prototype.tscn` saíram os cerca de 35 nós de detalhe, MultiMeshes, Label3D e malhas embutidas; entraram a carroceria e um nó `Tire` sob cada `WheelVisual`.

**Preservado:** colisor, massa, centro de massa, posições e alcance dos quatro raios, raio físico das rodas (0,45 m), nomes `WheelVisual` e `BodyMesh`, partículas e todos os scripts.

### Verificações (automação, na Godot)

- `smoke_test` 107/0, `serra_terrain_test` 0 falhas, `plantao_test` 54/0, `driving_feel_test` 13/0, sem `ERROR` nem `WARNING`.
- **Bancada de direção determinística** (repouso, frenagem, aceleração, derrapagem, rampas, voo e capotamento): arquivo de resultados idêntico, byte a byte, antes e depois.
- **Plantão pelo vau, piloto automático com janela:** três repetições seguidas (van nova, antiga e nova) concluíram 3/3 com os mesmos 213 s e 2.356 m. A rodada anterior a elas falhou: o piloto parou a 25 m da vaga do pátio; a causa não foi identificada e não se repetiu. O contorno não foi repetido.
- Capturas em ângulos fixos: frente, duas laterais, traseira, 3/4, alto, detalhes dos emblemas e do pneu, três pontos pela câmera do jogo, e rodas no batente, soltas e esterçadas.

### Desempenho (1920 × 1080, VSync desligado, três passagens, medianas; rodadas alternadas antes e depois)

| Trecho | P95 rodada 1 | P95 rodada 2 | P99 rodada 2 | Chamadas de desenho |
|---|---|---|---|---|
| Estrada | 2,42 → 3,29 ms | 2,40 → 2,33 ms | 2,61 → 2,53 ms | 505 → 410 |
| Mata | 2,56 → 3,56 ms | 2,54 → 2,51 ms | 2,90 → 2,85 ms | 469 → 374 |
| Instalação | 1,38 → 2,68 ms | 1,37 → 1,33 ms | 1,52 → 1,49 ms | 434 → 339 |
| Travessia | 2,94 → 2,00 ms | 1,49 → 1,47 ms | 1,66 → 1,61 ms | 431 → 333 |

A primeira rodada oscilou nos dois sentidos (a travessia antiga marcou 2,94 e depois 1,49 ms); a segunda e a medição só da travessia (16 passagens de cada, P95 1,47–1,50 contra 1,50–1,56 ms) mostram empate. Carga: 19,7 e 18,6 s antes, 18,7 e 18,2 s depois.

**Picos:** nas passagens completas, a van nova teve um quadro de 62 ms na travessia em cada rodada (antiga: até 34 ms). Na medição só da travessia, nenhum quadro passou de 50 ms em nenhuma das duas (nova até 31 ms, antiga até 20 ms). Os picos caem em pontos diferentes; causa não identificada.

### Capturas (esquerda antes, direita depois)

![3/4 de frente](van-lg01/01-tres-quartos.jpg)
![Frente e traseira](van-lg01/02-frente-traseira.jpg)
![Laterais](van-lg01/03-lateral.jpg)
![Pela câmera do jogo](van-lg01/04-jogo.jpg)
![Detalhes](van-lg01/05-detalhes.jpg)

### Ajuste fino da traseira · 30/11

Pedido do responsável após conferir a van no editor. Só o gerador e `van_body.res` mudaram; roda, material, shader, cena e colisor ficaram iguais.

- Removida a placa branca vazia à esquerda; a plaqueta `Van LG-01` continua no canto inferior direito.
- Escapamento refeito: cano simples em ferro gasto que sai sob o assoalho, desce um pouco e passa 10 cm do para-choque, com boca reforçada e interior escuro. Antes ficava escondido sob o para-choque.
- **Para efeitos futuros:** a boca está em `(0,52; -0,088; 2,37)` no espaço da van (constante `EXHAUST_MOUTH` do gerador), voltada para `+Z` e cerca de 4° para baixo. Fumaça e fogo do turbo ainda não existem; nenhum nó foi criado.
- Conferido: `smoke_test` 107/0, terreno 0, `plantao_test` 54/0, `driving_feel_test` 13/0, sem `ERROR` nem `WARNING`; capturas no jogo. As cinco comparações acima foram refeitas com a traseira nova. Trajeto e desempenho não foram repetidos (92 triângulos a mais, mesma contagem de malhas).

![Traseira, antes e depois do ajuste](van-lg01/06-traseira.jpg)

### Limitações e pendências

- O desenho passa do colisor, que não mudou: cerca de 0,20 m à frente e 0,27 m atrás no para-choque, 0,37 m na ponta do escapamento (antes ~0,07 m). Encostando devagar num tronco ou parede, eles podem entrar um pouco.
- Em pouso forte, com a suspensão no batente, o pneu atravessa a borda do arco por um instante.
- As rodas ficaram 17 cm mais para dentro só no desenho; os pontos de apoio físico continuam onde estavam.
- A ilustração do menu ainda desenha a van antiga com “24/7 REPAIRS”, e o subtítulo do menu cita “SERVIÇO 24/7”: o menu estava fora do escopo.
- Protótipo e cenas legadas usam a mesma van e passam a mostrar a nova.
- Aprovação artística, leitura em movimento e máquina modesta não validadas. Exportação não refeita.

### Roteiro de conferência

1. Recarregar o projeto, F5 → `Explorar a Serra`.
2. Dirigir olhando a van pela câmera: proporção, cores sobre terra e pasto, leitura de longe.
3. Fazer curvas, saltos e a travessia com lama: rodas, arcos e partículas.
4. Parar de frente e de traseira junto a uma árvore e conferir o quanto o para-choque entra.
5. Julgar: parece uma van antiga de serviço? O desgaste está no ponto? Janelas demais para uma van de serviço?

### Commits sugeridos

1. `art(van): add the classic LG-01 body and chunky wheel meshes` — `tools/art/build_van_meshes.gd` e `game/assets/vehicles/lg_van/`
2. `art(van): use the new meshes in the van scene` — `game/scenes/van_prototype.tscn` (depois do 1)
3. `docs: record the van visual redesign` — `docs/`

Regerar as malhas, na raiz: `godot --headless --path game --script "$PWD/tools/art/build_van_meshes.gd"`, seguido de `godot --headless --path game --import`.

### Próximo passo

Aprovação artística do responsável e eventuais ajustes de forma ou cor. Nenhum outro pacote foi iniciado.

## Handoff do WP-04B

**30/11/2026 · Claude Code local (Windows, Godot 4.7.2, Compatibility, RX 9070 XT).** Branch `feat/demo-world-redesign`, a partir de `c5186bf` (árvore limpa). Editor aberto: importação e testes em cópias isoladas; **recarregar o projeto antes de jogar**. `van_controller.gd` e a física não foram tocados.

### O que mudou

| Área | Antes | Depois |
|---|---|---|
| Rodas | só as traseiras, um quadrado esfumado por superfície | quatro rodas independentes, três tipos cada (nuvem facetada, pedaço, jato); traseiras mais cheias; roda no ar não emite |
| Direção do jato | para trás | para trás do pneu; dianteira esterçada abre para o lado oposto à curva; derrapagem empurra para fora; ré inverte |
| Terra, grama, rocha | só a poeira | terra: nuvem volumosa e torrões; grama: talos verdes e pouca poeira; rocha: pedrisco claro; pouso levanta nuvem |
| Lama | bolinhas marrons | gotas compridas e torrões de vários tamanhos, para cima e para os lados; mais forte patinando em baixa; manchas na tela |
| Água | riscos verdes | entrada com coroa de jatos, névoa e anel de espuma proporcionais à velocidade; jatos nas quatro rodas; esteira; pneus pingam por ~2 s na saída; gotas na tela |
| Represa | espuma só na borda | cor um pouco mais viva, marolas claras e duas faixas de espuma na margem |
| Escapamento | sem efeito | fumaça em pulsos na marcha lenta, mais densa em aceleração; no turbo, chama com miolo azulado e faíscas; bafo escuro ao soltar |
| Velocidade | nada | riscos nas bordas a partir de ~54 km/h, apontando para onde a van vai |
| Campo de visão | fixo em 75° | até +10° com a velocidade e +4° no turbo, suave |
| Árvores | 8 lascas e 10 folhas pequenas | 30 lascas, 48 raminhos na cor da copa e serragem, mais fortes com a velocidade; três conjuntos em rodízio |
| Caixas, barris, cones | nada | estilhaços na cor do objeto (só onde há o observador de props: protótipo) |

### Decisões técnicas

- **Poucos shaders, vistos no preparo:** quatro novos em `assets/effects/` (nuvem, fragmento opaco, espuma, chama). Todo material de processo sai de três moldes (`fx_kit.gd`) e depois só muda números; trocar de piso muda valores e a malha do pedaço, nunca o shader. Preserva a correção do WP-03C.2.
- **Preparo gráfico:** os efeitos se anunciam no grupo `fx_warmup` e são desenhados num único passe (antes eram quatro, um por variante de superfície).
- **Emissores permanentes**, escondidos quando parados; nada é criado durante a condução. Teto teórico: ~820 partículas (antes ~130); na prática, bem menos.
- **Somente leitura:** raios, zonas, piso, velocidade e turbo que o controlador já calcula. Nenhum sistema físico novo.
- **Tela:** desenho 2D na camada 0, abaixo do HUD; objetivo, velocímetro e avisos ficam sempre limpos e o centro livre. Até 9 manchas de barro (1,2 a 2,6 s) e 16 gotas (0,5 a 1,3 s).
- **Boca do escapamento:** nó `ExhaustPoint` (Marker3D) em `(0,52; -0,088; 2,37)`, +Z 2,75° abaixo da horizontal; conferido em execução.
- Fora: luz dinâmica, distorção de calor, motion blur e marcas de pneu.

### Parâmetros de calibração

| Onde | Parâmetros |
|---|---|
| `VanPrototype/SurfaceParticles` | `intensity`, `front_share`, `min_speed`, `wet_time`, `lens_dirt_enabled`, `speed_lines_opacity` |
| `VanPrototype/ExhaustPoint` | `smoke_intensity`, `flame_length`, `flame_scale`, `afterburn_time` |
| `CameraRig` | `dynamic_fov`, `fov_speed_boost`, `fov_turbo_boost`, `fov_speed_range`, `fov_response` |
| `ImpactSplash` (represa) | `minimum_impact_speed`, `strong_impact_speed`, `impact_cooldown` |
| Código | tabela `STYLES` (cor e tamanho por piso), `speed_lines_range` em `screen_effects.gd`, tamanhos em `_burst` de `nature_interactions.gd` |

### Testes executados (automação, na Godot)

- Importação sem erros nem avisos; `smoke_test` uma vez: 107/0, sem `ERROR` nem `WARNING`.
- **Roteiro focal na Serra, com janela** (script fora do repositório, ações do jogo; a van é reposicionada entre os trechos): marcha lenta, aceleração, ré, seis acionamentos de turbo, esterçamento, quatro rodadas de terra, grama, rocha, lama e água, entrada na água a ~80 km/h, saída com turbo, corredor de árvores, pausa e reinício.
  - Quatro rodas emitindo; jato dianteiro oposto à curva nos dois lados; ré joga para a frente; no ar, nenhuma roda emite.
  - Parado contra um bloco com turbo ativo: fogo aceso, linhas de velocidade em zero e campo de visão em 75°.
  - Campo de visão: 75° parada, 76° a ~55 km/h, 85° a ~95 km/h com turbo; volta a 75°.
  - Pausa: fogo, manchas e linhas congelados (entre duas capturas mudam só folhagem e água, já animadas antes). Reinício: sem manchas, linhas, fogo ou rodas emitindo.
- **Outras cenas com a van:** protótipo (preparo ok, estilhaços da caixa recolhidos depois, impacto no lago antigo) e plantão (preparo ok, fogo e quatro rodas).
- Depois da medição de desempenho entraram três ajustes pequenos (recolher os estilhaços de props, remover uma variável sem uso e expor os parâmetros de tela); conferidos por importação e pelas duas outras cenas. O roteiro da Serra rodou antes do último deles.
- Não repetidos neste pacote: trajetos do plantão, `plantao_test`, `driving_feel_test`, terreno e exportação.

### Desempenho (1920 × 1080, VSync desligado, duas rodadas alternadas antes e depois)

| Trecho | P95 antes (rodadas 1 / 2) | P95 depois |
|---|---|---|
| Acionamentos de turbo | 3,85 / 3,07 ms | 3,98 / 3,79 ms |
| Trocas na terra | 3,69 / 3,20 | 3,57 / 3,15 |
| Trocas na grama | 2,72 / 2,44 | 2,92 / 2,60 |
| Trocas na rocha | 2,37 / 2,12 | 2,12 / 2,25 |
| Trocas na lama | 2,61 / 2,34 | 2,91 / 2,80 |
| Trocas na água | 2,89 / 2,55 | 4,07 / 2,60 |
| Entrada na água | 3,05 / 3,14 | 3,62 / 3,32 |
| Saída da água com turbo | 2,57 / 2,43 | 3,32 / 3,32 |
| Árvores | 4,40 / 4,10 | 4,38 / 5,05 |

- **Nenhum quadro acima de 25 ms** em trecho algum, antes ou depois; pior quadro 10 ms antes e 17 ms depois (um só, na lama). Turbo: máximo 9,4 ms no primeiro acionamento.
- Pelo número de quadros nos mesmos intervalos, o quadro médio sobe de 0,1 a 0,6 ms nesta GPU; o maior aumento é na saída da água com turbo (~1,7 → ~2,3 ms).
- Preparo: carga 27,4 / 26,1 → 24,1 / 21,2 s; reinício 13,4 / 13,1 → 11,2 / 11,5 s. A máquina está mais lenta que em sessões anteriores, inclusive com o código antigo; vale a comparação entre pares.

### Capturas reais (esquerda antes, direita depois)

![Poeira e pisos](wp04b/01-poeira-e-pisos.jpg)
![Lama](wp04b/02-lama.jpg)
![Água](wp04b/03-agua.jpg)
![Escapamento](wp04b/04-escapamento.jpg)
![Árvores](wp04b/05-arvores.jpg)

### Limitações e pendências

- Sensação, exagero e conforto **não validados por pessoas**; os efeitos não têm som.
- Máquina modesta não medida: nuvens e espuma são transparentes e sobrepostas. Primeiro corte: `intensity` e `smoke_intensity`.
- Pela câmera do jogo, fumaça e linhas de velocidade são discretas; a chama parece bem maior de lado que de trás.
- De perto, o capim lê como losangos finos.
- Partículas não colidem com chão, árvores ou carroceria: pedaços somem sob o terreno em rampas e a chama pode atravessar um tronco.
- Linhas de velocidade não aparecem quando a van anda em direção à câmera (ré).
- A espuma e a névoa do impacto cobrem parte da van por menos de um segundo nas entradas rápidas.

### Roteiro de playtest (curto)

1. Recarregar o projeto, F5 → `Explorar a Serra`.
2. Parado: olhar a fumaça. Arrancar, andar de ré, fazer curvas e derrapar na terra.
3. Pasto e encosta de pedra: dá para sentir a diferença?
4. Lama: atravessar rápido e depois acelerar quase parado. A sujeira na tela diverte ou atrapalha?
5. Represa: entrar a toda, atravessar virando e sair com turbo.
6. Turbo em reta e contra um obstáculo; conferir fogo, riscos e abertura da câmera (enjoa?).
7. Atravessar várias árvores; pausar no meio e reiniciar.
8. Anotar o que está exagerado, o que está tímido e se houve engasgo.

### Commits sugeridos

1. `feat(fx): add the low-poly effect kit, shaders and screen effects` — `game/assets/effects/`, `game/scripts/{fx_kit,screen_effects}.gd` e `.uid`
2. `feat(fx): rebuild wheel effects and add exhaust smoke and flames` — `game/scripts/{van_surface_particles,van_exhaust,visual_warmup}.gd`, `van_exhaust.gd.uid`, `game/scenes/{van_prototype,serra_exploration,game_session}.tscn` (depois do 1)
3. `feat(water): add impact crown, wake and shoreline foam` — `game/scripts/water_impact_splash.gd`, `game/scenes/water_impact_splash.tscn`, `game/assets/environment/serra/shaders/serra_water.gdshader` (depois do 2)
4. `feat(trees): throw splinters, leaf sprigs and sawdust on impact` — `game/scripts/nature_interactions.gd` (depois do 1)
5. `feat(camera): widen the field of view with speed` — `game/scripts/camera_follow.gd`
6. `docs: record WP-04B` — `docs/`

### Próximo passo

Playtest do roteiro acima e um ajuste de calibração. Nenhum outro pacote foi iniciado.

## Handoff do WP-04C

**30/11/2026 · Claude Code local (Windows, Godot 4.7.2, Compatibility, RX 9070 XT).** Branch `feat/demo-world-redesign`, a partir de `6d68a69` (árvore limpa). Editor aberto: importação e testes em cópias isoladas; **recarregar o projeto antes de jogar**. Física da van, modelo, terreno, instalações, menus e áudio não foram tocados.

### Causas dos problemas do vídeo (playtest de 30/11)

- **Pontuação no meio do tombo:** o monitor concedia o resultado 0,8–1,2 s depois do primeiro contato confirmado. Raspar a carroceria contava como chão, então a nota saía com a van ainda rolando ou de cabeça para baixo, e a decolagem seguinte abria outra sequência. Giros só valiam no ar e o giro horizontal não contava.
- **Van escondida na mata:** as copas não têm colisão e os troncos são ignorados pela câmera de propósito; nada impedia a folhagem de cobrir a tela.
- **Van escondida por pedra:** havia uma única linha de visão, 1,2 m acima da van; a carroceria podia sumir com essa linha livre.
- **Enquadramento instável:** o rumo seguia a carroceria sempre que ela ficava momentaneamente de pé, sem afastamento em saltos.

### Câmera

| Situação | Comportamento |
|---|---|
| Condução normal | acompanhamento, relevo, subidas e FOV como antes; as duas linhas "Obstáculo" e "Mata" também atuam |
| Entrada na acrobacia | 0,3 s no ar, tombada ou girando forte; transição de 0,45 s |
| Durante | horizonte sempre nivelado; rumo segue o **deslocamento** (acima de 5 m/s; inversão só se durar 0,6 s), girando no máximo 100°/s; braço 50% mais longo e 1,8 m mais alto; olhar um pouco à frente e na direção do pouso |
| Obstáculo | relevo ou pedra escondendo a carroceria: sobe até 6 m; se ainda cortar, encurta o braço (amortecido na acrobacia) |
| Mata e pedras à frente | copas, troncos, cogumelos e pedras entre a lente e a van se dissolvem em pontilhado (`see_through.gdshaderinc`); **vale também na condução normal**; sombras ficam inteiras |
| Saída | 0,5 s de pé, apoiada e sem girar; volta em 1,4 s |
| R e resgate | encaixe imediato, como antes |
| Pouso | mergulho curto (até 0,4 m e 1,8°), proporcional à queda entre 6 e 18 m/s, some em ~0,4 s; pousos seguidos em menos de 1,2 s saem a 35% |

A nuvem de poeira das rodas no pouso agora dura de 0,15 a 0,45 s conforme a queda (antes 0,22 s fixos).

### Sequências: início, continuidade e fim

- **Armar:** 0,25 s de pé com pelo menos duas rodas apoiando carga.
- **Começa** ao sair do chão ou ao tombar a 4 m/s ou mais.
- **Continua** por quiques, toques curtos, novos saltos, capotamentos no chão e derrapagem até a recuperação.
- **Termina** no que vier primeiro: 1,1 s sob controle (até 35°, duas rodas carregadas, pouco giro) · 1,0 s quase parada em qualquer posição · 3 s sem voo, giro, tombo ou pancada · teto de 40 s.
- **Uma única vez.** Para abrir outra, a van precisa voltar às rodas: presa ou desvirada devagar, nada conta.
- **R, resgate ou congelamento:** em pleno voo, descarta; depois de já ter tocado o chão, concede o que foi feito, **sem** bônus de recuperação.

### Contagem e pontos

- **Salto:** voo de 0,35 s ou mais com giro completo, ou 3 m com 0,55 s sem tocar nada. Toque de menos de 0,12 s não divide o voo.
- **Capotamento e mortal:** volta de 330° ou mais, no ar ou rolando no chão. **Giro horizontal:** só no ar. Os ângulos vêm da diferença de orientação (sem Euler) e volta incompleta zera quando a van assenta.
- **Distância e tempo:** só dos saltos válidos.
- **Pontos:** (metros × 10 + segundos no ar × 50 + capotamentos e mortais × 400 + giros × 300) × combo + pouso (150 limpo ou firme, 100 brutal ou capotou) + 250 "AINDA DE PÉ" (duas façanhas ou mais, terminando de pé).
- **Combo:** façanhas = saltos + voltas; multiplicador 1 + 0,5 por façanha extra, até 4.
- **Estrelas:** 2 a partir de 350 pontos, 3 a partir de 900 (limites mantidos).
- **Tela:** pontos provisórios, chamada da última façanha (SALTO, SALTO INSANO a partir de 30 m, CAPOTAMENTO, MORTAL, GIRO COMPLETO), distância, tempo, contagem e combo; no fim, resultado animado, mais demorado em combos grandes. O relatório do plantão passou a mostrar giros e melhor combo; o do protótipo ganhou o contador de giros no ar.

### Warnings

| Aviso | Correção |
|---|---|
| `fx_kit.gd:19` SHADOWED_VARIABLE | parâmetro `process` renomeado para `motion_material` |
| `serra_art.gd:285` INCOMPATIBLE_TERNARY | escolha entre shader e material escrita com tipo `Resource` |
| `plantao_results.gd:39` INTEGER_DIVISION | o truncamento é desejado (minutos inteiros): `floori` explícito |

### Parâmetros

| Onde | Parâmetros |
|---|---|
| `StuntRewards/StuntMonitor` | grupos Voo, Fim da sequência, Giros, Pouso e Pontuação (`control_window`, `rest_window`, `idle_limit`, `maximum_duration`, `points_*`, `combo_step`, `maximum_multiplier`, `recovery_bonus`, estrelas…) |
| `CameraRig` | `stunt_camera`, `wild_delay`, `wild_distance`, `wild_height`, `wild_turn_speed`, `wild_return_time`, `reveal_lift`, `landing_shake`, `landing_speed_range`, `landing_drop`, `landing_tilt` |
| `ArtLayer` (Serra) | `see_through` (0 desliga a janela de visão), `van_path` |
| `StuntRewards` | `result_duration` |

Removidos do monitor: `landing_observation_time`, `landing_timeout` e os `stable_*` (nenhuma cena os alterava).

### Testes executados (automação, na Godot)

- Importação sem erros nem avisos.
- Novo `tests/stunt_sequence_test.gd` (amostras sintéticas, headless): 41/0. Condução normal, salto, quiques, segundo salto, tombo até parar invertida, balanço preso, giro e mortal, zerinho, desvirar parado, R no ar e após o toque, reposicionamento e tombo sem fim.
- `smoke_test` e `plantao_test`: 0 falhas, sem `ERROR` nem `WARNING`.
- **Warnings:** 47 scripts recarregados na cópia de teste com 13 tipos de aviso tratados como erro, nenhum reprovado. Controle: as versões anteriores dos três arquivos são reprovadas exatamente nas linhas do print.
- **Cenários focais com janela** (script fora do repositório; a van é posta no ponto e lançada com velocidade e giro iniciais):
  - Plano, subida e descida do circuito: nenhum resultado nem painel; câmera sem modo de acrobacia nem balanço.
  - Salto simples: um resultado (12,3 m, 0,8 s, pouso suave); câmera afasta e volta.
  - Três quedas de encosta (até 126 m, três saltos, dois capotamentos): um resultado cada, só depois de controlar ou parar; van sempre na tela, sem relevo ou pedra no caminho e sem salto de câmera (máximo 0,33 m num quadro, sem capturas).
  - Duas quedas na mata fechada: van visível nas 32 capturas. Na versão anterior, a mesma queda tem um quadro inteiro coberto pela folhagem.
  - Parada invertida: um resultado "capotou"; 9 s tentando sair não deram nada; R não pontuou.
  - R no ar: sequência descartada, zero pontos, painel e câmera normalizados.
  - Plantão a 1920 × 1080: painel de façanhas sem sobrepor objetivo nem velocímetro.
- Não repetidos neste pacote: trajetos completos, `driving_feel_test`, terreno e exportação.

### Desempenho (1920 × 1080, VSync desligado, van parada, duas rodadas alternadas)

| Ponto | P95 antes (1 / 2) | P95 depois |
|---|---|---|
| Mata A | 2,63 / 2,77 ms | 2,12 / 2,15 ms |
| Mata B | 2,18 / 3,20 | 1,88 / 1,94 |
| Estrada | 3,39 / 4,06 | 2,30 / 2,27 |

Mesmas chamadas de desenho. A diferença a favor está na variação da máquina; o que vale é não haver regressão medida. Custo novo: um raio por quadro na câmera (até três quando a visão está cortada, mais um na acrobacia) e um teste de descarte por fragmento nos três shaders.

### Capturas reais

![Câmera na mata](wp04c/01-camera-na-mata.jpg)
![Plantão durante e no resultado](wp04c/02-plantao.jpg)

### Limitações e pendências

- Sensação, conforto e calibração dos pontos **não validados por pessoas**.
- Combos longos passam de 3.000 pontos; as três estrelas ficaram fáceis em quedas de montanha.
- A janela de visão aparece como pontilhado em folhas perto da van ou da lente. Terreno e construções não se dissolvem.
- Máquina modesta não medida: o descarte nos shaders de tronco e pedra pode custar mais em GPU fraca. Primeiro corte: `see_through = 0` (não remove o custo do `discard`, só o efeito).
- Terminada a acrobacia, a câmera normal volta a seguir a carroceria; se a van ainda estiver virando, o giro pode ser rápido (medido até 136°/s).
- Escorregão longo sem tombar encerra a sequência após 3 s.
- Giro horizontal no chão não pontua (decisão: evitar zerinho como fonte de pontos).

### Roteiro de playtest (curto)

1. Recarregar o projeto, F5 → `Explorar a Serra`.
2. Dirigir 2 min normalmente, com subidas, descidas e solavancos: nenhum painel deve aparecer e a câmera deve parecer a de antes. O pontilhado na folhagem incomoda?
3. Salto pequeno e salto grande: afastamento, balanço de pouso e valor do resultado.
4. Descer a montanha a toda e capotar entre árvores: a van fica à vista? A nota só sai quando tudo acaba? Há enjoo ou tranco?
5. Terminar de cabeça para baixo: esperar o resultado, tentar sair e apertar R.
6. Apertar R no meio de um salto: nada deve pontuar.
7. F5 → `Plantão da Serra`: saltar com o objetivo na tela e conferir o relatório final.
8. Anotar: pontos e estrelas generosos ou avaros, espera para o resultado (1,1 s) e força do balanço.

### Arquivos do WP-04C

`game/scripts/{camera_follow,stunt_monitor,stunt_reward_ui,session_stats,session_results,plantao_results,serra_art,fx_kit,van_surface_particles}.gd` · `game/assets/environment/serra/shaders/{serra_bark,serra_foliage,serra_rock}.gdshader` · novos: `see_through.gdshaderinc` e `.uid`, `game/tests/stunt_sequence_test.gd` e `.uid` · `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`, `docs/wp04c/`.

### Commits sugeridos

1. `fix(fx): rename parameter shadowing a method` — `game/scripts/fx_kit.gd`
2. `feat(stunts): score whole sequences with spins and combos` — `game/scripts/{stunt_monitor,stunt_reward_ui,session_stats,session_results,plantao_results}.gd`, `game/tests/stunt_sequence_test.gd` e `.uid`
3. `feat(camera): follow stunts, keep the van visible and add landing feedback` — `game/scripts/{camera_follow,serra_art,van_surface_particles}.gd`, os três `.gdshader`, `see_through.gdshaderinc` e `.uid`
4. `docs: record WP-04C` — `docs/`

### Próximo passo

Playtest do roteiro acima e calibração. Nenhum outro pacote foi iniciado.

## Handoff do WP-05

**30/11/2026 · Claude Code local (Windows, Godot 4.7.2).** Branch `feat/demo-world-redesign`, a partir de `7fe45cc` (árvore limpa). Editor aberto: importação e testes em cópias isoladas; **recarregar o projeto (e as cenas abertas, sem salvar por cima) antes de jogar**. Física, dirigibilidade, pontuação, câmera, arte e regras do plantão não foram alterados.

**Ninguém ouviu este áudio.** Tudo abaixo foi verificado por medição, análise espectral e testes com driver de áudio mudo. Qualidade, gosto e equilíbrio dependem do playtest.

### Diagnóstico do áudio anterior

- **Motor:** só dois loops (marcha lenta de 5,9 s e aceleração de 1,45 s) com altura variando 1,56× (47,5 a 74 Hz): a rotação quase não se percebia. Em velocidade constante a camada de aceleração ficava a ~10%; a carga só mexia no volume (~4 dB), sem mudar o timbre. Subida e atolamento pesavam pouco, não havia som de motor solto, e o motor era 3D (variava com a câmera). As marchas foram calibradas para a velocidade antiga da van.
- **Resto:** nenhum som de turbo, pisos, água, lama, impactos, árvores, ambiente, plantão, façanhas ou interface; o componente de efeitos existia com as pastas vazias.

### Arquitetura

| Componente (`game/audio/`) | Função |
|---|---|
| `van_audio` | único ponto de ligação (`set_vehicle`, `engine_enabled`); uma leitura da van por passo (`van_state`) |
| `v8_engine` | rotação, carga e 4 marchas + ré sobre 12 loops (700 a 4600 rpm, com e sem carga) tocando em fase; estalos no escapamento e tranco de troca |
| `van_turbo_audio` | ativação, rugido + assobio com pressurização, assinatura de saída |
| `van_surface_audio` | um loop por piso (identificação das partículas), derrapagem, patinação, vento, respingos e saídas de água e lama |
| `van_impact_audio` + `gameplay_sfx` | pousos em 3 níveis, pedra, instalação, lataria, raspagem, árvores em sequência (nota que sobe), props, entrada na água; 12 vozes, limites, cooldown e variação |
| `serra_ambience` | campo, pássaros, vento por altitude, folhas por densidade de troncos, margem da represa, 4 instalações em 3D |
| `plantao_audio` · `stunt_audio` · `ui_audio` | missão (bomba com defeito → funcionando) · escala por combo e fechos por estrelas · foco, confirmar, voltar, pausa, reinício, resultados |

- **Barramentos:** `Master` (limitador a −0,8 dB) ← `Vehicle` ← `Surfaces`; `SFX`, `UI`, `Ambient` ← `Master`. Volumes: Geral, Veículo, **Efeitos** e **Ambiente** (os dois novos); os salvos continuam valendo.
- **Pausa** silencia tudo menos a interface; encerramento apaga o som da van; reinício e R não geram pancadas nem duplicam players. Botões SAIR silenciam antes de fechar.
- `ui_audio` é um nó instalado pelo tema da interface (sem Autoload nem mudança em `project.godot`).
- O motor anterior e o laboratório foram preservados; **`engine_bench.tscn` (F6)** alterna motor novo e antigo com os mesmos comandos.

### Sons e licenças

111 sons (113 antes do WP-05.1), 22 MB em WAV no repositório (4,6 MB importados), gerados por `tools/audio/build_audio_library.gd` de forma reproduzível (regerar dá arquivos idênticos).

| Grupo | Qtde | Base |
|---|---|---|
| motor (loops, estalos, troca) | 17 | síntese + grãos das gravações do WP-02 |
| turbo | 6 | síntese + nitro, foguete e lança-chamas |
| pisos, vento, raspagem, barril | 10 | síntese; barril rolando de gravação |
| impactos, árvores, água, lama, props | 44 | gravações CC0/CC BY em camadas com síntese; lama e pousos leves majoritariamente sintéticos |
| ambiente | 10 | campo e pássaros gravados; vento, folhas, margem e instalações sintéticos |
| plantão · façanhas · interface | 10 · 6 · 8 | síntese (recompensa e moedas nos fechos) |

Origem, autor e licença de cada fonte: [`game/audio/CREDITS.md`](../game/audio/CREDITS.md). Atribuições obrigatórias na tela de Créditos: Ford V8 (CC BY 3.0) e respingo de piscina (CC BY 4.0). Os originais ficam **fora do repositório**. Não usados: "sideswipe" (CC BY-NC) e vidro quebrando.

### Testes executados (automação, na Godot)

- Importação sem erros nem avisos. `smoke_test` 111/0, `plantao_test` 54/0, `stunt_sequence_test` 41/0, sem `ERROR` nem `WARNING`.
- Novo `tests/audio_test.gd` (headless): 238/0 — sons e loops, barramentos, modelo do motor (marcha lenta, arrancada, 3 subidas sem caça, soltar, subida, ar, lama, ré, turbo, reposicionar), turbo, pisos, façanhas, plantão completo, pausa, reinício e menu.
- Avisos estritos: nenhum nos scripts novos; um aviso antigo em `audio/demo/lab_ui.gd` (parâmetro sem uso) ficou como estava.
- Bancada e laboratório antigo abrem sem erro.
- **Mixagem gravada no jogo** (janela, driver mudo, ~65 s de cenários curtos): nenhuma amostra acima de 0 dBFS, limitador sem atuar nos picos.

| Trecho | Pico / RMS (dBFS) | Vozes |
|---|---|---|
| Parada | −13 / −29 | 20 |
| Aceleração (marchas 1→4) | −10 / −22 | 24 |
| Turbo | −5 / −19 | 28 |
| Terra, grama, rocha, lama, água | −9 a −12 / −21 a −24 | 23–29 |
| Entrada na água | −5 / −21 | 29 |
| Árvores em sequência | −3 / −18 | 31 |
| Salto e tombo | −8 a −11 / −26 a −27 | 25–27 |

Cerca de 12 das vozes são os loops do motor, a maioria muda.

### Desempenho (1920 × 1080, VSync desligado, quatro rodadas alternadas)

A máquina oscilou entre dois ritmos. Nas rodadas estáveis, antes → depois: parada P50 1,55 → 1,57 ms; dirigindo com turbo P50 2,18 → 2,28 ms e P95 2,75 → 3,14 ms; física (máximo por segundo, mediana) 0,54 → 0,78 ms. Nas rodadas lentas os dois ficaram equivalentes. Nenhum quadro acima de 25 ms; carga sem mudança.

### A substituir ou procurar

- Gravação de um V8 em várias rotações, com e sem carga (o motor atual é sintético).
- Lama, água em movimento, grama e cascalho reais.
- Instalações, bomba, plantão e interface (sintéticos).
- Opcional: trocar os três Pixabay do turbo pelos originais CC0 do Freesound.

### Limitações

- Qualidade perceptiva não avaliada; síntese pode soar artificial, sobretudo água, lama, motor e radiocomunicação.
- Loops de ambiente de 30 a 32 s; o trecho de pássaros varia bastante de volume.
- Sem doppler, reverberação ou oclusão; escorregão suave da carroceria só produz raspagem.
- Props sonoros só onde há observador de props (protótipo).
- Não testados: alto-falantes ou fones, controle, exportação, sessões longas.
- Fontes de recompensa e moedas marcadas "GenAI" na origem. Licenças conferidas por leitura das páginas, sem parecer jurídico.

### Parâmetros de calibração

| Onde | Parâmetros |
|---|---|
| Bancada (controles deslizantes) | `volume_db`, `unload_db`, `launch_rpm`, `climb_rpm`, `rise_rate`, `fall_rate`, `air_rpm` |
| `VanAudio/Motor` | os acima, `idle_rpm`, `redline_rpm`, `mud_rpm`, `water_rpm`, `turbo_rpm`, `gear_speeds`, `upshift_rpm`, `downshift_rpm`, `shift_*`, `pop_db`, `pop_chance` |
| `VanAudio/Turbo` | `activate_db`, `roar_db`, `whine_db`, `release_db` |
| `VanAudio/Rodagem` | `roll_db`, `ground_trim_db`, `skid_db`, `spin_db`, `wind_db` |
| `VanAudio/Pancadas` | `landing_speeds`, `hit_speed`, `spin_weight`, `hit_cooldown`, `scrape_db` |
| `gameplay_sfx.gd`, tabela `EVENTS` | volume, variação, vozes e intervalo por efeito |
| `SomDaSerra` | `bed_db`, `birds_db`, `wind_db`, `leaves_db`, `shore_db`, `wind_heights`; tabela `SITES` |
| `Plantao/Sons`, `StuntRewards/StuntAudio` | `volume_db`, `repeat_window` |

Os nós do som são criados na execução: ajuste ao vivo pela árvore remota do editor e depois leve o valor ao padrão no script.

### Roteiro de playtest (curto, com fones)

1. Recarregar o projeto. No menu, navegar pelos botões e abrir Áudio: quatro volumes.
2. F5 → `Explorar a Serra`. Parado: motor, pássaros, margem. Ir à oficina.
3. Acelerar até o máximo, soltar, frear, dar ré. As marchas convencem? O motor cansa?
4. Subir uma encosta, saltar acelerando e atolar na lama.
5. Terra, pasto, pedra, derrapagem; entrar na represa a toda e sair.
6. Turbo ligando e desligando; derrubar várias árvores seguidas.
7. Capotar: as batidas se repetem demais? Conferir sons de façanha e estrelas.
8. Plantão inteiro: chamado, repetidor, módulo, instalação (soltar o botão uma vez), bomba voltando, relatório. Pausar, reiniciar, voltar ao menu.
9. F6 em `audio/engine_bench.tscn`: tecla 1 e TAB para comparar motores.
10. Anotar o que está alto, baixo, artificial, repetitivo ou ausente.

### Arquivos

- Novos: `game/audio/{van_audio.gd,van_audio.tscn,van_state,audio_kit,v8_engine,van_turbo_audio,van_surface_audio,van_impact_audio,serra_ambience,plantao_audio,stunt_audio,ui_audio,engine_bench}`, `engine_bench.tscn`, pastas `engine/ loops/ turbo/ ambience/ mission/ stunt/ ui/ sfx/gameplay/*`, `game/tests/audio_test.gd`, `tools/audio/{dsp,build_audio_library}.gd`, com `.uid` e `.import`.
- Modificados: `game/audio/{gameplay_sfx.gd,CREDITS.md,README.md}`, `default_bus_layout.tres`, cenas `game_session`, `serra_exploration`, `serra_plantao`, `stunt_rewards`, scripts `arcade_ui`, `audio_settings`, `main_menu`, `pause_menu`, `plantao_mission`, `plantao_results`, `serra_exploration`, `session_controller`, `session_results`, testes `smoke_test`, `plantao_test`, e estes documentos.

### Commits sugeridos

Agrupamento final no [handoff do WP-05.1](#handoff-do-wp-051).

### Próximo passo

Ver o WP-05.1.

## Handoff do WP-05.1

**30/11/2026 · Claude Code local (Windows, Godot 4.7.2).** Sobre o WP-05 ainda sem commit. Motor, turbo, condução, impactos, ambiente, façanhas e sons de missão não mudaram: dos arquivos de áudio, só os 8 de interface foram regerados e 2 removidos (os demais idênticos byte a byte; a biblioteca inteira regerada numa cópia confere).

### O que mudou

| Item | Antes | Depois |
|---|---|---|
| Timbre (8 sons de `audio/ui/`) | estalos agudos, sinos e varredura | toques mecânicos graves e abafados |
| Passar e focar | até 35 ms, 27% da energia acima de 1,5 kHz | 34 ms, 0,6%; frequência média 1706 → 256 Hz |
| Confirmar | 238 ms, média 865 Hz | 87 ms, 188 Hz, mais encorpado que o foco |
| Voltar | 196 ms, 558 Hz | 125 ms, 180 Hz; também em ESC e B fechando painel |
| Pausa, retomada, reinício, resultados, volume | pico −7 a −18 dB, média até 2,2 kHz | mesma família, pico −12 a −24 dB, média abaixo de 310 Hz |
| Repetição | cada botão soava | um som a cada 0,12 s; o mesmo controle não repete em 0,6 s; sem empilhar |
| Clique do mouse | som de foco + confirmação | só a confirmação |
| Começo do plantão | chamado de rádio (`mission/call.wav`) | removido, sem substituto; `go.wav` (contagem, sem uso no plantão) também |

Ainda toca, em todos os modos, o **baque leve de pouso** cerca de 0,4 s depois de liberar (a van assenta no ponto de partida). É som de impacto, aprovado, e ficou como estava; dá para suprimi-lo só na largada.

Parâmetros: `NAV_INTERVAL` e `NAV_SAME` em `ui_audio.gd`; timbre em `_tap` e `_ui` do gerador.

### Licença (antes de commitar)

Detalhe em [`game/audio/CREDITS.md`](../game/audio/CREDITS.md). Resumo: o original do Mustang baixado do Pixabay e o `v8_idle_loop.wav` já publicados são incompatíveis com a proibição de distribuir isolado; os 11 arquivos novos derivados (3 do turbo e 8 do motor) são duvidosos. Parcela do som que mudaria sem a fonte: turbo 13 a 24%; motor em marcha lenta e sem carga até 78%. Opções:

- **A (recomendada):** baixar do Freesound os originais CC0 (`s/119449`, `s/404333`, `s/458377`), trocar o lança-chamas por síntese ou outra gravação CC0, regerar só os afetados e comparar antes de aceitar. Exige a conta do responsável.
- **B:** versão sem Pixabay (síntese e Ford V8), já ouvível nas comparações entregues; muda o motor aprovado em baixa rotação e o turbo, e pede o mesmo cuidado com o `v8_idle_loop.wav` do motor antigo.

Em ambas, apagar o MP3 num commit novo não o tira do histórico; reescrever o histórico é decisão do responsável.

### Testes (automação, na Godot)

- Importação sem erros nem avisos; `audio_test` 244/0, `smoke_test` e `plantao_test` sem falhas, `ERROR` ou `WARNING`.
- Novos casos: varredura rápida do mouse, repetição no mesmo botão, foco por teclado, clique, ESC e começo do plantão sem som.
- Registro do que toca ao iniciar os três modos, antes e depois.
- Não repetidos: percursos, desempenho, terreno, exportação. Nada ouvido por mim.

### Como testar

1. Recarregar o projeto. No menu, varrer os botões com o mouse devagar e depressa; navegar por teclado ou controle.
2. Confirmar, abrir Áudio, mexer nos volumes, fechar com VOLTAR e com ESC.
3. F5 → Plantão: o começo não deve ter chamado. Pausar, continuar, reiniciar.

### Arquivos do WP-05.1

`game/audio/{ui_audio,plantao_audio}.gd` · `game/audio/ui/*.wav` · removidos `game/audio/mission/{call,go}.wav` e `.import` · `game/scripts/{main_menu,pause_menu}.gd` · `game/tests/audio_test.gd` · `tools/audio/build_audio_library.gd` · `game/audio/CREDITS.md` · `docs/`.

### Commits finais (WP-05 + WP-05.1)

Como nada foi commitado, o WP-05.1 entra nos mesmos grupos. **Decida a licença antes do primeiro.**

1. `build(audio): add the offline sound generator and generated library` — `tools/audio/{dsp,build_audio_library}.gd`; pastas `game/audio/{ambience,engine,loops,mission,stunt,turbo,ui}` e `game/audio/sfx/gameplay/*` com `.import`; `game/audio/CREDITS.md`
2. `feat(audio): replace the van sound and add ambience, mission, stunt and interface audio` — `game/audio/*.gd` e `.uid` novos, `van_audio.tscn`, `engine_bench.tscn`, `gameplay_sfx.gd`, `default_bus_layout.tres`, `game/scenes/{game_session,serra_exploration,serra_plantao,stunt_rewards}.tscn`, `game/scripts/{arcade_ui,audio_settings,main_menu,pause_menu,plantao_mission,plantao_results,serra_exploration,session_controller,session_results}.gd`
3. `test(audio): cover the new sound components` — `game/tests/`
4. `docs: record WP-05 and WP-05.1` — `docs/`, `game/audio/README.md`

O 2 precisa do 1; publique os dois juntos.

### Próximo passo

Escuta da interface e decisão de licença. Nenhum outro pacote foi iniciado.

## Handoff do WP-06

**30/11/2026 · Claude Code local (Windows, Godot 4.7.2).** Branch `feat/demo-world-redesign`, a partir de `203bd28` (árvore limpa). Editor aberto: testes em cópia isolada; **recarregar o projeto antes de jogar** (sem salvar cenas ou configurações abertas por cima). Física, dirigibilidade, terreno, van, câmera, partículas, áudio de condução, regras da missão e pontuação não foram alterados.

**Ninguém jogou nem aprovou esta interface.** Aparência, legibilidade em movimento, sons da contagem e controle físico dependem do playtest.

### Direção artística

Cores da LG-01 (creme, âmbar, vinho e grafite quente), Shrikhand nos letreiros e números, Barlow no restante, sem painéis: sombreados em degradê garantem o contraste. Assinaturas: a faixa inclinada da pintura e o losango arredondado (foco, progresso, destino e nota). Referências como princípios: art of rally (menu tipográfico sobre o cenário), over the hill (HUD discreto), Firewatch (espaço negativo e hierarquia), Forza Horizon (combo e recompensa). Origem das fontes e imagens em [`game/assets/ui/README.md`](../game/assets/ui/README.md).

### O que mudou

| Tela | Antes → depois |
|---|---|
| Menu | ilustração da van antiga e sete blocos → foto da LG-01 num mirante da Serra (renderizada na Godot, sem carregar o mundo), Jogar, Controles, Áudio, Créditos e Sair; logo do estúdio |
| Preparo | "PREPARANDO TERRENO..." e o chamado → fundo quase preto, uma frase por vez (3 de 32) e a roda girando |
| HUD | mostrador circular com rótulos fixos → número, "km/h" e faixa de turbo; botão do turbo só no começo |
| Objetivo | caixa com título e instruções → "01 / 03", três losangos e uma linha; confirmação breve |
| Destino | caixa com nome e distância → losango pulsante; na borda, com ponta, quando fora da tela |
| Interação | caixa com frase longa → tecla ou botão num anel com o andamento real |
| Mensagens | caixas centrais e dica de caminho → removidas |
| Façanhas | texto centralizado em caixa alta → coluna à esquerda, pontos, multiplicador e losangos |
| Resultados | relatório estático → apresentação animada, cartões só do que aconteceu, melhor sequência e até dois comentários |
| Pausa | caixa central → lista à esquerda sobre o cenário, sem o HUD: Continuar, Reiniciar, Controles, Áudio, Menu principal |

### Decisões

- **Preparo:** as frases avançam em etapas reais (1: cena e primeiro desenho do mundo; 2: malhas e materiais; 3: metade dos emissores pronta). O `visual_warmup.gd` só ganhou o sinal `stage_changed` e passou a usar a tela nova; etapas, prazos e restauração são os mesmos. Nenhuma espera foi acrescentada. A cena é carregada em linha separada (a roda gira nesse trecho); montagem e primeiro desenho ocupam a thread principal, e **a roda para por cerca de 9 s** nesta máquina.
- **Sons da missão:** removidos chamado de rádio, contagem, diagnóstico, confirmação, embarque do módulo (tinha um bipe), interrupção, conclusão e fanfarra. Ficam a catraca enquanto se segura a instalação e a bomba voltando a girar. Parar para pegar o módulo ficou mudo.
- **Resultados:** sons reaproveitados (`ui/results` na chegada, `ui/slider` na contagem, `stunt/star` nos impactos, `stunt/finish_mid` ou `finish_big` no fecho). Qualquer tecla ou botão pula; os botões só ligam depois de soltar.
- **Estatísticas** (`session_stats.gd`, zeradas a cada partida). Já existiam: tempo, distância, pontos de façanhas, saltos, maior salto e tempo no ar, capotamentos, mortais, giros, maior combo, pousos brutais e capotados, árvores derrubadas e objetos atingidos. Novas: melhor sequência, velocidade máxima, entradas e tempo na água, tempo na lama e no turbo, resgates (R e recuperações automáticas). Reposicionamento não conta distância, velocidade nem água. A missão não tem observador de objetos, então "objetos atingidos" não aparece nela.
- A tela de resultados antiga (`session_results.*`) ficou só para o protótipo de serviços.
- `project.godot`: abertura da engine escura e sem o logo da Godot (`boot_splash`).

### Testes (automação, na Godot)

- Importação sem erros nem avisos.
- `smoke_test` 117/0 (menu público, Jogar, três frases, preparo, pausa, reinício, retorno), `plantao_test` 69/0, `audio_test` 240/0, `stunt_sequence_test` 41/0 e o novo `ui_test` 59/0 (contadores, teleporte, duplicatas, reinício, resultados com nenhuma, algumas e muitas façanhas, contagem, pular por teclado e controle, marcador atrás e de lado, menu → missão → pausa → resultados → menu com controle simulado e teclado).
- **Um aviso** nos logs do `smoke_test` e do `ui_test`: `ObjectDB instances were leaked at exit`. Vem do carregamento em linha separada da engine (some com `load` comum, conferido) e só é emitido ao fechar.
- Direção real curta com janela: 4 árvores derrubadas, 1 travessia de 6 s e 1 reposicionamento chegaram ao resultado; máxima de 78 km/h.
- Capturas em 1280×720, 1920×1080 e 2560×1440 sem texto cortado nem sobreposição nas telas conferidas.

### Desempenho (1920 × 1080, VSync desligado, duas rodadas alternadas antes e depois)

Sem diferença mensurável: parada P50 1,57 → 1,58 ms; acelerando com turbo 1,72 → 1,70 ms; acelerando 1,87 → 1,86 ms. Primeira aparição de façanha, pausa e resultados: nenhum quadro acima de 5 ms. Tempo até liberar a van: cerca de 15,5 → 15,9 s, quase tudo no preparo gráfico.

### Limitações

- Aparência, diversão, controle Xbox físico, mouse real, sons da contagem e legibilidade em movimento não foram validados por pessoas.
- Só proporção 16:9 conferida; em 16:10 devem aparecer faixas pretas, como antes (`stretch` não mudou).
- Em 720p, créditos, rótulos dos resultados e "km/h" ficam pequenos.
- Os resultados das capturas usam dados de teste.
- No preparo, a primeira frase fica a maior parte do tempo; as outras, poucos segundos.
- Resultados de uma partida sem façanhas deixam área vazia abaixo dos números.
- O protótipo de serviços mantém o painel de reparo e o relatório antigos.
- Exportação não testada; máquina modesta não medida.

### Pendência de licença (registrada, não tratada neste pacote)

O `203bd28` publicou o conteúdo derivado do Pixabay: os 3 sons de turbo e os 8 loops de motor novos, além do que já estava no histórico (`tools/audio/source_recordings/ford-mustang-engine-1985.mp3` e `game/audio/sfx/v8_idle_loop.wav`). Detalhes em [`game/audio/CREDITS.md`](../game/audio/CREDITS.md). Nenhuma fonte de áudio nova entrou no WP-06.

### Roteiro de playtest (curto)

1. Recarregar o projeto, F5. Menu com teclado, mouse e controle; Controles, Áudio, Créditos e voltar.
2. Jogar: frases, roda e a entrada na partida. Há travada ao liberar?
3. Dirigir com turbo sobre céu, terra, água e sombra: velocidade, turbo, objetivo e losango são legíveis sem atrapalhar?
4. Olhar para trás e para os lados do destino: o losango orienta?
5. Pátio (parar) e captação (segurar, soltar no meio, segurar de novo), com E e com X.
6. Saltar e capotar: a coluna de façanhas cobre algo importante? Some a tempo?
7. Pausar, mudar volumes, reiniciar.
8. Concluir: assistir aos resultados uma vez e pular na outra. Os sons da contagem agradam? Jogar novamente e voltar ao menu só no controle.

### Commits sugeridos

1. `feat(ui): add the Van 4x4 visual identity and shared components` — `game/assets/ui/` (fontes, logo, foto, README e `.import`), `game/scripts/arcade_ui.gd`, `game/scripts/ui/{input_device,menu_item,key_chip,livery}.gd` e `.uid`, `tools/art/build_{brand_logo,menu_backdrop}.gd`
2. `feat(ui): redesign menu, pause, secondary screens and loading` — `game/scripts/{main_menu,pause_menu,audio_settings,visual_warmup,session_controller,serra_exploration}.gd`, `game/scripts/ui/{menu_page,loading_screen,loading_view,ui_prewarm,wheel_icon}.gd` e `.uid`, `game/scripts/menu_backdrop.gd` e `.uid` (removidos), `game/scenes/session_countdown.tscn`, `game/audio/ui_audio.gd`, `game/project.godot`
3. `feat(ui): redesign driving HUD, objective, marker, interaction and stunts` — `game/scripts/{arcade_speedometer,driving_hud,plantao_hud,plantao_mission,stunt_reward_ui,stunt_reward_art}.gd`, `game/scripts/ui/{objective_marker,interaction_prompt}.gd` e `.uid`, `game/scenes/{driving_hud,stunt_rewards}.tscn`, `game/audio/plantao_audio.gd`
4. `feat(ui): celebrate the run in an animated results screen` — `game/scripts/{plantao_results,session_stats}.gd`, `game/scenes/serra_plantao.tscn`
5. `test(ui): cover the new interface and counters` — `game/tests/`
6. `docs: record WP-06` — `docs/`, `game/audio/README.md`

Os commits 1 a 4 dependem uns dos outros: publicar juntos.

### Próximo passo

Playtest e aprovação artística. Nenhum outro pacote foi iniciado.

## Handoff do WP-06.1

**30/11/2026 · Claude Code local (Windows, Godot 4.7.2).** Branch `feat/demo-world-redesign`, a partir de `cb31154` (árvore limpa). Editor aberto: testes em cópia isolada, com outro nome de projeto para não tocar nas preferências salvas. **Recarregar o projeto antes de jogar** (sem salvar por cima). Física, dirigibilidade, terreno, van, partículas, câmera de condução, façanhas, pontuação, missão e identidade visual não mudaram.

### Ruído junto à partida

- **Som:** `audio/ambience/workshop.wav`, tocado pelo emissor 3D da oficina (`SomDaSerra`, marcador `World/Sites/Oficina`), a 8 m da câmera na largada.
- **Causa:** o loop de 16 s tinha nove pancadas metálicas sintéticas (520 a 1160 Hz), uma a cada 1,6 s em média.
- **Como foi identificado:** gravação da saída do jogo com cada suspeito isolado em um barramento. Só a oficina mostrava ataques periódicos no mesmo intervalo (11 em 18 s); repetidor e pátio ficam abaixo de −73 dBFS ali.
- **Correção:** as nove pancadas saíram do gerador e só esse arquivo foi regerado (os outros nove do ambiente saíram idênticos). Fora das pancadas o sinal é igual ao anterior (diferença a −70 dB); o nível do loop caiu 0,18 dB, o que elas somavam. Depois: 0 ataques no grupo da oficina; os que restam na mistura vêm do campo e dos pássaros gravados.
- **Observação:** `ambience/yard.wav` (pátio industrial) tem batidas metálicas periódicas parecidas, mais graves e abafadas. Não foram alteradas.
- **Não ouvi nada:** identificação por medição; a escuta é do responsável.

### Apresentação da van

- 5,6 s: lado esquerdo, frente (grade, faróis e emblema), lado direito e traseira, medidos na orientação da van; a lente usa de 44° a 52° na volta e termina na abertura e na pose exatas da condução. Reinício e "Jogar novamente": 2,2 s, pelo lado direito.
- A trajetória é calculada antes: raios contra o cenário encurtam a distância (mínimo 4,2 m do centro) ou sobem a lente. Na largada: nenhuma obstrução, nunca a menos de 6,4 m da van nem de 1,6 m do chão.
- Enter, Espaço, A ou clique pulam (0,5 s até a traseira, sem corte); o controle só passa depois de soltar. Esc/Start pausam; a câmera espera.
- Durante ela: estado de contagem do controlador, sem comando, HUD, relógio, estatísticas nem monitor de façanhas; motor e ambiente ligados.
- O "Vai!" saiu do controlador e o `SessionUI` saiu de `serra_plantao.tscn`; o protótipo continua contando 3, 2, 1, sem o "Vai!".
- A van nasce a 0,55 m do marcador (repouso da suspensão): não cai mais ao ser liberada, e o baque de pouso da largada deixou de existir.
- `camera_follow.gd` ganhou a apresentação (`camera_intro.gd` só calcula a trajetória); a condução usa o mesmo código de antes.

### Exibição

| Opção | Valores | Padrão |
|---|---|---|
| Modo | Tela cheia (exclusiva) · Janela sem bordas · Janela | Tela cheia |
| Monitor | os detectados (linha escondida com um só) | principal |
| Resolução do 3D (telas cheias) | 720, 900, 1080, 1200, 1440 que fechem na proporção, até a nativa | nativa |
| Tamanho da janela | 1280×720 a 3840×2160 (16:9 ou proporção do monitor) que caibam na área útil | maior até 85% da altura |
| V-Sync | Ligado · Desligado | Ligado |
| Limite de FPS | 30, 60, 75, 90, 120, 144, 165, 240, igual ao monitor, sem limite | Sem limite |

- Frequência do monitor: só informada. A Godot não troca o modo de vídeo; nada altera o Windows.
- Em tela cheia e sem bordas, a resolução é a **do 3D** (escala bilinear); a interface fica na nativa.
- Mudanças só valem em **Aplicar**. Modo, monitor ou resolução pedem confirmação de 15 s (foco em "Reverter"; Esc, B ou Start revertem). V-Sync e limite gravam direto.
- Arquivo: `user://settings.cfg`, seção `[display]`, ao lado de `[audio]`: `mode`, `resolution`, `monitor`, `monitor_size`, `monitor_position`, `vsync`, `fps`. Valor inválido cai no padrão; monitor ausente volta ao principal.
- Executável: abre em tela cheia (`window/size/mode.template=4`) e aplica o salvo no menu. No editor, sem preferência salva ou com a janela embutida, a janela não é alterada; opções de janela na linha de comando têm prioridade na abertura.
- `window/stretch/aspect="expand"`: outras proporções mostram mais cenário em vez de faixas; a foto do menu é cortada mantendo a van.

### Testes (automação, na Godot)

- Importação sem erros nem avisos; 18 scripts tocados sem avisos estritos.
- `smoke_test` 117/0, `plantao_test` 69/0, `ui_test` 60/0, novo `display_test` 47/0, novo `intro_test` 33/0, `audio_test` 240/0, `stunt_sequence_test` 41/0.
- Aviso conhecido `ObjectDB instances were leaked at exit` (carregamento em linha separada) em `smoke_test`, `ui_test` e `intro_test`.
- Com janela: os três modos, dois monitores (2560×1440 a 180 Hz e 1350×2400 em pé a 144 Hz), reversão automática em 15,0 s, persistência ao fechar e abrir, monitor ausente; V-Sync a 181 qps num monitor de 180 Hz; limites 30, 60, 90, 144 e 180 exatos com a janela visível, 3.194 qps sem limite; física em 60 passos.
- HUD, marcador e resultados dentro da tela em 16:10, 21:9, 5:4, 720p, 1080p e 1440p; menu também em proporção em pé.
- Exportação Windows (release, sem erros no log): primeira abertura em tela cheia 2560×1440; preferência de janela respeitada ao reabrir; janela sem bordas; arquivo inválido e monitor ausente caem no seguro; o arquivo não é regravado ao abrir. O pacote exportado percorreu menu, Jogar, apresentação e entrega do controle (rodado pelo executável do editor com `--main-pack`; os modelos oficiais não aceitam scripts de teste).
- Quadros na apresentação (1920×1080): P95 6,2 ms; quadro mais longo de 8 a 12 ms, com picos isolados de 23 e 43 ms em duas das seis rodadas. Carregamento igual ao anterior (≈15,6 s); a primeira execução de um pacote novo levou 24 s.

### Limitações

- Aparência, ritmo da apresentação, escuta, controle Xbox físico e mouse real dependem do playtest.
- O limite de FPS é o da engine. Em janelas escondidas o Windows reduz a precisão das esperas e limites acima de 60 saem irregulares (visto nos testes em segundo plano; com a janela visível foi exato).
- Quem salvou "Janela" deve ver um instante de tela cheia ao abrir o executável (consequência do padrão; não observado a olho).
- Não testados: janela embutida no editor, troca de monitor com o jogo aberto (desconectar cabo), escala do Windows diferente de 100% por monitor, 4K, máquina modesta, Linux e macOS.
- A resolução do 3D não foi medida em ganho de desempenho.
- Em monitor em pé o menu aproxima a foto e corta parte da van.

### Roteiro de playtest (curto)

1. Recarregar o projeto, F5 → Jogar. Ouvir a largada e a oficina: o cano sumiu? O resto soa igual?
2. Assistir à apresentação; pular numa segunda vez (Espaço e A). Reiniciar e conferir a volta curta.
3. Exibição no menu: trocar modo e resolução, confirmar, reverter e deixar o tempo esgotar.
4. Escolher o segundo monitor e voltar.
5. V-Sync desligado com 60 e 144; observar a fluidez.
6. Pausa → Exibição, trocar a resolução do 3D e continuar.
7. Exportar, abrir o executável, mudar para janela, fechar e abrir de novo.

### Commits sugeridos

1. `fix(audio): remove the repeating metal clanks from the workshop ambience` — `tools/audio/build_audio_library.gd`, `game/audio/ambience/workshop.wav`, `game/audio/README.md`
2. `feat(session): introduce the van with a short skippable camera orbit` — `game/scripts/{camera_follow,camera_intro,session_controller,serra_exploration}.gd`, `game/scripts/ui/{intro_overlay,loading_screen}.gd`, `game/scenes/serra_plantao.tscn`, `game/tests/intro_test.gd` e `.uid`
3. `feat(display): add display settings with safe apply and fullscreen by default` — `game/scripts/display_settings.gd`, `game/scripts/ui/{option_row,confirm_video,display_panel,menu_page}.gd`, `game/scripts/{main_menu,pause_menu}.gd`, `game/audio/ui_audio.gd`, `game/project.godot`, `game/tests/{display_test,smoke_test,ui_test}.gd`, com `.uid`
4. `docs: record WP-06.1` — `docs/`

Publicar o 2 e o 3 juntos (`loading_screen.gd` e os testes dependem dos dois).

### Próximo passo

Playtest e escuta. A reformulação das missões não foi iniciada.

## Handoff do WP-07

**01/12/2026 · Claude Code local (Windows, Godot 4.7.2).** Branch `feat/demo-world-redesign`, a partir de `e84c198` (árvore limpa). Editor aberto: testes em cópia isolada, com outro nome de projeto para não tocar nas preferências salvas (conferidas intactas ao fim). **Recarregar o projeto antes de jogar** (sem salvar por cima). Terreno, instalações, câmera, apresentação, áudio de condução, façanhas, pontuação e identidade visual não mudaram.

### A missão

| Etapa | O que o jogador faz |
|---|---|
| Oficina | Apresentação da van e o chamado: "o abastecimento de água parou". |
| 1/3 Repetidor | Passa pelo acesso; o diagnóstico diz que há um módulo reserva no pátio. |
| 2/3 Pátio | Uma caçamba de sucata trava a baia do módulo. Encosta num olhal amarelo, **E / X** engata o cabo, puxa (de ré ou de frente), solta e entra na baia; parar embarca o módulo, que vai no teto da van. |
| Travessia | Livre, sem dica de caminho. |
| 3/3 Captação | Segura **E / X** para instalar. A mangueira liga a van à bomba: **acelerar** sobe a pressão, aliviar derruba; 3 s somados na faixa verde restabelecem a água. Passar do limite estoura a válvula e é só tentar de novo. **S / LT** solta a mangueira; **E / X** religa. |
| Relatório | Ganha "Sucata arrastada" e "Válvulas estouradas" quando aconteceram. |

### Como funciona

- **Cabo** (`scripts/tow/`): mola amortecida que só puxa (55 kN/m, teto 22 kN), aplicada à van e ao corpo; comprimento de 3 a 6,5 m conforme a distância no engate; troca sozinho de engate quando frouxo. Solta no E, no R, no resgate, com a van tombada, num tranco absurdo (3 m além do comprimento), se o objeto sair do mundo e no fim da partida. Puxando forte sem andar, o atrito cede aos poucos (e uma dica sugere puxar mais reto). Qualquer `tow_load` com olhais serve.
- **Baia** (`patio_bay.gd`): caçamba de 900 kg; um encosto de mão única do próprio corpo (calços pintados) impede empurrá-la para dentro, mesmo com turbo; grades sobre os muros impedem pular; barreira de pneus por script freia a van antes do muro do fundo.
- **Bomba** (`pump_challenge.gd`): `van_controller.drive_locked` prende a van pelo atrito de estacionamento e mantém acelerador, turbo, som, escape e rodas.
- **Objetivo, destino e ação** passaram para a missão (`get_objective_text`, `get_marker_target`, `get_prompt`); o HUD só desenha. A missão publica `logged(tipo, dados)`.
- **Telemetria** (`scripts/telemetry/`, nó `Telemetria` em `serra_plantao.tscn`): só observa. Formato, campos, privacidade e cópia em [TELEMETRIA.md](TELEMETRIA.md). `%APPDATA%\Godot\app_userdata\Van 4x4\telemetry\`. Desligável em Exibição.

### Problemas achados na validação e corrigidos

- A van tropeçava na bancada do módulo e capotava dentro da baia: o módulo foi para o alto do muro do fundo.
- Entrando embalada, subia pelo muro do fundo e ficava em pé, presa: barreira de pneus.
- Saindo de ré torta, o muro lateral de 1,7 m a derrubava de lado: muros de 1,35 m. Baixos demais, davam para pular: grades por cima, recuadas.
- A traseira enganchava nos pilares de encosto na saída (a van ficava presa dentro): pilares trocados por encosto no próprio corpo, sem colisor no caminho.
- "Passagem liberada" saía com a caçamba ainda colada na boca: a faixa conferida passou a ir 4,5 m além dela.
- O cabo engatava num olhal lateral encostado no muro e a ré empatava com o atrito: olhais só nas faces compridas e alívio a partir de 5,2 kN.
- Cabo e mangueira ficavam escondidos pela carroceria; o jato da válvula, atrás da coluna: engates e olhais mais altos, válvula no topo.
- Aviso de engate piscando perto de 4 m/s: folga para manter a oferta.
- Telemetria: não via os limites do mapa (criados depois), não registrava o destino ao sair e apagava `res://` junto com os caminhos pessoais.
- ~190 chamadas de desenho a mais no pátio: peças fixas fundidas (+21 agora).
- Depois de um tombo a van pode ficar atravessada na baia: o primeiro R não basta, o segundo volta a um ponto seguro (comportamento que já existia). O jogo agora lembra disso, uma vez, a quem acelera 4 s sem sair do lugar.

### Testes (automação, na Godot)

- Importação sem erros; 20 scripts tocados sem avisos estritos.
- `smoke_test` 117/0, `plantao_test` 100/0 (joga a missão inteira dirigindo), novo `reboque_test` 38/0, novo `telemetria_test` 50/0, `ui_test` 60/0, `display_test` 47/0, `intro_test` 33/0, `audio_test` 240/0, `stunt_sequence_test` 41/0. `ui_test` e `audio_test` passaram a chamar o segundo passo da captação ao concluir as etapas à força.
- Aviso conhecido `ObjectDB instances were leaked at exit` em `smoke_test`, `ui_test` e `intro_test`, como na versão anterior.
- Partida inteira com janela, pelo menu, com o código final menos a dica de "presa" (acrescentada depois e coberta pelo `reboque_test`), dirigida pelas ações do jogo, pelo vau: 3/3 em 6 min 11 s, com o relatório e a volta ao menu. O piloto automático gasta tempo manobrando no pátio, acabou atravessado dentro da baia depois da coleta e foi reposicionado uma vez pelo script (o que dois R fazem no jogo). Uma rodada anterior, também completa (5 min 51 s), não precisou disso. O tempo de uma pessoa não foi medido. A estrada sul não foi concluída nesta etapa (o piloto não terminou o pátio naquela rodada).
- Na rodada final, a própria telemetria registrou 66.504 quadros a 1600 × 900 com V-Sync em 180 Hz: P99 6,5 ms, maior quadro 33 ms, nenhum pico.
- Exportação final sem erros; o pacote, aberto direto no plantão pelo executável do editor, gravou os arquivos de uma sessão sem erros (os modelos oficiais não aceitam abrir uma cena nem scripts de teste). O executável de release abriu o menu sem avisos novos numa compilação anterior desta etapa; a partida inteira no executável exportado não foi jogada.
- Sondas headless: entrada e saída da baia em várias velocidades e ângulos, tentativa de pular os muros, cabo, bomba com ritmos de teclado e posições de gatilho (completa entre 4 e 8 s com o gatilho de 50% a 75% ou toques regulares no W).

### Desempenho (1920 × 1080, VSync desligado, duas rodadas alternadas, antes → depois)

| Vista | FPS antes | FPS depois | P99 depois |
|---|---|---|---|
| Oficina parada | 628 / 624 | 623 / 624 | 2,1 ms |
| Pátio | 680 / 684 | 682 / 674 (687 com as malhas fundidas) | 2,1 ms |
| Rebocando | — | 650 | 2,2 ms |
| Captação | 660 / 657 | 657 / 659 | 2,2 ms |
| Bombeando | — | 619 | 2,2 ms |

Preparo ≈16 s, igual ao anterior neste computador (i5-14600KF, RX 9070 XT). Máquina modesta não testada.

### Limitações

- Diversão, ritmo, sensação do cabo e da pressão, escuta, controle Xbox físico e mouse real dependem do playtest.
- A barreira de pneus e o encosto da caçamba são regras por script, não colisões.
- A van pode ficar atravessada na baia depois de um tombo (resolve com dois R). Vale observar no playtest.
- Quem for muito criativo ainda pode achar outro jeito de entrar na baia; se acontecer, a coleta vale.
- Com a caçamba puxada por trás, ela pode ficar entre a câmera e a van.
- Sessões que travaram não entram no `sessions.csv`; o FPS registrado respeita V-Sync e limite; tempo de GPU não é medido.
- O relatório do jogo continua sem contar caixas, barris e cones na Serra (não há `PropImpactTracker` na cena, como antes); a telemetria registra os que saem do lugar.

### Roteiro de playtest (sem orientar o jogador)

1. Apagar a pasta `telemetry`, recarregar o projeto (ou exportar) e entregar o menu.
2. Observar sem falar: achou o repetidor? Entendeu o que travava a baia? Achou o olhal e o botão? Em quanto tempo?
3. Reparar na bomba: entendeu o acelerador? Estourou a válvula? Quantas vezes? Riu ou irritou?
4. Anotar onde travou, capotou ou usou R, e se pediu ajuda.
5. Ao fim, perguntar só: o que foi mais divertido? O que confundiu? Jogaria de novo?
6. Com teclado e, em outra pessoa, controle Xbox.
7. Conferir uma vez: pausa no meio do reboque, reiniciar, menu, puxar a caçamba de lado, tentar pular para dentro da baia, R na bomba.
8. Copiar a pasta `telemetry` de cada computador, com um rótulo.

### Arquivos

- Novos: `game/scripts/{mission_parts,patio_bay,pump_challenge}.gd`, `game/scripts/tow/{strap_visual,tow_cable,tow_load}.gd`, `game/scripts/telemetry/{playtest_probe,playtest_log,playtest_settings,engine_log}.gd`, `game/tests/{reboque_test,telemetria_test}.gd` (com `.uid`), `docs/TELEMETRIA.md`.
- Alterados: `game/scripts/{plantao_mission,plantao_effects,plantao_point,plantao_hud,plantao_results,session_controller,session_stats,van_controller}.gd`, `game/scripts/ui/{display_panel,loading_screen,menu_page}.gd`, `game/audio/plantao_audio.gd`, `game/scenes/serra_plantao.tscn`, `game/tests/{plantao_test,ui_test,audio_test}.gd`, `docs/{DEMO_PLAN,DEMO_STATUS}.md`.

### Commits sugeridos

1. `feat(mission): add the tow cable, blocked loading bay and pump pressure challenge`: tudo de `game/` que não está no 2.
2. `feat(telemetry): record local playtest sessions`: `game/scripts/telemetry/`, `game/scripts/ui/{display_panel,loading_screen}.gd`, `game/scenes/serra_plantao.tscn`, `game/tests/telemetria_test.gd` e `.uid`, `docs/TELEMETRIA.md`.
3. `docs: record WP-07`: `docs/{DEMO_PLAN,DEMO_STATUS}.md`.

Publicar o 1 e o 2 juntos (`plantao_test` confere o nó da telemetria).

### Próximo passo

Playtest de 02/12 com coleta da telemetria. Depois, ajustar a partir dos dados; o WP-08 não foi iniciado.

## Hotfix do WP-07 — telemetria

**01/12/2026 · Claude Code local (Windows, Godot 4.7.2).** Só telemetria e testes. Física, dirigibilidade, câmera, interface, áudio, partículas, terreno, missões, puzzles e pontuação não mudaram. **Recarregar o projeto antes de jogar**; se o editor avisar que `playtest_probe.gd` tem alterações não salvas, escolher **recarregar do disco**.

### Causa confirmada

`playtest_probe.gd:731`, em `_on_stunt()`: `result.landing_type == "rollover"`. O monitor emite `landing_type` como o enum `LandingType` (inteiro). Comparar `int` com `String` é erro de execução: o depurador pausava o jogo ao fim de **qualquer** façanha, não só de um capotamento. A conta também estava errada de origem: misturava "teve volta lateral" com "terminou tombada".

### Por que os 726 testes não pegaram

- Nenhum teste ligava o monitor real à sonda gravando. `telemetria_test` dirigia no chão plano e nunca completava uma façanha; `ui_test` e `audio_test` emitem resultados montados à mão, com a telemetria desligada.
- As partidas automáticas completas também não saltaram (`sequences: 0` no resumo).
- A checagem de avisos estritos não vê tipos de valores lidos de um `Dictionary`.
- O teste contava condições; um erro de script não derruba a execução headless, e esse caminho nunca rodou.

### Correções

- `_on_stunt` segue o contrato do monitor; o pouso é gravado pelo nome do enum. Voltas (`roll_rotations`), sequências com volta (`rollover_sequences`) e forma do pouso (`landings`) são campos separados. Esquema 2, compilação `demo-0.1-wp07.1`.
- Da mesma família: `playtest_settings.gd` comparava a preferência com `false` mesmo se viesse de outro tipo, e a leitura de resumos antigos comparava qualquer `status` com texto (e registrava erro com um JSON cortado).
- Blindagem: dados de fora conferidos e anotados em `data_issues`; objeto removido da cena e nós fora da árvore ignorados; erro interno desliga o registro; falha de disco encerra só o registro; CSV de outro esquema guardado à parte; números não finitos viram `null`.

### Testes executados (automação, na Godot)

- Falha reproduzida antes da correção pelo novo `telemetria_integracao_test`, com o mesmo erro e linha.
- Importação sem erros; os quatro scripts de telemetria sem avisos estritos.
- `telemetria_integracao_test` 62/0: salto, giro sem capotar, volta completa, parada de cabeça para baixo, duas voltas, R depois do toque e em pleno voo, telemetria desligada, evento gravado igual ao resultado do monitor, HUD e pontos, dados inválidos, disco com falha, erro interno. Os três avisos e o erro de pasta no fim são provocados.
- `telemetria_test` 50/0, `stunt_sequence_test` 41/0, `smoke_test` 117/0 (aviso conhecido de saída).
- Auditoria: missão, cabo, áudio, interface e apresentação rodados numa cópia **com a telemetria gravando** (14 sessões, produtores reais): nenhum erro; a única falha foi a esperada (o teste que exige não gravar). Um `data_issue` veio do resultado artificial do `ui_test`, sem `end_reason`.
- Com janela, pelo menu: capotamento com A/D no ar (impulso no lugar de rampa), 6 s de cabeça para baixo, R, volta completa, pausa e menu. Nenhum erro; eventos iguais aos do monitor.
- Não repetidos: partidas completas, desempenho, exportação.

### Riscos que restam

- Pelo editor, um erro de script ainda pausa uma vez antes de a telemetria se desligar.
- A auditoria cobre os caminhos que a automação percorre. Lama, `tow_jam` e queda para fora do mundo não passaram pela sonda com produtor real; os campos deles são lidos com conferência.
- As duas sessões interrompidas do playtest ficaram `incomplete` em `user://telemetry`.

## Handoff do WP-08A

**01/12/2026 · Claude Code local (Windows, Godot 4.7.2).** O editor estava aberto: **antes de jogar, recarregar o projeto do disco** (Projeto → Recarregar Projeto Atual), sem salvar `serra_exploration.tscn` nem scripts a partir de abas antigas. Os `.gd.uid` de `serra_playground.gd` e `diversao_test.gd` aparecem nesse recarregamento e entram no commit.

### Turbo

- Antes: desligava sempre que nenhuma roda estava apoiada (cortava em solavancos).
- Agora: sem apoio, basta o botão; continua do chão ao ar e ao pouso numa só ativação e também acende em pleno voo. Fogo, som, câmera, tela, HUD e consumo seguem as regras de antes.
- Empurrão no ar (`air_turbo_acceleration` 8 m/s², no centro, sem torque, para onde o nariz aponta; a parte para cima vale 70%): fica abaixo da gravidade e perde fôlego nos últimos 15% antes de 38 m/s.
- Não age: preso à bomba, sem comando (apresentação), na pausa, de lado ou de teto encostada em algo, e depois do R até a van voltar a se apoiar. No chão nada mudou.

### Rampas (`serra_playground.gd`, montadas na carga; terreno e estradas intactos)

| `id` | Tipo | Beirada (x, z) | No ar a 14 / 24 / 30 m/s com turbo |
|---|---|---|---|
| `oficina` | madeira | −214, 346 | 0,80 / 1,20 / 1,63 s |
| `serra` | terra | 229, −262 | 0,70 / 1,33 / 1,98 s |
| `descida` | terra | 334, −61 | 0,52 / 1,18 / 0,97 s |
| `represa` | madeira | 231, 106 | 0,97 / 1,67 / 1,95 s |
| `patio` | metal | 335, 142 | 0,90 / 1,42 / 1,77 s |
| `contorno` | madeira | 76, 195 | 0,77 / 1,13 / 1,52 s |

Todas subiram sem prender nas três velocidades e a van terminou de pé. Na `represa`, o salto com turbo cai na água, inclinado (mínimo 0,46); a van se endireita e sai dirigindo em cerca de 9 s.

### Objetos

- 14 composições, 71 peças: 42 caixas (pirâmides, paredes e pilhas), 19 barris e 10 cones, ao lado das estradas e depois de quatro rampas. Cenas existentes de caixa, barril e cone; as caixas passam a dividir uma malha com o material das instalações.
- Caixa quebra a partir de 5,5 m/s, com 1,5% de perda de velocidade; abaixo disso é empurrada. Barris e cones não quebram. Tudo fica congelado até a van chegar perto e volta a cada partida.
- Sons da biblioteca do WP-05, sem arquivo novo e sem mudar a mixagem: caixa (`crate` + `wood_leaves`, conforme a velocidade) e batidas secundárias de barril (`barrel`); o primeiro toque e o loop de rolagem já existiam. **Não escutados.**
- Efeitos: quatro conjuntos em rodízio (lascas, pedaços e serragem), preparados pelo `visual_warmup.gd`.

### Pontos, resultado e telemetria

- Caixa destruída: os 25 pontos de objeto, uma vez; +25 da terceira em diante numa sequência (até 1,5 s entre elas) e +25 se a van estava no ar. As façanhas não mudaram e não há aviso novo durante a condução.
- Resultado: `Caixas destruídas`, `Maior quebradeira` (3 ou mais), `Barris atingidos`, `Pontos de bagunça`; saiu `Objetos atingidos`; comentário novo a partir de 12 caixas. Zeros não aparecem.
- Telemetria no esquema 3 (`demo-0.1-wp08a`), só com acréscimos: [TELEMETRIA.md](TELEMETRIA.md).

### Testes executados (automação, na Godot, sobre o código final)

- Importação sem erros; 9 arquivos alterados sem avisos estritos.
- `smoke_test` 117/0 (aviso conhecido de saída), `diversao_test` 43/0 (novo), `plantao_test` 100/0, `reboque_test` 38/0, `telemetria_test` 50/0, `telemetria_integracao_test` 62/0 (avisos provocados), `stunt_sequence_test` 41/0, `audio_test` 240/0, `ui_test` 60/0, `intro_test` 33/0, `display_test` 47/0.
- Com janela (scripts fora do repositório): as seis rampas nas três velocidades; sobreposição das composições com o cenário (nenhuma); batida lenta e rápida, pilha atravessada, barris até parar, R junto das caixas, reinício (19/0, antes do último ajuste visual dos estilhaços; o primeiro estouro não passou de 10 ms).

### Desempenho (1920 × 1080, VSync desligado, RX 9070 XT, duas rodadas, antes → depois)

| Cena | FPS | p95 (ms) | Chamadas de desenho |
|---|---|---|---|
| Oficina | 484/433 → 429/440 | 3,2/4,0 → 4,2/3,5 | 406 → 443 |
| Pátio | 367/354 → 346/342 | 4,8/4,5 → 4,3/4,5 | 547 → 665 |
| Represa | 446/442 → 416/419 | 4,2/3,1 → 3,9/3,5 | 394 → 504 |
| 9 travessias (42 caixas quebradas) | 422/421 → 379/388 | 4,2/4,1 → 4,6/4,4 | 407 → 454 |
| Logo depois | 413/446 → 481/462 | 5,2/3,9 → 3,3/3,7 | 414 → 444 |

Pior quadro nas travessias: 22/11 → 28/14 ms. Maior passo de física depois da quebradeira: 1,7/4,3 → 7,9/5,4 ms. Memória 182 → 185 MB. Preparo igual na mesma pasta de dados (cerca de 23 s nesta execução por script, antes e depois).

### Limitações

- Sensação do turbo e dos saltos, som e leitura dos estilhaços dependem do playtest.
- Cabo de reboque preso com a van no ar não foi ensaiado diretamente (o reboque no chão passou).
- Barril em ladeira pode continuar rolando devagar (um a 1,9 m/s depois de 12 s); o som dele para.
- Os pontos de bagunça só aparecem no resultado.
- Sem exportação neste pacote.

### Roteiro de playtest (curto)

1. Na saída da oficina: pular a rampa devagar, depois com turbo, segurando o botão do chão ao pouso.
2. No ar, soltar e apertar o turbo; girar com A/D e apertar de novo. Procurar qualquer empurrão estranho no pouso.
3. Atravessar uma pilha rápido e outra devagar; bater nos barris e esperar pararem. Escutar volume e repetição.
4. Achar as outras rampas (serra, descida, represa, pátio, contorno); na represa, cair na água e sair sem R.
5. R logo antes de uma pilha e no meio de um salto.
6. Fazer o plantão inteiro: cabo na baia e pressurização com o turbo apertado.
7. Conferir o resultado, reiniciar e ver os objetos de volta; copiar a pasta `telemetry`.

### Commits sugeridos

1. `feat(van): turbo funciona no ar` — `van_controller.gd`
2. `feat(world): rampas e objetos destrutíveis na Serra` — `serra_playground.gd` e `.uid`, `serra_exploration.tscn`, `serra_art.gd`, `prop_impact_tracker.gd`
3. `feat(demo): pontos, resultado e telemetria da destruição` — `session_stats.gd`, `session_controller.gd`, `plantao_results.gd`, `playtest_probe.gd`
4. `test(demo): cobrir turbo no ar, rampas e destruição` — `diversao_test.gd` e `.uid`, `telemetria_test.gd`, `docs/`

### Próximo passo

Playtest do responsável. Aprovado, preparar o candidato da demo (WP-08), que não foi iniciado.

## Handoff do WP-08B

**01/12/2026 · Claude Code local (Windows, Godot 4.7.2).** HEAD inicial `36fbb32`, branch `feat/demo-world-redesign`, árvore limpa. Nenhuma regra do jogo, física, arte, áudio, telemetria ou missão mudou. O editor estava aberto: **recarregar o projeto do disco** antes de continuar (`project.godot` e `lab_ui.gd` mudaram). Medições em MiB, fora do Git; scripts de apoio ficaram fora do repositório.

### Métricas (não confundir)

| O quê | Valor |
|---|---|
| Árvore versionada | 894 arquivos, 102,3 MiB: `game/assets/environment` 35,2 · `game/audio` 23,5 · `output/pdf` 14,3 · `docs/gdd` 13,1 · capturas em `docs/wp*` e `van-lg01` 9,4 · `tools` 3,1 |
| Por tipo | png 30,3 · wav 25,7 · pdf 14,3 · jpg 11,4 · `serra_world.scn` 9,6 · scripts 115 (1,1) · cenas 40 |
| Git | `.git` 168 MiB: 1988 objetos soltos (154 MiB) e um pacote (9,5 MiB); 89 commits. Um `git gc` compacta sem mexer no histórico (não executado) |
| Disco local | `game/.godot` (cache, ignorado) 51 · `build/` (exportação de 28/11, ignorada) 111 |
| Necessário para rodar | 283 arquivos de `game/` (50,5 MiB de origem) ligados ao menu e ao plantão; o resto é legado (45 arquivos, 2,5), testes (18, 1,0), ferramentas (5) ou carregado por nome (veja abaixo) |
| Exportação Windows de diagnóstico (preset atual, `all_resources`) | `.pck` 29,5 · executável 104,2 (modelo da Godot) · zip 62,0 |
| Com o filtro recomendado | `.pck` 27,7 (−1,8; −6%) · zip 60,6 |
| Execução (RX 9070 XT, 1080p, sem VSync) | motor → menu 1,3 s · menu: 1950 objetos, 157 nós, RAM 302 MB, VRAM 46 MB · sessão: 11,5 mil objetos, 6687 nós, RAM 540 a 616 MB, VRAM 152 MB, textura 95 MB · 625 a 790 FPS, p95 1,8 a 2,4 ms, p99 2,0 a 2,9 ms nos pontos medidos · preparo de 7 a 27 s |

Remover imagens de documentação reduz só a árvore versionada: não altera o executável, a RAM, o FPS nem o histórico.

### Correções executadas (categoria A)

| Problema | Evidência | Correção | Arquivo |
|---|---|---|---|
| Caminho pessoal de outra máquina versionado | `movie_writer/movie_file="/Users/…/Movies/Godot"` | Seção `[editor]` removida (preferência do editor, sem efeito no jogo) | `game/project.godot` |
| Warning no editor | `unused_parameter` em `_refresh_texts` (verificação estrita em 108 scripts: só 2 avisos, os dois em legado) | Parâmetro `_state` | `game/audio/demo/lab_ui.gd` |
| README ensinava cenas legadas | Mandava abrir `mission_level` e `session_trial`; F5 abre o menu | Reescrito: menu, plantão, testes, documentação | `README.md` |
| Dados de playtest poderiam ser commitados | Pasta `telemetry` copiada para a raiz iria para o Git | `/telemetry/`, `/telemetry-*/`, `sessions*.csv`, `*.jsonl`, `*.x86_64` (os scripts em `game/scripts/telemetry` continuam fora da regra) | `.gitignore` |
| Divergências da telemetria sem explicação | Ver abaixo | Documentadas | `docs/TELEMETRIA.md` |

Nada mais foi alterado: não havia duplicatas (nenhum arquivo igual acima de 2 KB), temporários ou backups versionados, metadados órfãos ou referências quebradas (596 referências `res://` e 32 nomes relativos de áudio conferidos com a grafia exata; as 4 sem correspondência são de testes que verificam a ausência).

### Aviso `ObjectDB instances were leaked at exit`

- **Causa:** `AudioStreamPlayback` (e o `AudioStreamWAV` correspondente) de sons ainda tocando quando o processo termina. O servidor de áudio os segura em outra thread. Provas: script vazio, 0; menu fechado com o som tocando, 4 objetos e 2 recursos; menu com os sons parados e 0,3 s de espera, 0; parar e sair na hora, 4 de novo. Em sessão sobram os loops da Serra (`countryside`, `birds`, `breeze`), que se reiniciam sozinhos, e a lista de "recursos em uso" cita só esses WAVs.
- **Não é** o carregamento assíncrono (o caminho direto e o da tela de preparo vazam igual, em números parecidos), não cresce com as sessões e não aparece como gameplay. Também aparece fechando a janela pelo X; o botão Sair já para o som e espera 0,15 s, e por isso não vaza.
- **Repetição:** 4 sessões, 3 reinícios e voltas ao menu: objetos, nós, recursos, memória estática, textura e VRAM da engine ficam estáveis (menu 2229 a 2231 objetos; sessão 11 549 a 11 551). O conjunto de trabalho do processo sobe de forma lenta: no menu 307 → 467 → 464 → 463 → 481 → 503 MB; em sessão 566 → 616 MB em oito cargas. Origem não determinada (provável retenção do driver ou do alocador); sem efeito em poucas sessões.
- **Decisão:** não corrigido. Exigiria desligamento ordenado do áudio ao fechar a janela, mudando o comportamento de saída na véspera, por um aviso que só aparece no console ao encerrar. Os testes que mostram 2 a 6 objetos (smoke, ui, intro) seguem como "avisos conhecidos de saída".

### Telemetria

- Independente do jogo, sem rede (nenhuma API de rede em `game/`), dados em `user://`, caminhos portáveis, `BUILD` e `SCHEMA` gravados; `telemetria_test` 50/0 e `telemetria_integracao_test` 62/0.
- Sessão de 224 s: o registro tinha 2417,3 m e o relatório 2509,0 m (3,7%). **Definições diferentes:** a telemetria soma o deslocamento horizontal, o relatório soma em 3D. Pelas amostras de 4 Hz: 2416,7 m (horizontal) e 2504,8 m (3D). Nada a corrigir.
- Cobertura de desempenho de 197 s em 224 s: a janela ficou sem foco (`focus_lost` em t=7,7 s, `focus_back` com 26,0 s de partida); só quadros em foco entram, mais 1 s de acomodação: 26,0 + 1,0 s = 27,0 s, a diferença exata. Na sessão de 42 s a diferença foi de 1,05 s. Nada a corrigir.
- Sessão 51bbc… do WP-08A: `schema 3`, `completed`, sem erros.
- Para o dia da apresentação, trocar `BUILD` (hoje `demo-0.1-wp08a`) na build oficial, para separar as sessões.

### Desempenho em execução

- Custo por quadro de cada sistema (desligado um a um, van parada e andando, 2 rodadas): playground, rastreador de props, áudio da van, partículas, monitor de façanhas, limites do mapa, HUDs, missão e telemetria ficaram **dentro do ruído (±0,03 ms de 1,1 a 1,3 ms)**. O custo é de desenho (cerca de 450 a 660 chamadas). Nenhuma otimização de script se justifica; nada foi alterado.
- Colisão de árvores já é por células (só as vizinhas processam). O `camera_ignore` é coletado uma vez.
- Antes → depois deste pacote (mesmo código de jogo): oficina 630 → 626 FPS, pátio 688 → 687, represa 763 → 763, travessias 697 → 700, p99 2,3 → 2,3 / 2,3 → 2,3 / 2,0 → 2,1 / 2,9 → 2,9 ms; chamadas de desenho e memória iguais. Sem ganho a declarar: nenhum código executado em jogo mudou.

### Carregamento e a roda

- O preparo varia entre 7 e 27 s na mesma máquina e no mesmo código (cache de shaders do driver). Em 15 a 22 s medidos, cerca de 2 s são a montagem da cena e o resto, o primeiro desenho do mundo.
- **Causa da roda parada:** a roda é um `_process` na thread principal. O primeiro desenho bloqueia essa thread enquanto o driver compila os programas do OpenGL e envia texturas e malhas. Sem thread própria não há como animá-la. O "baker" de shaders da Godot não existe para o renderizador Compatibility ([documentação](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html)). Atenuar exigiria fatiar o primeiro desenho (reestruturar o carregamento): categoria C. Preservado; o warm-up não tem etapa duplicada nem recurso antigo (os 12 emissores novos não aumentaram o tempo).

### Exportação (presets e filtros)

- Só existe o preset **Windows Desktop**, com `export_filter="all_resources"` e filtros vazios: o pacote leva `tests/`, `tools/`, o laboratório de áudio, sons antigos e cenas legadas. Modelos 4.7.2 instalados: só Windows. Não há preset nem modelos para Linux.
- **Estratégia recomendada:** manter `all_resources` e acrescentar `exclude_filter` com **arquivos exatos**, não por pasta. Exportar "cenas e dependências" não é seguro: há cargas por nome (`ArtLayer.raw_mesh` abre `quaternius_nature/<modelo>.gltf` quando falta o `.res`; `TEXTURES + camada + ".jpg"`; `Kit.sound("pasta/%s.wav")`; `GameplaySfx` lista pastas), e foi o que derrubou o `main_menu.gd` antes. Um filtro por pasta já falhou no ensaio: `terrain_showcase/*.tres` excluía o `ground_surface.tres` usado pelo mundo.
- **Filtro validado** (lista completa e medidas em [EXPORTACAO.md](EXPORTACAO.md); 57 arquivos mais `audio/demo/*`, `audio/engine_bench.*` e `tests/*`): cenas e recursos exclusivos do legado, `tools/*`, laboratório e motor antigo de áudio, `audio/sfx/*.wav` antigos (inclui o `v8_idle_loop.wav` do Pixabay), 8 sons de `audio/mission` sem uso e 4 loops antigos de turbo e motor.
- **Validação do pacote:** o binário do editor roda os testes lendo só o `.pck` (`--main-pack`): com o filtro (testes incluídos), `plantao_test` 100/0, `reboque_test` 38/0, `diversao_test` 43/0, `telemetria_integracao_test` 62/0, `telemetria_test` 50/0, `ui_test` 60/0, `intro_test` 33/0, `display_test` 47/0, `audio_test` 240/0, `stunt_sequence_test` 41/0, `driving_feel_test` 13/0, `serra_terrain_test` 0 falhas. O `smoke_test` falhou em 9 verificações, todas sobre `game_session.tscn`, `session_results.tscn` e `van_engine_audio.tscn`, que o filtro retira de propósito (são fixtures de teste). Os executáveis exportados não aceitam `--script` nem cena por linha de comando (modelos sem `path overrides`): a verificação final é abrir a build e jogar.
- **Preset Linux:** criar com o mesmo filtro. Depende dos modelos de exportação 4.7.2 para Linux (download grande; não instalado sem autorização).
- O executável (104 MiB) é o modelo oficial da Godot: o `.pck` é só 27 MiB. A maior textura do pacote é a foto do menu (`serra_van.webp`, origem de 0,4 MiB, 3,0 MiB importada): trocar a compressão é decisão de arte (categoria B).

### Linux (análise estática; nada testado em Linux)

- Sem diferença de caixa nos nomes (596 referências e 32 nomes de áudio), sem nomes com espaço ou acento, sem biblioteca nativa nem GDExtension, sem chamada de sistema do Windows, sem caminho `C:\`; telemetria e preferências em `user://`; fontes dentro do projeto; shaders do Compatibility; monitores por `DisplayServer`. Pendente de teste real: controle Xbox via SDL, tela cheia e detecção de monitor, OpenGL 3.3 do driver do laboratório, permissões de escrita em `user://`, áudio.

### Licenças

- Atribuições presentes e conferidas (Quaternius CC0, Kenney, fontes OFL, `game/audio/CREDITS.md` e tela de Créditos). Nenhuma foi removida.
- **Pendência do Pixabay continua aberta e não resolvida** (`game/audio/CREDITS.md`): o MP3 original e o `v8_idle_loop.wav` já estão no histórico; os 3 sons de turbo e os 8 loops de motor novos (`audio/engine/v8_*`) são derivados e entram no jogo. O filtro retira da exportação o `v8_idle_loop.wav` e o motor antigo; os derivados aprovados seguem no pacote. `tools/audio/source_recordings/ford-mustang-engine-1985.mp3` fica fora do pacote (pasta `tools/` na raiz).

### Candidatos que precisam de aprovação (categoria B; nada foi removido)

| Candidato | Finalidade | Tamanho | Dependências | Risco | Recomendação |
|---|---|---|---|---|---|
| Capturas `docs/wp03b`, `wp03c1`, `wp03c2`, `wp03d`, `wp03e`, `wp04b`, `wp04c`, `van-lg01` | Evidência da evolução | 9,4 MiB, 47 arquivos | Citadas em 2 a 6 trechos de `DEMO_STATUS.md` | Baixo (só a árvore) | Depois do playtest: 1 a 2 por pacote em `docs/evolucao/` (cerca de 2 a 3 MiB), o resto fora do Git (releases ou disco), ajustando os links. Sem reescrever o histórico |
| `docs/gdd/assets` e `docs/tdd` | Entregáveis acadêmicos | 13,9 MiB | `docs/gdd/index.html` | Alto para a entrega | Manter |
| `output/pdf` | PDFs gerados do GDD e do TDD | 14,3 MiB | Regeneráveis do HTML | Baixo | Manter até o GDD final; depois, fora do Git |
| Cenas legadas (`driving_test`, `mission_level`, `session_trial`, `terrain_showcase`, `extreme_extension`, `valley_scenery`, `van_cinematic`, `main`, `mission_route_nature`, `mission_nature_interactions`, `repair_*`, `world/*`) e scripts exclusivos | Protótipos | 45 arquivos, 2,5 MiB | AGENTS manda preservar; `smoke_test` usa `game_session` e `session_results`; `main.tscn` usa `luciano.gd` | Médio | Manter no repositório; já fora do pacote pelo filtro |
| Laboratório e motor antigo de áudio (`audio/demo`, `engine_bench`, `van_engine_audio`, 7 WAVs em `audio/sfx/`) | Ferramentas de som e motor anterior | cerca de 1,4 MiB | `audio_test` e `smoke_test`; `v8_idle_loop.wav` é do Pixabay | Médio | Manter até decidir o Pixabay; fora do pacote |
| `audio/mission/` (8 WAVs sem uso) | Sons de chegada retirados no WP-05.1/06 | 0,47 MiB | Nenhum script os carrega; `audio_test` verifica que `call` e `go` não existem | Baixo | Remover depois do playtest ou manter; já fora do pacote |
| Modelos Kenney não usados (`serra/workshop/city` e `factory`, 17 `.glb`) | Kit importado por inteiro | cerca de 0,65 MiB | Licenças no lugar | Baixo | Manter; ganho irrelevante |
| Fontes do Quaternius (`.gltf`, `.bin`, `Mushrooms.png`, 29+29+2 arquivos) | Fallback do `ArtLayer` e regeneração | 4,8 MiB | **Carregados por nome em execução** | **Alto** | **Não remover** (a busca textual os dá como sem uso) |
| Texturas `serra/textures/*.jpg` (7) | Camadas do terreno | 0,7 MiB | Carregadas por nome | Alto | Não remover |
| Geradores `game/tools/*.gd` e `tools/art`, `tools/audio` (com `source_recordings`) | Regenerar mundo, arte e áudio | 3,2 MiB | Gravam arquivos; fontes de áudio (Ford V8 CC BY, Mustang Pixabay 0,36 MiB) | Médio | Manter; Pixabay segue pendente |
| `serra_van.webp` (foto do menu) | Fundo do menu | 3,0 MiB no pacote; cerca de 20 MiB de textura no menu (total do menu: 40) | `main_menu.gd` | Médio (arte) | Opcional: compressão com perda; precisa de aprovação artística |
| Objetos soltos do Git | Armazenamento interno | 154 MiB | Nenhuma | Nenhum | `git gc` pelo responsável, depois do playtest |
| `build/` local (28/11) | Exportação antiga | 111 MiB | Ignorada | Nenhum | Apagar à mão quando quiser |

### Riscos registrados (categoria C; nada foi alterado)

- Primeiro desenho bloqueante (acima) e variação de 7 a 27 s no preparo.
- Conjunto de trabalho do processo crescendo cerca de 10 a 20 MB por reinício, com os contadores da engine estáveis.
- O aviso de saída depende do desligamento do áudio.
- Referências: `AGENTS.md` ainda cita `game_session.tscn` como cena oficial da demo (hoje é o plantão) e `docs/DEMO_STATUS.md` traz a lista de bugs de 28/11 (carga de 15 a 18 s, `luciano.gd`) já conhecida.

### Testes executados (sobre o estado final, em cópia limpa do que está versionado)

- Importação limpa: 6,7 s, sem erro.
- Suíte completa uma vez, antes e depois: `smoke` 117/0, `diversao` 43/0, `plantao` 100/0, `reboque` 38/0, `telemetria` 50/0, `telemetria_integracao` 62/0, `stunt_sequence` 41/0, `audio` 240/0, `ui` 60/0, `intro` 33/0, `display` 47/0, `driving_feel` 13/0, `serra_terrain` 0 falhas. Avisos de saída iguais aos de antes (smoke 2, ui 6, intro 6).
- Verificação estrita de avisos em 108 scripts: 2 (legado; um corrigido).
- Fluxo real com janela e a tela de preparo: menu → sessão → menu (4 vezes) e 3 reinícios, sem erro de script.
- Não validados: áudio por escuta, controle físico, diversão, Linux, build exportada rodando.

### Próximos passos

1. Revisar as recomendações da tabela e do filtro de exportação.
2. Pacote da build oficial: aplicar o filtro, criar o preset Linux (com os modelos 4.7.2), trocar `BUILD`, exportar e abrir a build nos dois sistemas.
3. Depois do playtest: capturas históricas, `audio/mission`, `git gc`.
4. Commits sugeridos: (1) `chore(repo): ignore local playtest data and fix README` (`.gitignore`, `README.md`); (2) `chore(project): drop personal editor path and unused-parameter warning` (`game/project.godot`, `game/audio/demo/lab_ui.gd`); (3) `docs: record WP-08B audit` (`docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`, `docs/TELEMETRIA.md`, `docs/EXPORTACAO.md`).

### Interrupção por queda de energia (01/12)

O computador desligou durante este pacote. Conferido na retomada: HEAD `36fbb32` intacto, `git fsck` sem erro (só objetos soltos sem uso), nenhum `.lock`, nenhum processo da Godot, nenhum arquivo versionado vazio nem com bytes nulos, cache `game/.godot` sem arquivo vazio. As alterações listadas acima estavam completas. As medições e testes já feitos não foram repetidos: nada que eles usaram mudou depois deles (só documentação).

## Handoff do WP-09

**02/12/2026 · Claude Code local (Windows, Godot 4.7.2).** HEAD inicial `5087ca9`, branch `feat/demo-world-redesign`, árvore limpa. Nenhuma regra de jogo, física, arte, áudio, menu, HUD ou missão mudou. Detalhes técnicos, filtro e medições em [EXPORTACAO.md](EXPORTACAO.md).

### O que mudou no repositório

| Arquivo | Mudança |
|---|---|
| `game/export_presets.cfg` | Preset Windows (release, `all_resources`, filtro validado, metadados `0.1.0-beta.1`) e preset novo `Linux x86_64` (release, mesmo filtro) |
| `game/project.godot` | `config/version="0.1.0-beta.1"` |
| `game/scripts/telemetry/playtest_probe.gd` | `BUILD = "0.1.0-beta.1"` (esquema 3 mantido) |
| `tools/release/build_release.ps1`, `tools/release/textos.ps1` | Geração reproduzível dos pacotes (veja EXPORTACAO.md) |
| `docs/EXPORTACAO.md`, `docs/TELEMETRIA.md`, `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`, `README.md` | Documentação da release |

Nenhuma correção de código de jogo foi necessária: o executável abriu, jogou, reiniciou e fechou sem erro.

### Entrega (fora do Git)

`Área de Trabalho\Van4x4-Beta\`: `Van4x4-v0.1.0-beta.1-Windows-x64.zip` (60,6 MiB), `Van4x4-v0.1.0-beta.1-Linux-x86_64.zip` (51,4 MiB), `LEIA-ME.txt`, `SHA256SUMS.txt`, `telemetria-playtest\` (vazia) e `Van4x4-Windows-extraido\` (cópia pronta para abrir). Executável Windows 104,1 MiB + `.pck` 27,7 MiB; executável Linux 70,1 MiB + o mesmo `.pck`.

### Modelos de exportação

Baixados do repositório oficial `godotengine/godot-builds` (4.7.2-stable), SHA-512 conferido com o arquivo oficial; instalados só Linux release/debug x86_64 e `version.txt`. O modelo Windows já instalado é idêntico ao oficial.

### Licenças (resposta objetiva)

- **Arquivos envolvidos (Pixabay):** `audio/turbo/{activate_1,activate_2,roar}.wav` (mistura de nitro, foguete e lança-chamas do Pixabay) e `audio/engine/v8_*_on/off.wav` (8 loops de motor feitos de grãos do Mustang 1985 do Pixabay com síntese). Já no histórico do Git, fora da build: `tools/audio/source_recordings/ford-mustang-engine-1985.mp3` (original do Pixabay) e `audio/sfx/v8_idle_loop.wav`.
- **Estão na build?** Os 11 derivados, sim, em formato importado e já misturado dentro do `.pck`. O MP3 original e o `v8_idle_loop.wav` não.
- **Condições conhecidas** (leitura dos termos pelo projeto, não parecer jurídico): o Pixabay permite usar e adaptar em um jogo, mas proíbe distribuir o conteúdo isolado; originais CC0 correspondentes existem no Freesound para o Mustang, o nitro e o foguete (o lança-chamas não tem versão CC0).
- **Impedimento concreto para distribuir esta beta a colegas e à disciplina?** Nenhum encontrado. O risco que o projeto registrou está no repositório público (original e `v8_idle_loop.wav` isolados), não no pacote.
- **Situação:** **continua pendente**; não foi resolvida nem substituída. Antes de qualquer distribuição pública (loja, site), trocar pelas versões CC0.
- **Outras atribuições:** Swimming pool splash (CC BY 4.0) e Ford V8 5.0 (CC BY 3.0) são atribuição obrigatória e estão na tela Créditos e em `LICENCAS/`. Quaternius, Kenney e Poly Haven são CC0; as fontes são SIL OFL 1.1.
- **A confirmar pelo responsável:** o README do terreno diz que a textura `ground_detail.png` foi gerada com uma ferramenta de imagem (IA); confirmar que os termos da ferramenta permitem a distribuição.

### Controles (por análise)

`project.godot` e a interface concordam: W/RT acelera, S/LT freia e dá ré, A/D e analógico esquerdo dirigem, Shift/A turbo, Espaço/B freio de mão, E/X cabo, bomba e instalar, R/Y reposicionar, Esc/Start pausa; menus por direcional, A confirma, B volta. Verificado só por código e por `ui_test`; **controle físico não testado**.

### Limitações e pendências

- Não validados no executável: missão completa, reboque, bomba, rampas e resultados reais (só pelos testes lidos do `.pck`); Exibição (modo, resolução, monitor, V-Sync, FPS, persistência, reversão); registro desligado; controle; Acer; Linux.
- Linux: exportado e conferido na estrutura (ELF x86-64, glibc 2.28+, bibliotecas do sistema, permissões no ZIP, `iniciar.sh`); **não executado**.
- A tela de preparo leva 15 a 26 s na primeira vez neste computador e a roda pode parar (primeiro desenho; categoria C do WP-08B).
- Na lista de opções, 50% de escala 3D não existe: a Exibição oferece 720p e a nativa; para hardware modesto a escada é nativa → 3D em 1280 × 720 → janela 1280 × 720.
- O executável usa o ícone padrão da Godot e não é assinado (o SmartScreen pode avisar).
- Durante a validação, uma tentativa de automatizar a tela Exibição deixou o foco sair do jogo e as teclas simuladas (setas, Enter, Esc, W, Shift) foram para outra janela do computador do responsável; as capturas dessa tentativa foram apagadas e nada foi aproveitado.

### Commits sugeridos

1. `build(release): add Windows and Linux export presets for 0.1.0-beta.1` — `game/export_presets.cfg`, `game/project.godot`, `game/scripts/telemetry/playtest_probe.gd`
2. `build(release): add reproducible packaging script` — `tools/release/`
3. `docs(release): document the beta release and validation` — `docs/`, `README.md`
## Handoff do WP-10

**06/12/2026 · Claude Code local (Windows, Godot 4.7.2).** Branch `feat/demo-world-redesign`, HEAD `6a120c0`. Gameplay, controles e recompensas, a partir dos problemas do beta ([PLAYTEST_FEEDBACK.md](PLAYTEST_FEEDBACK.md)). **Implementado e testado por automação; aguarda playtest humano (condução, áudio e aprovação artística). Sem commit.** Mapa, rampas, modelo da van, física geral, turbo aéreo, recuperação, reboque, bomba, fluxo das missões, cinemática, menu, Exibição, música e presets de exportação ficaram como estavam.

### Problema do beta → solução

| Problema | Solução |
|---|---|
| Ninguém achava o turbo nem a recuperação | Legenda fixa no canto inferior direito (`controls_legend.gd`): Acelerar, Frear/ré, Direção, **Turbo** (placa âmbar, tecla e texto maiores), Freio de mão, **Recuperar** (moldura creme). Troca teclado ↔ Xbox sozinha (`InputDevice`) e só se remonta quando o dispositivo muda. O lembrete temporário do turbo saiu |
| Faltava drift | `drift_tracker.gd`, filho do `StuntMonitor`, que segue a única autoridade de pontuação |
| Pontuação sem evolução | Quatro níveis visuais pelo combo (limpo, faíscas, chamas, relâmpagos e explosões), gritos curtos e estrelas com brilho |
| Estrelas sem som | Carimbo por estrela (3 alturas), som de subida de nível e de fim de drift, sem som por incremento |
| Drift fora dos resultados e da telemetria | Cartões novos e telemetria no esquema 4 |

### Drift: critérios e parâmetros (todos `const`/`@export` em `drift_tracker.gd` e `stunt_monitor.gd`)

Detecção sintetizada da física existente (não há sensor exato de derrapagem). Conta quando, no chão: velocidade ≥ 25 km/h; ângulo entre o corpo e a velocidade ≥ 10° para entrar (sai abaixo de 6°) e ≤ 80°; velocidade lateral ≥ 2,0 m/s (sai abaixo de 1,2); intenção do jogador (esterço ≥ 0,25 ou freio de mão); confirmação depois de 0,45 s seguidos; lacunas de até 0,25 s não cortam; impacto trava a detecção por 0,8 s. Não pontua: aquecimento, partida parada, ré, ar, água, capotamento, reposicionamento (`R` cancela e desfaz o que o drift em curso somou).

Pontos: início 40; por segundo `70 × clamp(deriva/30°, 0,3…1,5) × clamp(km/h ÷ 60, 0,5…1,6) × (1 + min(tempo ÷ 6 s, 1))`; marco a cada 3 s de +60 e uma façanha a mais. O drift entra no combo como as demais façanhas: pontos-base × multiplicador `1 + 0,5 × (façanhas − 1)`, teto 4. Estrelas em 350 e 900; níveis visuais por pontos (no WP-10 eram 4, com o 3 em 1800; **superado pelo WP-10.1: seis níveis em `level_points`**). Destruir objetos prolonga o combo (uma façanha a cada 1,5 s), mas os pontos do objeto continuam só em `SessionStats` (sem contagem dupla). Combo só de chão não ganha bônus de pouso nem de recuperação (`ground_only` = sem salto nem giro).

### Comportamento observado com a física real (Serra, só `Input.action_press`)

- Acelerar + esterço total: derrapagem de no máximo ~9°, **não conta** (proposital: curva normal não é drift).
- Soltar o acelerador com esterço total: 10–14°, drift curto.
- Toque de freio de mão (350–600 ms) + esterço + acelerador a 20–28 m/s: 13–18°, drift de cerca de 2,4 s (~270 pts).
- Freio de mão contínuo: a van roda (90–100°); conta enquanto o ângulo ≤ 80° e a velocidade ≥ 25 km/h (~150–230 pts em ~2 s).
- Toque de 200 ms muitas vezes falha. Drifts naturais são curtos: o "drift longo" vem de encadear drifts (multiplicador) e de combinar com saltos e destruição.

### Efeitos de recompensa

`stunt_reward_fx.gd` (desenho em `_draw`, anel fixo de partículas, sem nós novos por quadro, raios renovados a ~2,4 Hz para não piscar, desligado e sem `_process` ao fim). Nível 0 igual ao de antes; nível 1 faíscas; nível 2 chamas + pulso e minierupções; nível 3 relâmpagos, explosões (no máximo uma a cada 0,35 s) e grito. Frases: "ISSO!", "VAN VOADORA!", "A GRAVIDADE É OPCIONAL!" etc. (`SHOUTS`, `SHOUTS_AIR`), ajustadas para caber na coluna.

### Resultados e telemetria

Cartões (só se maiores que zero): Drifts, Maior drift (s), Distância em drift, Pontos de drift; comentário "O pneu pediu aposentadoria." com 8 s de drift. Telemetria esquema 4, aditivo: eventos `drift`, `drift_end` e `combo_level`; bloco `drift` no resumo; `stunts.best_level`; 7 colunas novas no `sessions.csv`; `driving.drifts` e `driving.drift_s` agora vêm do monitor (sem segundo detector). Telemetria continua local, opcional e independente do jogo ([TELEMETRIA.md](TELEMETRIA.md)).

### Arquivos

Novos: `game/scripts/{controls_legend,drift_tracker,stunt_reward_fx}.gd`, `game/audio/stunt/{star_1..3,level_up_1..3,drift_end}.wav` (sintetizados por `tools/audio/build_audio_library.gd`, grupo `recompensas`; sem terceiros), `game/tests/{wp10_drift,wp10_integracao,wp10_ui}_test.gd`, `docs/PLAYTEST_FEEDBACK.md` e os `.uid`/`.import` gerados pela importação.
Alterados: `stunt_monitor.gd`, `stunt_reward_ui.gd`, `stunt_reward_art.gd`, `driving_hud.gd`, `driving_hud.tscn` (painel um pouco acima), `arcade_speedometer.gd`, `plantao_hud.gd`, `antenna_mission_ui.gd`, `plantao_results.gd`, `session_stats.gd`, `session_controller.gd`, `playtest_probe.gd`, `input_device.gd` (desconexão do último controle volta ao teclado), `stunt_audio.gd`, `audio/CREDITS.md`, `tools/audio/build_audio_library.gd`, `tests/{audio,telemetria,diversao}_test.gd`, `docs/DEMO_PLAN.md`, `docs/TELEMETRIA.md`.

### Testes executados (06/12/2026, Claude Code local, Godot 4.7.2, cópia de testes sincronizada com o repositório, `--headless`, sem teclado nem mouse do sistema)

| Teste | Resultado |
|---|---|
| `wp10_drift_test` (positivos e negativos do detector, combos, proteções) | 46 verificações, 0 falhas |
| `wp10_integracao_test` (van real na Serra, telemetria ligada e desligada, resultados, `session.json`, CSV) | 24 verificações, 0 falhas |
| `wp10_ui_test` (legenda em 6 proporções, troca de dispositivo, efeitos por nível, 400 atualizações sem crescer nós, cartões) | 33 verificações, 0 falhas |
| `stunt_sequence_test` | 41, 0 falhas |
| `audio_test` | 250, 0 falhas |
| `smoke_test` | 117 ok, 0 falhas |
| `telemetria_test`, `telemetria_integracao_test` | 50 e 62 ok, 0 falhas |
| `ui_test`, `plantao_test`, `reboque_test`, `intro_test`, `display_test`, `diversao_test` | 0 falhas (`diversao_test` foi atualizado para o esquema 4) |

Ressalvas: o aviso `invalid UID` de `serra_exploration.tscn` e `ObjectDB instances leaked at exit` já existiam antes; `telemetria_integracao_test` imprime de propósito um erro de diretório (caso de pasta bloqueada). A importação foi rodada no repositório com o editor fechado.

### Desempenho (1920 × 1080, sem V-Sync, janela, mesmo roteiro; HEAD × WP-10)

Rodada isolada, 5 s por fase, mesma cena: média 1,64 ms (HEAD) × 1,61 ms (novo), p95 2,2 × 2,2 ms, sem diferença mensurável. Chamadas de desenho: ~437 → 479 (+44, todas da legenda; sem legenda 435). Nós: 6672 → 6715 (+43, legenda e camada de efeitos). Memória estática: 185,0 → 187,0 MB. Efeitos nos níveis 0 a 3 (120 quadros cada): sem picos acima de 12 ms, nenhum quadro > 33 ms. **O computador alterna entre faixas de ~1,6 e ~2,2 ms por quadro entre execuções (também no HEAD)**; por isso as rodadas completas (fps 380–480 no novo e 600+ no HEAD) não servem para atribuir custo ao WP-10. Não afirmamos ganho nem perda; a legenda custa chamadas de desenho (o WP-13 pode agrupá-las).

### Capturas (fora do repositório)

`scratchpad\wp10\final\`: `hud_teclado.png`, `hud_xbox.png`, `real_drift_pontuando.png` (van real), `fx_nivel1/2/3.png`, `real_resultados_drift.png`, `mosaico_wp10.png`; HUD também em 1024×768, 1280×720, 1680×1050, 2560×1080 e 2560×1440 em `wp10\cap\`. Níveis 1 a 3 foram gerados alimentando a interface com resumos sintéticos (a física real chega ao nível 0–1 num único drift).

### Limitações e riscos

- Implementado, **aguardando playtest**: sensação do drift, ritmo e leitura dos efeitos, volume e timbre dos sons novos, legibilidade da legenda em monitores reais, controle Xbox físico (só eventos sintéticos).
- A van não é "drift-friendly": o 10° de entrada e o 25 km/h podem parecer exigentes para quem só curva com acelerador. Ajustes propostos (não aplicados, pois a física é aprovada): reduzir a entrada para 8° se o playtest reclamar; folga de aderência com acelerador + esterço; zonas de drift no WP-11.
- A legenda de 3 × 2 ocupa ~555 × 95 px a 1920 × 1080; cobre pouco, mas as missões reservam a área.
- O texto de estatística da recompensa pode ficar sobre cartazes 3D da oficina (leitura só prejudicada nesse ponto).

### Roteiro de playtest (10 min)

1. Abrir o jogo e ler a legenda; achar o turbo e a recuperação sem ajuda. Trocar para o controle e conferir os botões.
2. Na reta da oficina, acelerar, esterçar e tocar no freio de mão: confirmar que o drift pontua, que o título "Drift!" aparece e que o tempo sobe.
3. Encadear dois drifts e um salto; ver o multiplicador e o nível mudarem (faíscas, chamas, relâmpagos).
4. Escutar as estrelas e o fim do drift; avaliar se algum som irrita.
5. Terminar a partida e ler os cartões de drift. Marcar o que ficou confuso.

### Commits sugeridos

1. `feat(hud): add fixed controls legend with keyboard and Xbox detection` — `controls_legend.gd`, `driving_hud.gd`, `driving_hud.tscn`, `arcade_speedometer.gd`, `input_device.gd`, `plantao_hud.gd`, `antenna_mission_ui.gd`
2. `feat(stunts): add drift detection to the stunt monitor` — `drift_tracker.gd`, `stunt_monitor.gd`, `session_controller.gd`
3. `feat(rewards): add combo level effects, stars and level sounds` — `stunt_reward_fx.gd`, `stunt_reward_ui.gd`, `stunt_reward_art.gd`, `audio/stunt/*`, `stunt_audio.gd`, `tools/audio/build_audio_library.gd`, `audio/CREDITS.md`
4. `feat(telemetry): report drift in results and playtest logs` — `session_stats.gd`, `plantao_results.gd`, `playtest_probe.gd`, `docs/TELEMETRIA.md`
5. `test(wp10): cover drift, legend, rewards and integration` — `game/tests/*`
6. `docs(wp10): record feedback, plan and handoff` — `docs/`

## Handoff do WP-10.1

**06/12/2026 · Claude Code local (Windows, Godot 4.7.2).** Ajuste fino do WP-10 sobre o mesmo estado do repositório (HEAD `6a120c0`, WP-10 ainda sem commit). **Implementado e testado por automação; aguarda playtest humano (sensação de condução, áudio e aprovação artística). Sem commit.** Não houve redesenho: mapa, rampas, suspensão, centro de massa, turbo, reboque, missões, `StuntMonitor` (só os limiares de nível), HUD e legenda ficaram como estavam.

### A. Drift: o que mudou

Problema do playtest: o freio de mão "prendia" a van (perdia velocidade mesmo acelerando, forçava soltar, acabava o drift cedo).

| Onde | Mudança |
|---|---|
| `van_controller.gd`, freio de mão | Com acelerador e velocidade > 4 m/s a frenagem cai a ~20% (`HANDBRAKE_DRIVE_BITE`), a tração volta (`HANDBRAKE_DRIVE`) e a resistência da superfície é compensada; sem acelerador a frenagem é a de antes, mais leve em velocidade (`HANDBRAKE_COAST_BITE`) |
| `van_controller.gd`, sustentação | O peso do drift só decai devagar (`DRIFT_HOLD_FALL` 0,2) quando há acelerador, esterço ≥ 0,3, ≥ 9 m/s e deslize lateral ≥ 2,5 m/s; fora disso a recuperação de aderência é a de antes. Dá para sustentar o drift com acelerador + esterço depois de soltar o freio |
| `van_controller.gd`, giro | Quando a deriva passa de 38°, o giro de guinada é amortecido até 85% aos 78° (só com drift ativo e esterço a favor do deslize): evita rodopio e capotamento |
| `drift_tracker.gd` | Saída em 5° (era 6°) e lacuna tolerada de 0,4 s (era 0,25 s); entrada (10°, 25 km/h, 0,45 s) igual |

Observado (físico real na Serra, 24 m/s, `Input.action_press`): toque de 0,35 s + esterço + acelerador: 86 → 83 → 70 → 61 km/h, drift de 2,9 s (antes 2,4 s); toque de 0,2 s, que antes falhava, agora inicia; freio de mão segurado 1,5 s com acelerador: drift de 3,5 s, 592 pts, saindo a 51 km/h (antes 52, mas com 40° de deriva e queda a 46 no meio); segurado 3 s: 86 → 83 → 71 km/h (antes 86 → 72 → 36); segurado 6 s a 20 m/s: 6,3 s, 96 m, 1674 pts. Sem freio de mão a condução é a de antes, e esterço sem freio de mão e sem deslize não vira drift. Limitação: em círculo contínuo de freio de mão (50° de deriva) a velocidade ainda cai a ~45 km/h. Inclinação máxima nos testes: 26° (antes 37–41°); contra-esterço a 24 m/s não tomba mais (a física antiga chegou a 69°).

### B. Recompensa: composição, linguagem e progressão

- **Posição:** topo central (≈15% da altura), faixa horizontal estilo bússola, sem cobrir a van nem o lado esquerdo; os controles protegidos do HUD empilham abaixo. O marcador de objetivo deixou de ser protegido.
- **Linguagem:** número grande inclinado (cresce com o nível), gritos onomatopeicos e cartunescos por nível (`SHOUTS`, `SHOUTS_AIR`, `SHOUTS_DRIFT`, `SHOUTS_SMASH`; ex.: "OPA!", "PIUUU!", "TCHAM!", "DESTINO: ÓRBITA!", "A GRAVIDADE É OPCIONAL!"), explosões que saem do centro para fora, informação (estrelas, linha de estatística) subordinada; sem estroboscopia.
- **Progressão em seis níveis** (`level_points` no `StuntMonitor`: 450, 900, 1600, 2600, 4000, 6500 pontos): 0 limpo; 1 pulso e faíscas pequenas; 2 chamas leves; 3 mais chamas; 4 raios e algumas explosões; 5 mais chamas e raios; 6 extremo, só para combos absurdos. Um salto simples (400) fica no nível 0. `extreme_score_factor` foi removido.
- **Áudio:** `stunt_audio.gd` mapeia os seis níveis nos três sons existentes (`level_up_1..3`); sem arquivos novos.
- **Integração:** drift prolonga o combo enquanto durar; após o fim há ~1,1 s de janela para encadear salto, pouso ou destruição. Medidos: drift curto 210 pts; sustentado ~520–530; drift + salto ~1024–1068 (3 estrelas, nível 2); drift + 3 destruições 339 (os pontos do objeto continuam só em `SessionStats`, sem contagem dupla).

### Testes executados (06/12/2026, Claude Code local, Godot 4.7.2, cópia de testes sincronizada com o repositório, `--headless`)

| Teste | Resultado |
|---|---|
| `wp10_drift_test` (limiares dos 6 níveis, positivos e negativos do detector, combos) | 52 verificações, 0 falhas |
| `wp10_integracao_test` | 24 ok, 0 falhas |
| `wp10_ui_test` (níveis 0 a 6, 8000 pontos, nós estáveis, legenda, resultados) | 36 verificações, 0 falhas |
| `stunt_sequence_test` / `audio_test` | 41 / 250 verificações, 0 falhas |
| `smoke_test` | 117 ok, 0 falhas |
| `driving_feel_test` | 13 ok, 0 falhas |
| `telemetria_test` / `plantao_test` / `reboque_test` / `diversao_test` | 50 / 100 / 38 / 43 ok, 0 falhas |

Sem `SCRIPT ERROR` em nenhum log. Cenários de drift rodados por scripts temporários fora do repositório: toque curto, freio de mão sustentado com acelerador, curva em terra, recuperação de aderência, drift → salto (impulso vertical, a rampa do harness fecha a janela), drift → destruição, caso que não conta (esterço sem deslize) e controle sem freio de mão. Aviso conhecido: `invalid UID` de `serra_exploration.tscn`. Não foi feita auditoria completa nem exportação.

### Desempenho (1280 × 720, sem V-Sync, janela, mesmo roteiro; HEAD × estado atual, duas rodadas cada)

Frames: HUD parado p50 2,08–2,11 × 2,08–2,19 ms; reta acelerando p50 2,25–2,44 × 2,55–2,59 ms; derrapagens p50 1,84–1,86 × 2,03–2,15 ms; nenhum quadro > 33 ms, máximo 12,2 ms. Chamadas de desenho +36 a +57 na condução (legenda e camada de efeitos, já do WP-10); nós 6672 → 6715; memória estática ~195 → ~207 MB. Efeitos por nível (120 quadros cada, p50): 1,81–1,88 (0), 1,97–2,23 (1), 1,98–2,36 (2), 2,16–2,42 (3), 2,52 (4), 2,41 (5), 2,68 (6) ms; desenhos 462 → 535 no nível 6; nenhum quadro > 33 ms; contagem de nós constante. O tempo médio de física ficou em 1,5–1,9 ms contra 1,2–1,6 ms no HEAD nas fases de condução (o WP-10 já media 1,4–1,6 ms; o ajuste do WP-10.1 acrescenta poucas linhas por passo e não dá para atribuir a diferença a ele). A máquina alterna entre faixas de ~1,6 e ~2,2 ms entre execuções, então estas diferenças estão dentro do ruído; **não afirmamos ganho nem perda**. O reposicionamento da recompensa não altera o custo (só muda o lugar do painel). "Repouso final" não é comparável entre HEAD e novo (a van termina em lugares diferentes do roteiro).

### Capturas (fora do repositório, em `scratchpad\wp10\final2\`)

`real_1_drift_curto.png`, `real_2_drift_sustentado.png`, `real_3_combo_drift_salto.png`, `real_4_combo_drift_destruicao.png` (van real, com janela); `fx_nivel0` a `fx_nivel6.png`, `fx_nivel6_b.png` (níveis intermediário, chamas e extremo com raios), `fx_resultado6.png` e `fx_resultado_drift.png` (composição topo central); `mosaico_wp10_1.png`. Os níveis foram gerados alimentando a interface com resumos sintéticos; os drifts e combos são da física real.

### Arquivos

Alterados no WP-10.1 (sobre o WP-10, ainda sem commit): `game/scripts/van_controller.gd`, `drift_tracker.gd`, `stunt_monitor.gd`, `stunt_reward_fx.gd`, `stunt_reward_ui.gd`, `game/audio/stunt_audio.gd`, `game/tests/{wp10_drift,wp10_ui,audio}_test.gd`, `docs/{DEMO_STATUS,DEMO_PLAN,TELEMETRIA}.md`. Sem arquivos novos no repositório (nenhuma importação adicional necessária). A constante `BUILD` da sonda não foi alterada.

### Limitações e riscos

- **Aguardando playtest humano:** sensação do freio de mão e da sustentação, dificuldade do drift em curvas reais, ritmo e legibilidade dos efeitos (os novos extremos não foram vistos em movimento por um humano), explosões e inclinação do número, volume dos sons.
- Sustentação só com acelerador + esterço + deslize lateral ≥ 2,5 m/s e ≥ 9 m/s; em círculo contínuo de freio de mão a velocidade ainda cai (~45 km/h).
- Em rodadas longas o harness cai do fim da pista (~4 s em alta velocidade) e tomba: artefato do teste, também com a física antiga.
- A linha de estatística da recompensa pode ficar sobre cartazes 3D da oficina.
- A telemetria mantém o esquema 4; `stunts.best_level` e `combo_level` agora vão a 6 (documentado em `TELEMETRIA.md`).

### Roteiro de playtest (10 min)

1. Na reta da oficina, a ~70–90 km/h: acelerar, esterçar e tocar o freio de mão (0,2–0,5 s). A van deve soltar a traseira sem perder muito embalo; manter acelerador + esterço sustenta o deslize.
2. Segurar o freio de mão com acelerador por 2–3 s: a velocidade não deve despencar; soltar e contra-esterçar não deve tombar.
3. Fazer uma curva comum sem freio de mão: a condução deve estar igual à de antes (não vira drift).
4. Encadear drift + salto e drift + destruição: ver o nível subir de forma gradual (faíscas → chamas → raios) e o extremo só em combos absurdos.
5. Conferir o topo central: o número inclinado e os gritos não cobrem a van, a legenda nem a missão.

### Sugestão de commits (para o responsável)

1. `fix(drift): keep momentum with the handbrake and ease detector tolerance` — `van_controller.gd`, `drift_tracker.gd`
2. `feat(rewards): recompose combo reward at top center with six graded levels` — `stunt_monitor.gd`, `stunt_reward_fx.gd`, `stunt_reward_ui.gd`, `stunt_audio.gd`
3. `test(wp10): cover six reward levels and drift fine-tuning` — `game/tests/*`
4. `docs(wp10): record fine-tuning handoff` — `docs/`

## Handoff do WP-10.2

**06/12/2026 · Claude Code local (Windows, Godot 4.7.2).** Polimento final das recompensas e correção de três avisos, sobre o WP-10 e o WP-10.1 (ainda sem commit). **Implementado e testado por automação; aguarda playtest humano (aprovação artística, ritmo dos efeitos, sensação).** Física da van, detector de drift, pontuação, limiares dos níveis, telemetria, resultados, legenda, velocímetro, câmera, missões e presets de exportação ficaram como estavam.

### Avisos da Godot

- `stunt_reward_fx.gd:78` e `:254` (`SHADOWED_VARIABLE_BASE_CLASS`): o parâmetro e a variável `size` escondiam `Control.size`. Passaram a `power` (intensidade da explosão, parâmetro de `explode` e vaga `_explosion_power`).
- `stunt_audio.gd:101` (`INTEGER_DIVISION`): `(level + 1) / 2` era divisão inteira de propósito (seis níveis, três timbres: 1-2, 3-4, 5-6). Agora `ceili(level / 2.0)`, mesmo resultado (1, 1, 2, 2, 3, 3), explícito em ponto flutuante. A Godot headless **não imprime** esses avisos (só o depurador do editor); foi conferido por revisão estática de todas as divisões e nomes dos três arquivos e pelos testes. Confirme no depurador: os três avisos devem ter sumido.

### Composição da recompensa

- **Posição:** o centro do número fica a **11%** da altura (alvo 8–12%), no meio horizontal, em 1080p, 720p e 768p (testado a 11,3–11,6%). A conta é feita sobre o número e não sobre o painel, e só depois de um quadro de verdade (o contêiner arruma os filhos com atraso). O objetivo da missão (`ObjectiveUI/Panel`) passou a ser um bloco protegido, com a lista refeita a cada apresentação, e só empurra a recompensa para baixo se o conteúdo visível realmente o tocar.
- **Informação removida durante a condução e no resultado:** tempo de drift, maior drift, distância, tempo no ar, saltos, giros, contagem de façanhas, quebrados, pouso, bônus de pouso, "Combo de N" e total da sessão. Sobram o número, o multiplicador (sem placa, menor), as estrelas (só no resultado) e **uma** palavra. A frase humorada do resultado só aparece em combos de três estrelas. Os dados continuam em `StuntMonitor`, `SessionStats`, telemetria e na tela de resultados (nada foi tirado dos sistemas internos).
- **Linguagem:** número com contorno marrom grosso, inclinação diferente a cada apresentação e leve balanço nos níveis altos; entrada amassada (escala 1,5 × 0,62) que volta com mola; esticada a cada nova façanha; onomatopeia (POW!, TCHAM!, VRAU!, KABUM!, ABSURDO!, KRABUUM!, KABOOOOM!, etc.) que entra amassada, só a partir do **nível 2**, alternando o lado, inclinada, apoiada no canto de cima do número, deslizando para longe do objetivo da missão e sem passar do topo da tela. Nível 0 e 1: só número (e faíscas no 1).

### Chamas (`stunt_reward_fx.gd`)

16 vagas reaproveitadas, sem nós por quadro. Cada chama nasce atrás e nos lados do número, em alturas diferentes, cresce, balança (linha do meio em S, bordas irregulares de cada lado, ponta enrolada), sobe e se dissipa; vem com uma língua menor ao lado, inclinada para o outro lado. Camadas vermelho, laranja, amarelo e, do nível 5, creme. Brasas (30 vagas) sobem balançando. Altura 74 → 190 px do nível 2 ao 6, crescendo também com o progresso dentro do nível (0,85 a 1,2×).

### Raios

12 vagas, três camadas (contorno azul-escuro, corpo azul elétrico, núcleo quase branco), afinando em dois trechos, com ramificações (do nível 5). Ambientes (2 a 4 por vez, só do nível 4) saem pelo alto e pelos lados; a **descarga** a cada subida de nível (3, 5 ou 8 raios nos níveis 4, 5 e 6) sai do centro em todas as direções, cresce em 0,1 s, dura 0,7 s e some suavemente. No nível 6 chega às bordas da tela (para baixo fica em ~65% do caminho, para não cobrir a van). Sem flash em tela cheia, sem estroboscopia, sem Viewport, sem pós-processamento.

### Progressão e ciclo de vida

Limiares mantidos (450, 900, 1600, 2600, 4000, 6500). 0: número compacto; 1: pulso e faíscas; 2: chamas pequenas e poucas brasas; 3: chamas maiores; 4: primeiros raios azuis e explosão; 5: mais chamas, raios encorpados e ramificados, onomatopeia maior; 6: tudo, com descarga até as bordas. No resultado, chamas e raios deixam de nascer ~1,3 s antes do fim (`calm()`), terminam sozinhos e o processamento desliga; ao fim da apresentação tudo é apagado. O áudio não mudou (um som por nível, sem som por incremento).

### Testes executados (06/12/2026, Claude Code local, Godot 4.7.2, cópia de testes sincronizada com o repositório, `--headless`)

| Teste | Resultado |
|---|---|
| `wp10_ui_test` (agora com composição: posição 8–12% em 1920×1080, 1280×720 e 1366×768, sem tocar o HUD nem o objetivo, sem estatísticas, chamas e raios por nível, descarga do nível 6 em quatro direções até > 700 px, descarga curta no 4, `calm()`, palavra só do nível 2, frase só com três estrelas, dicionário do resultado intacto, tudo apagado no fim) | 62 verificações, 0 falhas (3 execuções estáveis) |
| `audio_test` | 250, 0 falhas |
| `wp10_drift_test` / `wp10_integracao_test` / `stunt_sequence_test` / `ui_test` | 52 / 24 / 41 / 60, 0 falhas |
| `smoke_test` | 117 ok, 0 falhas |

Sem `SCRIPT ERROR` nem erro de polígono nos logs, inclusive nas execuções com janela. A suíte completa dos pacotes anteriores não foi repetida (não pedido). Aviso conhecido: `invalid UID` de `serra_exploration.tscn`.

### Desempenho (1280 × 720, sem V-Sync, janela, 119 quadros por nível, máquina com RX 9070 XT)

p50 / desenhos por nível: 2,1 ms / 459 (0), 2,2 / 459 (1), 2,2 / 468 (2), 2,7 / 494 (3), 3,0 / 541 (4), 4,0 / 596 (5), 3,9 / 644 (6); nenhum quadro > 33 ms, máximo 11,4 ms; nós 6713 constantes; física ~1,1 ms. **Os níveis altos custam mais que no WP-10.1** (nível 6: 535 → 644 desenhos, p50 2,7 → 3,9 ms): chamas e raios em camadas são muitas primitivas. Já foram enxugados nesta rodada (menos chamas, brasas e faíscas, raios em dois trechos); o nível 6 é raro e breve, mas em GPU modesta vale conferir no WP-13 (agrupar camadas ou reduzir o nível 5/6). Medida única e sujeita ao ruído da máquina (faixas de ~1,6 e ~2,2 ms entre execuções); não é comparação de ganho.

### Capturas e animação (fora do repositório, em `scratchpad\wp102\final\`)

`1_recompensa_pequena.png`, `2_intermediaria_chamas.png`, `3_avancada_raios.png`, `4_extrema.png`, `5_extrema_720p.png`, `mosaico_wp10_2.png`, `6_animacao_chamas_raios.gif` (118 quadros, ~14 fps, 576 × 324, paleta de 256 cores: o fundo aparece com ruído, a animação mostra o movimento das chamas e a descarga de raios) e as séries completas `h1080_*` e `h720_*` (níveis 0 a 6, resultado). Os níveis são gerados alimentando a interface com resumos sintéticos; não há captura nova de drift real neste pacote.

### Arquivos alterados no WP-10.2

`game/scripts/stunt_reward_fx.gd`, `game/scripts/stunt_reward_ui.gd`, `game/audio/stunt_audio.gd`, `game/tests/wp10_ui_test.gd`, `docs/DEMO_STATUS.md`, `docs/DEMO_PLAN.md`. Sem arquivos novos no repositório; `stunt_rewards.tscn` não foi editada (as linhas de estatística existem na cena, mas ficam sempre ocultas).

### Limitações e riscos

- **Aguardando playtest humano:** aparência das chamas e dos raios em movimento, ritmo da descarga, tamanho e inclinação das onomatopeias, se a recompensa a 11% atrapalha a visão da estrada em rampas, custo em GPU fraca no nível 5 e 6.
- Chamas e raios passam por trás do número e podem cobrir um pedaço do objetivo da missão e das árvores por instantes (efeitos decorativos); só o texto principal respeita o objetivo.
- Com o objetivo da missão muito largo (texto longo), o número pode descer para logo abaixo dele.
- As linhas Stats, Landing e Total continuam como nós ocultos na cena (limpar a cena fica para quando o editor estiver fechado).

### Agrupamento de commits sugerido (WP-10, WP-10.1 e WP-10.2 juntos)

1. `feat(hud): add fixed controls legend with keyboard and Xbox detection` — `controls_legend.gd`, `driving_hud.gd`, `driving_hud.tscn`, `arcade_speedometer.gd`, `plantao_hud.gd`, `antenna_mission_ui.gd`, `input_device.gd`
2. `feat(stunts): add drift detection and tune the handbrake` — `drift_tracker.gd`, `stunt_monitor.gd`, `van_controller.gd`, `session_controller.gd`
3. `feat(rewards): top-center reward with graded flames, bolts and onomatopoeia` — `stunt_reward_fx.gd`, `stunt_reward_ui.gd`, `stunt_reward_art.gd`
4. `feat(audio): add star and level sounds` — `audio/stunt/*`, `stunt_audio.gd`, `audio/CREDITS.md`, `tools/audio/build_audio_library.gd`
5. `feat(telemetry): report drift in results and playtest logs` — `session_stats.gd`, `plantao_results.gd`, `playtest_probe.gd`, `docs/TELEMETRIA.md`
6. `test(wp10): cover drift, legend, rewards and integration` — `game/tests/*`
7. `docs(wp10): record feedback, plan and handoffs` — `docs/`

## Handoff do WP-11A

**06/12/2026 · Claude Code local (Windows, Godot 4.7.2).** Terreno, lama e rampas naturais da Serra, sobre o WP-10.2 (commitado e publicado). **Implementado e testado por automação, com a física real da van; aguarda playtest humano (aparência da lama e das rampas, sensação dos saltos, aprovação artística).** Física da van, turbo, drift, pontuação, recompensas, HUD, câmera, missões e mapa (limites, setores, estradas, instalações) não foram tocados. Rampas artificiais da WP-08A ficaram como estão (WP-11B).

### Lama da margem (como foi feita)

- **Antes:** a única lama era o `MudBank` (um `Area3D` + uma caixa no shader) no vau. **Agora:** uma fórmula só, `shore_mud()`, igual no shader do terreno (`serra_terrain.gdshader`) e em GDScript (`serra_surfaces.gd: mud_at()`, lida no vértice mais próximo, sem física nem busca na árvore). `serra_exploration.gd` consulta `mud_at()` a cada quadro de física e liga `van.in_mud` (nunca com `in_water`). Tudo o que já reagia a `in_mud` continua valendo sem mudança: grip e arrasto de lama, partículas de roda (piso id 3), respingos na tela, som de condução e transição para a água. O `MudBank` foi removido do gerador (sem dezenas de `Area3D`; o vau é coberto pela mesma conta, com o retângulo antigo mantido como reforço).
- **Largura variável:** o alcance da lama acima da água (nível 35 m) vai de 0,7 a 3 m, modulado por duas ondas lentas ao longo da margem; encostas íngremes (inclinação > ~0,2) e o que está longe do lago não recebem lama. Mediana de 8 m de faixa útil, de 2 a 17 m.
- **Transição visual:** vegetação → solo úmido (camada escura sobre a grama, 55% no máximo) → lama (textura de lama) → água. A lama física começa no peso 0,46 do shader (meio da transição visual).
- **Cobertura medida:** 72 de 72 direções ao redor do lago têm lama; sem lama longe do lago; o banco do vau continua lama; no ar não conta como lama.

### Rampas naturais

> Revisado no [WP-11A.2](#handoff-do-wp-11a2): `mirante`, `descida` e `encosta` foram retiradas. A tabela abaixo é o estado do WP-11A.

Fonte única: `game/scripts/serra_ramps.gd` (tabela `SPECS`). O gerador soma `lift()` à altura de cada vértice, tinge a subida de terra (`dirt()`) e não deixa a vegetação nascer na rampa, numa folga de 2,5 m e no corredor de pouso (`reserved()`); a arte de execução (`serra_art.gd`) evita os mesmos retângulos (`keep_out_areas()`). Malha, colisão e normais saem do mesmo número, sem degraus (maior inclinação a cada metro: 10,6° a 30,9°, só na descida logo após a beirada).

| # | Rampa | Posição (x, z) | Sentido | Subida × altura × meia-largura | Descida | Papel |
|---|---|---|---|---|---|---|
| 1 | Lombada da Oficina (`lombada`) | (−354, 236) | −157° | 15 × 1,5 × 4,6 m | 6 m | **A** — primeiro salto, na estrada da oficina; fácil, ~0,5 s de ar a 50 km/h |
| 2 | Mirante do Vale (`mirante`) | (−334, 118) | 151° | 26 × 1,9 × 4,8 m | 8 m | extra, média, no trecho oeste |
| 3 | Reta do Vale (`reta`) | (−124, 153) | 91° | 30 × 2,3 × 5,0 m | 9 m | **C** — grande, na reta entre a oficina e a captação; bom salto com turbo |
| 4 | Descida da Serra (`descida`) | (221, −270) | 78° | 24 × 1,7 × 4,4 m | 9 m | **B** — saída do repetidor em direção ao pátio, descida com aterrissagem longa |
| 5 | Encosta da Represa (`encosta`) | (270, 44) | −100° | 36 × 3,0 × 8,5 m | 20 m | **C/grande** — a maior e mais larga; sai da faixa do pátio em direção à represa, fora do centro da estrada; alternativa: o contorno lateral e as estradas |
| 6 | Duplo do Pátio 1 (`duplo_a`) | (346, 55) | 162° | 14 × 1,0 × 4,8 m | 6 m | **D** — corcova baixa, primeira de duas encadeadas, na estrada que sai do pátio rumo ao repetidor |
| 7 | Duplo do Pátio 2 (`duplo_b`) | (359, 9) | 168° | 16 × 1,7 × 5,0 m | 8 m | **D** — segunda corcova, maior, ~50 m depois da primeira |

Variedade: alturas de 1,0 a 3,0 m, subidas de 14 a 36 m, larguras úteis de ~9 a ~17 m, expoentes de curvatura diferentes (mais ou menos "chata" no começo). Nenhuma fica no centro de uma estrada de missão; todas têm uma alternativa a poucos metros (testado: ao lado da rampa o terreno volta ao normal). Nenhum ponto de serviço (repetidor, pátio, captação) cai dentro de rampa ou corredor de pouso (o mais próximo é o pátio, a ~24 m do desenho da rampa 6).

### O que mudou nos recursos gerados

- **`game/assets/environment/serra/serra_world.scn` foi regerado** (10 104 149 → 10 102 856 bytes, mesmo número de setores/triângulos: 25 setores, 500 000 triângulos de solo). Semente e parâmetros iguais aos do mundo antigo (regerar o mundo antigo sem mudanças dá arquivo idêntico; isso foi conferido). Diferenças: 644 vértices de terreno moldados pelas rampas; cor de terra nas subidas; `MudBank` removido; **40 instâncias de vegetação a menos de 2 910, todas dentro de rampa/folga/corredor de pouso; nenhuma outra árvore ou pedra foi movida, nenhuma mudou de altura (conferido com janela)**. O restante do mundo (estradas, instalações, rotas, limites, recuperação) é idêntico.
- Procedimento de regeração (só com autorização; grava no projeto): `godot --path game --script res://tools/build_serra_world.gd` (com janela, sem `--headless`). Para mexer numa rampa, editar `serra_ramps.gd` e regerar; a regeração inteira é determinística. Em 06/12 a regeração foi feita numa **cópia fora do repositório** e só o `.scn` final foi copiado para cá.
- Sem asset binário novo além do `.scn`.

### Testes executados (06/12/2026, Claude Code local, Godot 4.7.2, cópia sincronizada com o repositório + mundo final, `--headless`)

| Teste | Resultado |
|---|---|
| `wp11a_terreno_test` (novo): tabela das rampas; terreno sem degraus; cobertura de lama em 72 direções, largura variável, sem lama longe; classificação real de superfície (`in_mud`, piso das partículas = lama) em cinco margens; lago, entrada e saída da água; para cada rampa, três saltos com a van real (moderado 14 m/s, alto 24 m/s, turbo): sai do chão, pousa de pé, segue dirigindo, pontua de verdade pelo `StuntMonitor`; contorno lateral; recuperação (R) depois do salto | 85 verificações ok, 0 falhas (1 verificação pulada: vegetação nas rampas precisa de janela, feita à parte) |
| `serra_terrain_test` (ajustado: inclinação ≤ 20° na estrada fora das rampas, ≤ 26° dentro) | 25 setores, 40 bordas, 0 falhas |
| `smoke_test` | 117 ok, 0 falhas |
| `plantao_test` (missão de três etapas, pontos de serviço alcançáveis) / `diversao_test` / `driving_feel_test` / `wp10_integracao_test` / `ui_test` | 100 / 43 / 13 / 24 / 60 verificações, 0 falhas |
| Verificação extra (janela, fora do repositório): vegetação antiga × nova; pontos de serviço × rampas | 40 removidas, 0 fora das rampas; 0 pontos de serviço em rampa |

Sem `SCRIPT ERROR` nos logs. Aviso conhecido e anterior: `invalid UID` de `serra_exploration.tscn` (`serra_playground.gd`).

**Resultados reais dos saltos** (van real, ar / alcance / altura): lombada 0,55 s, 7 m, 1,5 m (moderada) a 0,95 s, 30 m, 2,9 m (turbo); mirante 0,53 s → 1,02 s (37 m, 3,5 m); reta 0,72 s → 1,30 s (48 m, 3,9 m); descida 0,58 s → 2,35 s (123 m, 6,0 m); encosta 1,00 s → 1,87 s (66 m, 9,0 m); duplo 1 0,33 s → 0,78 s (27 m); duplo 2 0,60 s → 1,02 s (33 m). Pontuação real de 255 a 2 238 pontos por salto (exceto a descida com turbo: 0 pontos, ver limitações).

### Desempenho (1280 × 720, sem V-Sync, janela, circuito com turbo, 25 s, mundo antigo × novo, 5 a 8 execuções alternadas de cada)

Mediana do quadro 5,5 ms (ou 7,0 ms em execuções em que a máquina caiu de frequência) **nos dois mundos**; p95 6,2–6,7 ms nos dois; física 0,6–1,9 ms nos dois. Picos de ~31 ms em sequências curtas aparecem **em ambos os mundos** (o pior, 98 ms, foi no mundo antigo) e com tempo de CPU e de física normais no quadro: ruído da máquina, não custo do WP. Sem objetos novos: a lama é conta do shader e do GDScript (uma consulta de vértice por quadro de física), as rampas são terreno que já existia (sem colisor, material ou chamada de desenho novos). Conferir em máquina modesta no WP-13.

### Capturas e mapa (fora do repositório)

`C:\Users\luciano\Documents\Projetos\van-4x4-capturas\wp11a\`: `lama\lama_{sul,leste,oeste}_{0,1,2}.png` (van na faixa de lama, com partículas e respingos), `lama\salto_reta_*.png` e `lama\salto_encosta_*.png` (saltos reais com turbo), `rampas\<id>_{a,b,c}.png` (abordagem, lateral e pouso de cada rampa) e `mapa_aereo.png` (relevo, represa com a faixa de lama em marrom, estradas, locais O/R/P/C e as sete rampas numeradas na ordem da tabela, com seta no sentido do salto).

### Pendências registradas e novo plano

- **Capturas 2 e 3 do playtest** (rampas artificiais da WP-08A parecem enterradas ou suspensas; van entra por baixo) → **WP-11B**. **Captura 4** (dosador de pressão fora de vista quando a van estaciona de costas na captação) → **WP-12A**. Plano atualizado em `DEMO_PLAN.md` e `PLAYTEST_FEEDBACK.md`: WP-11A (este), WP-11B, WP-11C, WP-12A, WP-12B, WP-12C, WP-13, WP-14.
- Nenhuma das rampas novas substitui as artificiais: as seis da WP-08A continuam como estão.

### Regiões sugeridas para a futura missão de resgate da carretinha (não implementadas, não comprometidas)

1. **Prainha da margem sul**, perto da estrada do Contorno (x 70–190, z 140–200): declive suave com faixa de lama larga, espaço para a carretinha atolar sem tocar rampas; volta pelo Contorno/Circuito sul até a oficina.
2. **Trilha da Corta Serra** (de (−337, −176) a (−250, −258)): subida de 12–19°, crista rochosa, bom para o guincho puxando de cima e para o retorno morro abaixo. Alternativa: o banco leste da represa (x 224–250, z 30–110), que tem lama e fica longe das rampas 5 a 7.

### Limitações e riscos

- **Aguardando playtest humano:** aparência da camada de solo úmido e da faixa de lama (o shader foi conferido por capturas, não por aprovação artística), sensação dos saltos, se as rampas ficam divertidas sem serem óbvias, se a lama prende demais ou de menos.
- Saltos com **turbo cheio** passam direto da curva seguinte de propósito (os testes só exigem pousar de pé); a **descida com turbo voa 123 m** (2,35 s) e não pontuou (causa não investigada; os outros saltos do mesmo local pontuaram); a **encosta com turbo** pode cair dentro do lago.
- A encosta, depois do pouso, desacelera para ~7 m/s (mata e relevo adiante, medido em 7 a 10 m/s nos três saltos): aceitável, mas a mais "difícil" de repetir em velocidade.
- A mata foi retirada só dentro das rampas e corredores de pouso; árvores logo ao lado continuam e podem pegar quem pousa torto.
- `serra_ramps.gd` e `wp11a_terreno_test.gd` ganharam `.uid` gerados numa cópia fora do repositório; o editor da Godot (se estiver aberto) deve recarregar o `serra_world.scn` do disco.

### Arquivos do WP-11A

Novos: `game/scripts/serra_ramps.gd` (+ `.uid`), `game/tests/wp11a_terreno_test.gd` (+ `.uid`). Alterados: `game/assets/environment/serra/serra_world.scn` (regerado), `game/assets/environment/serra/shaders/serra_terrain.gdshader`, `game/scripts/serra_surfaces.gd`, `game/scripts/serra_exploration.gd`, `game/scripts/serra_art.gd`, `game/tools/build_serra_world.gd`, `game/tools/serra_vegetation.gd`, `game/tests/serra_terrain_test.gd`, `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`, `docs/PLAYTEST_FEEDBACK.md`.

### Roteiro de playtest (≈ 10 min)

1. Abrir `game/scenes/serra_exploration.tscn` (F6) com o editor fechado e recarregado do disco, ou F5 → Plantão da Serra.
2. **Lama:** dar a volta pela margem da represa de van (sul, leste, oeste, norte): a faixa marrom deve acompanhar a água, mais larga em uns pontos e estreita noutros, com transição suave da grama; ao entrar, grip menor, partículas e respingos de lama, som de lama; ao entrar na água, o comportamento antigo de água; sair da água de volta à lama.
3. **Rampas** (use o `mapa_aereo.png`): 1 (estrada da oficina), 2, 3 (reta do vale), 4 (saída do repetidor), 5 (encosta da represa, a maior), 6 e 7 (duas corcovas na estrada que sai do pátio rumo ao repetidor). Saltar a ~50, ~90 km/h e com turbo; olhar se a subida parece parte do terreno (sem degrau, sem buraco), se a pontuação e a recompensa aparecem e se dá para seguir dirigindo. Tentar também passar ao lado de cada uma.
4. Pressionar R depois de um pouso ruim; conferir que a van volta de pé.
5. Fazer o Plantão completo uma vez, para garantir que nada na rota das missões atrapalha.

### Agrupamento de commits sugerido

1. `feat(world): add natural terrain ramps table and regenerate the Serra` — `game/scripts/serra_ramps.gd` (+ `.uid`), `game/tools/build_serra_world.gd`, `game/tools/serra_vegetation.gd`, `game/scripts/serra_art.gd`, `game/assets/environment/serra/serra_world.scn`
2. `feat(surfaces): mud strip around the reservoir shore` — `game/assets/environment/serra/shaders/serra_terrain.gdshader`, `game/scripts/serra_surfaces.gd`, `game/scripts/serra_exploration.gd`
3. `test(wp11a): cover shore mud and natural ramps` — `game/tests/wp11a_terreno_test.gd` (+ `.uid`), `game/tests/serra_terrain_test.gd`
4. `docs(wp11a): record playtest feedback, plan and handoff` — `docs/`

(Os itens 1 e 2 mexem no mesmo `.scn` e no shader; se preferir um commit só para o terreno, junte-os.)

## Handoff do WP-11A.2

**06/12/2026 · Claude Code local (Windows, Godot 4.7.2).** Revisão do terreno do WP-11A depois do playtest do responsável (rampas mal posicionadas e pequenas), nos seis locais marcados com a ferramenta do WP-11A.1. **Implementado e testado por automação com a física real da van; aguarda playtest humano (aparência, sensação dos saltos, aprovação artística).** Lama da margem, física da van, turbo, pontuação, câmera, HUD e missões não foram tocados.

Referência de escala: o modelo da LG-01 tem 2,02 m de altura e o teto fica a ~2,1 m do chão em repouso; "cinco vans" ≈ 10,5 m.

### O que há em cada local

| Local | O que foi feito | Beirada (x, z) · rumo | Subida × altura × largura | Inclinação máx. | Altura |
|---|---|---|---|---|---|
| 1 | **Rampona de Aço** (`rampona_cinza`), estrutura cinza/grafite; a estrada continua ao lado | (−295,1; 59,2) · 146,3° | 24 × 7,5 × 9 m | 32,7° | beirada 11,3 m acima do chão (5,4 vans) |
| 2 | **Rampona da Forquilha** (`forquilha`), terra moldada no terreno entre os dois caminhos | (−267,9; −206,4) · 112° | 30 × 11 × 11 m | 33,4° | aterro de até 12,2 m |
| 3 | **Rampona do Cume** (`cume`), terra no alto da montanha, para o vale; corredor de chegada desde a estrada | (84,7; −250,2) · 43° | 30 × 10 × 12 m (corredor de 94 m) | 30,1° | ~20 m acima da estrada; aterro de até 14,8 m, corte de até 9,8 m |
| 4 | Retiradas as **duas** elevações: a rampa natural `descida` (WP-11A) e o monte de terra `serra` (WP-08A). Estrada e caixas mantidas | — | — | — | — |
| 5 | Retirado o monte de terra `descida` (era da **WP-08A**, não do WP-11A) | — | — | — | — |
| 6 | **Rampona da Represa** (`rampona_represa`), tabuleiro cinza, treliças amarelas, faixas amarelo/preto; substitui a rampa de terra `encosta` | (275,5; 40,8) · −110,7° | 30 × 10,8 × 10 m | 35,3° | beirada 10,5 m acima do chão (5,0 vans) |

- **Também retirada:** `mirante` (−334, 118). Com turbo desde longe ela lançava a van e fazia errar a Rampona de Aço. Seguem as naturais `lombada`, `reta`, `duplo_a` e `duplo_b`.
- A Rampona da Represa foi deslocada 4 m para a direita e 4 m à frente do primeiro desenho: os postes da cerca do pátio caíam no eixo. A arrancada reta vai até ~56 m antes da beirada.
- O muro de caixas e os barris da WP-08A que eram posicionados em relação às rampas retiradas ficaram nos mesmos pontos, agora fixos.

### Como as estruturas são feitas

- `game/scripts/serra_megaramp.gd`, montadas na carga: **uma malha** por rampona (cor por vértice, um material) com tabuleiro de 0,3 m de espessura, longarinas, pilares a cada 4 m com sapatas assentadas no relevo, travessas e treliças em X; **um colisor** (`ConcavePolygonShape3D`) com o próprio tabuleiro mais paredes nas laterais e no fundo.
- Essas paredes, no plano das treliças, impedem a van de entrar por baixo (testado pelos dois lados e por trás). Não há colisor por viga.
- As faixas são a própria cor das chapas, sem peça sobreposta no mesmo plano. Na entrada as chapas são subdivididas para o chão não furá-las (resta no máximo 1,3 cm, em 3 de 2970 amostras da Rampona de Aço).
- Tabela única em `serra_ramps.gd` (`SPECS` = terreno, `STRUCTURES` = aço).
- Defeitos vistos nas rampas artificiais antigas e **não** corrigidos aqui (WP-11B): faixa de aviso 1,2 cm acima do tabuleiro (z-fighting) e longarina lateral deslocada 6 cm.

### Mundo regerado

- `serra_world.scn` regerado numa cópia fora do repositório (mesma semente) e copiado para cá. Comparado ao mundo anterior ao WP-11A: 1538 vértices mudaram de altura, **nenhum fora das rampas atuais**; onde estavam `descida`, `encosta` e `mirante` a diferença é 0,000 m; no leito das estradas só mudam as quatro rampas pequenas que ficam nele e 3 vértices na borda junto à Forquilha (máx. 4,8 cm).
- Mata (conferida com janela): 93 instâncias a menos, todas dentro de rampa, folga ou corredor; nenhuma nova; 3 acompanharam o chão.
- **Correção no gerador:** a escolha das árvores corta em 133 m de altitude e consome sorteios diferentes dos dois lados do corte; o morro do Cume cruzava essa cota e embaralhava a mata do mapa inteiro. A vegetação agora sorteia pela altura de antes das rampas (`unshaped`).

### Saltos medidos (autopiloto, van real)

Velocidade na beirada · tempo no ar · distância · apogeu acima da beirada · maior altura sobre o chão · pontos.

| Rampona | Normal | Turbo |
|---|---|---|
| Aço | 23,2 m/s · 3,8 s · 76 m · 7,9 m · 28 m · 1042 | 34,1 m/s · 6,4 s · 226 m · 20,2 m · 47 m · 24130 (com rolagem) |
| Forquilha | 22,7 m/s · 2,5 s · 48 m · 7,4 m · 19 m · 699 | 33,4 m/s · 4,0 s · 143 m · 19,3 m · 28 m · 4474 |
| Cume | 22,5 m/s · 5,9 s · 116 m · 6,3 m · 58 m · 1541 | 33,8 m/s · 6,6 s · 241 m · 16,3 m · 114 m · 5205 |
| Represa (cai na água) | 21,6 m/s · 3,8 s · 68 m · 8,1 m · 26 m · 972 | 32,0 m/s · 5,0 s · 180 m · 20,7 m · 48 m · 2192 |

Pontos e distâncias com turbo variam entre execuções. Partindo **parada**, a van chega à beirada das quatro, normal e com turbo, a partir de três distâncias cada.

### Testes executados (06/12/2026, cópia limpa do repositório final, `--headless`)

| Teste | Resultado |
|---|---|
| `wp11a_terreno_test` (atualizado para as ramponas) | 70 ok, 0 falhas (mata nas rampas pulada sem janela; conferida à parte) |
| `smoke_test` | 117 ok, 0 falhas |
| `diversao_test` | 43 ok, 0 falhas |
| `plantao_test` (missões alcançáveis) | 100 ok, 0 falhas |
| `serra_terrain_test` | 25 setores, 40 bordas, 0 falhas |

Sem `SCRIPT ERROR`. Na cópia limpa não aparece o aviso `invalid UID` citado no WP-11A (era da cópia de testes reaproveitada). Permanecem os avisos de recursos não liberados ao encerrar os testes. Não houve medição de desempenho neste pacote.

Capturas em `van-4x4-capturas/wp11a2/`, ao lado do repositório: `L1_rampona_aco`, `L2_forquilha`, `L3_cume`, `L6_represa` (`_a` visão da van, `_b` lateral, `_c` por trás), `L4_estrada` e `L5_descida`.

### Limitações

- Cair capotada é possível nos saltos com turbo (visto na Forquilha); com turbo no Cume a van voa mais de 200 m vale adentro.
- Um pequeno quique logo antes de uma rampa pode fazer o salto não pontuar (comportamento do `StuntMonitor`, não alterado).
- Os morros do Cume e da Forquilha têm laterais altas e íngremes: aprovação visual pendente.

### Arquivos do WP-11A.2

Novos: `game/scripts/serra_megaramp.gd` (+ `.uid`). Alterados: `game/scripts/serra_ramps.gd`, `game/scripts/serra_playground.gd`, `game/tools/build_serra_world.gd`, `game/tools/serra_vegetation.gd`, `game/tests/wp11a_terreno_test.gd`, `game/assets/environment/serra/serra_world.scn`, `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`. O WP-11A ainda não foi commitado: os dois pacotes podem ir num commit só (`feat(world): shore mud and big jump ramps on the Serra`).

### Roteiro de playtest (≈ 10 min)

1. Fechar a cena da Serra no editor (ou recarregar do disco) e rodar o jogo.
2. Em cada rampona, uma subida normal e uma com turbo: olhar a entrada, a sensação na beirada, a altura, os giros no ar e a pontuação.
3. Aço: passar também pela estrada ao lado e encostar nas treliças (não pode entrar por baixo).
4. Forquilha: conferir que os dois caminhos (repetidor e encosta) continuam livres.
5. Cume: chegar pela estrada e alinhar com o corredor.
6. Represa: sair da água dirigindo e, em outra tentativa, com R.
7. Locais 4 e 5: confirmar que a estrada voltou ao normal.
8. Um Plantão completo.

## Handoff do WP-11A.3

**06/12/2026 · Claude Code local (Windows, Godot 4.7.2).** Limpeza pontual depois do playtest do WP-11A.2, no qual o responsável **aprovou as quatro ramponas**. Ramponas, lama, física, HUD, pontuação, missões e a ferramenta de marcação não foram tocados. **Aguarda a conferência visual do responsável.**

### Rampas antigas (WP-08A) retiradas

| Print | Rampa | Onde |
|---|---|---|
| 1 | `contorno` (madeira) | (76; 195), estrada para a captação |
| 2 | `patio` (metal) | (335; 142), campo ao lado da estrada |
| 3 | `represa` (madeira) | (231; 106), de frente para a água |

Saíram a malha, o colisor e o registro de salto. As caixas que ficavam à frente de `patio` e `contorno` continuam no mesmo lugar, agora com posição fixa. Das rampas antigas resta só a `oficina`.

### Tanques do pátio e do repetidor

- **Causa:** o nó do modelo `city/detail-tank.glb` é espelhado (escala X −1). O gerador das instalações fundia as malhas sem inverter o sentido dos triângulos, e o jogo desenhava as faces de dentro (tanque "desmontado" e com buracos). O tubo entre os dois tanques também parava ~30 cm antes das conexões.
- **Correção:** `tools/art/build_serra_installations.gd` inverte o sentido em peças espelhadas, e o tubo entra nos cotovelos. Foram regeradas numa cópia e trazidas só três malhas do pátio (`_city`, `_city_menor`, `_estrutura`). Nas duas primeiras mudou apenas o sentido dos triângulos dos três tanques; na terceira, apenas os vértices do tubo.
- A cena `patio_industrial_serra.tscn` não foi alterada. Uma regeração completa acrescentaria um colisor ao trecho do tubo (hoje há 30 cm sem colisor, junto à caixa do tanque).
- **Repetidor** (autorizado depois pelo responsável): o `TanqueDiesel` tinha o mesmo defeito, e o tubo de diesel estava solto nas duas pontas; agora vai do cotovelo do tanque até dentro do gerador. Trazidas `repetidor_serra_city_menor.res` (só o sentido dos triângulos) e `repetidor_serra_estrutura.res` (só o tubo e o cavalete que o trecho mais longo ganhou). A cena `repetidor_serra.tscn` não foi alterada: os colisores do tubo seguem os do trecho antigo, ~20 cm curtos junto ao gerador.

### Validação (cópia do repositório, Godot 4.7.2)

- Só existem as rampas `oficina`, `rampona_cinza` e `rampona_represa` (malhas e colisores); sob os três lugares limpos há apenas o chão; as 14 composições de objetos não mudaram de lugar.
- `serra_world.scn`, `serra_ramps.gd` e `serra_megaramp.gd` idênticos aos do WP-11A.2 (ramponas intactas; saltos não repetidos).
- `smoke_test` 117 ok · `diversao_test` 43 ok (agora espera 3 rampas) · `plantao_test` 100 ok · 0 falhas, sem `SCRIPT ERROR`; `smoke_test` e `plantao_test` repetidos após a correção do repetidor. Em `wp11a_terreno_test` foi atualizada a lista de rampas esperada, sem rodar de novo.
- Tanques conferidos por captura: `van-4x4-capturas/wp11a3/`, ao lado do repositório.

### Arquivos do WP-11A.3

`game/scripts/serra_playground.gd`, `game/tests/diversao_test.gd`, `game/tests/wp11a_terreno_test.gd`, `tools/art/build_serra_installations.gd`, `game/assets/environment/serra/installations/patio_industrial_serra_{city,city_menor,estrutura}.res`, `game/assets/environment/serra/installations/repetidor_serra_{city_menor,estrutura}.res`, `docs/DEMO_PLAN.md`, `docs/DEMO_STATUS.md`.

### Commits consolidados (WP-11A, 11A.1, 11A.2 e 11A.3)

Substituem os agrupamentos sugeridos nos handoffs anteriores. A ferramenta do 11A.1 fica fora do repositório (só aparece nos documentos).

1. `feat(world): add shore mud and big jump ramps to the Serra`
   `game/assets/environment/serra/serra_world.scn`, `game/assets/environment/serra/shaders/serra_terrain.gdshader`, `game/scripts/serra_{art,exploration,surfaces,playground}.gd`, `game/scripts/serra_ramps.gd` (+ `.uid`), `game/scripts/serra_megaramp.gd` (+ `.uid`), `game/tools/build_serra_world.gd`, `game/tools/serra_vegetation.gd`, `game/tests/serra_terrain_test.gd`, `game/tests/diversao_test.gd`, `game/tests/wp11a_terreno_test.gd` (+ `.uid`)
2. `fix(art): render the mirrored fuel tanks in the yard and repeater`
   `tools/art/build_serra_installations.gd`, as três malhas `patio_industrial_serra_*.res` e as duas `repetidor_serra_*.res`
3. `docs(wp11a): record playtests, plan and handoffs`
   `docs/`

## Handoff do WP-11B

07/12/2026 · Claude Code local · Godot 4.7.2.

### O que existe

- `game/scripts/serra_drift.gd` é a fonte única do traçado (vértices, pátio, atalhos, entradas, cotas, cerca e muretas). Circuito de 1 548 m, 16 a 19 m de largura; pátio de 200 × 68 m; três atalhos; entradas pela estrada principal perto de (90, 247) e de (-262, 340).
- Asfalto desenhado pelo shader do terreno a partir de uma máscara (`drift_mask.res`), a mesma que a van lê como piso: sem malha nem colisor extra. Parâmetros próprios em `van_controller.gd` (`ASPHALT_*`); rolagem e chiado sintetizados em `van_surface_audio.gd`; fumaça cinza em vez de poeira.
- `serra_complex.gd` monta a cerca do limite sul, as muretas de quatro curvas e as placas. A face dos colisores é inclinada 28° para o lado da pista: sem isso, a van subia na barreira e tombava.
- 48 composições novas (150 caixas, 80 barris, 77 cones), paradas até a van chegar perto.
- Terreno: mudou só entre x -370 e 388 e z 228 e 496 (até 11,8 m de corte ou aterro). Estradas, rampas e bordas do mapa sem mudança de cota. Rampa longitudinal máxima de 9,6% e caimento lateral de até 9% (cerca de 5% no pátio e na reta principal).
- Vegetação assada: 10 instâncias a menos, nenhuma nova; o resto do mapa não foi sorteado de novo.

### Regerar o mundo

`godot --audio-driver Dummy --path game --script res://tools/build_serra_world.gd` (com janela) grava `serra_world.scn`, `drift_mask.res` e `drift_base.res`; os três vão juntos.

### Testes executados (07/12/2026, Claude)

- `smoke_test`, `serra_terrain_test`, `diversao_test`, `audio_test`, `wp10_drift_test`, `wp10_integracao_test` e `plantao_test`: 0 falhas. Os três primeiros foram repetidos depois do último ajuste (muretas, zebras e shader). `diversao_test` foi adaptado: usa uma rampona no lugar da rampa retirada.
- `wp11a_terreno_test` teve a lista de rampas atualizada e não foi rodado (os saltos não foram repetidos). Avisos de objetos e sons de ambiente ainda vivos ao fechar já são conhecidos.
- Condução curta com janela, só com ações do jogo: volta completa sem travar (80 s), as duas entradas, drifts no pátio e na reta, batidas na cerca e nas muretas terminando de pé, caixas quebrando e pontuando, pilhas paradas quando acordadas.
- Sem medições de desempenho nem exportação.

### Limites conhecidos

- Atravessar um grupo de barris a mais de 70 km/h às vezes prende um sob a van e a tomba.
- Nas paredes invisíveis antigas dos outros lados do mapa, uma batida de frente ainda empina a van (não alterado).

### Roteiro de playtest

1. Plantão ou exploração; saindo da oficina, seguir a estrada principal e entrar pela placa "PISTA DE TESTES LG".
2. Uma volta limpa; depois uma volta com freio de mão e turbo, avaliando largura, raios, aderência e se o drift se sustenta.
3. Pátio: roscas, inversões e destruição; conferir o chiado, o ronco do asfalto e a fumaça.
4. Raspar e bater na cerca e nas muretas; conferir se alguma prende ou tomba a van.
5. Rever o lugar da rampa retirada, a oficina e os serviços da missão.

Capturas em `van-4x4-capturas/wp11b/`, ao lado do repositório.

### Arquivos e commits sugeridos

1. `feat(world): add the Serra drift complex` — `serra_world.scn`, `drift_mask.res`, `drift_base.res`, `serra_terrain.gdshader`, `serra_drift.gd` e `serra_complex.gd` (+ `.uid`), `serra_{art,dressing,exploration,surfaces,playground}.gd`, `prop_impact_tracker.gd`, `tools/{build_serra_world,serra_vegetation}.gd`, `tests/{diversao,wp10_integracao,wp11a_terreno}_test.gd`
2. `feat(van): recognize asphalt in handling, audio and particles` — `van_controller.gd`, `van_surface_particles.gd`, `audio/van_state.gd`, `audio/van_surface_audio.gd`, `telemetry/playtest_probe.gd`
3. `docs(wp11b): record the drift complex handoff` — `docs/`

O commit 1 já depende do traçado, e o piso só é reconhecido com o 2: se preferir um commit único, junte os três.

## Handoff do WP-11B.1

07/12/2026 · Claude Code local · Godot 4.7.2. Só áudio: `game/audio/van_surface_audio.gd` (e os casos novos em `game/tests/audio_test.gd`).

- **Causas:** o "som de terra" da arrancada era o loop de patinação (`loops/spin.wav`, grãos de cascalho), tocado em qualquer piso seco; o chiado era o ruído da rolagem sintetizada no WP-11B.
- **Rolagem:** ronco grave sem agudos, que nasce do zero e cresce com a velocidade; é o piso mais baixo do jogo.
- **Pneu:** arrasto e canto sintetizados (originais), só com roda apoiada no asfalto, a partir da velocidade lateral e do ângulo reais, com histerese. Patinação e derrapagem de terra ficam fora do asfalto; com parte das rodas fora, os dois se misturam. Volumes em `scrub_db`, `squeal_db` e `ground_trim_db[5]`.
- **Testes (07/12, Claude):** `audio_test` 261 verificações, 0 falhas; condução curta registrando o volume de cada som (parada, arrancada, curvas, drift, saída e volta à pista, R). Ninguém ouviu: a aprovação auditiva é do responsável.
- **Não alterado:** o vento, que vale para todos os pisos e fica mais audível sobre o asfalto em alta velocidade.

### Commits consolidados (WP-11B e WP-11B.1)

Substituem o agrupamento do handoff anterior.

1. `feat(world): add the Serra drift complex` — todo o conteúdo de `game/` (mundo, asfalto, cenário, van, áudio, telemetria, gerador e testes)
2. `docs(wp11b): record the drift complex and asphalt audio` — `docs/`


## Handoff do WP-12A

07/12/2026 · Claude Code local · sem commit.

- **Mapa:** o 1000×1000 m original mais um setor de 600×600 m a oeste (x −1100 a −500, z −500 a 100); caixa total 1600×1000 m, em L. Paredes invisíveis em ±491 e, no pântano, x −1091 e z −491 / 91. Horizonte substituído em execução; `serra_world.scn` não foi regerado.
- **Acesso, pela estrada do circuito:** passagem norte (≈ −381, −102), plana e fácil; trilha sul (≈ −325, 6), sobe a crista. Há placa nas duas.
- **Pântano:** layout em `scripts/serra_swamp.gd` (38 poças, 11 morros, duas trilhas); terreno gerado por `tools/build_serra_swamp.gd` em `serra_swamp.scn` + `swamp_trails.res`; cenário, água e árvores secas em `scripts/serra_swamp_scenery.gd`. Água e lama usam a física, as partículas e os sons que já existiam.
- **Carretinha:** ≈ 4,2 × 2,1 × 2,4 m, 320 kg (caçamba do pátio: 900 kg; van: 1000 kg), atolada em (−851, −196). Mesmo cabo e mesmo comando do pátio, com parâmetros por carga em `tow_load.gd`.
- **Recuperação:** R / Y com o cabo preso traz a carretinha em pé para trás da van (até 60 m; mais longe, o cabo solta e ela fica); atolada, não é movida; fora do mapa, volta ao último lugar seguro.
- **Testes (07/12, Claude):** `smoke_test` 0 falhas; `reboque_test` 0 falhas; roteiro temporário fora do repositório (entrada pelas duas passagens, lama e água, engate, arrancada, saída rebocando em subida, soltar e engatar, carretinha de teto, recuperações, fora do mapa); quatro capturas com janela. Os dois testes do repositório rodaram antes dos últimos ajustes visuais.
- **Limitações:** carretinha só na exploração livre (o plantão ganha o terreno, sem ela); árvore em pé quebra com a van, não com a carretinha; desempenho não medido; sensação de reboque, dificuldade, aparência e áudio dependem do playtest.
- **Arquivos novos (`game/`):** `scripts/serra_swamp.gd`, `scripts/serra_swamp_scenery.gd`, `scripts/tow/trailer.gd`, `trailer_model.gd`, `trailer_rig.gd`, `tools/build_serra_swamp.gd`, `assets/environment/serra/serra_swamp.scn`, `swamp_trails.res`, `shaders/serra_swamp.gdshader`, `shaders/serra_bog_water.gdshader` e os `.uid`.
- **Alterados:** `scripts/serra_art.gd`, `serra_dressing.gd`, `serra_exploration.gd`, `serra_limits.gd`, `serra_surfaces.gd`, `serra_trees.gd`, `nature_interactions.gd`, `van_surface_particles.gd`, `water_impact_splash.gd`, `tow/tow_cable.gd`, `tow/tow_load.gd`, `serra_terrain.gdshader`. `export_presets.cfg` passou a excluir o gerador novo da exportação.

### Roteiro de playtest

1. Abra `game/scenes/serra_exploration.tscn` e aperte F6 (a exploração livre não está no menu). Siga o circuito até a placa norte e entre no pântano.
2. Atravesse uma poça e um trecho de lama; confira cor, respingos e som.
3. Ache o gerador, engate pela frente (E / X) e arranque.
4. Saia pela trilha sul rebocando; use turbo, salte, vire forte.
5. Solte e engate de novo; capote a carretinha e a van e use R / Y.
6. Volte ao pátio e confira a missão da caçamba no plantão.

### Commits sugeridos

1. `feat(world): add the Serra swamp and towable generator trailer` — todo o `game/` (as duas partes dependem uma da outra)
2. `docs(wp12a): record the swamp and trailer` — `docs/`

## Handoff do WP-12A.1

07/12/2026 · Claude Code local · sem commit.

- **Engate:** suporte grafite com argola sob o para-choque traseiro, em `scripts/van_hitch.gd` (nó `TowHitch` em `van_prototype.tscn`). Só desenho, sem colisão; a malha da van não mudou.
- **Cabo:** a cinta traseira sai de `VanHitch.EYE`, para qualquer carga. A tração continua em `TowCable.HITCH_REAR` (0,9 m acima da origem), então a física do reboque não mudou. Engate dianteiro e mangueira da captação ficaram como estavam.
- **Testes (07/12, Claude):** `reboque_test` 0 falhas, sem erros nem avisos; capturas com o cabo na carretinha e na caçamba.
- **Arquivos:** `scripts/van_hitch.gd` (+ `.uid`), `scripts/tow/tow_cable.gd`, `scripts/tow/strap_visual.gd`, `scenes/van_prototype.tscn`.

### Commits consolidados (WP-12A e WP-12A.1)

Substituem o agrupamento do handoff anterior.

1. `feat(world): add the Serra swamp, generator trailer and rear tow hitch` — todo o `game/`
2. `docs(wp12a): record the swamp, trailer and tow hitch` — `docs/`

## Handoff do WP-12B

07/12/2026 · Claude Code local · Godot 4.7.2 · sem commit.

- **Campanha:** `Jogar` abre uma sequência única de quatro etapas: gerador no pântano → energia no repetidor → módulo no pátio → captação. As duas últimas não mudaram.
- **Gerador:** a carretinha do WP-12A, com a mesma física, o mesmo cabo e o mesmo engate. A etapa 1 fecha quando ela sai do atoleiro engatada; chegar ao repetidor sem ela não avança nada. Solta ou perdida, o objetivo e o marcador voltam para ela.
- **Central:** prédio de telecomunicações com o monitor na fachada, centro de monitoramento, manutenção elétrica, galpão técnico, distribuição de energia, mastro, quadro de entrada de força e a torre. Platô nivelado na carga (cota 115,8 m, cerca de 60 × 50 m, com 14 m de transição); `serra_world.scn` não foi regerado e a vegetação só foi retirada dali. Antes da energia: luzes e telas apagadas, indicadores vermelhos; depois fica ligada.
- **Entrega:** área marcada na pista, no rumo dela. Vale o gerador dentro dela, em pé, quase parado e alinhado (há folga); ele se assenta sozinho, o cabo solta e não sai mais.
- **Conexão:** a até 9 m do quadro, quase parado, E / X. Girar o plugue (analógico, A/D, setas ou arrasto) e encaixar (E, A ou botão na tela). Esc / B volta sem perder nada.
- **Sequência:** gerador, torre, monitor (energia e comunicação operacionais, abastecimento de água em falha), pátio e captação; pulável depois de 0,6 s, com o mesmo estado final. As câmeras do pátio e da captação são `YARD_SHOT` e `INTAKE_SHOT` em `repeater_sequence.gd`.
- **Testes (07/12, Claude):** `plantao_test` 112 verificações, 0 falhas, e `smoke_test` 0 falhas (aviso conhecido de `ObjectDB`), ambos sobre o código final; `telemetria_test`, `reboque_test`, `audio_test` e `ui_test` 0 falhas, antes dos últimos ajustes de geometria e câmera. Roteiro com janela, fora do repositório, da oficina ao objetivo do pátio, com pausa durante a cena.
- **Capturas:** `van-4x4-capturas/wp12b/`.
- **Não testado:** o trajeto do pântano ao repetidor dirigindo (o gerador foi posicionado por script); o áudio, não ouvido; arrasto de mouse e controle físico no puzzle; pular a sequência por um aparelho de verdade; desempenho.
- **Limitações:** na exploração livre a central fica sem energia; na telemetria, `repetidor_s` soma as etapas 1 e 2; a distância arrastando o gerador não entra em "Sucata arrastada" no resultado.
- **Arquivos novos (`game/`, com `.uid`):** `scripts/serra_repeater.gd`, `serra_repeater_site.gd`, `repeater_sequence.gd`, `ui/power_puzzle.gd`, `audio/repeater_sfx.gd`.
- **Alterados (`game/`):** `scripts/plantao_mission.gd`, `plantao_point.gd`, `plantao_hud.gd`, `plantao_effects.gd`, `session_controller.gd`, `serra_exploration.gd`, `serra_art.gd`, `serra_dressing.gd`, `tow/trailer.gd`, `tow/trailer_rig.gd`, `telemetry/playtest_probe.gd`, `audio/plantao_audio.gd`, `audio/serra_ambience.gd` e os testes `plantao`, `reboque`, `telemetria`, `audio` e `ui`.

### Roteiro de playtest

1. `Jogar`: o objetivo é buscar o gerador no pântano.
2. Engate (E / X) e tire do atoleiro, usando o turbo.
3. Reboque até o repetidor; no caminho, solte e engate de novo.
4. Pare dentro da área marcada; confira se a exigência de posição incomoda.
5. Conecte: cancele uma vez, depois resolva com teclado, mouse ou controle.
6. Assista à sequência com som; numa segunda partida, pule.
7. Siga para o pátio e a captação até o resultado; reinicie e confira a central apagada.

### Commits sugeridos

1. `feat(campaign): add generator rescue and repeater power restoration` — todo o `game/` num commit só: mundo e campanha se cruzam e um estado intermediário não foi testado.
2. `docs: record WP-12B` — `docs/DEMO_PLAN.md` e `docs/DEMO_STATUS.md`.

## Handoff do WP-12C

07/12/2026 · Claude Code local · Godot 4.7.2 · sem commit.

- **Complexo:** Armazém 02, Oficina Pesada com chaminé de 24 m, silos, tanques de diesel, contêineres com pórtico, caixa-d'água, tubulações, cercas, dois portões na estrada, mastros de luz e pintura de circulação. Montado em código (`serra_yard.gd`); medidas em `serra_yard_site.gd`.
- **Terreno:** platô na cota 50,12 m, cortando o morro a leste, feito na carga (`serra_world.scn` não foi regerado). Estradas, ramponas (Represa e as duas vizinhas) e a margem ficam preservadas; a vegetação saiu só dali.
- **Área de carga:** pátio de 16 × 18 m com entrada única de 7 m, travada pela caçamba (900 kg, mesma física, mesmo cabo). Puxa para qualquer lado; "livre" exige a entrada e 7 m de aproximação desimpedidos. Um batente invisível junto à doca e às laterais impede a van de subir nas paredes.
- **Carregamento:** van na vaga, parada e no rumo das faixas (de frente ou de ré, folga de 50°), E / X. A ponte rolante põe o módulo no teto em 4,6 s, com câmera própria; pulável depois de 0,6 s, com o mesmo resultado. Só então a etapa avança para a captação.
- **Repetidor:** só o plano do pátio mudou (2,8 s; a sequência ficou com cerca de 14 s).
- **Testes (07/12, Claude):** `plantao_test`, `reboque_test`, `telemetria_test` e `smoke_test` com 0 falhas (aviso conhecido de `ObjectDB` no smoke), com os três primeiros adaptados à nova área. Roteiro com janela, fora do repositório: caçamba, entrada, carregamento com pausa e volta da câmera.
- **Capturas:** `van-4x4-capturas/wp12c/`.
- **Não testado:** dirigir pelo complexo com mãos humanas (as posições foram montadas por script); o áudio do motor e do encaixe, não ouvido; controle físico; as ramponas vizinhas não foram saltadas de novo; desempenho.
- **Limitações:** acelerar sem parar numa parede pode fazer a van subir nela, como em qualquer prédio do mapa (o batente cobre só o pátio de carga); o carregamento tem um único ângulo de câmera; na exploração livre o complexo aparece sem a caçamba.
- **Arquivos novos (`game/scripts/`, com `.uid`):** `serra_yard.gd`, `serra_yard_site.gd`, `cinematic.gd`, `loading_sequence.gd`.
- **Alterados (`game/`):** `scripts/patio_bay.gd`, `plantao_mission.gd`, `plantao_effects.gd`, `repeater_sequence.gd`, `serra_art.gd`, `serra_dressing.gd`, `serra_exploration.gd`, `tow/tow_load.gd`, `audio/repeater_sfx.gd` e os testes `plantao`, `reboque` e `telemetria`.

### Roteiro de playtest

1. `Jogar` até o repetidor; assista à sequência e confira o plano do complexo.
2. Chegue pela estrada: o complexo se reconhece de longe? Os portões atrapalham?
3. Engate a caçamba (E / X) e puxe para onde quiser; tente também de lado e de frente.
4. Entre na área de carga, pare nas faixas (de frente e, em outra partida, de ré) e carregue.
5. Pause no meio da cena; em outra partida, pule.
6. Saia com o módulo, salte, capote e use R: ele continua no teto.
7. Siga à captação até o resultado; reinicie e confira módulo e caçamba no lugar.

### Commits sugeridos

1. `feat(world): rebuild the yard as an industrial complex with module loading` — todo o `game/` num commit só: mundo, missão e testes se cruzam.
2. `docs: record WP-12C` — `docs/DEMO_PLAN.md` e `docs/DEMO_STATUS.md`.

## Handoff do WP-12D

07/12/2026 · Claude Code local · Godot 4.7.2 · sem commit.

- **Captação:** casa de bombas, caixa-d'água, três filtros com passarela, três bombas externas, bacia, dois reservatórios, torre de tomada d'água na represa, tubulações, sala de controle, galpão e cercas. Montada em código (`serra_intake.gd`); medidas em `serra_intake_site.gd`.
- **Terreno:** platô local na cota 41,6 m, feito na carga (`serra_world.scn` não foi regerado). Estradas, margem, lamaçal e água preservados; a vegetação saiu só dali.
- **Manutenção:** vaga MANUTENÇÃO, qualquer rumo, E / X só com o módulo na van. O pórtico leva o módulo ao conjunto em 4,6 s, pulável.
- **Pressurização:** mangueira num bocal novo sob o para-choque traseiro (`Hitch.NOZZLE`, só visual); câmera fixa com manômetro, conjunto, mangueira e van, e medidor na borda direita. Constantes do puzzle intactas.
- **Antes e depois:** bombas paradas, luzes vermelhas e painel de falha; depois, rotores, água na bacia, luzes verdes, zumbido espacial e o monitor do repetidor em `OPERACIONAL`.
- **Encerramento:** quatro planos (cerca de 11 s), puláveis, com pausa. As estatísticas fecham na pressão estabilizada e o relatório abre uma vez, ao fim da cena (`SessionController.outro`).
- **Testes (07/12, Claude, `--headless`):** `plantao_test` e `smoke_test` com 0 falhas no código final (aviso conhecido de `ObjectDB` no smoke). `telemetria_test` e `audio_test` (261 verificações) com 0 falhas antes dos últimos ajustes de enquadramento. Fluxo com janela, fora do repositório, para as capturas; enquadramento do puzzle conferido também em 4:3 e 720p.
- **Capturas:** `van-4x4-capturas/wp12d/`.
- **Não testado:** dirigir pela captação com mãos humanas; áudio, não ouvido; controle físico; desempenho; build. `reboque_test` não foi rodado.
- **Limitações:** no plano final a LG-01 é reposicionada na saída do pátio; a mangueira não tem colisão; o batente cobre só a frente do conjunto; em 4:3 a van aparece cortada no puzzle; a telemetria não emite mais `interaction_interrupted`; `mission/repair.wav` ficou sem uso.
- **Arquivos novos (`game/scripts/`, com `.uid`):** `site_builder.gd`, `serra_intake.gd`, `serra_intake_site.gd`, `install_sequence.gd`, `pressure_view.gd`, `finale_sequence.gd`, `ui/pressure_meter.gd`.
- **Alterados (`game/`):** `scripts/loading_sequence.gd`, `pause_menu.gd`, `plantao_mission.gd`, `pump_challenge.gd`, `repeater_sequence.gd`, `serra_art.gd`, `serra_dressing.gd`, `serra_exploration.gd`, `serra_repeater.gd`, `serra_yard.gd`, `serra_yard_site.gd`, `session_controller.gd`, `van_hitch.gd`, `audio/plantao_audio.gd`, `audio/README.md` e os testes `audio`, `plantao` e `telemetria`.

### Roteiro de playtest

1. Carregue o módulo no complexo e chegue à captação pelo oeste e, em outra partida, pelo vau.
2. Pare na vaga em rumos diferentes e instale (E / X); em outra partida, pule a cena.
3. Na pressurização: confira o manômetro, estoure a pressão uma vez, solte (S / LT), use R, pause e conclua.
4. Assista ao encerramento; em outra partida, pule. O relatório deve abrir uma vez só.
5. `Jogar novamente`: captação desligada e módulo de volta ao complexo.
6. Confira o plano da captação na sequência do repetidor, a circulação e a margem com lama.

### Commits sugeridos

1. `refactor(world): share the installation builder and ground leveling` — `site_builder.gd` (com `.uid`), `serra_yard.gd`, `serra_yard_site.gd`.
2. `feat(campaign): rebuild the water intake and finish the campaign` — o resto de `game/`: mundo, missão e testes se cruzam.
3. `docs: record WP-12D` — `docs/DEMO_PLAN.md` e `docs/DEMO_STATUS.md`.

### Próximo passo

Concluído: aprovado no playtest e commitado (`9d21b21`).

## Handoff do WP-12E

07/12/2026 · Claude Code local · Godot 4.7.2 · sem commit.

- **Faixas:** dez MP3 em `game/audio/music/` (54,6 MB), só renomeados. Procedência e licenças em `game/audio/CREDITS.md`.
- **Trilha (`audio/music_director.gd`):** menu com Take the Lead em laço; cada partida abre com Texas Techno; depois, as oito da rádio embaralhadas, sem repetir na rodada nem em sequência, com transição de 2,5 s; encerramento com o saxofone em laço.
- **Volume abaixado:** quebra-cabeças e pressurização 30%, cenas 20%, encerramento 17%, em cerca de 0,6 s. A apresentação inicial não abaixa.
- **Opções:** controle `Música` (barramento `Music`), padrão 50%, salvo; em 0% o barramento é silenciado.
- **Natureza:** campo e pássaros a 15% do nível anterior.
- **Rádio:** aviso `LG FM · RÁDIO DA SERRA` no canto superior direito por 3,6 s, só dirigindo e com música audível.
- **Relatório (`plantao_results.gd`):** pontuação, tempo, distância, melhor sequência, as quatro etapas, estatísticas em três colunas sem zeros e créditos subindo ao lado (puláveis e revisáveis).
- **Dicas (`driving_tips.gd`):** capotagem, guincho, rampa, complexo de drift e turbo; uma vez por partida, na linha de recado do objetivo.
- **Testes (07/12, Claude, `--headless`):** `musica_test` (novo), `plantao_test`, `audio_test` (261), `telemetria_test`, `ui_test` (60), `wp10_ui_test` (62) e `smoke_test` com 0 falhas. `smoke`, `musica`, `plantao`, `audio` e `telemetria` rodaram antes do último ajuste de layout do relatório; os dois de interface, depois.
- **Observado nos testes:** `ui_test` não pulava a cena final do WP-12D (corrigido no teste). A verificação dos raios de nível 6 do `wp10_ui_test` falhou uma vez e passou na repetição (geometria aleatória, código não alterado). Seguem avisos de `ObjectDB` no encerramento do motor.
- **Capturas:** `van-4x4-capturas/wp12e/` (rádio, relatório em 1080p e 720p, créditos).
- **Não testado:** nada foi ouvido; controle físico; proporções fora de 16:9 no relatório; build; desempenho.
- **Limitações:** o arquivo de Take the Lead termina com cerca de 3 s de silêncio, ouvidos na volta do laço; a exploração livre (F6) não tem música; o texto de uma dica não muda se o dispositivo for trocado enquanto ela está na tela.
- **Licença pendente de conferência:** o StockTune recusou a leitura automatizada; conferir os termos no navegador (ver `CREDITS.md`).
- **Arquivos novos (`game/`, com `.uid`/`.import`):** `audio/music/`, `audio/music_director.gd`, `scripts/driving_tips.gd`, `scripts/ui/ending_credits.gd`, `scripts/ui/radio_toast.gd`, `tests/musica_test.gd`.
- **Alterados (`game/`):** `default_bus_layout.tres`, `audio/serra_ambience.gd`, `audio/CREDITS.md`, `audio/README.md`, `scripts/audio_settings.gd`, `main_menu.gd`, `plantao_mission.gd`, `plantao_results.gd`, `stunt_reward_ui.gd`, `ui/menu_page.gd` e os testes `audio`, `ui` e `wp10_ui`.

### Roteiro de playtest

1. Menu: ouça o laço, abra e feche `Áudio`; ajuste `Música` e reabra o jogo para conferir que ficou salvo.
2. Comece uma partida: Texas Techno junto com a apresentação; pule em outra partida.
3. Dirija por algumas faixas: transições, volume contra motor e efeitos, pássaros, aviso da rádio.
4. Quebra-cabeça do repetidor, carregamento, instalação e pressurização: a música abaixa e volta, inclusive cancelando, pulando e pausando.
5. Conclua: saxofone, relatório e créditos até `Obrigado por jogar!`; use o controle para rolar, pular e rever.
6. `Jogar novamente` (Texas Techno) e `Menu principal` (Take the Lead).
7. Veja as dicas: capotar, chegar ao gerador, apontar para uma rampa, entrar no drift.

### Commits sugeridos

1. `feat(audio): add the soundtrack files and their attribution` — `game/audio/music/`, `game/audio/CREDITS.md`.
2. `feat(game): add music director, ducking, results, credits and driving tips` — o resto de `game/`.
3. `docs: record WP-12E` — `docs/DEMO_PLAN.md` e `docs/DEMO_STATUS.md`.

### Próximo passo

Concluído o playtest: ver o WP-12E.1.

## Handoff do WP-12E.1

07/12/2026 · Claude Code local · Godot 4.7.2 · sem commit.

- **Menu:** os quadros saem regulares (180 Hz, nenhum atraso, com e sem música) e o código do movimento não mudou no WP-12E. A irregularidade medida é o arredondamento de `Control` ao pixel: a foto ficava parada 29 quadros e saltava no 30º. Agora é um `Sprite2D` com o mesmo enquadramento e movimento, uniforme em todos os quadros. Se ainda parecer travado, conferir o V-Sync (está desligado nas preferências salvas desta máquina).
- **LG FM (`ui/radio_toast.gd`):** mancha rasgada, quatro barras dançantes, `LG FM` e o título em Shrikhand, traço âmbar e risco vinho; título longo encolhe. Duração e regras de exibição iguais.
- **Encerramento:** terminada a cena final, água da pressurização, bombas e ambiente recuam 32 dB (cerca de 2,5%) em 1,2 s. Outra partida ou o menu começam no volume normal.
- **Pressão:** painel lateral e `ui/pressure_meter.gd` removidos. Mecânica, manômetro, indicador W / RT e sons iguais.
- **Testes (07/12, Claude):** `musica_test` (com a água no encerramento e a volta ao normal), `plantao_test`, `ui_test` (60) e `audio_test` (261) com 0 falhas, em `--headless`; seguem os avisos de `ObjectDB` no encerramento do motor. Com janela, fora do repositório: ritmo de quadros e passos do menu, notificação em 1080p e 720p, pressurização em duas paradas e níveis da água (-9 → -41 dB).
- **Capturas:** `van-4x4-capturas/wp12e1/`.
- **Não testado:** nada foi ouvido; a fluidez do menu foi medida, não vista por uma pessoa; controle físico; proporções fora de 16:9; build; desempenho.

### Próximo passo

Aprovado no playtest de 07/12; ver o WP-12E.2.

## Handoff do WP-12E.2

07/12/2026 · Claude Code local · Godot 4.7.2 · sem commit.

- **Ritmo (`plantao_results.gd`, constantes no topo):** título e subtítulo; pontuação final contando de 1,5 a 3,9 s; tempo, distância e melhor sequência de 4 a 6 s; as quatro etapas de 6 a 8 s; estatísticas uma a uma a partir de 8 s. Com as 33 categorias, tudo aparece em 17,5 s (medido); com menos categorias, antes. Os créditos sobem desde 1,2 s. Qualquer tecla, clique ou botão mostra tudo e é consumido: os botões só aceitam entrada depois de soltar.
- **Créditos (`ui/ending_credits.gd`):** sem painel. Texto solto à direita sobre um degradê escuro, surgindo e sumindo nas bordas, com traços âmbar e as faixas da LG-01. Mesmo conteúdo e atribuições. 46 px/s, sem arredondamento ao pixel.
- Lado esquerdo, botões, valores, música e ambiente sem mudança.
- **Testes (07/12, Claude):** `ui_test` (62), `musica_test` e `wp10_ui_test` (62) com 0 falhas, em `--headless`. Com janela, fora do repositório, relatório aberto direto: revelação em vários instantes e créditos em 1080p e 720p, sem corte.
- **Captura:** `van-4x4-capturas/wp12e2/resultados-creditos.png`.
- **Não testado:** nada foi ouvido; controle físico; proporções fora de 16:9; build; desempenho. Aprovação visual pendente.
- `game/scenes/serra_exploration.tscn` aparece modificado por uma regravação do editor (saiu o valor padrão `show_session_total = false`), não por este trabalho.

### Próximo passo

Aprovado no playtest de 07/12; ver a correção da entrega do gerador.

## Handoff da correção da entrega do gerador

07/12/2026 · Claude Code local · Godot 4.7.2 · sem commit.

- **Causa:** a detecção (centro em 3,8 × 6,0 m) era bem menor que a vaga pintada (5,8 × 10,4 m), exigia o gerador a até 50° do rumo das faixas e quase parado, e a dica de alinhar aparecia só uma vez.
- **Agora:** vaga de 6,8 × 12,2 m; basta o centro do gerador nela (com 0,7 m de folga), de pé, a até 3,5 m/s, em qualquer rumo, engatado ou solto. O encaixe automático de sempre solta o cabo, leva-o ao mesmo ponto de antes e o endireita; enquanto desliza ele não colide. Só espera se a van estiver sobre o ponto definitivo.
- Física, cabo, puzzle, cenas e demais etapas sem mudança.
- **Teste (07/12, Claude):** roteiro temporário fora do repositório, com janela, posicionamentos controlados, 18 verificações sem falhas: alinhado, de costas, de lado, diagonal, solto e atravessado perto da ponta, rebocado, fora da área, tombado, antes do resgate, van no ponto e abertura do puzzle. Área ampliada sem colisão com prédios ou equipamentos. A suíte não foi rodada.
- **Não testado:** condução humana até a vaga e controle físico.

### Commits sugeridos (WP-12E a esta correção)

1. `feat(audio): add the soundtrack files and their attribution` — `game/audio/music/`, `game/audio/CREDITS.md`.
2. `fix(campaign): remove the duplicate pressure meter` — `game/scripts/pressure_view.gd` e a exclusão de `game/scripts/ui/pressure_meter.gd` (com `.uid`).
3. `feat(game): add soundtrack, results and credits; ease generator delivery` — o resto de `game/` (`plantao_mission.gd` mistura a trilha e a entrega, por isso vão juntas).
4. `docs: record WP-12E to the generator delivery fix` — `docs/DEMO_PLAN.md` e `docs/DEMO_STATUS.md`.

### Próximo passo

Playtest da entrega pelo responsável. Depois, WP-13, ainda não iniciado.

## Handoff do WP-13.2

08/12/2026 · Claude Code local · Godot 4.7.2 · base `429646b` · sem commit. Playtest humano dos pacotes anteriores aprovado (informado pelo responsável). Auditoria (WP-13.0) e medição no Acer (WP-13.1) feitas fora do repositório.

- **Fumaça do gerador:** `CPUParticles3D` ficava fora do preparo gráfico; agora o preparo desenha uma cópia (`visual_warmup.gd`, `serra_repeater.gd`). 1ª emissão de 210–315 ms para 2–3 ms.
- **Créditos:** um `Shader` novo era compilado a cada relatório; agora é um só e é preparado atrás da tela de carregamento (`ui/ending_credits.gd`, `ui/ui_prewarm.gd`). De 93–156 ms para nenhum pico.
- **Carga:** o preparo esperava a vida real das partículas; no preparo ela é de 0,5 s. 1ª carga 20,0–20,8 → 16,7–16,9 s; reinício 11,8–12,3 → 8,7–9,0 s. Cache de shaders mantido ligado.
- **Testes (08/12, Claude, cópia isolada):** `smoke_test`, `intro_test`, `plantao_test`, `ui_test` e `musica_test` com 0 falhas em `--headless`; com janela, `plantao_test` 128/128 e `smoke_test` 118/118 numa cópia que espera o preparo. Percurso de jogo sem travadas novas; capturas antes/depois iguais.
- **Não testado:** Acer com a versão nova, controle físico, Linux, playtest humano.
- **Relatório, plano do WP-13.3 e kit do Acer:** `..\van-4x4-auditoria\wp13_2\` (`RELATORIO_WP13_2.md`, `acer_wp13_2\`).

### Roteiro de teste manual

1. Abrir o jogo, Jogar: a tela de carregamento termina sem piscar nada; fumaça nenhuma na apresentação nem no gerador atolado.
2. Levar o gerador ao repetidor: a cinematográfica roda sem engasgo e a fumaça aparece quando o motor liga.
3. Concluir a campanha: os créditos surgem sem tranco; pular e rever funcionam.
4. Jogar novamente e Menu principal: carregam normalmente; poeira, água e destroços como antes.

### Commit sugerido

`perf(load): warm up generator smoke and credits shader, shorten particle warmup` — os quatro scripts de `game/scripts/` e os dois documentos.

### Próximo passo

Medir no Acer e fazer o roteiro. Depois, WP-13.3 (vegetação/LOD, presets, sombras), ainda não iniciado.

## Handoff do WP-13.3

08/12/2026 · Claude Code local · Godot 4.7.2 · base `d214e7c` (WP-13.2 commitado e medido no Acer) · sem commit.

- **Árvores em todos os níveis:** blocos de MultiMesh de 250 para 100 m, para o LOD automático valer perto e longe (`serra_dressing.gd`). Posições, colisões e derrubada conferidas iguais nas 2230 árvores.
- **Qualidade gráfica** (menu e pausa, Exibição): Muito baixo, Baixo, Médio e Alto, mais "Ajustes finos" (viram "Personalizado"). Padrão Alto, igual ao visual aprovado. Muda escala 3D, LOD, sombras do Sol e das árvores e o terreno; o HUD continua na resolução cheia e a jogabilidade é a mesma (`display_settings.gd`, `ui/display_panel.gd`, `serra_exploration.gd`, `serra_art.gd`, `serra_terrain.gdshader`).
- **Muito baixo** não tem sombra nenhuma; o Sol e a névoa ganham reforço para manter o tom.
- **Testes (08/12, Claude, cópia isolada):** `display_test`, `ui_test`, `smoke_test`, `intro_test` e `plantao_test` com 0 falhas em `--headless` (os avisos de ObjectDB já existiam na 13.2); com janela, troca de níveis no menu e na pausa 19/19 e capturas dos quatro níveis.
- **Não testado:** Acer, controle físico, Linux, playtest humano.
- **Relatório, números, capturas e kit do Acer:** `..\van-4x4-auditoria\wp13_3\` (`RELATORIO_WP13_3.md`, `acer_wp13_3\`).

### Roteiro de teste manual

1. Menu principal > Exibição: "Qualidade gráfica" em Alto; o jogo está como antes.
2. Passar pelos quatro níveis na pausa, dirigindo: sombras e chão mudam na hora; HUD continua nítido. A primeira troca entre o terreno completo e o leve pode dar um engasgo de cerca de 1 s na pausa (compilação).
3. Em Muito baixo: derrubar árvores e props, atravessar o pântano, ler o manômetro da captação, ver o marcador de objetivo.
4. Ajustes finos: mudar um item mostra "Personalizado"; escolher um nível restaura; fechar o jogo e reabrir mantém.
5. Repetir a navegação só com o controle Xbox.

### Commits sugeridos

1. `perf(world): split tree multimeshes into 100 m blocks for LOD` — `serra_dressing.gd`.
2. `feat(display): add graphics quality presets with lighter terrain and shadows` — demais scripts, shader e os dois documentos.

### Próximo passo

Rodar o kit no Acer, fazer o roteiro e escolher o nível da apresentação. WP-13.4 não iniciado.

## Handoff do WP-13.4

08/12/2026 · Claude Code local · Godot 4.7.2 · base `f5f1252` (WP-13.3) · sem commit.

- **Avisos:** 24 do analisador (os 14 do depurador mais 10 em testes e geradores) corrigidos na origem; geometria e sons gerados idênticos. `holder` em `serra_complex.gd` não causava erro, era só frágil. As divisões inteiras eram intencionais.
- **Telemetria desligada por padrão** (`playtest_settings.gd`). Liga na página Exibição ou com `-- --telemetry` (`docs/TELEMETRIA.md`). Quem já tinha `record=true` continua ligado. As estatísticas da partida não dependem dela.
- **Testes:** puxada lateral do reboque num piso próprio (batia num prédio); `smoke_test` e `ui_test` esperam condições em vez de contar quadros; falha intermitente dos raios era o teste contando raios ambientes.
- **Rodado (08/12, Claude, cópia isolada):** 18 testes sem janela com 0 falhas; com janela, `smoke`, `intro`, `plantao`, `ui` e troca dos quatro níveis sem falhas; desempenho igual ao do WP-13.3 neste PC.
- **Aberto:** os avisos de `ObjectDB` no fechamento vêm do carregamento em segundo plano do próprio motor. `docs/EXPORTACAO.md` ainda cita a telemetria ligada (WP-14).
- **Sem mudança de propósito:** carregamento do módulo (exigir passagem livre barraria quem entrou por um vão estreito), blocos de árvores (100 m) e colisão da mata.
- **Não testado:** Acer, controle físico, Linux, playtest humano.
- **Relatório, logs, análise das travadas do Acer e benchmark proposto:** `..\van-4x4-auditoria\wp13_4\RELATORIO_WP13_4.md`.

### Roteiro de teste manual

1. Menu > Exibição: "Registro de playtest" em Desligado (se aparecer Ligado, é a sua escolha antiga salva).
2. Passar pela cerca e pela placa do complexo de drift, pelas rampas grandes e pelo pântano: tudo como antes.
3. Rebocar a caçamba, entregar o gerador, carregar o módulo, captação, resultados e créditos.
4. Fazer um combo grande: faíscas, chamas e raios como antes.

### Commits sugeridos

1. `fix(code): resolve all GDScript analyzer warnings` — `serra_complex.gd`, `serra_megaramp.gd`, `serra_swamp_scenery.gd`, `serra_drift.gd`, `stunt_reward_ui.gd`, `plantao_mission.gd`, `ui/display_panel.gd`, `audio/van_surface_audio.gd`, `tools/build_*.gd`, `tests/musica_test.gd`, `tests/plantao_test.gd`.
2. `feat(telemetry): disable playtest recording by default` — `telemetry/playtest_settings.gd`, `tests/telemetria*.gd`, `docs/TELEMETRIA.md`.
3. `test: make towing, loading-screen and effect checks deterministic` — `tests/{reboque,smoke,ui,wp10_ui,wp11a_terreno,diversao}_test.gd`, `docs/DEMO_STATUS.md`, `docs/DEMO_PLAN.md`.

### Próximo passo

Playtest pelo roteiro e commit. WP-13.5 e WP-14 não iniciados.

## Handoff da versão 1.0.0-rc.1

08/12/2026 · Claude Code local · Godot 4.7.2 · base `fb88834` (WP-13.4) · sem commit.

- **Mudou:** o menu mostra "VERSÃO 1.0" no lugar de "Demo 0.1"; versão interna `1.0.0-rc.1` (`project.godot`, metadados do `.exe`, `BUILD` da telemetria); `tools/release/` gera a pasta `Van4x4-Release-Candidate` com textos novos e a licença da Godot. Gameplay, arte, áudio e presets não foram tocados.
- **Entregue:** pacotes Windows x64 e Linux x86_64 (pasta e ZIP) na Área de Trabalho, com `RELATORIO_EXPORTACAO.md` (tamanhos, SHA-256, validação, licenças).
- **Rodado (Claude, ZIP extraído, perfil isolado, áudio mudo):** `Van4x4.exe` abriu, 25 verificações e 0 falhas (versão no menu, telemetria desligada, quatro níveis, carga até a van liberada em 28,4 s, condução curta, volta ao menu, Sair). Linux conferido só por inspeção.
- **Não testado:** campanha completa no executável, cinematográficas, créditos, escuta, controle físico, Acer, execução em Linux.
- **Aberto:** os pacotes não estão aprovados para compartilhar (Pixabay, StockTune não verificado, textura gerada por IA).

### Próximo passo

Teste manual do responsável (roteiro na seção 8 do relatório), commit e, resolvidas as licenças, gerar a `1.0.0`.
