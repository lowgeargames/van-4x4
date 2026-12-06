# Textos da distribuição (LEIA-ME externo, LEIA-ME de cada pacote e índice de licenças).
# Dot-sourced por build_release.ps1, que define $Ver antes.

$script:LeiaMeExterno = @"
VAN 4X4 - BETA $Ver
Playtest de 02/12/2026 - Low Gear Games (UFPel, Jogos Digitais)
======================================================================

O QUE TEM NESTA PASTA
  Van4x4-v$Ver-Windows-x64.zip     jogo para Windows (64 bits)
  Van4x4-v$Ver-Linux-x86_64.zip    jogo para Linux (64 bits)
  Van4x4-Windows-extraido\          o mesmo jogo para Windows, ja extraido
  SHA256SUMS.txt                   somas SHA-256 dos dois ZIPs
  telemetria-playtest\              pasta vazia: junte aqui os dados do playtest
  LEIA-ME.txt                      este arquivo

Nao precisa instalar nada, nem a Godot, nem ter internet. O jogo funciona offline.

----------------------------------------------------------------------
WINDOWS
  1. Abra Van4x4-Windows-extraido\Van4x4-v$Ver-Windows-x64\ (ou extraia o ZIP).
  2. De duplo clique em Van4x4.exe. Mantenha Van4x4.exe e Van4x4.pck na mesma pasta.
  3. Se o Windows avisar "O Windows protegeu o computador" (o programa nao e
     assinado): clique em "Mais informacoes" e depois em "Executar assim mesmo".
  Sem janela preta de console: e um aplicativo comum.

LINUX (x86_64)
  1. Copie o ZIP para a pasta pessoal (nao rode direto de pendrive FAT/exFAT,
     que nao guarda permissoes) e extraia:
        unzip Van4x4-v$Ver-Linux-x86_64.zip
        cd Van4x4-v$Ver-Linux-x86_64
  2. De permissao de execucao e abra:
        chmod +x Van4x4.x86_64
        ./Van4x4.x86_64
     Alternativa: bash iniciar.sh   (faz o chmod sozinho)
  Requisitos: Linux de 64 bits com glibc 2.28 ou mais nova (Ubuntu 20.04 em diante),
  sessao grafica (X11 ou Wayland) e driver OpenGL 3.3 (Mesa, NVIDIA ou AMD).
  Nao precisa instalar bibliotecas alem das que a sessao grafica ja tem.
  Atencao: a versao Linux nao foi testada em Linux por quem a gerou; a primeira
  abertura no Ubuntu e a validacao dela.

----------------------------------------------------------------------
CONTROLES BASICOS
                     Teclado           Controle Xbox
  Acelerar           W                 RT
  Frear / re         S                 LT
  Direcao            A e D             analogico esquerdo
  Turbo              Shift             A   (funciona tambem no ar)
  Freio de mao       Espaco            B
  Engatar cabo, instalar, ligar bomba   E        X
  Reposicionar a van R                 Y
  Pausa              Esc               Start
  Menus              setas e Enter     direcional e A (voltar: Esc / B)
A lista completa esta em Controles, no menu principal.

----------------------------------------------------------------------
CONFIGURACOES RECOMENDADAS PARA COMPUTADORES MODESTOS
Menu principal -> Exibicao (tambem na pausa). Mexa so no que precisar e teste:
  1. Padrao: Tela cheia, Resolucao do 3D nativa, V-Sync ligado, Limite de FPS 60.
  2. Se estiver pesado: Resolucao do 3D 1280 x 720 (a interface continua nitida).
  3. Se ainda estiver pesado: Modo Janela, Tamanho da janela 1280 x 720
     (cerca de 44% dos pixels de 1920 x 1080).
Ao mudar modo, monitor ou resolucao o jogo pede confirmacao e volta sozinho ao
anterior em 15 segundos (ou com Esc / B). Restaurar padroes desfaz tudo.
O desempenho em placas antigas (por exemplo GeForce MX150) nao foi medido.

----------------------------------------------------------------------
TELEMETRIA (REGISTRO LOCAL DE PLAYTEST)
O jogo grava, neste computador, o que acontece na partida (tempos, trajeto, turbo,
rampas, objetos quebrados, resgates, desempenho, sistema e placa de video em termos
genericos). Nao grava nome, e-mail, teclas fora do jogo nem tela, e NAO envia nada
pela internet. Vem ligada; para desligar: Exibicao -> Registro de playtest ->
Desligado (ou abrir com  Van4x4.exe -- --sem-telemetria ).

Onde ficam os arquivos:
  Windows  %APPDATA%\Godot\app_userdata\Van 4x4\telemetry
           (cole no Explorador; algo como C:\Users\<usuario>\AppData\Roaming\Godot\...)
  Linux    ~/.local/share/godot/app_userdata/Van 4x4/telemetry
           (ou `$XDG_DATA_HOME/godot/app_userdata/Van 4x4/telemetry se essa variavel existir)

Como coletar depois do playtest, em cada computador:
  Windows (PowerShell), trocando pc1 pelo nome do computador:
    Copy-Item -Recurse "`$env:APPDATA\Godot\app_userdata\Van 4x4\telemetry" "<pendrive>\telemetria-playtest\pc1"
  Linux:
    cp -r "`$HOME/.local/share/godot/app_userdata/Van 4x4/telemetry" /caminho/telemetria-playtest/ubuntu1
Cada partida e uma pasta em telemetry\sessions\ com session.json, events.jsonl,
samples.jsonl e performance.jsonl; sessions.csv resume uma linha por partida.
Para comecar um playtest do zero, feche o jogo e apague a pasta telemetry.
A versao do jogo aparece no campo "build" ($Ver).

----------------------------------------------------------------------
PROBLEMAS CONHECIDOS
  - A primeira carga da missao leva de 15 a 25 segundos (o jogo prepara os efeitos
    graficos antes de liberar a van); a roda da tela de carregamento pode parar
    por alguns segundos. E normal. Reiniciar a partida leva cerca de 12 s.
  - Reiniciar muitas vezes seguidas faz o jogo usar mais memoria aos poucos
    (cerca de 5 a 7 MB por reinicio). Depois de uns 15 reinicios, feche e abra.
  - Ao fechar o jogo num console, pode aparecer o aviso "ObjectDB instances were
    leaked at exit": e inofensivo (sons tocando no encerramento).
  - Nao validados fisicamente: controle Xbox, Linux e placas de video antigas.

Creditos e licencas: tela Creditos do jogo e pasta LICENCAS dentro de cada pacote.
"@

function Get-LeiaMePacote($plataforma) {
  if ($plataforma -eq "Windows") {
    return @"
VAN 4X4 - BETA $Ver (Windows x64)
======================================================================
Duplo clique em Van4x4.exe. Mantenha Van4x4.exe e Van4x4.pck juntos.
Nao precisa instalar nada nem ter internet.
Se aparecer "O Windows protegeu o computador": Mais informacoes -> Executar assim mesmo.

Controles: W/S acelera e freia, A/D direcao, Shift turbo (tambem no ar), Espaco freio
de mao, E cabo/bomba/instalar, R reposiciona, Esc pausa. Controle Xbox: RT/LT, analogico,
A turbo, B freio de mao, X interagir, Y reposicionar, Start pausa.

Telemetria local (sem internet), ligada por padrao:
  %APPDATA%\Godot\app_userdata\Van 4x4\telemetry
Desligar: Exibicao -> Registro de playtest -> Desligado.
Instrucoes completas, configuracoes para PCs modestos e problemas conhecidos: LEIA-ME.txt
da pasta Van4x4-Beta. Licencas e atribuicoes: pasta LICENCAS e tela Creditos do jogo.
"@
  }
  return @"
VAN 4X4 - BETA $Ver (Linux x86_64)
======================================================================
  chmod +x Van4x4.x86_64
  ./Van4x4.x86_64
ou:  bash iniciar.sh   (faz o chmod sozinho)
Mantenha Van4x4.x86_64 e Van4x4.pck juntos. Se extrair de um pendrive FAT/exFAT, copie
a pasta para a pasta pessoal antes (esses sistemas nao guardam permissoes).

Requisitos: Linux 64 bits, glibc 2.28+ (Ubuntu 20.04 em diante), X11 ou Wayland, driver
OpenGL 3.3 (Mesa/NVIDIA/AMD). Nao precisa instalar a Godot nem ter internet.

Controles: W/S acelera e freia, A/D direcao, Shift turbo (tambem no ar), Espaco freio
de mao, E cabo/bomba/instalar, R reposiciona, Esc pausa. Controle Xbox: RT/LT, analogico,
A turbo, B freio de mao, X interagir, Y reposicionar, Start pausa.

Telemetria local (sem internet), ligada por padrao:
  ~/.local/share/godot/app_userdata/Van 4x4/telemetry
Desligar: Exibicao -> Registro de playtest -> Desligado, ou ./Van4x4.x86_64 -- --sem-telemetria
Instrucoes completas e problemas conhecidos: LEIA-ME.txt da pasta Van4x4-Beta.
Licencas e atribuicoes: pasta LICENCAS e tela Creditos do jogo.
"@
}

$script:IniciarSh = "#!/bin/sh`n# Da permissao de execucao e abre o jogo, de qualquer pasta.`ncd `"`$(dirname `"`$0`")`" || exit 1`nchmod +x ./Van4x4.x86_64`nexec ./Van4x4.x86_64 `"`$@`"`n"

$script:LicencasIndice = @"
VAN 4X4 $Ver - LICENCAS E ATRIBUICOES DE TERCEIROS
======================================================================
Este indice resume o que esta documentado no projeto; os textos completos das licencas
estao nos arquivos desta pasta. Nao e parecer juridico.

Arquivos desta pasta
  audio-CREDITS.md                     fontes, autores e licencas do audio (e a pendencia do Pixabay)
  Quaternius-License_Standard.txt      modelos de natureza (Quaternius Stylized Nature MegaKit, CC0)
  Kenney-city-License.txt              City Kit Industrial (Kenney, CC0)
  Kenney-factory-License.txt           Factory Kit (Kenney, CC0)
  OFL-Barlow.txt                       fonte Barlow (SIL OFL 1.1)
  OFL-Shrikhand.txt                    fonte Shrikhand (SIL OFL 1.1)
  ART_ASSETS.md                        origem das texturas do terreno e dos modelos

Atribuicao obrigatoria (tambem na tela Creditos do jogo)
  "Swimming pool splash.wav" por mlteenie (https://freesound.org/s/656434/), CC BY 4.0
  (https://creativecommons.org/licenses/by/4.0/). Modificado: recortado, altura alterada,
  misturado a sons sinteticos.
  "Acceleration sounds of Ford V8 5 Liter engine" por noiseloop
  (https://freesound.org/people/noiseloop/sounds/455926/), CC BY 3.0
  (https://creativecommons.org/licenses/by/3.0/). Modificado: recortado, filtrado, em loop,
  mono; usado como materia-prima do motor do jogo. Os autores nao endossam o jogo.

Sem atribuicao obrigatoria (creditos por cortesia)
  Freesound CC0: lmbubec, FlaxGod, Kinoton, hargissssound, magnuswaker, Johnnyfarmer,
  Rickplayer, Mateusz_Chenc, el_boss, DeltaCode, boynet. Poly Haven (texturas, CC0),
  Quaternius (CC0), Kenney (CC0). Fontes Barlow e Shrikhand: SIL OFL 1.1.

Pendencia conhecida (NAO resolvida): audio derivado de sons do Pixabay
  O jogo usa sons de turbo (audio/turbo: activate_1, activate_2, roar) e do motor
  (audio/engine: v8_*_on / v8_*_off) feitos a partir de arquivos do Pixabay
  (Pixabay Content License) misturados a sintese propria. Os termos do Pixabay permitem
  usar e adaptar em um jogo, mas proibem distribuir o conteudo isolado; a questao esta
  registrada em audio-CREDITS.md e aguarda decisao do responsavel antes de qualquer
  distribuicao publica. Neste pacote os sons estao dentro do arquivo Van4x4.pck, em formato
  importado e ja misturado; os originais (MP3 do Pixabay) e o loop v8_idle_loop.wav nao
  fazem parte deste pacote.
"@
