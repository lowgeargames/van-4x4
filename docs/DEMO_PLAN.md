# DEMO_PLAN — Demo v0.1 do Van 4x4

Planejamento aprovado a partir da auditoria WP-00 (28/11/2026). Só o responsável altera o escopo. O andamento fica em `DEMO_STATUS.md`; as regras, em `AGENTS.md`.

**Meta:** demo jogável, estável e apresentável em **02/12/2026** (marco intermediário; entrega final em 09/12). Base oficial: `game/scenes/game_session.tscn`. Branch: `release/demo-v0.1`. Plataforma prioritária: Windows.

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

### WP-04 — Replay e game feel · P1 · complexidade M · depende de WP-03
Meta de tempo, medalhas e recorde (`ConfigFile`); FOV por velocidade e tremor leve em pouso brutal; contador de "guinchos"; frases do relatório. Opcional (P2, por decisão): ordem livre e retorno à base.
**Aceite:** recorde persiste; arquivo corrompido não quebra o jogo; medalha aparece no relatório.

### WP-05 — Efeitos essenciais · P1 · complexidade P/M · depende de gravações aprovadas pelo responsável
Ligar `audio/gameplay_sfx.gd` a árvore, pouso, reparo e UI; decidir o gancho de impactos repetidos (`prop_hit` dispara uma vez por prop). **Aceite:** sem rajadas nem sons duplicados; crédito registrado para cada som.

### WP-06 — Candidato da demo · P0 · complexidade M · depende de todos os anteriores
Export final e testes em outras máquinas; rota padrão de profiling; opções mínimas (se houver tempo); créditos completos (Quaternius CC0, Barlow OFL, áudio); README e quadro de estado do GDD/TDD; regressão completa.

## Caminho crítico e calendário

WP-01 → WP-03 → WP-06 (WP-02 logo depois do WP-01: maior ganho por hora).

| Data | Alvo |
|---|---|
| 28/11 | WP-01 |
| 29/11 | WP-02, início do WP-03 |
| 30/11 | WP-03, WP-04 |
| 01/12 | WP-05 (se houver gravações), início do WP-06, congelar funcionalidades à noite |
| 02/12 | Só correções e apresentação |

## Pendências de decisão

- Gravações dos efeitos (três candidatas CC0 registradas em `game/audio/CREDITS.md`) e gancho de impactos repetidos.
- Origem do loop de marcha lenta (cópia do Pixabay × WAV CC0 do Freesound).
- Calibração de metas de tempo e medalhas (após WP-03).
- Plataformas exportadas além do Windows.
