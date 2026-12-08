# Créditos de áudio do Van 4x4

Três partes: as músicas (WP-12E), a biblioteca do WP-05 (efeitos, ambiente, turbo e o motor
atual) e, abaixo, o registro anterior do motor com gravações reais.

## Músicas (WP-12E, 07/12/2026)

Em `game/audio/music/`. Os MP3 foram fornecidos pelo responsável, copiados e **só renomeados**:
nenhum foi recortado, convertido ou processado. O volume de cada faixa é ajustado durante o jogo
(`music_director.gd`). As atribuições estão na página Créditos do menu e nos créditos finais.

| Arquivo | Título | Autor / fonte | Licença | Onde toca |
|---|---|---|---|---|
| `take_the_lead.mp3` | Take the Lead | Kevin MacLeod, incompetech.com | CC BY 4.0 | menu |
| `texas_techno.mp3` | Texas Techno | Jason Shaw, audionautix.com | CC BY 4.0 | abertura e rádio |
| `cool_rock.mp3` | Cool Rock | Kevin MacLeod, incompetech.com | CC BY 4.0 | rádio |
| `sax_rock_and_roll.mp3` | Sax, Rock, and Roll | Kevin MacLeod, incompetech.com | CC BY 4.0 | rádio |
| `dirt_road_traveler.mp3` | Dirt Road Traveler | Jason Shaw, audionautix.com | CC BY 4.0 | rádio |
| `skinny_leonard.mp3` | Skinny Leonard | Jason Shaw, audionautix.com | CC BY 4.0 | rádio |
| `heading_west.mp3` | Heading West | Jason Shaw, audionautix.com | CC BY 4.0 | rádio |
| `bustin_loose.mp3` | Bustin Loose W Lead | Jason Shaw, audionautix.com | CC BY 4.0 | rádio |
| `nickel_rock.mp3` | Nickel Rock | Jason Shaw, audionautix.com | CC BY 4.0 | rádio |
| `playful_saxophone_dance_beats.mp3` | Playful Saxophone Dance Beats | StockTune (gerada por IA) | domínio público, segundo a fonte | resultados e créditos |

Licença CC BY 4.0: <https://creativecommons.org/licenses/by/4.0/>. Ela permite redistribuir os
arquivos (inclusive no repositório público e no jogo), com crédito, link da licença e aviso de
alterações. Condições conferidas em 07/12/2026 nas páginas
<https://incompetech.com/music/royalty-free/faq.html> e
<https://audionautix.com/creative-commons-music> (leitura por agente, não é parecer jurídico).

StockTune: página da faixa
<https://stocktune.com/free-music/playful-saxophone-dance-beats-108328-78764>, termos
<https://stocktune.com/info/terms>. O site **recusou a leitura automatizada** das duas páginas. O
resumo dos termos obtido por busca na web diz que o conteúdo é de domínio público, pode ser usado,
compartilhado e adaptado (inclusive comercialmente), sem sugerir endosso, e é fornecido "como
está", sem garantia de que o site seja autor ou dono. Não é declarada como CC0. Nada encontrado
impede a distribuição; **conferir os termos no navegador antes da entrega** continua recomendado.

## Biblioteca do WP-05 (30/11/2026)

Gerada por `tools/audio/build_audio_library.gd` (síntese própria em `tools/audio/dsp.gd`) a partir
das fontes abaixo. As fontes **não estão no repositório**; só o resultado processado e misturado.
Origem confirmada pelo metadado de download do Windows e licença conferida nas páginas em
30/11/2026 por um agente de leitura (não é parecer jurídico).

| Fonte (arquivo baixado) | Autor | Origem | Licença | Onde entra |
|---|---|---|---|---|
| swimming-pool-splash.wav | mlteenie | freesound.org/s/656434 | **CC BY 4.0 (atribuição obrigatória)** | entrada na água |
| countryside-ambience-spring.wav | Kinoton | freesound.org/s/514550 | CC0 | ambiente do campo |
| spring-birds-2019-processed-loop.wav | hargissssound | freesound.org/s/471891 | CC0 | pássaros |
| car-crash-with-glass.wav | magnuswaker | freesound.org/s/592388 | CC0 | pouso brutal (passa-baixa, sem o brilho de vidro) |
| metal-hit-cartoon.aiff | Johnnyfarmer | freesound.org/s/209771 | CC0 | barril, lataria, pouso brutal |
| metal-impact.mp3 | Rickplayer | freesound.org/s/530486 | CC0 | instalações, lataria |
| rolling-metal-barrel.mp3 | Mateusz_Chenc | freesound.org/s/512215 | CC0 | barril rolando |
| tree-hit-skier-tree-impact-variation-3-of-3.wav | el_boss | freesound.org/s/751711 | CC0 | árvore |
| wooden-crate-break2.wav | DeltaCode | freesound.org/s/667652 | CC0 | árvore, caixa |
| wooden-crate-impact2.wav | DeltaCode | freesound.org/s/667654 | CC0 | galhos, pouso firme |
| bonus-points-success-reward-sfx-02.mp3 | boynet | freesound.org/s/881294 | CC0 (página marcada "GenAI") | fecho de façanha |
| coins-shower-rapid-coin-collection-04.mp3 | boynet | freesound.org/s/877910 | CC0 (página marcada "GenAI") | fecho grande |
| flamethrower-sound-effect-421402.mp3 | Alex_Jauk | pixabay.com/sound-effects/flamethrower-sound-effect-421402 | Pixabay Content License | turbo |
| nitro-activation-48077.mp3 | strexet (conta freesound_community) | pixabay.com/sound-effects/nitro-activation-48077 | Pixabay Content License (original provável CC0: freesound.org/s/404333) | turbo |
| rocket-loop-99748.mp3 | Mozfoo (conta freesound_community) | pixabay.com/sound-effects/rocket-loop-99748 | Pixabay Content License (original provável CC0: freesound.org/s/458377) | turbo |

### Sons de recompensa do WP-10 (06/12/2026): síntese própria, sem terceiros

`game/audio/stunt/{star_1,star_2,star_3,level_up_1,level_up_2,level_up_3,drift_end}.wav` foram gerados
pelo grupo `recompensas` de `tools/audio/build_audio_library.gd` (`dsp.gd`): sinos, pancadas e
estouros de ruído sintetizados, varreduras de passa-banda e um tom com saturação. **Não usam nenhuma
gravação externa**, não têm fonte a creditar nem licença de terceiros, e as sementes de ruído são
fixas (o arquivo gerado é sempre o mesmo). Onde entram: carimbos das três estrelas do resultado
(leve, cheio, grande), sinal de subida de nível do combo (1, 2 e 3) e fim de drift. O `star.wav` antigo
segue na tela de resultados da sessão.

### Pendência de licença: Pixabay (revisão de 30/11, WP-05.1)

Os termos do Pixabay permitem usar e adaptar (inclusive dentro de um jogo), mas proíbem distribuir
o conteúdo **isolado**; só filtrar ou recortar continua contando como isolado, e combinar ou editar
deixa de contar quando o conjunto vira obra nova. Misturar não resolve por si: um efeito derivado
publicado como arquivo num repositório público pode ser reaproveitado sozinho. Leitura das páginas,
sem parecer jurídico.

| Arquivo | Situação |
|---|---|
| `tools/audio/source_recordings/ford-mustang-engine-1985.mp3` (**já publicado**) | original do Pixabay sem alteração: incompatível |
| `game/audio/sfx/v8_idle_loop.wav` (**já publicado**) | só recorte, loop, filtro e nível: incompatível pelo mesmo critério |
| `game/audio/turbo/{activate_1,activate_2,roar}.wav` (novos) | mistura com nitro, foguete e lança-chamas: duvidoso |
| `game/audio/engine/v8_{700_on,700_off,1100_on,1100_off,1650_off,2400_off,3400_off,4600_off}.wav` (novos) | grãos do `v8_idle_loop` com síntese: duvidoso |

Originais CC0 no Freesound (correspondência inferida por autor, título e duração): Mustang
<https://freesound.org/s/119449/> (lmbubec), nitro <https://freesound.org/s/404333/> (strexet),
foguete <https://freesound.org/s/458377/> (Mozfoo). Para o lança-chamas (Alex_Jauk) não foi achada
versão CC0. **Nada foi substituído: aguarda decisão do responsável antes do commit.** Remover os
dois arquivos já publicados não os apaga do histórico do Git.

**Baixados e não usados:** `car-crash-elements-sideswipe-01.mp3` (PNMCarrieRailfan, CC BY-**NC**
4.0: restrição não comercial), `breaking-glass-25.mp3` (FunWithSound, CC BY 4.0: a van não mostra
vidro quebrando) e as variações 02 e 03 das moedas.

**Atribuição obrigatória (CC BY 4.0):** "Swimming pool splash.wav" por mlteenie
(<https://freesound.org/s/656434/>), licenciado sob CC BY 4.0
(<https://creativecommons.org/licenses/by/4.0/>). Modificado para o Van 4x4: recortado, com altura
alterada e misturado a sons sintetizados. Está na tela de Créditos do jogo.

**Motor atual:** síntese própria (`engine/v8_*.wav`) com grãos recortados de `sfx/v8_idle_loop.wav`
(Mustang 1985, lmbubec) e `sfx/v8_accel_loop.wav` (Ford V8 5.0, noiseloop, **CC BY 3.0**): as
atribuições abaixo continuam valendo.

## Motor anterior (gravações reais)

Procedência e licença das gravações usadas nos três WAVs do motor
(`game/audio/sfx/v8_*.wav`). Autor, título, link e licença foram conferidos
diretamente nas páginas do Freesound pelo responsável pelo projeto; este arquivo
os registra e não substitui uma revisão jurídica. Os originais estão preservados,
sem alteração, em `tools/audio/source_recordings/`.

## Resumo

| Gravação | Autor | Licença | Atribuição | Usada em |
|---|---|---|---|---|
| Ford Mustang Engine (1985).wav | lmbubec | CC0 | não exigida | `v8_idle_loop.wav` (marcha lenta aprovada) |
| Acceleration sounds of Ford V8 5 Liter engine | noiseloop | **CC BY 3.0** | **obrigatória** | `v8_accel_loop.wav` (reforço de aceleração) |
| Muscle Car Revving | FlaxGod | CC0 | não exigida | `v8_rev_blip.wav` (efeito curto) |

## Ford V8 5.0 (CC BY 3.0): atribuição obrigatória

Incluir nos créditos do jogo, em qualquer versão distribuída:

> "Acceleration sounds of Ford V8 5 Liter engine" por noiseloop
> (<https://freesound.org/people/noiseloop/sounds/455926/>), licenciado sob
> CC BY 3.0 (<https://creativecommons.org/licenses/by/3.0/>). Modificado para o
> Van 4x4: trecho de ~2 s recortado, altura normalizada, filtrado, equalizado,
> transformado em loop e convertido para mono 16 bits / 44,1 kHz; altura e
> volume também são alterados em tempo real pelo jogo.

English (for store pages and in-game credits):

> "Acceleration sounds of Ford V8 5 Liter engine" by noiseloop
> (<https://freesound.org/people/noiseloop/sounds/455926/>), licensed under
> CC BY 3.0 (<https://creativecommons.org/licenses/by/3.0/>). Modified for
> Van 4x4: a ~2 s excerpt was cut, pitch-normalized, filtered, equalized, looped
> and converted to mono 16-bit / 44.1 kHz; pitch and volume are also changed in
> real time by the game.

**Modificações feitas** (ver `tools/audio/build_engine_samples.py` e o README
de `game/audio/`):

- recorte de 4,55 a 6,60 s da gravação (a segunda subida de rotação);
- normalização de altura por reamostragem com taxa variável (−12% a +18%), para
  o tom ficar fixo em 33 Hz;
- filtro passa-alta de 12 Hz;
- equalização suave (no máximo ±3 dB) de aproximação ao timbre da marcha lenta;
- crossfade de 0,5 s para formar o loop e nivelamento de volume (RMS −14 dBFS,
  pico limitado a −3 dBFS);
- conversão para mono, 16 bits, 44,1 kHz;
- no jogo: pitch e volume controlados em tempo real pelo componente de áudio.

A licença CC BY 3.0 não pede aprovação do autor, mas não permite sugerir que ele
endossa o jogo.

## Ford Mustang 1985 (CC0)

- Título: **Ford Mustang Engine (1985).wav** · Autor: **lmbubec** · Licença: CC0
  (<https://creativecommons.org/publicdomain/zero/1.0/>).
- Original no Freesound: <https://freesound.org/people/lmbubec/sounds/119449/>.
- **Proveniência real do arquivo usado:** MP3 baixado da página do Pixabay
  <https://pixabay.com/sound-effects/technology-ford-mustang-engine-1985-78386/>
  (arquivo local `ford-mustang-engine-1985.mp3`, 24 kHz, estéreo com canais
  idênticos). Essa página identifica lmbubec como autor original e mostra a
  Licença de Conteúdo do Pixabay.
- Como a licença exibida no Freesound (CC0) e a exibida no Pixabay descrevem
  condições diferentes para a mesma gravação, vale registrar as duas. Se o
  projeto quiser usar só a base CC0, o caminho é baixar o WAV original do
  Freesound e regenerar `v8_idle_loop.wav`; não foi feito e nenhum WAV foi
  alterado por causa desta documentação.
- **Pendência (verificada no WP-02):** o repositório só tem o MP3 do Pixabay em
  `tools/audio/source_recordings/`; o WAV CC0 do Freesound não está disponível
  localmente e não foi baixado. Trocar exige o responsável baixá-lo, regenerar
  `v8_idle_loop.wav` com `tools/audio/build_engine_samples.py` e comparar de ouvido.
  Os créditos do jogo descrevem a cópia como obtida no Pixabay.
- Atribuição não exigida; sugestão de crédito por cortesia: "Ford Mustang Engine
  (1985).wav" por lmbubec (Freesound).
- Modificações em `v8_idle_loop.wav`: trecho de 2,80 a 9,73 s, crossfade de 1,0 s
  para o loop, filtro passa-alta de 12 Hz, nivelamento de volume, mono 16 bits /
  44,1 kHz.

## Muscle Car Revving, Mustang 1969 (CC0)

- Título: **Muscle Car Revving** · Autor: **FlaxGod** · Licença: CC0.
- <https://freesound.org/people/FlaxGod/sounds/653226/>
- Atribuição não exigida; sugestão de crédito por cortesia: "Muscle Car Revving"
  por FlaxGod (Freesound).
- Modificações em `v8_rev_blip.wav`: trecho de 0,00 a 1,90 s, fades, equalização
  de aproximação, filtro passa-alta de 12 Hz, nível normalizado, mono 16 bits /
  44,1 kHz.

## Arquivos antigos sem uso

Os arquivos sintetizados antigos (`engine_low_loop.wav`, `engine_high_loop.wav`,
`turbo_whistle_loop.wav`, `turbo_release.wav`) não vêm de gravação de terceiros
e não são usados.

## Candidatas anteriores ao WP-05 (nunca incluídas)

Superadas pela biblioteca do WP-05. Os dados abaixo vêm das páginas originais do Freesound,
consultadas em 2026-11-09, **sem ter ouvido as gravações**.
Registro máquina-legível em `tools/audio/sfx_sources.json`. Toda gravação só vira
definitiva depois da aprovação auditiva e deste registro com as modificações feitas.

### Candidatas com licença CC0 (sem atribuição obrigatória)

| Efeito | Título | Autor | URL | Licença | Duração | Arquivo derivado previsto |
|---|---|---|---|---|---|---|
| Árvore | A Tree Falling Down.wav | ecfike | <https://freesound.org/people/ecfike/sounds/139952/> | CC0 | 4,52 s | `sfx/gameplay/arvore/arvore_01.wav` |
| Madeira e folhas | Twigs Breaking | Elements-Library (nome na URL; a página mostra truncado) | <https://freesound.org/people/Elements-Library/sounds/683793/> | CC0 | 1,77 s | `sfx/gameplay/madeira_folhas/madeira_folhas_01.wav` |
| Caixa de madeira | Wood Crate Destory 1 | Bertsz | <https://freesound.org/people/Bertsz/sounds/500902/> | CC0 | 1,61 s | `sfx/gameplay/caixa/caixa_01.wav` |

Modificações previstas (a confirmar): recorte, remoção de silêncio e de componente
contínuo, mixagem para mono, fades curtos e normalização do pico para -3 dBFS.

### Encontradas, mas não usadas

- *heavy_crate_smash.wav*, Srehpog, <https://freesound.org/people/Srehpog/sounds/31625/>,
  **CC BY 3.0**: exigiria atribuição; só entraria com sua aprovação.
- *Big Conifer Tree Creaks And Groans…*, <https://freesound.org/people/Kinoton/sounds/494071/>:
  a página consultada não informa licença nem autor; **não usar** sem conferir.

### Sem candidata verificada

Barril metálico, cone plástico e pouso (suave, firme, brutal): nenhuma gravação
com licença conferida foi encontrada; as categorias seguem vazias. Se você
indicar links, eu verifico autor e licença antes de qualquer uso.

Toda gravação adicionada precisa de entrada aqui antes de ir para o jogo: autor,
título, link, licença, se exige atribuição e as modificações feitas.
