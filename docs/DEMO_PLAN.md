# DEMO_PLAN — Demo v0.1 do Van 4x4

Planejamento aprovado a partir da auditoria WP-00 (28/11/2026). Só o responsável altera o escopo. O andamento fica em `DEMO_STATUS.md`; as regras, em `AGENTS.md`.

**Meta:** demo jogável, estável e apresentável em **02/12/2026** (marco intermediário; entrega final em 09/12). A referência funcional fica em `release/demo-v0.1`. A fundação do novo mundo segue em `feat/demo-world-redesign`. Plataforma prioritária: Windows.

## Decisões aprovadas

1. A Demo v0.1 é marco intermediário. Escopo ambicioso, com uma versão mínima jogável como segurança.
2. `game_session.tscn` é a base da demo.
3. Motor V8 entra primeiro só na GameSession (WP-02).
4. Chamados sequenciais; a sessão termina no último reparo. Retorno à base é opcional e posterior.
5. Metas de tempo, medalhas e recorde local aprovados para o WP-04, calibrados após testes reais.
6. Pagamento em CR permanece como está, sem carteira nem economia.
7. Garagem, peças, upgrades e economia voltam depois de consolidado o loop principal.
8. Sem controle de pitch no ar nesta etapa.
9. Smoke tests headless autorizados quando houver Godot CLI em ambiente adequado.
10. Sem normalização global de fim de linha.
11. Prioridade: construir o jogo completo antes de aprofundar o polimento audiovisual (sound design e arte do menu: ver backlog em `DEMO_STATUS.md`).

## Escopo por prioridade

| Prioridade | Itens |
|---|---|
| **P0** | Menu, pausa, resultados → jogar de novo / menu, correções de câmera e física a 144 Hz, recuperação ao cair, motor V8 na GameSession, créditos/licenças, export Windows testado, remover logs de debug |
| **P1** | Extensão, lago, lama e props na GameSession com warm-up da água; 3º e 4º chamados; meta de tempo, medalha e recorde; gamepad; efeitos de árvore, caixa e pouso (dependem de gravações aprovadas); toques de câmera; contador de "guinchos" |
| **P2** | Ordem livre dos chamados; retorno à base; opções (tela cheia, vsync, sombras, escala 3D); fundo 3D no menu; export Linux/macOS |
| **Pós-demo** | Garagem, carteira, peças, save de campanha, combos, retorno rápido, colisão de câmera, minijogos de reparo, limpeza dos legados, música |

**Mínimo seguro:** P0 com a sessão atual (antena → bomba). **Ambicioso:** P0 + P1 + o que couber de P2.

## Work Packages

### WP-01 — Casca de jogo e base técnica · P0 · complexidade M · sem dependências
**Objetivo jogável:** abrir o executável, jogar, pausar, concluir, repetir, voltar ao menu e sair.
**Inclui:** menu principal; pausa; botão de menu nos resultados; interpolação de física e câmera (T1, T2); recuperação ao cair (T5); gamepad Xbox (T6); remoção do `print` de lama (T14); preset de exportação Windows; smoke test; arquivos de contexto compartilhado.
**Reaproveita:** `session_controller`, `session_results`, `reset_vehicle()`, fonte Barlow Condensed, paleta Oficina Arcade.
**Riscos:** pausa × Tween de contagem; `reload_current_scene` com árvore pausada; interpolação × movimento em `_process`; edição de `.tscn` com o editor aberto.
**Aceite:**
- F5 abre o menu; Jogar inicia a GameSession com warm-up, preparação e contagem preservados.
- Antena → bomba continua funcionando; resultados corretos.
- Pausa congela física, contagem, reparo e tempo; Continuar restaura.
- Reiniciar funciona na contagem, em corrida e nos resultados; menu → jogar de novo não duplica estado nem sinais; a árvore nunca fica pausada indevidamente.
- Sair encerra o jogo.
- Cair do mapa recupera a van em poucos segundos.
- Sem regressão perceptível de câmera ou física; sem judder a 144 Hz (**aguarda teste manual**).
- Controle Xbox joga e navega nos menus.
- Exportação Windows preparada ou com procedimento claro.
**Testes automatizados:** `game/tests/smoke_test.gd` (menu → GameSession → pausa → reiniciar → menu).
**Testes manuais:** roteiro entregue ao fim do pacote (ver `DEMO_STATUS.md`).

### WP-02 — Motor V8 e mixagem básica · P0 · complexidade P · depende de WP-01
Instanciar `audio/van_engine_audio.tscn` na GameSession (filho da van, `vehicle` definido); silenciar na pausa e nos resultados; layout de barramentos (Master, Veículo, Efeitos, UI) e volume no menu; crédito CC BY (Ford V8 5.0, noiseloop) na tela de Créditos; excluir `audio/demo/` e WAVs sintéticos antigos do export.
**Aceite:** marcha lenta na contagem; trocas e turbo audíveis; silêncio na pausa/resultados; sem warnings de barramento; crédito visível; funciona no export. **Teste manual:** escuta pelo responsável (loop, trocas, turbo, lama, saltos).

### WP-03 — Mundo da demo e mais chamados · P1 · complexidade G · depende de WP-01 · caminho crítico do conteúdo
Compor extensão, lago, lama e grupos de props do `mission_level` na GameSession; resolver a vegetação interativa da extensão; warm-up da água; gerador e estação reutilizando `repair_antenna.gd`; rever spawn e distribuição dos chamados.
**Riscos:** vegetação/colisões duplicadas, buracos entre terrenos, custo de GPU. **Aceite:** rota completa sem buracos de colisão; 3–4 serviços concluíveis com a van básica; relatório N/N; sem pico perceptível na primeira água.

### WP-03A / WP-03B — Redesign do mundo · decisão de 28/11

O playtest de quatro serviços motivou a investigação do protótipo. A estratégia B foi aprovada. A primeira região será construída **dentro de 1.000 × 1.000 m jogáveis**, na escala definitiva. A referência de regressão continua acessível pelo menu. WP-04 fica suspenso até decisão do responsável.

- **Cena de exploração:** abrir `game/scenes/serra_exploration.tscn` e usar F6. O mundo vem pronto no checkout.
- **Arquitetura:** 25 setores contíguos de 200 m com malha e colisão estáticas. A grade de 2 m preserva os contatos da van. Dois níveis de detalhe visual conservam os vértices de borda. A vegetação usa células de 100 m, materiais do kit local e árvores interativas nas margens das rotas.
- **Composição:** circuito oficina → mata oeste → serra/repetidor → pátio industrial → oficina. O ramal do vale leva à captação, com vau, margem enlameada e alternativa por terra. Uma trilha encurta os cotovelos da serra. Pátios e gabaritos reservam as instalações para a seleção de assets pelo responsável.
- **Autoria:** `game/tools/build_serra_world.gd` define traçado, cotas, relevo, setores, água e locais reservados. `game/tools/serra_vegetation.gd` prepara os maciços. O recurso entregue é `game/assets/environment/serra/serra_world.scn`. Não há geração de relevo durante o jogo.
- **Comandos a partir da raiz**, usando o caminho do executável Godot 4.7.x se `godot` não estiver no PATH:

  ```powershell
  godot --path game res://scenes/serra_exploration.tscn
  godot --headless --path game --script res://tests/serra_terrain_test.gd
  godot --headless --path game --script res://tests/smoke_test.gd
  # Apenas para autoria autorizada. Regrava o recurso da Serra e precisa de renderer ativo.
  godot --path game --rendering-method gl_compatibility --script res://tools/build_serra_world.gd
  ```

**Aceite humano:** duas rotas legíveis a partir da câmera de jogo, manobra nos pátios, escala da mata e da serra em movimento, conforto da travessia e teste em máquina modesta. O próximo pacote artístico requer aprovação e escolha dos modelos pelo responsável. As medições desta etapa estão em `DEMO_STATUS.md`.

**Entrega de 28/11.** O circuito de 2,615 km e os quatro ramais foram percorridos na Godot. O caminho direto captação–pátio mede 328 m e o contorno seco completo, 468 m. O preparo gráfico completou os quatro passes nos reinícios do protótipo. Picos nas transições de superfície e o tempo até liberar a van seguem para avaliação. [Testes, capturas e roteiro de aceite](DEMO_STATUS.md#handoff-do-wp-03b).

### WP-03C — Fundação artística da Serra da Represa

Camada artística low-poly sobre o mundo de 1 km² do WP-03B, sem mudar jogabilidade, física da van, mapa nem renderer (Compatibility). Cinco etapas: **A** materiais do terreno (Poly Haven CC0), **B** vegetação e rochas (Quaternius CC0), **C** luz, céu e névoa, **D** água e margens da represa, **E** primeira composição da oficina (Kenney CC0). Implementada como nó `ArtLayer` na `serra_exploration.tscn`, com shaders em `game/assets/environment/serra/shaders/`; o `serra_world.scn` não foi regerado. Inventário, origem e licenças em `game/assets/environment/serra/ART_ASSETS.md`.

**Estado:** publicado e testado pelo responsável em 28/11; escala aprovada e defeitos encaminhados ao WP-03C.1. Pendência registrada, sem investigação: travada na lama (suspeita de partículas sem aquecimento). Histórico em [DEMO_STATUS.md](DEMO_STATUS.md#handoff-do-wp-03c).

### WP-03C.1 — Refinamento artístico, correções físicas e validação da Serra · 28/11

Sem mudar mapa, física da van nem renderer: câmera protegida contra o relevo; todas as árvores adultas sólidas e quebráveis; luz, cores e materiais do terreno refeitos; clareiras, marcos e oficina recomposta; causa do `invalid UID` tratada. A oficina é gerada por `tools/art/build_oficina_scene.gd`.

**Estado:** playtest feito em 28/11; fundação artística e escala aprovadas, defeitos encaminhados ao WP-03C.2. Detalhes em [DEMO_STATUS.md](DEMO_STATUS.md#handoff-do-wp-03c1).

### WP-03C.2 — Estabilização, correções do playtest e Serra no menu · 29/11

Travadas na troca de superfície, limites e recuperação, câmera em subidas, paredes artificiais no relevo (gerador corrigido e mundo regerado), materiais das montanhas, composição das áreas vazias, letreiro e acesso pelo menu (`Explorar a Serra` e `Protótipo de serviços`, este temporário). Os quatro serviços continuam só no protótipo.

**Estado:** playtest feito em 29/11; travadas nas trocas de partículas resolvidas e evolução visual e técnica aprovada para continuar, com polimentos pendentes. Resultados e commits em [DEMO_STATUS.md](DEMO_STATUS.md#handoff-do-wp-03c2).

### WP-03D — Instalações da Serra · 29/11

Captação de água junto à represa, repetidor da serra e pátio industrial nos três locais reservados, sem mudar terreno, estradas, física, câmera, áudio, partículas, limites ou menu. Cenas geradas por `tools/art/build_serra_installations.gd` e colocadas pelo `serra_art.gd` sobre os marcadores `Sites/*`. Cada uma tem um `PontoServico` (grupo `serra_service_point`, com `servico` e `equipamento`) para o futuro reparo; o pátio tem ainda `AreaObstaculos`. Fora do escopo: missões, minijogos de reparo, economia, clima, menu, áudio e expansão do mapa.

**Estado:** implementado e testado por automação na Godot; **aguarda playtest**. [Handoff](DEMO_STATUS.md#handoff-do-wp-03d). As decisões sobre serviços na Serra vêm depois do playtest; o próximo pacote não foi iniciado.

- **Comandos** (a partir da raiz): `godot --headless --path game --script "$PWD\tools\art\build_serra_installations.gd"` seguido de `godot --headless --path game --import`.

### WP-03E — Plantão da Serra: Água de volta · P0 · 29/11 a 02/12

Plantão off-road arcade completo sobre a Serra: oficina → repetidor (diagnóstico de passagem) → pátio industrial (módulo reserva, parada automática) → captação (instalação segurando E/X) → relatório. Alvo de 3 a 5 minutos, sem falha por tempo, sem volta obrigatória, sem créditos, medalhas, recorde ou destruição obrigatória. Pergunta do playtest: quem acabou de restabelecer o abastecimento quer repetir a viagem para experimentar outra linha?

- **Composição:** `scenes/serra_plantao.tscn` herda `serra_exploration.tscn` e acrescenta contagem, relatório, `Plantao` (`plantao_mission.gd`), `ObjectiveUI` (`plantao_hud.gd`) e o `SessionController` existente, que comanda estado, entrada e motor. Os pontos (`plantao_point.gd`) estendem o equipamento reparável e são criados sobre os três `PontoServico`.
- **Preservado:** terreno, física, câmera, van, turbo, partículas, preparo, colisões, limites (o `MapLimits` segue dono da recuperação), instalações, exploração livre e protótipo.
- **Fora do pacote:** assets externos, geradores, plugins, clima, GPS/minimapa, drift, campanha, garagem, economia, redesign e refatoração de áudio. Classificação da rota tomada foi cortada: a sugestão final é neutra.
- **Calendário:** 29/11 composição; 30/11 plantão jogável; 01/12 playtest, ajuste principal, regressão, export e congelamento; 02/12 apresentação.

**Estado e resultados:** [DEMO_STATUS.md](DEMO_STATUS.md#handoff-do-wp-03e).

### WP-04A — Dirigibilidade arcade · P0 · 30/11

Melhorar o prazer de dirigir, com ou sem missão: parar de verdade em encostas (sem comando e com freio de mão, mantendo derrapagens), velocidade que nasce do equilíbrio de forças e conserva embalo, e árvores que quebram sem zerar a velocidade. Arcade, não simulador.

- **Alterado:** `van_controller.gd` (estacionamento, curva do motor, turbo, derrapagem, pisos), `nature_interactions.gd` (quebra antes do contato), `serra_surfaces.gd` (terra, pasto, rocha) e o teste `driving_feel_test.gd`. A decisão revê parâmetros antes aprovados de velocidade, turbo e freio de mão; lama, água, suspensão e giro no ar foram preservados.
- **Fora do pacote:** mapa, instalações, plantão, menu, HUD, modelo da van, áudio, façanhas, shaders, upgrades, economia e clima.

**Estado:** implementado e testado por automação na Godot; **aguarda playtest**. [Handoff](DEMO_STATUS.md#handoff-do-wp-04a).

### Redesign visual da van LG-01 · 30/11

Pedido do responsável, com referências de vans Chevrolet/GMC antigas: a van deve ler como uma van clássica de serviço low-poly, não como jipe. Carroceria mais comprida e baixa, capô e grade característicos, pneus gordos, rack discreto, pintura vinho e creme com desgaste leve, emblema de engrenagem na grade e plaqueta `Van LG-01` na traseira.

- **Alterado:** só o desenho. Malhas próprias geradas por `tools/art/build_van_meshes.gd`, um shader (`assets/vehicles/lg_van/`) e `van_prototype.tscn`. Sem asset externo.
- **Fora do pacote:** física, colisão, posições das rodas, áudio, missão, HUD e menu (a ilustração do menu ainda mostra a van antiga e o texto 24/7).

**Estado:** implementado e conferido por capturas na Godot; **aguarda aprovação artística**. [Handoff](DEMO_STATUS.md#handoff-do-redesign-da-van).

### WP-04B — Game feel, partículas, escapamento e velocidade · 30/11

Pedido do responsável (que aprovou Serra, plantão, WP-04A e a van): dirigir, derrapar, atravessar lama e água e usar o turbo precisa ser divertido de ver. Estilizado, low-poly e barato.

- **Entregue:** efeitos nas quatro rodas por superfície; lama e água expressivas, com impacto, esteira, barro e gotas na tela; fumaça e fogo do escapamento; linhas de velocidade nas bordas; campo de visão dinâmico; estilhaços de árvores e props; retoque no shader da represa.
- **Fora do pacote:** física, suspensão, aderência, turbo e árvores (comportamento), mapa, carroceria, HUD, menu, resultados, façanhas, câmera em capotamentos e giros, áudio, clima, limpeza de legados e exportação.

**Estado:** aprovado pelo responsável em 30/11 (`6d68a69`). [Handoff](DEMO_STATUS.md#handoff-do-wp-04b).

### WP-04C — Câmera, façanhas, combos e game feel · 30/11

Pedido do responsável após playtest com vídeo: em saltos e capotamentos a câmera perdia a van e a nota saía antes de a queda acabar. Saltar, capotar e girar precisa ser visível e recompensador, sem realismo.

- **Entregue:** câmera de acrobacia (segue o deslocamento, afasta, mostra o pouso) e janela de visão na mata; sequências que só terminam com controle, parada ou fim da ação; saltos, capotamentos, mortais e giros com combo e bônus de recuperação; painel com pontos provisórios; balanço de pouso proporcional; três warnings corrigidos; teste focal do monitor.
- **Fora do pacote:** física, suspensão, dirigibilidade, modelo da van, terreno, instalações, menus, áudio, redesenho do HUD, recordes, economia e progressão.

**Estado:** commitado pelo responsável (`7fe45cc`). [Handoff](DEMO_STATUS.md#handoff-do-wp-04c).

### WP-04 — Replay e game feel · P1 · complexidade M · depende de WP-03
Meta de tempo, medalhas e recorde (`ConfigFile`); FOV por velocidade e tremor leve em pouso brutal; contador de "guinchos"; frases do relatório. Opcional (P2, por decisão): ordem livre e retorno à base.
**Aceite:** recorde persiste; arquivo corrompido não quebra o jogo; medalha aparece no relatório.

### WP-05 — Redesign do áudio e identidade sonora · 30/11

Pedido do responsável: o motor soava desconectado da van e o resto do jogo era quase mudo. Substitui o escopo anterior de "efeitos essenciais".

- **Entregue:** motor V8 novo (doze loops em fase, modelo de rotação, carga e marchas); turbo em três momentos e vento; rodagem por piso, derrapagem, patinação, água e lama; pousos, batidas, raspagem, árvores em sequência e props; ambiente da Serra e das quatro instalações; sons do plantão, das façanhas e da interface; barramentos, volumes de efeitos e ambiente e limitador; bancada de comparação do motor; ferramenta que gera a biblioteca.
- **Fora do pacote:** música, redesenho de interface e menus, clima e dia/noite, física, pontuação, câmera, arte e exportação.

**Estado:** experiência sonora geral **aprovada pelo responsável no playtest de 30/11**; ajustes de interface no WP-05.1. [Handoff](DEMO_STATUS.md#handoff-do-wp-05).

### WP-05.1 — Refinamento do áudio da interface · 30/11

Sons de interface mais graves, suaves e curtos; navegação sem repetição excessiva; sem som próprio no começo da sessão; revisão das fontes do Pixabay antes dos commits. Motor, turbo, condução, impactos, ambiente, façanhas e missões não mudam.

**Estado:** implementado e testado na Godot; **aguarda escuta e a decisão de licença**. [Handoff](DEMO_STATUS.md#handoff-do-wp-051).

### WP-06 — Redesign da interface e experiência do jogador · P0 · 30/11

Pedido do responsável após o playtest: a interface ainda parecia protótipo. Substitui a apresentação de todas as telas, sem tocar em física, dirigibilidade, mundo, van, câmera, partículas, áudio de condução, regras da missão ou pontuação.

- **Entregue:** identidade própria (cores da LG-01, Shrikhand e Barlow, faixa e losango); menu com foto da van na Serra e só Jogar, Controles, Áudio, Créditos e Sair; tela de preparo com três frases e a roda girando; velocímetro compacto; objetivo curto, losango de destino e ação contextual; fim das caixas centrais e dos sons de chegada; façanhas redesenhadas; resultados animados com as estatísticas reais da partida; pausa e telas secundárias; teste focal da interface.
- **Mudanças de comportamento:** o menu não oferece mais a exploração nem o protótipo (as cenas continuam no projeto); a pausa não tem mais "Sair"; o HUD some durante a pausa; reiniciar passa pela tela de preparo.
- **Fora do pacote:** minimapa, GPS, novas missões ou modos, medalhas, recordes, limpeza de legados, exportação e licenças de áudio.

**Estado:** **aprovado pelo responsável no playtest de 30/11** e commitado; a identidade visual passa a ser a oficial. [Handoff](DEMO_STATUS.md#handoff-do-wp-06).

### WP-06.1 — Abertura da partida, ruído da oficina e exibição · P0 · 30/11

Ajustes pedidos pelo responsável antes da reformulação das missões.

- **Entregue:** o ruído de cano batendo removido na origem; "Vai!" substituído por uma apresentação da van de 5,6 s (2,2 s nos reinícios), pulável; tela cheia por padrão; página Exibição no menu e na pausa (modo, monitor, resolução, V-Sync, limite de FPS), com gravação, validação e confirmação de 15 s; proporções além de 16:9 sem faixas pretas.
- **Mudanças de comportamento:** a van nasce já apoiada (sem o baque de pouso na largada); a tela se expande em outras proporções em vez de mostrar faixas.
- **Fora do pacote:** missões, presets gráficos, sombras, anti-aliasing, troca da frequência do monitor, condução, terreno, façanhas e demais sons.

**Estado:** implementado e testado na Godot e no executável Windows; **aguarda playtest e escuta**. [Handoff](DEMO_STATUS.md#handoff-do-wp-061).

### WP-07 — Gameplay da demo, puzzles veiculares e telemetria de playtest · P0 · 01/12

Pedido do responsável antes do playtest de 02/12: a missão era "dirigir até o marcador e segurar um botão". A van passa a ser a ferramenta que resolve os problemas, sem personagem a pé, e cada partida deixa dados locais para análise. Experiência principal de 5 a 10 minutos para quem nunca jogou, sem duração imposta.

- **Missão:** oficina (chamado curto) → repetidor (diagnóstico de passagem) → pátio industrial (uma caçamba trava a baia do módulo: engatar o cabo e puxar; coletar) → travessia livre com o módulo no teto → captação (instalar e pressurizar a linha com o motor da van) → relatório.
- **Decisões:**
  - Cabo arcade (mola amortecida, sem corda por segmentos), reutilizável por qualquer `tow_load`; E/X engata e solta.
  - A caçamba sai pela física do cabo ou do motor: um encosto impede empurrá-la para dentro; grades impedem pular a baia; uma barreira de pneus segura quem entra embalado.
  - O segundo desafio usa o acelerador (faixa verde, válvula que estoura), em vez de outro marcador com botão: é o mesmo comando da direção, com resposta no som, no volante da bomba, na coluna de pressão e na água. Nada de tela de minijogo.
  - Os três serviços e o `SessionController` continuam; o relatório ganha só o que as mecânicas produziram.
  - Telemetria isolada num nó observador, local, desligável, sem identificação ([TELEMETRIA.md](TELEMETRIA.md)).
- **Fora do pacote:** mapa maior, regiões, clima, dia e noite, personagem a pé, economia, upgrades, multijogador, GPS, redesenho da van ou da interface, limpeza de legados, painel de análise.

**Estado:** implementado e testado por automação na Godot; **aguarda playtest e aprovação**. [Handoff](DEMO_STATUS.md#handoff-do-wp-07).

### WP-08A — Diversão emergente, turbo aéreo e destruição · P0 · 01/12

Pedido do responsável, último pacote grande antes do candidato da demo: o caminho entre as missões precisa ser divertido por si só. "O objetivo não é realismo."

- **Turbo no ar:** continua e acende sem rodas no chão, empurra de verdade, gasta carga; não vence a gravidade, não passa da velocidade do turbo, não age logo após o R nem preso à bomba.
- **Rampas:** 4 a 6, artificiais e de terra, ao lado das estradas, ignoráveis e sem marcador; sem mexer no terreno nem no traçado.
- **Destrutíveis:** caixas que quebram, barris e cones físicos, reaproveitando cenas, sons e efeitos; leve em desempenho; restaurados a cada partida.
- **Integração:** pontos discretos (sequência e quebra no ar), cartões no resultado sem zeros, telemetria local (esquema 3).
- **Fora do pacote:** limpeza geral, exportação, mapa novo, barris explosivos, façanhas ou avisos novos durante a condução.

**Estado:** implementado e testado por automação na Godot; **aguarda playtest, escuta e aprovação**. [Handoff](DEMO_STATUS.md#handoff-do-wp-08a).

### WP-08B — Auditoria geral, limpeza e otimização · P0 · 01/12

Sem funcionalidades novas: consolidar o jogo aprovado para a distribuição da demo. Prioridade: estabilidade, compatibilidade, desempenho, organização, tamanho.

- **Escopo executado:** auditoria do repositório, das dependências da Godot, da exportação (presets, filtros, pacote de diagnóstico fora do Git), do desempenho em execução, do aviso `ObjectDB instances were leaked at exit`, da telemetria e da preparação para Linux; correções só comprovadamente seguras (categoria A).
- **Fora do pacote:** remoção de arquivos legados e de capturas históricas, alterações de física, shaders, terreno, carga, telemetria ou áudio, e a release oficial (categorias B e C: só recomendações).

**Estado:** auditoria concluída e correções seguras aplicadas; **aguarda a revisão das recomendações**. [Handoff](DEMO_STATUS.md#handoff-do-wp-08b).

### WP-09 — Release candidate `0.1.0-beta.1` para o playtest · P0 · 02/12

Funcionalidades congeladas. Presets Windows e Linux de release com o filtro validado no WP-08B, versão `0.1.0-beta.1` (projeto, executável, telemetria), pacotes portáveis e offline na pasta `Van4x4-Beta`, validação do executável Windows, 15 reinícios seguidos, telemetria na build, licenças. Processo reproduzível em `tools/release/build_release.ps1` e [EXPORTACAO.md](EXPORTACAO.md).

**Estado:** builds geradas e validadas até onde a automação alcança; **aguarda a validação humana** (PC principal, notebook Acer, Ubuntu e controle Xbox). [Handoff](DEMO_STATUS.md#handoff-do-wp-09).

## Reta final (pós-beta de 02/12/2026, apresentação em 09/12/2026)

Os pedidos vêm do beta test ([PLAYTEST_FEEDBACK.md](PLAYTEST_FEEDBACK.md)). Não haverá outro mapa para a apresentação final.

### WP-10 — Gameplay, controles e recompensas · P0 · 06/12

- Legenda permanente de controles no HUD, com troca automática teclado/controle (reaproveita `InputDevice`).
- Sistema de drift (detector próprio, parâmetros centralizados) integrado às façanhas, aos combos e à pontuação existentes.
- Efeitos sonoros das estrelas e dos níveis de intensidade; evolução audiovisual da pontuação do combo (4 níveis, de limpo a extremo).
- Drift nos resultados e na telemetria. Sem música, sem dicas, sem rampas novas, sem mudar a física.
- **Estado:** implementado e testado por automação em 06/12/2026; aguarda playtest humano. [Handoff](DEMO_STATUS.md#handoff-do-wp-10).
- **WP-10.1 — ajuste fino (06/12):** freio de mão passa a iniciar o drift sem matar o embalo (com acelerador); detector mais tolerante (saída 5°, lacuna 0,4 s); recompensa em **seis níveis graduais** (faíscas no 1, chamas leves no 2, mais chamas no 3, raios só do 4 em diante, extremo raro) e composta no topo central, com gritos e explosões cartunescas. Estado: implementado e testado por automação; aguarda playtest humano. [Handoff](DEMO_STATUS.md#handoff-do-wp-101).
- **WP-10.2 — polimento final (06/12):** recompensa sem estatísticas (número, multiplicador, estrelas e uma onomatopeia), centro a 11% da altura; chamas orgânicas e raios em três camadas com descarga radial; avisos `SHADOWED_VARIABLE_BASE_CLASS` e `INTEGER_DIVISION` corrigidos. Estado: implementado e testado por automação; aguarda playtest humano. [Handoff](DEMO_STATUS.md#handoff-do-wp-102).

### WP-11A — Terreno, lama e rampas naturais · P0 · 06/12

- Lama em toda a margem da represa, com largura variável, lida do próprio piso (a van, as partículas, os respingos e os sons usam o sistema de lama de sempre).
- Rampas naturais moldadas direto no terreno (sete morros, de lombada a rampa grande), em lugares escolhidos pela topografia e pelas rotas.
- Melhor aproveitamento da topografia existente. Sem mudar a física da van, o drift, a pontuação, o HUD, a câmera, as missões nem o tamanho do mapa.
- **Estado:** implementado e testado por automação em 06/12/2026; aguarda playtest humano. [Handoff](DEMO_STATUS.md#handoff-do-wp-11a).

### WP-11A.2 — Revisão do terreno e ramponas · P0 · 06/12

- Quatro ramponas nos locais marcados pelo responsável (duas de aço, duas de terra), ~5 vans de altura; elevações indevidas retiradas; lama mantida.
- **Estado:** implementado e testado por automação em 06/12/2026; aguarda playtest humano. [Handoff](DEMO_STATUS.md#handoff-do-wp-11a2).

### WP-11A.3 — Limpeza pontual do cenário · P0 · 06/12

- Três rampas antigas retiradas (`contorno`, `patio`, `represa`) e tanques do pátio e do repetidor corrigidos. Ramponas do 11A.2 aprovadas no playtest.
- **Estado:** implementado e testado por automação em 06/12/2026; aguarda conferência visual. [Handoff](DEMO_STATUS.md#handoff-do-wp-11a3).

### WP-11B — Complexo de drift da Serra · P0 · 07/12

- Redefinido pelo responsável: no lugar de "acrobacias e playground", um complexo de testes na faixa sul do mapa, com circuito de asfalto (~1,55 km), pátio de manobras, atalhos, duas entradas, cerca no limite e muitos objetos destrutíveis. A última rampa pequena (`oficina`) foi retirada; nenhuma rampa nova.
- **Estado:** aprovado no playtest de 07/12/2026. [Handoff](DEMO_STATUS.md#handoff-do-wp-11b).
- **WP-11B.1 — áudio no asfalto (07/12):** rolagem discreta e canto de pneu na derrapagem; implementado e testado por automação; aguarda escuta. [Handoff](DEMO_STATUS.md#handoff-do-wp-11b1).

### WP-11C — Super saltos · P1

Câmera lenta cinematográfica em saltos extraordinários, se houver tempo e viabilidade técnica.

### WP-12A — Expansão da Serra, Pântano e Carretinha · P0 · 07/12

- Redefinido pelo responsável. Setor novo de 600×600 m a oeste da Serra (x −1100 a −500, z −500 a 100) com o Pântano da Serra: lama em vários tons, poças marrons, árvores secas, trilhas e duas passagens de acesso. O mapa antigo não foi esticado nem regerado.
- Carretinha geradora própria (modelo procedural, 320 kg, quatro rodas, corpo rígido), atolada dentro do pântano e rebocada pelo mesmo guincho do pátio (E / X). Disponível na exploração livre (`serra_exploration.tscn`, F6).
- Ainda sem missão: a integração com a campanha é o próximo pacote.
- **Estado:** aprovado no playtest de 07/12/2026. [Handoff](DEMO_STATUS.md#handoff-do-wp-12a).
- **WP-12A.1 — engate traseiro (07/12):** engate sob o para-choque e cinta saindo dele; aprovado e commitado com o WP-12A (`1998aa9`). [Handoff](DEMO_STATUS.md#handoff-do-wp-12a1).

### Melhorias nas missões existentes · P0 (antes chamado de WP-12A)

Diagnóstico interativo do repetidor; painel de manutenção com sinalização luminosa; breve sequência mostrando o pátio, a caçamba e o módulo; melhores pontos de aprisionamento físico na área do guincho; câmera dedicada ao puzzle da captação, independente da orientação da van; feedback visual de funcionamento dos equipamentos reparados.

### WP-12B — Resgate do gerador e energia do repetidor · P0 · 07/12

- Redefinido pelo responsável. A campanha passa a ter quatro etapas numa sequência só: (1) tirar o gerador do atoleiro; (2) levá-lo ao repetidor e restabelecer a energia; (3) buscar o módulo no pátio; (4) instalá-lo na captação.
- Repetidor refeito como central de telecomunicações e monitoramento, com área de instalação do gerador, puzzle de conexão elétrica e sequência em câmeras reais mostrando a central ligando e a falha de água.
- As etapas 3 e 4 mantiveram a implementação anterior neste pacote.
- **Estado:** aprovado no playtest de 07/12/2026 e commitado (`60536e2`). [Handoff](DEMO_STATUS.md#handoff-do-wp-12b).

### WP-12C — Complexo industrial e carregamento do módulo · P0 · 07/12

- Redefinido pelo responsável. O pátio vira o Complexo Industrial da Serra (galpões, silos, tanques, chaminé, contêineres, pórticos), com muito espaço de manobra; a caçamba trava a entrada da área de carga e o módulo é posto no teto da van por uma ponte rolante, numa cena curta e pulável.
- Atualizado só o plano do pátio na sequência do repetidor. Captação sem mudanças (WP-12D).
- **Estado:** aprovado no playtest de 07/12/2026 e commitado (`f6d543f`). [Handoff](DEMO_STATUS.md#handoff-do-wp-12c).

### WP-12D — Captação e conclusão da campanha · P0 · 07/12

- Redefinido pelo responsável. Captação muito ampliada, com estação de manutenção; o módulo é instalado numa cena curta e pulável; a pressurização ganha câmera própria e medidor; e o plantão termina com a cinematográfica "A Serra volta a funcionar" antes do relatório.
- Atualizado só o plano da captação na sequência do repetidor. A mecânica da pressão não mudou.
- **Estado:** aprovado no playtest de 07/12/2026 e commitado (`9d21b21`). [Handoff](DEMO_STATUS.md#handoff-do-wp-12d).

### WP-12E — Trilha, resultados, créditos e dicas · P0 · 07/12

- Redefinido pelo responsável, com dez faixas fornecidas. Música no menu (Take the Lead), abertura com Texas Techno, rádio embaralhada de oito faixas que abaixa em quebra-cabeças e cenas, encerramento com saxofone; volume de música próprio (padrão 50%); natureza a 15%; aviso de faixa "LG FM"; relatório final redesenhado com créditos ao lado; dicas curtas de condução.
- **Estado:** músicas e playlist aprovadas no playtest de 07/12; o restante foi ajustado no WP-12E.1. [Handoff](DEMO_STATUS.md#handoff-do-wp-12e).

### WP-12E.1 — Polimento do menu, da rádio e do encerramento · P0 · 07/12

- Quatro correções do playtest: aproximação do menu sem saltos, notificação LG FM redesenhada, água e bombas recolhidas atrás do relatório e retirada do medidor de pressão duplicado.
- **Estado:** aprovado no playtest de 07/12. [Handoff](DEMO_STATUS.md#handoff-do-wp-12e1).

### WP-12E.2 — Apresentação final e créditos · P0 · 07/12

- Estatísticas reveladas aos poucos (12 a 18 s, com atalho para mostrar tudo) e créditos sem painel, soltos sobre o fundo.
- **Estado:** aprovado no playtest de 07/12. [Handoff](DEMO_STATUS.md#handoff-do-wp-12e2).

### WP-13 — Otimização e escalabilidade gráfica · P0

Profiling; sombras, vegetação, terreno, água e partículas; presets gráficos; carregamento; memória; custo da telemetria; telemetria desligada por padrão na versão final; benchmarks em hardware modesto.

- **WP-13.0 (auditoria) e WP-13.1 (Acer):** concluídos. Gargalo predominante: GPU. Cache de shaders fica ligado.
- **WP-13.2 (travadas e carga):** aprovado, commitado e medido no Acer. [Handoff](DEMO_STATUS.md#handoff-do-wp-132).
- **WP-13.3 (blocos de árvores, sombras, terreno leve e quatro níveis de qualidade):** aprovado no playtest, commitado e medido no Acer. [Handoff](DEMO_STATUS.md#handoff-do-wp-133).
- **WP-13.4 (avisos, telemetria desligada por padrão, testes e estabilidade):** implementado em 08/12; aguarda playtest. [Handoff](DEMO_STATUS.md#handoff-do-wp-134).
- **WP-13.4A (florestas nas bordas e horizonte):** cancelado definitivamente em 08/12 (responsável).
- **WP-13.5 (benchmarks):** substituído em 08/12 pela validação manual das builds finais.

### WP-14 — Release final · P0

Auditoria, pendências de licenciamento (Pixabay), regressão completa, documentação, exportação Windows e Linux, validação da versão final.

- **08/12:** candidata `1.0.0-rc.1` exportada para Windows e Linux (menu "VERSÃO 1.0"), para testes locais. Faltam o teste manual (Windows, Linux, Acer, controle) e as licenças antes de publicar. [Handoff](DEMO_STATUS.md#handoff-da-versão-100-rc1).

### WP-08 — Candidato da demo · P0 · complexidade M · depende de todos os anteriores

Era o WP-06 do plano original (as regras que citam "WP-06" para GDD/TDD se referem a este pacote).

Export final e testes em outras máquinas; rota padrão de profiling; opções mínimas (se houver tempo); créditos completos (Quaternius CC0, Barlow OFL, áudio); README e quadro de estado do GDD/TDD; regressão completa.

## Calendário original anterior ao redesign

WP-01 → WP-03 → WP-06 (WP-02 logo depois do WP-01: maior ganho por hora).

| Data | Alvo |
|---|---|
| 28/11 | WP-01 |
| 29/11 | WP-02, início do WP-03 |
| 30/11 | WP-03, WP-04 |
| 01/12 | WP-05 (se houver gravações), início do WP-06, congelar funcionalidades à noite |
| 02/12 | Só correções e apresentação |

## Pendências de decisão

- **Licença das fontes do Pixabay, ainda aberta:** o WP-05 foi commitado (`203bd28`) com o conteúdo do Pixabay; ver o [handoff do WP-06](DEMO_STATUS.md#handoff-do-wp-06).
- Sons novos para as missões (quando a dinâmica for refinada; o WP-06 removeu os de chegada); música (identidade a decidir).
- Origem do loop de marcha lenta (cópia do Pixabay × WAV CC0 do Freesound).
- Calibração de metas de tempo e medalhas (após WP-03).
- Plataformas exportadas além do Windows.
