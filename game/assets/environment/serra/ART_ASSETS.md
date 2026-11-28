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

## Seleção Quaternius adicionais

`CommonTree_2`, `CommonTree_4`, `Pine_2`, `Pine_4`, `Pine_5`, `Plant_1`, `Plant_1_Big`, `Plant_7`, `Flower_3_Group`, `Flower_4_Group`, `Clover_1`, `Clover_2`, `Grass_Common_Tall`, `Grass_Wispy_Short`, `Grass_Wispy_Tall`, `Mushroom_Common`, `Mushroom_Laetiporus`.

## Regerar

Na raiz do repositório, com a biblioteca externa disponível (só necessário se um recurso for trocado; os derivados já estão no repositório):

```powershell
python tools\art\prepare_serra_art_assets.py "<pasta_Assets>" .
python tools\art\build_oficina_scene.py .
```

O segundo comando reescreve `game/scenes/world/oficina_serra.tscn`. A Godot gera os `.import` e `.gd.uid` ao abrir o projeto; commitá-los junto.
