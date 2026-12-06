# Gera as distribuiÃƒÂ§ÃƒÂµes do Van 4x4 (Windows x86_64 e Linux x86_64) a partir do que estÃƒÂ¡ no repositÃƒÂ³rio.
# NÃƒÂ£o altera o repositÃƒÂ³rio nem a pasta game/: copia os arquivos versionados para uma pasta temporÃƒÂ¡ria,
# importa, exporta os dois presets de game/export_presets.cfg e empacota. Precisa da Godot 4.7.2 e dos
# modelos de exportaÃƒÂ§ÃƒÂ£o 4.7.2 (Windows e Linux) instalados. Uso, na raiz do repositÃƒÂ³rio:
#   powershell -ExecutionPolicy Bypass -File tools\release\build_release.ps1 -Godot "C:\caminho\Godot_v4.7.2-stable_win64_console.exe"
# SaÃƒÂ­da (padrÃƒÂ£o: ÃƒÂrea de Trabalho\Van4x4-Beta): dois ZIPs, LEIA-ME.txt, SHA256SUMS.txt, telemetria-playtest\
# e uma cÃƒÂ³pia extraÃƒÂ­da da versÃƒÂ£o Windows. Nada disso entra no Git (veja .gitignore).
param(
  [Parameter(Mandatory = $true)][string]$Godot,
  [string]$Repo = "",
  [string]$Work = (Join-Path $env:TEMP "van4x4-release"),
  [string]$Dest = (Join-Path ([Environment]::GetFolderPath("Desktop")) "Van4x4-Beta")
)
$ErrorActionPreference = "Stop"
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $Repo) { $Repo = Split-Path -Parent (Split-Path -Parent $Here) }
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

# --- versÃƒÂ£o: a mesma do projeto (config/version) -------------------------------------------------
$Ver = ((Select-String -Path (Join-Path $Repo "game\project.godot") -Pattern '^config/version="(.+)"').Matches[0].Groups[1].Value)
if (-not $Ver) { throw "config/version ausente em game/project.godot" }
. (Join-Path $Here "textos.ps1")
$utf8bom = New-Object System.Text.UTF8Encoding($true)
$utf8 = New-Object System.Text.UTF8Encoding($false)

# --- 1. cÃƒÂ³pia limpa dos arquivos versionados, importaÃƒÂ§ÃƒÂ£o e exportaÃƒÂ§ÃƒÂ£o ------------------------------
$clean = Join-Path $Work "projeto"
$out = Join-Path $Work "saida"
foreach ($d in $clean, $out) { if (Test-Path $d) { Remove-Item -Recurse -Force $d } }
New-Item -ItemType Directory -Force $clean, "$out\windows", "$out\linux" | Out-Null
Push-Location $Repo
try {
  foreach ($f in (git --no-optional-locks ls-files game)) {
    $target = Join-Path $clean $f.Substring(5)
    New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
    Copy-Item (Join-Path $Repo $f) $target
  }
} finally { Pop-Location }
& $Godot --headless --path $clean --import *> (Join-Path $Work "import.log")
& $Godot --headless --path $clean --export-release "Windows Desktop" "$out\windows\Van4x4.exe" *> (Join-Path $Work "export_windows.log")
& $Godot --headless --path $clean --export-release "Linux x86_64" "$out\linux\Van4x4.x86_64" *> (Join-Path $Work "export_linux.log")
foreach ($f in "$out\windows\Van4x4.exe", "$out\windows\Van4x4.pck", "$out\linux\Van4x4.x86_64", "$out\linux\Van4x4.pck") {
  if (-not (Test-Path $f)) { throw "exportaÃƒÂ§ÃƒÂ£o nÃƒÂ£o gerou $f (veja os logs em $Work)" }
}

# --- 2. pacotes ------------------------------------------------------------------------------------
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
  # Arquivos que nÃƒÂ£o sÃƒÂ£o recursos da Godot nÃƒÂ£o entram no .pck: seguem ao lado do jogo.
  $L = "$stage\LICENCAS"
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

# ZIP com barras normais. No pacote Linux o diretÃƒÂ³rio central marca "feito em Unix" e grava as
# permissÃƒÂµes (executÃƒÂ¡vel 0755), que o unzip e os gerenciadores de arquivos do Ubuntu respeitam.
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
      if (-not ($b[$p] -eq 0x50 -and $b[$p+1] -eq 0x4B -and $b[$p+2] -eq 1 -and $b[$p+3] -eq 2)) { throw "diretÃƒÂ³rio central invÃƒÂ¡lido" }
      $b[$p + 5] = 3
      $p += 46 + [BitConverter]::ToUInt16($b, $p + 28) + [BitConverter]::ToUInt16($b, $p + 30) + [BitConverter]::ToUInt16($b, $p + 32)
    }
    [IO.File]::WriteAllBytes($zipPath, $b)
  }
}

New-Item -ItemType Directory -Force $Dest, (Join-Path $Dest "telemetria-playtest") | Out-Null
foreach ($plat in "Windows", "Linux") {
  $s = Stage $plat
  Make-Zip $s.Path (Join-Path $Dest ($s.Name + ".zip")) ($plat -eq "Linux")
  if ($plat -eq "Windows") {
    $ext = Join-Path $Dest "Van4x4-Windows-extraido"
    if (Test-Path $ext) { Remove-Item -Recurse -Force $ext }
    New-Item -ItemType Directory $ext | Out-Null
    Copy-Item -Recurse $s.Path $ext
  }
}
[IO.File]::WriteAllText((Join-Path $Dest "LEIA-ME.txt"), ($script:LeiaMeExterno -replace "`r?`n", "`r`n"), $utf8bom)
$lines = foreach ($z in Get-ChildItem $Dest -Filter "Van4x4-v*.zip" | Sort-Object Name) { "{0}  {1}" -f (Get-FileHash $z.FullName -Algorithm SHA256).Hash.ToLower(), $z.Name }
[IO.File]::WriteAllText((Join-Path $Dest "SHA256SUMS.txt"), (($lines -join "`n") + "`n"), $utf8)
Get-ChildItem $Dest | Select-Object Name, @{n = "MiB"; e = { if ($_.PSIsContainer) { "" } else { [math]::Round($_.Length / 1MB, 2) } } }
