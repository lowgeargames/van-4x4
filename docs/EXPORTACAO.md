# Exportação da demo (Windows e Linux)

Resultado do WP-08B (01/12/2026), medido com a Godot 4.7.2 numa exportação de diagnóstico feita **fora do repositório**. Nada aqui altera `game/export_presets.cfg`: aplicar é decisão do pacote da build oficial.

## Estado do preset

- Só existe **Windows Desktop**, com `export_filter="all_resources"` e `exclude_filter=""`: o pacote leva `tests/`, `tools/`, o laboratório de áudio, sons antigos e cenas legadas.
- Modelos de exportação 4.7.2 instalados: somente Windows. Linux precisa dos modelos 4.7.2 (download grande; depende de autorização) e de um preset novo com o mesmo filtro.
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
