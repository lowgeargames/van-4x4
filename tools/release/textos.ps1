# Textos da distribuição (LEIA-ME de cada pacote, script do Linux e índice de licenças).
# Carregado por build_release.ps1 (como UTF-8), que define $Ver antes.

$script:Controles = @"
CONTROLES
                           Teclado          Controle Xbox
  Acelerar                 W                RT
  Frear / ré               S                LT
  Direção                  A e D            analógico esquerdo
  Turbo (também no ar)     Shift            A
  Freio de mão             Espaço           B
  Cabo, bomba, instalar    E                X
  Reposicionar a van       R                Y
  Pausa                    Esc              Start
  Menus                    setas e Enter    direcional e A (voltar: Esc / B)
A lista completa está em Controles, no menu principal.
"@

$script:Graficos = @"
QUALIDADE GRÁFICA (Exibição, no menu principal e na pausa)
Quatro níveis; a jogabilidade é a mesma em todos e a interface continua nítida.
  Muito baixo   3D a 55%, sem sombras, detalhe mínimo, terreno simplificado
  Baixo         3D a 75%, sombras curtas, árvores sem sombra, terreno simplificado
  Médio         3D a 90%, sombras médias, terreno completo
  Alto          3D a 100%, sombras altas, terreno completo (padrão)
Em computador modesto, comece pelo Baixo. Se ainda estiver pesado, use o Muito baixo,
reduza a resolução do 3D ou limite os FPS. "Ajustes finos" muda cada item (o nível
passa a "Personalizado"). Ao mudar modo, monitor ou resolução o jogo pede confirmação
e volta sozinho ao anterior em 15 segundos.
"@

$script:Creditos = @"
DESENVOLVIMENTO
  Luciano Ludwig Heling - Game Design, Programação, Modelagem
  Low Gear Games
  Universidade Federal de Pelotas (UFPel) - Ciência da Computação / Jogos Digitais
  Desenvolvido com Godot Engine 4.7.2 e Jolt Physics
Os créditos de música, sons, modelos e fontes estão na tela Créditos do jogo e na
pasta LICENCAS.
"@

function Get-Telemetria($pasta, $comando) {
  return @"
TELEMETRIA (REGISTRO LOCAL DE PLAYTEST): DESLIGADA POR PADRÃO
Nada é gravado a menos que você ligue em Exibição -> Registro de playtest (ou abra com
  $comando -- --telemetry ). Quando ligada, grava só neste computador e não envia nada
pela internet. Se este computador já usou a beta e a opção ficou salva como ligada, a
sua escolha é mantida. Arquivos:
  $pasta
"@
}

$script:Comum = @"
PROBLEMAS CONHECIDOS
  - A primeira carga da missão leva cerca de 20 segundos ou mais, conforme o computador
    (o jogo prepara os efeitos gráficos antes de liberar a van). É normal.
  - A primeira troca entre o terreno completo e o simplificado pode engasgar por cerca
    de 1 segundo.
  - Depois de muitos reinícios seguidos o uso de memória cresce aos poucos; fechar e
    abrir o jogo resolve.

DISTRIBUIÇÃO
  Este pacote é uma versão candidata (release candidate) para TESTES LOCAIS. Ainda não
  está aprovado para compartilhamento ou publicação: há pendências de licença descritas
  na pasta LICENCAS, no arquivo LEIA-ME-LICENCAS.txt.
"@

function Get-LeiaMePacote($plataforma) {
  if ($plataforma -eq "Windows") {
    return @"
VAN 4X4 - VERSÃO 1.0 ($Ver) - Windows x64
======================================================================
COMO EXECUTAR
  1. Extraia o ZIP inteiro para uma pasta.
  2. Dê duplo clique em Van4x4.exe. Mantenha Van4x4.exe e Van4x4.pck juntos.
  3. Se aparecer "O Windows protegeu o computador" (o programa não é assinado):
     "Mais informações" -> "Executar assim mesmo".
Não precisa instalar nada, nem a Godot, nem ter internet.
Requisitos: Windows 10 ou 11 de 64 bits e placa de vídeo com OpenGL 3.3.

$script:Controles

$script:Graficos

$(Get-Telemetria '%APPDATA%\Godot\app_userdata\Van 4x4\telemetry' 'Van4x4.exe')

$script:Comum

$script:Creditos
"@
  }
  return @"
VAN 4X4 - VERSÃO 1.0 ($Ver) - Linux x86_64
======================================================================
COMO EXECUTAR
  1. Copie o ZIP para a sua pasta pessoal e extraia (não rode direto de pendrive
     FAT/exFAT ou de partição NTFS, que não guardam permissões):
        unzip Van4x4-v$Ver-Linux-x86_64.zip
        cd Van4x4-v$Ver-Linux-x86_64
  2. Dê permissão de execução e abra:
        chmod +x Van4x4.x86_64 iniciar.sh
        ./iniciar.sh
     Também funciona:  bash iniciar.sh   (faz o chmod do jogo sozinho)
Mantenha Van4x4.x86_64 e Van4x4.pck juntos. Não precisa de sudo, da Godot nem de internet.
Requisitos: Linux de 64 bits com glibc 2.28 ou mais nova (Ubuntu 20.04 em diante),
sessão gráfica (X11 ou Wayland) e driver OpenGL 3.3 (Mesa, NVIDIA ou AMD).
Esta versão Linux não foi executada em Linux por quem a gerou.

$script:Controles

$script:Graficos

$(Get-Telemetria '~/.local/share/godot/app_userdata/Van 4x4/telemetry' './Van4x4.x86_64')

$script:Comum

$script:Creditos
"@
}

$script:IniciarSh = "#!/bin/sh`n# Da permissao de execucao e abre o jogo, de qualquer pasta.`ncd `"`$(dirname `"`$0`")`" || exit 1`nchmod +x ./Van4x4.x86_64`nexec ./Van4x4.x86_64 `"`$@`"`n"

$script:LicencasIndice = @"
VAN 4X4 $Ver - LICENÇAS E ATRIBUIÇÕES DE TERCEIROS
======================================================================
Resumo do que está documentado no projeto. Não é parecer jurídico.

SITUAÇÃO: NÃO APROVADO PARA COMPARTILHAMENTO OU PUBLICAÇÃO. Somente testes locais,
até que as pendências do fim deste arquivo sejam resolvidas.

ARQUIVOS DESTA PASTA
  Godot-LICENSE.txt                    licença da Godot Engine (MIT)
  Godot-TERCEIROS.txt                  componentes de terceiros do motor (inclui Jolt)
  audio-CREDITS.md                     fontes, autores e licenças de músicas e sons
  Quaternius-License_Standard.txt      modelos de natureza (Stylized Nature MegaKit, CC0)
  Kenney-city-License.txt              City Kit Industrial (Kenney, CC0)
  Kenney-factory-License.txt           Factory Kit (Kenney, CC0)
  OFL-Barlow.txt                       fontes Barlow e Barlow Condensed (SIL OFL 1.1)
  OFL-Shrikhand.txt                    fonte Shrikhand (SIL OFL 1.1)
  ART_ASSETS.md                        texturas do terreno (Poly Haven, CC0) e modelos

ATRIBUIÇÃO OBRIGATÓRIA (também na tela Créditos do jogo)
  Músicas, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/), arquivos sem
  alteração, volume ajustado durante o jogo:
    "Take the Lead", "Cool Rock", "Sax, Rock, and Roll" - Kevin MacLeod (incompetech.com)
    "Texas Techno", "Dirt Road Traveler", "Skinny Leonard", "Heading West",
    "Bustin Loose W Lead", "Nickel Rock" - Jason Shaw (audionautix.com)
  "Swimming pool splash.wav" - mlteenie (https://freesound.org/s/656434/), CC BY 4.0.
    Modificado: recortado, altura alterada, misturado a sons sintetizados.
  "Acceleration sounds of Ford V8 5 Liter engine" - noiseloop
    (https://freesound.org/people/noiseloop/sounds/455926/), CC BY 3.0
    (https://creativecommons.org/licenses/by/3.0/). Modificado: recortado, filtrado,
    em loop, mono; matéria-prima do motor do jogo.
  Os autores não endossam o jogo.

SEM ATRIBUIÇÃO OBRIGATÓRIA (créditos por cortesia)
  Freesound CC0: lmbubec, FlaxGod, Kinoton, hargissssound, magnuswaker, Johnnyfarmer,
  Rickplayer, Mateusz_Chenc, el_boss, DeltaCode, boynet. Poly Haven, Quaternius e
  Kenney (CC0). Demais efeitos: síntese própria do projeto.

PENDÊNCIAS (NÃO RESOLVIDAS)
1. Áudio derivado de sons do Pixabay. Arquivos afetados neste pacote (dentro do .pck):
     audio/turbo/activate_1.wav, activate_2.wav, roar.wav
     audio/engine/v8_700_on.wav, v8_700_off.wav, v8_1100_on.wav, v8_1100_off.wav,
       v8_1650_off.wav, v8_2400_off.wav, v8_3400_off.wav, v8_4600_off.wav
   Fontes: Alex_Jauk (lança-chamas), strexet (nitro), Mozfoo (foguete) e a cópia do
   Pixabay do motor Mustang 1985 de lmbubec. O resumo da licença do Pixabay (consultado
   em 08/12/2026) proíbe distribuir o conteúdo isolado, sem trabalho criativo. Se estes
   arquivos derivados contam como obra nova é duvidoso.
2. audio/music/playful_saxophone_dance_beats.mp3 (StockTune, gerada por IA). A fonte a
   declararia de domínio público, mas os termos e a página da faixa não puderam ser
   lidos (o site recusa leitura automatizada). Conferir no navegador.
3. assets/environment/terrain_showcase/ground_detail.png: textura gerada por IA
   (imagegen). Os termos da ferramenta usada não estão registrados no projeto.

Nenhum áudio ou imagem foi substituído nesta versão.
"@
