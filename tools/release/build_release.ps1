# Gera as distribuicoes do Van 4x4 (Windows x86_64 e Linux x86_64) a partir do que esta no repositorio.
# Nao altera o repositorio: copia os arquivos versionados de game/ para uma pasta temporaria, importa,
# exporta em Release os dois presets de export_presets.cfg e empacota. Precisa da Godot 4.7.2 e dos
# modelos de exportacao 4.7.2 (Windows e Linux) instalados. Uso, na raiz do repositorio:
#   powershell -ExecutionPolicy Bypass -File tools\release\build_release.ps1 -Godot "C:\caminho\Godot_v4.7.2-stable_win64_console.exe"
# Saida (padrao: Area de Trabalho\Van4x4-Release-Candidate): os dois pacotes (pasta e ZIP) e SHA256SUMS.txt.
# Nada disso entra no Git.
param(
  [Parameter(Mandatory = $true)][string]$Godot,
  [string]$Repo = "",
  [string]$Work = (Join-Path $env:TEMP "van4x4-release-rc"),
  [string]$Dest = (Join-Path ([Environment]::GetFolderPath("Desktop")) "Van4x4-Release-Candidate")
)
$ErrorActionPreference = "Stop"
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $Repo) { $Repo = Split-Path -Parent (Split-Path -Parent $Here) }
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$utf8bom = New-Object System.Text.UTF8Encoding($true)
$utf8 = New-Object System.Text.UTF8Encoding($false)

# --- versao: a mesma do projeto (config/version) ----------------------------------------------------
$Ver = ((Select-String -Path (Join-Path $Repo "game\project.godot") -Pattern '^config/version="(.+)"').Matches[0].Groups[1].Value)
if (-not $Ver) { throw "config/version ausente em game/project.godot" }
# Lido como UTF-8 explicitamente: o PowerShell 5.1 leria os acentos como ANSI.
. ([scriptblock]::Create([IO.File]::ReadAllText((Join-Path $Here "textos.ps1"), $utf8)))

# --- 1. copia limpa dos arquivos versionados, importacao e exportacao -------------------------------
$clean = Join-Path $Work "projeto"
$out = Join-Path $Work "saida"
foreach ($d in $clean, $out) { if (Test-Path $d) { Remove-Item -Recurse -Force $d } }
New-Item -ItemType Directory -Force $clean, "$out\windows", "$out\linux", "$out\godot" | Out-Null
Push-Location $Repo
try {
  foreach ($f in (git --no-optional-locks ls-files game)) {
    $target = Join-Path $clean $f.Substring(5)
    New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
    Copy-Item (Join-Path $Repo $f) $target
  }
} finally { Pop-Location }

# A Godot escreve avisos em stderr; quem decide se falhou e a conferencia dos arquivos gerados.
function Run-Godot($arguments, $log) {
  $previous = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  try { & $Godot @arguments 2>&1 | ForEach-Object { "$_" } | Set-Content -Encoding utf8 (Join-Path $Work $log) }
  finally { $ErrorActionPreference = $previous }
}
Run-Godot @("--headless", "--path", $clean, "--import") "import.log"
Run-Godot @("--headless", "--path", $clean, "--export-release", "Windows Desktop", "$out\windows\Van4x4.exe") "export_windows.log"
Run-Godot @("--headless", "--path", $clean, "--export-release", "Linux x86_64", "$out\linux\Van4x4.x86_64") "export_linux.log"
Run-Godot @("--headless", "--path", $clean, "--script", (Join-Path $Here "godot_licencas.gd"), "--", "$out\godot") "licencas.log"
foreach ($f in "windows\Van4x4.exe", "windows\Van4x4.pck", "linux\Van4x4.x86_64", "linux\Van4x4.pck", "godot\Godot-LICENSE.txt", "godot\Godot-TERCEIROS.txt") {
  if (-not (Test-Path (Join-Path $out $f))) { throw "nao foi gerado: $f (veja os logs em $Work)" }
}

# --- 2. pacotes -------------------------------------------------------------------------------------
function Stage($plat) {
  $name = if ($plat -eq "Windows") { "Van4x4-v$Ver-Windows-x64" } else { "Van4x4-v$Ver-Linux-x86_64" }
  $stage = Join-Path $Work "pacote\$name"
  if (Test-Path $stage) { Remove-Item -Recurse -Force $stage }
  New-Item -ItemType Directory -Force "$stage\LICENCAS" | Out-Null
  if ($plat -eq "Windows") { Copy-Item "$out\windows\Van4x4.exe", "$out\windows\Van4x4.pck" $stage }
  else {
    Copy-Item "$out\linux\Van4x4.x86_64", "$out\linux\Van4x4.pck" $stage
    [IO.File]::WriteAllText("$stage\iniciar.sh", $script:IniciarSh, $utf8)
  }
  [IO.File]::WriteAllText("$stage\LEIA-ME.txt", ((Get-LeiaMePacote $plat) -replace "`r?`n", "`r`n"), $utf8bom)
  # Arquivos que nao sao recursos da Godot nao entram no .pck: seguem ao lado do jogo.
  $L = "$stage\LICENCAS"
  Copy-Item "$out\godot\Godot-LICENSE.txt", "$out\godot\Godot-TERCEIROS.txt" $L
  Copy-Item "$Repo\game\audio\CREDITS.md" "$L\audio-CREDITS.md"
  Copy-Item "$Repo\game\assets\environment\quaternius_nature\License_Standard.txt" "$L\Quaternius-License_Standard.txt"
  Copy-Item "$Repo\game\assets\environment\serra\workshop\city\License.txt" "$L\Kenney-city-License.txt"
  Copy-Item "$Repo\game\assets\environment\serra\workshop\factory\License.txt" "$L\Kenney-factory-License.txt"
  Copy-Item "$Repo\game\assets\ui\fonts\OFL.txt" "$L\OFL-Barlow.txt"
  Copy-Item "$Repo\game\assets\ui\fonts\OFL-Shrikhand.txt" "$L\OFL-Shrikhand.txt"
  Copy-Item "$Repo\game\assets\environment\serra\ART_ASSETS.md" "$L\ART_ASSETS.md"
  [IO.File]::WriteAllText("$L\LEIA-ME-LICENCAS.txt", ($script:LicencasIndice -replace "`r?`n", "`r`n"), $utf8bom)
  return @{ Name = $name; Path = $stage }
}

# ZIP com barras normais. No pacote Linux o diretorio central marca "feito em Unix" e grava as
# permissoes (executavel 0755), que o unzip e os gerenciadores de arquivos do Ubuntu respeitam.
function Make-Zip($stage, $zipPath, $unix) {
  if (Test-Path $zipPath) { Remove-Item $zipPath }
  $fs = [IO.File]::Open($zipPath, [IO.FileMode]::Create)
  $zip = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
  $root = Split-Path $stage -Leaf
  foreach ($f in (Get-ChildItem $stage -Recurse -File | Sort-Object FullName)) {
    $rel = $f.FullName.Substring($stage.Length + 1).Replace("\", "/")
    $entry = $zip.CreateEntry("$root/$rel", [IO.Compression.CompressionLevel]::Optimal)
    if ($unix) {
      $mode = if ($f.Name -in @("Van4x4.x86_64", "iniciar.sh")) { 0x81ED } else { 0x81A4 }
      $entry.ExternalAttributes = [int]([uint32]$mode * 65536 -band 0x7FFFFFFF) -bor [int]::MinValue
    }
    $es = $entry.Open(); $in = [IO.File]::OpenRead($f.FullName); $in.CopyTo($es); $in.Dispose(); $es.Dispose()
  }
  $zip.Dispose(); $fs.Dispose()
  if ($unix) {
    $b = [IO.File]::ReadAllBytes($zipPath)
    $eocd = -1
    for ($i = $b.Length - 22; $i -ge 0; $i--) { if ($b[$i] -eq 0x50 -and $b[$i+1] -eq 0x4B -and $b[$i+2] -eq 5 -and $b[$i+3] -eq 6) { $eocd = $i; break } }
    $count = [BitConverter]::ToUInt16($b, $eocd + 10); $p = [BitConverter]::ToUInt32($b, $eocd + 16)
    for ($n = 0; $n -lt $count; $n++) {
      if (-not ($b[$p] -eq 0x50 -and $b[$p+1] -eq 0x4B -and $b[$p+2] -eq 1 -and $b[$p+3] -eq 2)) { throw "diretorio central invalido" }
      $b[$p + 5] = 3
      $p += 46 + [BitConverter]::ToUInt16($b, $p + 28) + [BitConverter]::ToUInt16($b, $p + 30) + [BitConverter]::ToUInt16($b, $p + 32)
    }
    [IO.File]::WriteAllBytes($zipPath, $b)
  }
}

New-Item -ItemType Directory -Force $Dest | Out-Null
$zips = @()
foreach ($plat in "Windows", "Linux") {
  $s = Stage $plat
  $zipPath = Join-Path $Dest ($s.Name + ".zip")
  Make-Zip $s.Path $zipPath ($plat -eq "Linux")
  $zips += $zipPath
  $folder = Join-Path $Dest $s.Name
  if (Test-Path $folder) { Remove-Item -Recurse -Force $folder }
  Copy-Item -Recurse $s.Path $folder
}
$lines = foreach ($z in $zips) { "{0}  {1}" -f (Get-FileHash $z -Algorithm SHA256).Hash.ToLower(), (Split-Path $z -Leaf) }
[IO.File]::WriteAllText((Join-Path $Dest "SHA256SUMS.txt"), (($lines -join "`n") + "`n"), $utf8)
Get-ChildItem $Dest -Recurse -File | Select-Object @{n = "Arquivo"; e = { $_.FullName.Substring($Dest.Length + 1) } }, Length
