# Arte da interface (WP-06)

| Arquivo | Origem | Licença |
|---|---|---|
| `fonts/Shrikhand-Regular.ttf` | github.com/google/fonts/tree/main/ofl/shrikhand, sem alteração (baixado em 30/11/2026). © 2015 Jonny Pinhorn | SIL OFL 1.1 (`fonts/OFL-Shrikhand.txt`) |
| `fonts/Barlow-Medium.ttf`, `fonts/Barlow-SemiBold.ttf` | github.com/google/fonts/tree/main/ofl/barlow, sem alteração (baixado em 30/11/2026). © 2017 The Barlow Project Authors | SIL OFL 1.1 (`fonts/OFL.txt`) |
| `fonts/BarlowCondensed-Bold.ttf` | Anterior; ainda usada nas placas do mundo, no protótipo e no laboratório de áudio | SIL OFL 1.1 (`fonts/OFL.txt`) |
| `menu/serra_van.webp` | Foto do próprio jogo, por `tools/art/build_menu_backdrop.gd` | do projeto (usa os assets creditados no jogo) |
| `brand/low_gear_games.png` | Logo da Low Gear Games, recortado da arte do estúdio (fora do repositório) por `tools/art/build_brand_logo.gd` | do estúdio |

## Identidade

- **Cores** (`scripts/arcade_ui.gd`): creme, âmbar, vinho e grafite quente, tiradas da pintura da LG-01.
- **Fontes:** Shrikhand só em letreiros e números grandes; Barlow no restante.
- **Assinaturas:** a faixa inclinada da pintura (`scripts/ui/livery.gd`) e o losango arredondado
  (foco, progresso, destino e nota das façanhas).

Regenerar a foto do menu (precisa de janela; muda a luz só na foto) e o logo:

```text
godot --path game --audio-driver Dummy --script <repo>/tools/art/build_menu_backdrop.gd
godot --headless --path game --script <repo>/tools/art/build_brand_logo.gd -- <arte original>
```
