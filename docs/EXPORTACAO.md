# Exportação (Windows e Linux)

Medido com a Godot 4.7.2. O WP-08B (01/12/2026) levantou o filtro numa exportação de diagnóstico; o **WP-09 (02/12/2026)** o aplicou a `game/export_presets.cfg` e gerou a release `0.1.0-beta.1`; em **08/12/2026** o mesmo processo gerou a candidata `1.0.0-rc.1`.

## Release candidate 1.0.0-rc.1 (08/12/2026)

Mesmos presets, filtro e modelos da beta (abaixo). O que mudou:

- **Versão** em `config/version`, metadados do `.exe` (`1.0.0.1` / `1.0.0-rc.1`), `BUILD` da telemetria (esquema 4) e nomes dos ZIPs. O menu mostra "VERSÃO 1.0".
- **Telemetria desligada por padrão** (WP-13.4).
- **Saída** em `Área de Trabalho\Van4x4-Release-Candidate`: os dois pacotes em pasta e ZIP, `SHA256SUMS.txt` e `RELATORIO_EXPORTACAO.md` (este escrito à mão, com validação e hashes). A pasta da beta não é tocada.
- **Textos** em `tools/release/textos.ps1` (UTF-8, lido pelo script); a licença da Godot e os avisos de terceiros saem de `tools/release/godot_licencas.gd`.
- **Situação:** só para testes locais; pendências de licença (Pixabay, StockTune, textura gerada por IA) no `LICENCAS/LEIA-ME-LICENCAS.txt` de cada pacote.
- **`.pck`:** 84,6 MiB e 751 arquivos (as músicas respondem pela maior parte do crescimento).

Comando de geração: o mesmo da seção "Como gerar".

## Release 0.1.0-beta.1 (WP-09)

**Presets** (`game/export_presets.cfg`, ambos `all_resources` e com o filtro abaixo, exportação **release**, `.pck` ao lado do executável):

| Preset | Saída | Observações |
|---|---|---|
| `Windows Desktop` | `build/windows/Van4x4.exe` + `Van4x4.pck` | x86_64; aplicativo gráfico, sem janela de console; metadados do executável: produto "Van 4x4", empresa "Low Gear Games", versão de arquivo `0.1.0.1`, versão do produto `0.1.0-beta.1`; sem ícone próprio (ícone padrão da Godot) |
| `Linux x86_64` | `build/linux/Van4x4.x86_64` + `Van4x4.pck` | ELF x86-64; exige glibc 2.28+, X11 ou Wayland e OpenGL 3.3; usa as bibliotecas do sistema (`libGL`, `libX11`, `libasound`, `libpulse`, `libudev`...) |

**Versão `0.1.0-beta.1`** em: `config/version` (`game/project.godot`), metadados do `.exe`, `BUILD` (`playtest_probe.gd`, gravado em `session.json`, em `sessions.csv` e nos eventos de cada sessão), nomes dos ZIPs e documentação. O esquema da telemetria continua 3. O menu mostra só "Demo 0.1", como antes.

**Modelos de exportação:** `Godot_v4.7.2-stable_export_templates.tpz`, baixado de `github.com/godotengine/godot-builds/releases/download/4.7.2-stable/` (SHA-512 conferido com o `SHA512-SUMS.txt` oficial: `ca4d71c4…ccb84079`). Instalados em `%APPDATA%\Godot\export_templates\4.7.2.stable\` só `linux_release.x86_64`, `linux_debug.x86_64` e `version.txt` (`4.7.2.stable`); o `windows_release_x86_64.exe` que já estava instalado é idêntico ao do pacote oficial. Os modelos não fazem parte do repositório.

**Como gerar** (na raiz do repositório; copia os arquivos versionados para uma pasta temporária, importa, exporta os dois presets e empacota, sem tocar em `game/`):

```powershell
powershell -ExecutionPolicy Bypass -File tools\release\build_release.ps1 -Godot "C:\caminho\Godot_v4.7.2-stable_win64_console.exe"
```

Saída padrão em `Área de Trabalho\Van4x4-Beta`: `Van4x4-v0.1.0-beta.1-Windows-x64.zip`, `Van4x4-v0.1.0-beta.1-Linux-x86_64.zip`, `LEIA-ME.txt`, `SHA256SUMS.txt`, `telemetria-playtest\` (vazia) e `Van4x4-Windows-extraido\`. O script leva cerca de 25 s. O jogo em si (`.exe`, executável Linux) sai idêntico byte a byte entre execuções; o `.pck` traz o mesmo conjunto de 649 arquivos, mas alguns `.scn` importados variam de poucos bytes entre importações, então o hash do `.pck` e dos ZIPs muda a cada geração: confira sempre pelo `SHA256SUMS.txt` do conjunto que for distribuído.

**Cada ZIP** leva: executável, `Van4x4.pck`, `LEIA-ME.txt` e a pasta `LICENCAS/` (créditos de áudio, licenças de Quaternius, Kenney e das fontes, e um índice). Arquivos que não são recursos da Godot (`.txt`, `.md`) **não entram no `.pck`**, por isso as licenças vão ao lado. O ZIP do Linux grava as permissões Unix (executável 0755, marcado como feito em Unix no diretório central) e inclui `iniciar.sh`, que dá o `chmod` sozinho; se o ZIP for extraído em FAT/exFAT, copie a pasta para o disco do Linux antes. Não há telemetria, testes, ferramentas, benchmarks nem logs nos pacotes.

**Isolar os testes das sessões humanas:** no Windows, a pasta de dados vem de `%APPDATA%`; rodar o executável com `$env:APPDATA` apontando para uma pasta de testes cria `Godot\app_userdata\Van 4x4\` lá dentro e não toca em `%APPDATA%\Godot\app_userdata\Van 4x4\`.

## Estado do preset antes do WP-09 (WP-08B)

- Só existia **Windows Desktop**, com `export_filter="all_resources"` e `exclude_filter=""`: o pacote levava `tests/`, `tools/`, o laboratório de áudio, sons antigos e cenas legadas.
- Modelos de exportação 4.7.2 instalados: somente Windows.
- O "baker" de shaders não existe para o renderizador Compatibility ([documentação](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html)): `shader_baker/enabled` não ajuda e o primeiro desenho do mundo continua bloqueando a thread principal (veja `DEMO_STATUS.md`, handoff do WP-08B).

## Estratégia

Manter `all_resources` e acrescentar um `exclude_filter` com **arquivos exatos**. Exportar só "cenas e dependências" não é seguro: o jogo abre recursos por nome (`ArtLayer.raw_mesh` carrega `quaternius_nature/<modelo>.gltf` quando falta o `.res`; as camadas do terreno são `textures/<camada>.jpg`; `Kit.sound("pasta/%s.wav")`; `GameplaySfx` lista pastas), e foi isso que já derrubou o `main_menu.gd` numa build. Filtro por pasta também falhou no ensaio: `terrain_showcase/*.tres` retirava o `ground_surface.tres`, que o mundo usa.

## Filtro validado

Colar em **Filtro para excluir arquivos ou pastas** do preset (já inclui `tests/*`):

```
assets/environment/extreme_extension/access_trail.res, assets/environment/extreme_extension/background_open_west.res, assets/environment/extreme_extension/terrain_collision.res, assets/environment/extreme_extension/terrain_mesh.res, assets/environment/extreme_extension/water_mesh.res, assets/environment/terrain_showcase/background_mesh.res, assets/environment/terrain_showcase/route_curve.tres, assets/environment/terrain_showcase/terrain_collision.res, assets/environment/terrain_showcase/terrain_mesh.res, audio/demo/*, audio/engine_bench.gd, audio/engine_bench.tscn, audio/mission/complete.wav, audio/mission/confirm.wav, audio/mission/count.wav, audio/mission/interrupt.wav, audio/mission/load.wav, audio/mission/radio.wav, audio/mission/scan.wav, audio/mission/shift_end.wav, audio/sfx/engine_high_loop.wav, audio/sfx/engine_low_loop.wav, audio/sfx/turbo_release.wav, audio/sfx/turbo_whistle_loop.wav, audio/sfx/v8_accel_loop.wav, audio/sfx/v8_idle_loop.wav, audio/sfx/v8_rev_blip.wav, audio/van_engine_audio.gd, audio/van_engine_audio.tscn, scenes/driving_test.tscn, scenes/extreme_extension.tscn, scenes/game_session.tscn, scenes/main.tscn, scenes/mission_level.tscn, scenes/mission_nature_interactions.tscn, scenes/mission_route_nature.tscn, scenes/repair_antenna.tscn, scenes/repair_generator.tscn, scenes/repair_station.tscn, scenes/repair_water_pump.tscn, scenes/repair_water_pump_field.tscn, scenes/session_countdown.tscn, scenes/session_results.tscn, scenes/session_trial.tscn, scenes/terrain_showcase.tscn, scenes/valley_scenery.tscn, scenes/van_cinematic.tscn, scenes/world/world_base.tscn, scenes/world/world_nature.tscn, scenes/world/world_props.tscn, scripts/antenna_mission_ui.gd, scripts/luciano.gd, scripts/service_sequence.gd, scripts/session_results.gd, scripts/van_cinematic.gd, tools/build_extreme_extension.gd, tools/build_mission_nature.gd, tools/build_serra_world.gd, tools/build_terrain_showcase.gd, tools/serra_vegetation.gd, tests/*
```

Cada entrada é um arquivo, ou pasta só para `audio/demo`, `tests` e as demais com `*`. Se um arquivo novo passar a ser carregado por nome, ele não aparece numa busca textual: confira com o teste abaixo antes de ampliar a lista.

## Medidas (MiB)

| Preset | `.pck` | Arquivos no `.pck` | Executável | Zip |
|---|---|---|---|---|
| Atual (`all_resources`) | 29,5 | 801 | 104,2 | 62,0 |
| Com o filtro acima | 27,7 | 649 | 104,2 | 60,6 |

O executável é o modelo oficial da Godot e não encolhe sem um modelo próprio. Maiores itens do `.pck`: `serra_world.scn` (9,6), foto do menu `serra_van.webp` (3,0 importada, origem de 0,4), amostras de áudio (4,7) e texturas (8,7 no total).

## Como conferir um pacote sem abrir a build

Os executáveis exportados não aceitam `--script` nem cena por linha de comando. O binário do editor lê só o conteúdo de um `.pck` com `--main-pack`, o que prova que nenhum recurso necessário ficou de fora:

```powershell
godot --headless --main-pack caminho\Van4x4.pck --script res://tests/plantao_test.gd
```

Isso exige os testes dentro do `.pck`: exporte uma vez com o filtro **sem** o `tests/*` final. Resultado do filtro validado: `plantao` 100/0, `reboque` 38/0, `diversao` 43/0, `telemetria_integracao` 62/0, `telemetria` 50/0, `ui` 60/0, `intro` 33/0, `display` 47/0, `audio` 240/0, `stunt_sequence` 41/0, `driving_feel` 13/0, `serra_terrain` 0 falhas. O `smoke_test` falha em 9 verificações sobre `game_session`, `session_results` e `van_engine_audio`, que o filtro retira de propósito (fixtures de teste). A verificação final continua sendo abrir a build e jogar, em Windows e em Linux.

## Validação da release 0.1.0-beta.1 (WP-09, 02/12/2026)

Feita com o executável **Windows de release** (`Van4x4.exe` + `Van4x4.pck`) neste computador (RX 9070 XT, 2560 × 1440, 180 Hz, V-Sync padrão), com a pasta de dados redirecionada para uma pasta de testes. Entrada por teclado simulada (códigos de tecla) e telemetria/log como evidência.

| Verificado no executável | Resultado |
|---|---|
| Abrir o executável | Janela em 0,5 s; menu com fontes, foto, logo e opções corretos |
| Primeira execução | Tela cheia exclusiva (padrão), V-Sync ligado; `settings.cfg` só nasce quando há mudança; telemetria **ligada por padrão** |
| Jogar → carregamento → abertura → controle | Tela de preparo com a roda; `graphics_ready` 17,0 s depois do Enter e controle liberado em 15,5 a 26,4 s (varia com o cache do driver); reinício: 11,3 s |
| Condução | W acelera; Shift liga o turbo (118 km/h), com fogo; HUD, marcador e velocímetro legíveis; R reposiciona (evento `reset`); Esc abre a pausa, que fecha com Esc |
| 15 reinícios seguidos pela pausa, volta ao menu pelo "Menu principal", Jogar de novo e Sair | Tudo funcionou; o processo encerrou sozinho pelo botão Sair; 17 sessões gravadas (15 `restarted`, 2 `menu`), nenhum erro, `godot.log` sem linhas de erro |
| Janela fechada pelo X durante a partida | Sessão gravada como `quit`, arquivos completos |
| Telemetria | `session.json`, `events.jsonl`, `samples.jsonl`, `performance.jsonl` e `sessions.csv` válidos; `schema 3`, `build 0.1.0-beta.1`, `source.release = true`, `editor = false`, `automated = false`; sistema operacional, CPU e GPU em termos genéricos; `turbo_air_s` > 0 quando o turbo ligou no ar |
| Conteúdo do pacote | O mesmo `.pck`, com os testes dentro, passou nos testes lidos só do pacote (binário do editor com `--main-pack`): plantão 100/0 (missão, reboque, bomba, resultado e reinício), reboque 38/0, diversão 43/0 (turbo no ar, rampas, destruição, telemetria), telemetria 50/0 e 62/0, interface 60/0, abertura 33/0, exibição 47/0, façanhas 41/0, direção 13/0, terreno 0 falhas. Áudio: 225 verificações, 1 falha esperada (a biblioteca tem 103 sons em vez de 110 ou mais porque o filtro retirou 15 arquivos sem uso). `smoke_test`: 9 falhas esperadas (cenas de teste retiradas pelo filtro) |

**Reinícios (RAM do processo, MB, antes de cada reinício):** 539, 636, 639, 649, 636, 670, 676, 686, 695, 697, 702, 708, 716, 719, 722; no menu depois dos 15: 596. Tendência: crescimento lento e decrescente (cerca de 6,6 MB por reinício, 3,9 nos últimos sete), contra 12 GB de RAM de uma máquina modesta. Contadores da engine **estáveis** em todas as sessões (6337 nós, 172,8 MB de vídeo, 418 chamadas de desenho). Leitura: retenção do alocador/driver, não crescimento contínuo preocupante. Contingência no playtest: fechar e abrir o jogo depois de uns 15 reinícios seguidos.

**Desempenho no executável (telemetria, 17 sessões):** 180 FPS (limite do V-Sync a 180 Hz), quadro p50 6,0 ms, p95 e p99 6,5 ms, um pico de 88,8 ms no início da primeira sessão; passo de física máximo 0,04 a 0,63 ms; RAM 291 a 305 MB no menu e 540 a 726 MB em jogo. Sem V-Sync a engine passou de 600 FPS nas medições do WP-08B.

**Não testado no executável (depende de pessoa):** missão até o fim e tela de resultado reais, reboque e bomba reais, rampas e objetos destruídos reais (cobertos só pelos testes lidos do `.pck`); mudança de modo, resolução, monitor, V-Sync e FPS pela tela Exibição, persistência e reversão (cobertas por `display_test`, 47/0, e pelo código); registro de playtest desligado; controle Xbox; o notebook Acer; Linux inteiro. Uma tentativa de automatizar a tela Exibição foi interrompida porque o foco saiu do jogo e as teclas simuladas foram para outra janela do computador; nada dessa tentativa foi aproveitado.