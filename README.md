# Van 4x4

Van 4x4 é um jogo 3D de direção off-road com física arcade, desenvolvido pela Low Gear Games para a disciplina de Jogos Digitais da Universidade Federal de Pelotas. O jogador dirige uma van de manutenção por uma serra, atende um chamado de plantão (reboque de uma caçamba e pressurização de uma linha de água) e se diverte no caminho: rampas, saltos com turbo, caixas e barris.

## Tecnologias

- Godot 4.7.2 e GDScript.
- Jolt Physics.
- Renderizador Compatibility (OpenGL).

## Como executar

1. Importe `game/project.godot` na Godot 4.7.2.
2. Pressione **F5**: a cena principal é o menu (`scenes/main_menu.tscn`). **Jogar** abre o plantão da Serra (`scenes/serra_plantao.tscn`).

As demais cenas em `game/scenes/` são protótipos e ensaios do desenvolvimento e não fazem parte da experiência atual.

## Testes

Os testes são scripts da Godot, sem frameworks, em `game/tests/`. Exemplo (na raiz do repositório):

```
godot --headless --path game --script res://tests/smoke_test.gd
```

Confira também o log por `ERROR`, `SCRIPT ERROR` e `WARNING`. Os testes não substituem o playtest humano. As regras do repositório e o estado atual estão em `AGENTS.md` e `docs/DEMO_STATUS.md`.

## Release

A versão atual é a `1.0.0-rc.1` (`config/version` em `game/project.godot`; o menu mostra "VERSÃO 1.0"), candidata à 1.0 e ainda não publicada. Os pacotes portáveis para Windows e Linux (sem a Godot, offline) saem de `tools/release/build_release.ps1`; presets, filtro de exportação e validação em [docs/EXPORTACAO.md](docs/EXPORTACAO.md). Executáveis e ZIPs não entram no Git.

## Documentação

- [Game Design Document (GDD)](docs/gdd/index.html)
- [Technical Design Document (TDD)](docs/tdd/index.html)
- [Telemetria local de playtest](docs/TELEMETRIA.md)

Os documentos GDD e TDD são páginas HTML e podem ser abertos no navegador.

## Créditos

Os modelos de natureza são uma seleção do **Stylized Nature MegaKit [Standard]**, de **Quaternius**, sob licença **CC0 1.0**. Consulte a [licença](game/assets/environment/quaternius_nature/License_Standard.txt) e os [recursos utilizados](game/assets/environment/quaternius_nature/README.md). Áudio, fontes e demais modelos: [game/audio/CREDITS.md](game/audio/CREDITS.md), `game/assets/ui/fonts/` e `game/assets/environment/serra/workshop/`.
