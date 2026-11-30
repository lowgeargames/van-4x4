# Recursos artísticos da Serra da Represa (WP-03C)

Todos os recursos abaixo são **CC0 (domínio público)**, o que permite uso comercial e redistribuição no repositório sem atribuição obrigatória. Os créditos ficam registrados aqui por cortesia. As bibliotecas originais (pasta `Assets`, externa ao repositório) não foram alteradas: os arquivos foram copiados ou derivados por `tools/art/prepare_serra_art_assets.py`.

## Origem e licenças

| Origem | Autor | Licença | Uso | Destino |
|---|---|---|---|---|
| Poly Haven, texturas 1K (grama, solo florestal, terra batida, cascalho, lama, solo rochoso, encosta rochosa) | Poly Haven | CC0 (confirmado em polyhaven.com/license; as pastas locais não traziam arquivo de licença) | Camadas do terreno | `textures/*.jpg` |
| Quaternius Ultimate Nature / MegaKit, modelos adicionais | Quaternius | CC0 (`License_Standard.txt` já presente em `quaternius_nature/`) | Variedade de árvores, plantas, flores, cogumelos | `../quaternius_nature/` |
| Kenney City Kit (Industrial/Commercial) e Factory Kit | Kenney (kenney.nl) | CC0 (`License.txt` copiado junto) | Oficina | `workshop/city/`, `workshop/factory/` |

## Arquivos derivados (não são cópias fiéis)

- `textures/*.jpg`: as texturas Poly Haven foram reduzidas a 512 px, convertidas para "razão" (valor ÷ média, reescalado para média 0,5, intensidade 0,65 a 0,75) e salvas em JPG. O shader multiplica pela cor da paleta. Total: cerca de 724 KB.
- `workshop/*/Textures/colormap.png`: o colormap original dos kits Kenney foi **recolorido** (matiz roxo/azul trocado por creme, sálvia, oliva e ferrugem; laranja e amarelo de segurança e o vidro verde-azulado foram mantidos). Os GLB não foram alterados.
- `quaternius_nature/`: 17 modelos `.gltf/.bin` copiados sem alteração, mais `Mushrooms.png`. Lista no `ASSET_MANIFEST.md` da pasta.

Materiais Poly Haven usados (mapa difuso 1K): `grass_ground_1k`, `forest_floor_1k`, `dirt_aerial_03_1k`, `gravel_ground_01_1k`, `red_dirt_mud_01_1k`, `rock_ground_02_1k`, `rock_face_1k`. Só o mapa difuso foi usado; nenhum mapa de deslocamento.

## Seleção Kenney

- City: `building-s`, `building-i`, `building-p`, `detail-tank-large`, `detail-tank`, `shipping-container-a/b`, `water-tower` (8).
- Factory: `box-large/long/small/wide`, `machine`, `pipe-large-long/bend/valve`, `hopper-round`, `cone`, `warning-orange/traffic`, `structure-yellow-short/medium`, `indicator-special-lines/area` (16). Nem todos estão na cena atual; ficam disponíveis para ampliar a oficina.

## Instalações (WP-03D)

Dez modelos a mais, dos mesmos pacotes CC0, copiados sem alteração e usando o `colormap.png` já recolorido de cada pasta:

- City Kit Industrial 2.0: `building-k`, `building-m`, `chimney-medium`, `shipping-container-c`.
- Factory Kit 3.0: `machine-window`, `machine-connection-pipe`, `machine-fortified`, `screen-panel-wide`, `hopper-high-round`, `crane`.

Reaproveitados: `building-p`, `building-s`, `water-tower`, `detail-tank`, `detail-tank-large`, `shipping-container-a/b`, `machine`, `pipe-large-valve`, `structure-yellow-medium`, `warning-orange`, `box-large/long/small/wide`, `indicator-special-area/lines`, além dos barris e cones do próprio projeto (`physics_barrel.tscn`, `physics_cone.tscn`) e da fonte Barlow das placas.

Feito por código, sem arquivo externo: torre treliçada, antenas e parabólicas, tubulações, cercas, painéis solares, passarela, correia, pernas do silo, bases de concreto e placas.

`tools/art/build_serra_installations.gd` gera `scenes/world/{captacao,repetidor,patio_industrial}_serra.tscn` e as malhas fundidas em `installations/*.res` (por local: um grupo por kit, um das estruturas e os grupos `_menor`, sem sombra e visíveis até 220 m). O material é o `shaders/serra_installation.gdshader`, com a paleta de cada local. Edite as composições no gerador, não as cenas; ele confere distância às estradas, relevo, sobreposições, árvores do mundo e o acesso aos pontos de serviço, e sai com código 1 se algo falhar.

```powershell
godot --headless --path game --script "$PWD\tools\art\build_serra_installations.gd"
godot --headless --path game --import
```

## Seleção Quaternius adicionais

`CommonTree_2`, `CommonTree_4`, `Pine_2`, `Pine_4`, `Pine_5`, `Plant_1`, `Plant_1_Big`, `Plant_7`, `Flower_3_Group`, `Flower_4_Group`, `Clover_1`, `Clover_2`, `Grass_Common_Tall`, `Grass_Wispy_Short`, `Grass_Wispy_Tall`, `Mushroom_Common`, `Mushroom_Laetiporus`.

## Regerar

Na raiz do repositório, com a biblioteca externa disponível (só necessário se um recurso for trocado; os derivados já estão no repositório):

```powershell
# só para refazer os derivados (exige Python com Pillow e numpy)
python tools\art\prepare_serra_art_assets.py "<pasta_Assets>" .
# composição da oficina (só a Godot; caminho absoluto no --script)
godot --headless --path game --script "$PWD\tools\art\build_oficina_scene.gd"
godot --headless --path game --import
```

O gerador da oficina reescreve `game/scenes/world/oficina_serra.tscn` e confere distância às estradas, limites do pátio e sobreposições; sai com código 1 se algo falhar. Edite a lista `ITEMS` dele, não a cena. A importação gera os `.import` e `.uid`; commitá-los junto.

A placa do letreiro é criada pelo mesmo gerador (malha e material próprios). As composições das áreas abertas (`serra_dressing.gd`) e a linha de rochas e pinheiros da borda (`serra_limits.gd`) usam só os modelos Quaternius já listados.

Aparência em execução, sem alterar os arquivos importados: `shaders/serra_workshop.gdshader` repinta os colormaps Kenney na oficina; os cogumelos usam `serra_bark.gdshader`; o ruído do terreno, da serra distante e da água é gerado por `serra_art.gd`.
