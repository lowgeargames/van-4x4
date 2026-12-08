# Telemetria local de playtest

Registro do que acontece nas partidas do plantão, para analisar os playtests. Implementada no WP-07 (`game/scripts/telemetry/`). **Esquema: 4**, versão da compilação `0.2.0-dev.wp10` (campo `build`; a beta de 02/12/2026 foi `0.1.0-beta.1`, no esquema 3; antes dela, `demo-0.1-wp07.1` e `demo-0.1-wp08a`). Mudou um campo, aumente `SCHEMA` em `playtest_probe.gd` e atualize este documento. A versão da compilação fica em `BUILD`, no mesmo arquivo.

O esquema 1 (`demo-0.1-wp07`) interrompia o jogo ao fim da primeira façanha; as sessões dele ficam `incomplete`. No esquema 2, `stunts.rollovers` deu lugar a `roll_rotations`, `rollover_sequences` e `landings`, o evento `stunt` grava o pouso por nome e surgiu `data_issues`.

O esquema 3 (WP-08A) só **acrescenta**: nenhum campo do esquema 2 mudou de nome ou de sentido. Novos: o bloco `playground`, `driving.turbo_air_s` e `turbo_air_uses`, `air` em `turbo_start`, os eventos `ramp_near`, `ramp_jump`, `ramp_land`, `destroyed` e `prop_hit`, `after_ramp` e `after_object` nas recuperações e cinco colunas no fim do CSV. Para analisar as duas versões juntas, trate os campos novos como ausentes no esquema 2. Duas ressalvas na comparação: desde o WP-08A o turbo funciona no ar (`turbo_s` tende a subir e `turbo_uses` a cair), e `stunts.props_moved` não inclui caixas destruídas.

O esquema 4 (WP-10) acrescenta o **drift** e muda **um** sentido: `driving.drifts` e `driving.drift_s` passaram a vir do detector de drift do monitor de façanhas (o mesmo que pontua), e não mais de uma regra própria da sonda (deslizamento lateral acima de 3,5 m/s por 0,4 s). **Esses dois campos não são comparáveis entre o esquema 3 e o 4.** Novos: o bloco `drift`, `stunts.best_level`, os eventos `drift_end` e `combo_level`, os campos `drifts`, `drift_points` e `level` no evento `stunt` e sete colunas no fim do CSV (`drifts`, `drift_s`, `longest_drift_s`, `drift_m`, `drift_points`, `best_combo`, `best_combo_level`). Sessões do esquema 3 (a beta de 02/12) continuam válidas como estavam. O registro do drift grava só contagens, durações, distâncias, ângulo máximo e pontos, uma linha por drift: nada por quadro.

## A telemetria nunca atrapalha a partida

- Todo dado vindo de outro sistema é conferido (existe? é do tipo esperado? é finito?). O que vier errado é ignorado, contado em `data_issues` e anotado uma vez como evento `data_issue`. Os produtores de hoje não geram nenhum.
- Um erro dentro dos scripts de telemetria desliga o registro no ato (`status = "telemetry_error"`), em vez de se repetir a cada quadro.
- Sem conseguir criar a pasta, a partida roda sem registro. Três gravações falhas seguidas encerram o registro (`storage_error`).
- Rodando pelo editor, o depurador da Godot ainda pausa no primeiro erro de script, de qualquer origem; ao continuar, a telemetria já estará desligada. No executável exportado não há pausa.

## Privacidade

- Tudo fica no computador de quem joga. O jogo não usa rede para isso.
- Sem nome, e-mail, nome de usuário ou de máquina, número de série ou identificador do aparelho. Cada sessão tem um identificador aleatório próprio; não há identificador de pessoa ou de computador.
- Não há captura de teclado nem de tela. Acelerador, volante, turbo e freio vêm das ações do próprio jogo, só durante a partida.
- Hardware em termos genéricos: sistema, modelo do processador e da placa de vídeo, memória e API gráfica.
- Caminhos de pastas são apagados das mensagens de erro (`<caminho>`); só ficam os `res://`.
- A data e a hora de cada sessão são gravadas em UTC.

## Onde ficam os arquivos (Windows)

```
%APPDATA%\Godot\app_userdata\Van 4x4\telemetry\
```

No Linux, pela regra de pastas de dados da Godot (`$XDG_DATA_HOME` ou, sem ela, `~/.local/share`):

```
~/.local/share/godot/app_userdata/Van 4x4/telemetry/
```

O Windows foi **confirmado na build exportada**: com a pasta de dados redirecionada, o jogo criou `Godot\app_userdata\Van 4x4\telemetry` dentro dela, e o `settings.cfg`, os `logs` e o `shader_cache` ficam ao lado. O caminho do Linux vem da regra da engine e **não foi testado em Linux**. O nome da pasta (`Van 4x4`) vem de `config/name` em `game/project.godot`: mudá-lo muda o caminho.

Para abrir no Explorador, cole o caminho acima na barra de endereço. Para copiar para a área de trabalho, num PowerShell (troque `pc1` por um rótulo do computador):

```powershell
Copy-Item -Recurse "$env:APPDATA\Godot\app_userdata\Van 4x4\telemetry" "$env:USERPROFILE\Desktop\telemetry-pc1"
```

Para zerar antes de um playtest, feche o jogo e apague a pasta `telemetry`. Nada dela vai para o Git, e os pacotes distribuídos não levam nenhum arquivo de telemetria.

**Coleta no playtest da beta:** em cada computador, copie a pasta `telemetry` inteira para `telemetria-playtest\<rótulo>` (comandos no `LEIA-ME.txt` da distribuição). Na análise, as partidas humanas têm `source.release = true`, `source.editor = false`, `source.automated = false` e `build = "0.1.0-beta.1"`; sessões de desenvolvimento ou de testes automáticos não trazem essa combinação. Os testes de exportação deste pacote rodaram com a pasta de dados redirecionada (`APPDATA`), sem tocar nas sessões humanas.

## Ligar e desligar

- **Desligado por padrão** (desde o WP-13.4). Sem gravação, a sonda não faz nada: nenhuma pasta, arquivo ou coleta. As estatísticas da tela de resultados não dependem dela.
- **Exibição → Registro de playtest** (menu principal ou pausa) vale na hora; fica em `user://settings.cfg`, seção `[playtest]`, chave `record`. Desligado no meio de uma partida, ela é encerrada como `disabled` em até 2 s depois de despausar.
- Instalações antigas: quem nunca mexeu na opção não tem a chave e passa a **não** gravar; quem escolheu "Ligado" (`record=true`) continua gravando; `record=false` continua desligado. Nada é apagado, nem preferências nem sessões já gravadas.
- Para desenvolvimento e benchmarks, sem mexer nas preferências: `godot --path game -- --telemetry` (no executável, `Van4x4.exe -- --telemetry`). Vale só para aquela execução.
- `-- --sem-telemetria` desliga e vale sobre as duas formas acima.
- Execuções sem janela ou com `--script` (testes e ferramentas) não gravam.
- Partidas iniciadas pelo editor gravam, com `source.editor = true`: filtre na análise.

## Estrutura

```
telemetry/
  LEIAME.txt
  sessions.csv                       uma linha por sessão encerrada (um CSV de outro esquema
                                     vira sessions_anterior_<número>.csv)
  sessions/<AAAAMMDD-HHMMSS>_<id>/   uma pasta por partida
    session.json                     resumo
    events.jsonl                     acontecimentos, um JSON por linha
    samples.jsonl                    estado da van, 4 por segundo
    performance.jsonl                desempenho a cada 10 s e picos
```

Uma sessão é uma partida: começa ao abrir o plantão e termina ao reiniciar, voltar ao menu ou fechar o jogo. Reiniciar abre uma sessão nova (`restarted_from_previous = true`).

As linhas ficam na memória e vão para o disco a cada 2 s e ao pausar; `session.json` é regravado a cada 10 s. Se o jogo travar ou for morto, a sessão fica com `status = "incomplete"`, perde no máximo os últimos segundos e não entra no CSV; a sessão seguinte a cita em `previous_unfinished`.

## Relógios e coordenadas

- `t`: segundos desde a abertura da sessão, contando preparo, apresentação e pausas.
- `g`: segundos de partida (o relógio do jogo): parado no preparo, na apresentação, na pausa e no resultado.
- Posições `[x, y, z]` em metros no mundo: x cresce para o leste, z para o sul, y é a altura; o mapa vai de −500 a 500.
- Locais: oficina (−300, 312), repetidor (−112, −310), pátio (334, 93), captação (16, 103), represa (130, 8).

## `session.json`

| Campo | Conteúdo |
|---|---|
| `schema`, `build`, `session_id`, `start_utc`, `end_utc` | identificação |
| `status` | `completed` · `restarted` · `menu` (abandonada) · `quit` (janela fechada) · `disabled` · `telemetry_error` · `storage_error` · `incomplete`. Os dois de erro encerram só o registro (sem linha no CSV) |
| `after_results` | nas concluídas: `restarted`, `menu` ou `quit`; `null` se não houve registro |
| `restarted_from_previous` | veio de um reinício |
| `source` | `editor`, `automated`, `release` |
| `system` | `os`, `os_version`, `cpu`, `cpu_threads`, `ram_mb`, `gpu`, `gpu_vendor`, `graphics_api`, `renderer`, `driver`, `godot`, `gamepads` (controles conectados na abertura). Indisponível = vazio ou `null` |
| `display` | `mode`, `vsync`, `fps_limit` (0 sem limite, −1 igual ao monitor), `chosen_resolution`, `window`, `scale_3d`, `render_3d`, `screen`, `refresh_hz` |
| `loading` | `load_ms` (do clique em Jogar/Reiniciar até o preparo concluído; `null` se a cena abriu direto), `graphics_prep_ms`, `intro_s` |
| `time` | `effective_s` (partida), `wall_s` (sessão), `pauses`, `paused_s`, `unfocused` (vezes que a janela perdeu o foco) |
| `mission.stages.<id>` | `start_s`, `seconds`, `done` para `repetidor`, `patio`, `captacao`; `current_stage`, `stages_done` |
| `mission.zones.<id>` | `entries` e `seconds` dentro da área de serviço |
| `mission.interactions` | `started` (instalações iniciadas), `interrupted`, `interrupt_reasons`, `idle_presses` (interagir sem ação disponível) |
| `mission.tow` | `reach_entries` (vezes ao alcance de um olhal), `attaches`, `releases` por motivo, `attached_s`, `moved_m` (arrasto da caçamba preso), `yanks`, `jams`, `load_returns`, `first_clear_s` (segundos da etapa até abrir a baia), `attaches_to_clear` |
| `mission.pump` | `engages`, `releases` por motivo, `bursts`, `engaged_s`, `solved` |
| `mission.hints` | dicas mostradas: `olhal`, `folga`, `emperrada`, `presa` |
| `driving` | `distance_m`, `max_speed_kmh`, `average_moving_kmh`, `moving_s` (acima de 3,6 km/h), `stopped_s` (abaixo de 1,8 km/h), `reverse_s`, `turbo_s`, `turbo_uses`, `turbo_air_s` (turbo sem nenhuma roda apoiada), `turbo_air_uses` (acionamentos que começaram no ar), `handbrake_s`, `brake_s`, `brake_uses`, `drift_s`, `drifts`, `water_s`, `surface_s` (`dirt`, `grass`, `rock`, `mud`, `water`, `asphalt`, `air`), `resets` (R), `rescues` (limites do mapa), `auto_resets` (queda fora do mundo), `collisions`, `hardest_collision_kmh`, `stuck_episodes`, `overturned_episodes` |
| `exploration` | `region_s` (tempo por região: os locais, `represa`, `campo`), `route` (sequência de regiões com `g`), `max_distance_from_start_m` |
| `stunts` | `sequences`, `points`, `best_points`, `jumps`, `longest_jump_m`, `longest_air_s`, `rotations`, `best_combo`, `trees_broken`, `props_moved` por categoria (`crate`, `barrel`, `cone`) e os três abaixo |
| `stunts.best_level` | maior nível de intensidade que um combo alcançou (0 a 6, pelos limiares de `level_points` do monitor: 450, 900, 1600, 2600, 4000 e 6500 pontos; mudou no WP-10.1, que passou dos 4 níveis iniciais a 7 valores) |
| `drift` | `count` (drifts que passaram a valer), `time_s` (soma da duração), `longest_s`, `distance_m`, `points` (a parte dos drifts nos combos, já com o multiplicador, somada dos resultados), `best_points` (pontos-base do melhor drift isolado), `peak_angle_deg` (maior ângulo entre o nariz e o deslocamento), `milestones` (marcos de 3 s contínuos) e `in_combos` (combos que tiveram ao menos um drift) |
| `stunts.roll_rotations`, `pitch_rotations`, `spin_rotations` | voltas completas (as laterais são os "Capotamentos" do relatório) |
| `stunts.rollover_sequences` | sequências com ao menos uma volta lateral |
| `stunts.landings` | como cada sequência terminou: `soft`, `firm`, `brutal`, `rollover` (de lado ou de teto; são os "Pousos capotados" do relatório). A van pode terminar em `rollover` sem volta completa |
| `playground.destroyed` | caixas destruídas por categoria (hoje só `crate`); `destroyed_airborne`: quantas com a van no ar |
| `playground.hits` | objetos atingidos, uma vez cada, por categoria (`crate`, `barrel`, `cone`). Uma caixa quebrada sem contato anterior aparece só em `destroyed` |
| `playground.ramps.<id>` | `approaches` (entradas a menos de 28 m da beirada; rearma além de 45 m), `jumps` (subiu a rampa e decolou), `turbo_jumps`, `longest_air_s`, `longest_m` (da decolagem ao apoio), `bad_landings` (tocou o chão de lado ou de teto). `id`: `oficina`, `serra`, `descida`, `represa`, `patio`, `contorno` |
| `playground.recoveries_after_jump`, `recoveries_after_impact` | R, resgate ou reposicionamento até 6 s depois de um salto de rampa ou de bater num objeto |
| `data_issues` | campos recusados, como `"stunt.landing_type": 1` (vazio no uso normal) |
| `results` | o retrato do relatório do jogo (só em `completed`); inclui `crates_destroyed`, `best_destruction_chain`, `barrels_hit` e `prop_points` (pontos de objetos, com os bônus de sequência e de quebra no ar) |
| `performance` | `frames`, `seconds`, `fps`, `frame_ms_p50/p95/p99/max`, `spikes` |
| `errors` | `total`, `not_listed`, `items` (`kind`, `source`, `line`, `function`, `message`, `count`) |
| `previous_unfinished` | pastas de sessões anteriores sem encerramento |

### Como as situações são detectadas

- **Pancada:** perda de 4 m/s ou mais de velocidade horizontal num passo de física (no máximo uma a cada 0,6 s). `with`: `terrain`, `tree`, `structure`, `crate`, `barrel`, `cone`, `object`, `tow_load`, `map_limit` ou `unknown`, pelo contato daquele passo.
- **Freada:** acima de 11 km/h com freio de mão ou comando contrário ao movimento.
- **Drift (esquema 4):** o do monitor de façanhas (`drift_tracker.gd`): van nas rodas, para a frente, a mais de 25 km/h, com o nariz a 10° ou mais do deslocamento e 2 m/s de velocidade lateral, sustentado por 0,45 s e com intenção do jogador (esterço ou freio de mão). Os limites e a pontuação estão em `docs/DEMO_STATUS.md`. No esquema 3 era "deslizamento lateral acima de 3,5 m/s a mais de 22 km/h por 0,4 s", regra própria da sonda, já removida.
- **Presa:** acelerador ou ré com a van abaixo de 1,4 km/h por 3 s (não vale na bomba).
- **Tombada:** de lado ou de teto e quase parada por 2 s.
- **Objeto deslocado:** caixa, barril ou cone a mais de 0,6 m do lugar original.
- **Salto de rampa:** a van sobe a rampa a mais de 22 km/h e perde o apoio logo depois. Passar ao lado não conta.
- No segundo seguinte a um R, resgate ou teleporte, nada entra nas somas de condução.
- **Distância:** `driving.distance_m` soma só o deslocamento **horizontal** (x e z). O relatório do jogo (`results.distance`) soma o deslocamento em 3D, com a subida e a descida, e por isso é cerca de 3 a 4% maior em percursos de serra. Conferido em 20261201-170804: pelas amostras, 2416,7 m na horizontal e 2504,8 m em 3D, contra 2417,3 m e 2509,0 m registrados.

## `events.jsonl`

Toda linha tem `t`, `g`, `type`. Os eventos da missão e de condução trazem `pos`.

| `type` | Campos além dos comuns |
|---|---|
| `session_open` | `restarted_from_previous`, `unfinished_before` |
| `graphics_ready` | `prep_ms`, `load_ms` |
| `intro_start`, `run_start` (`intro_s`), `run_finish`, `results_shown` | fluxo da partida |
| `pause_open`, `pause_close` (`seconds`), `focus_lost`, `focus_back` | interrupções |
| `session_end` (`status`), `session_close` (`after_results`) | encerramento |
| `stage_start` (`stage`), `stage_done` (`stage`, `seconds`) | etapas |
| `zone_enter`, `zone_exit` (`zone`) | áreas de serviço |
| `interaction_start` (`stage`), `interaction_interrupted` (`stage`, `reason`), `interact_idle` | interagir |
| `module_collected`, `module_installed` (`since_stage_s`) | módulo |
| `tow_reach_enter`, `tow_reach_exit` | ao alcance de um olhal |
| `tow_attach` (`hitch`, `length_m`) | engate (`frente` ou `traseira`) |
| `tow_release` (`reason`, `seconds`, `moved_m`) | `jogador`, `reposicionada`, `capotada`, `rompeu`, `voltou`, `fim` |
| `tow_yank` (`force_n`), `tow_jam`, `load_returned` | trancos, emperramento, caçamba devolvida |
| `path_clear`, `path_blocked` (`since_stage_s`, `attaches`) | entrada da baia |
| `pump_engage` (`progress`), `pump_release` (`reason`: `jogador`, `reposicionada`, `pronto`), `pump_burst` (`count`, `progress`), `pump_done` (`seconds`, `bursts`) | pressurização |
| `hint` (`id`) | dica mostrada |
| `reset` (`up`, `speed_kmh`), `rescue`, `auto_reset` | reposicionamentos; com `after_ramp` ou `after_object` quando vêm logo depois de um salto ou de uma batida |
| `turbo_start` (`air`: começou no ar), `drift` (`speed_kmh`; começo do drift), `drift_end` (`duration_s`, `points` base, `distance_m`, `peak_angle_deg`, `avg_kmh`), `combo_level` (`level`: o combo cruzou um nível de 1 a 6), `collision` (`lost_kmh`, `before_kmh`, `with`), `stuck` (`surface`, `up`), `overturned` | condução |
| `region_enter` (`region`) | exploração |
| `stunt` (`points`, `feats`, `jumps`, `longest_jump_m`, `air_s`, `pitch`, `roll`, `spin`, `landing`: `soft`, `firm`, `brutal` ou `rollover`; `end_reason`: `controle`, `parada`, `sem ação`, `reset R` ou outro motivo do monitor; `stars`; `drifts`, `drift_points`, `level` no esquema 4) | façanhas |
| `tree_broken` (`speed_kmh`), `prop_moved` (`category`) | destruição |
| `destroyed` (`category`, `speed_kmh`, `air`), `prop_hit` (`category`, `speed_kmh`) | objetos: um por caixa quebrada e um por objeto atingido, na posição da van; estilhaços e o movimento dos barris não geram eventos |
| `ramp_near` (`id`, `speed_kmh`), `ramp_jump` (`id`, `speed_kmh`, `turbo`), `ramp_land` (`id`, `air_s`, `distance_m`, `upright`) | rampas |
| `data_issue` (`source`, `field`, `got`) | primeiro dado recusado de cada campo |
| `engine_error`, `engine_warning` | erros e avisos do motor (primeira ocorrência de cada) |

## `samples.jsonl`

Quatro linhas por segundo de partida (nunca em pausa, preparo ou apresentação).

| Campo | Conteúdo |
|---|---|
| `g`, `x`, `y`, `z` | instante e posição |
| `speed_kmh`, `heading_deg` | velocidade horizontal; rumo (0 norte, 90 leste) |
| `throttle` (−1 a 1), `steer` (−1 esquerda a 1 direita), `turbo`, `handbrake` | comandos do jogo |
| `surface`, `wheels`, `up` | piso, rodas apoiadas, 1 = de pé e −1 = de teto |
| `stage`, `target_m` | etapa e distância ao destino |
| `tow`, `pump` | cabo preso (0/1); pressão de 0 a 1,05 ou −1 sem a mangueira |
| `moved_by_game` | 1 na primeira amostra depois de R, resgate ou teleporte: não ligue os pontos ali |

## `performance.jsonl`

- `type = "window"` a cada 10 s de partida: `stage`, `frames`, `seconds`, `fps`, `frame_ms_p50/p95/p99/max`, `process_ms`, `physics_ms_max` (maior passo de física do último segundo, como o monitor da engine informa), `draw_calls`, `primitives`, `nodes`, `memory_mb`, `video_memory_mb`.
- `type = "spike"`: quadro acima de 50 ms e de 2,5 vezes a mediana recente (`frame_ms`, `stage`, `pos`).
- Só entram quadros da condução, com a janela em foco, sem pausa e a partir de 1 s depois de liberar ou despausar. Percentis por histograma de 0,5 ms. Com V-Sync ou limite de FPS, os números refletem o limite.
- Por isso `performance.seconds` fica abaixo de `time.effective_s`: a diferença é o tempo de partida com a janela sem foco (eventos `focus_lost` e `focus_back`) mais 1 s de acomodação depois de cada retorno. Na sessão 20261201-170804, a janela ficou sem foco do início da apresentação até 26 s de partida: 224,3 s efetivos, 197,3 s medidos.

## Exemplo de leitura em Python

```python
import json, pathlib

root = pathlib.Path("telemetry-pc1")
for folder in sorted((root / "sessions").iterdir()):
    summary = json.loads((folder / "session.json").read_text(encoding="utf-8"))
    if summary["source"]["editor"]:
        continue
    path = [json.loads(line) for line in (folder / "samples.jsonl").open(encoding="utf-8")]
    print(summary["status"], summary["time"]["effective_s"], len(path))
```

## O que não é registrado

Tempo de GPU, uso de CPU em porcentagem, temperatura e memória livre não são informados de forma confiável neste renderizador e ficam de fora. Cliques em menus e a navegação fora da partida não são registrados. Uma queda do processo não grava a causa: só deixa a sessão `incomplete` (o log da própria Godot, em `user://logs/`, fica fora da pasta de telemetria e pode conter caminhos do computador).
