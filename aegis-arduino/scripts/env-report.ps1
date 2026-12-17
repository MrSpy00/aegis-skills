# aegis-arduino: runtime environment report. Report-only; changes nothing.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File env-report.ps1 [-Json]
param([switch]$Json)

$ErrorActionPreference = 'SilentlyContinue'
function First-Command([string[]]$names) {
  foreach ($n in $names) { $c = Get-Command $n -ErrorAction SilentlyContinue; if ($c) { return $c.Source } }
  return $null
}
function Try-Exe([string]$exe, [string[]]$argv) {
  if (-not $exe) { return $null }
  try { (& $exe @argv 2>$null | Select-Object -First 1) } catch { $null }
}

$home_    = $env:USERPROFILE
$local_   = $env:LOCALAPPDATA
$arduino15 = Join-Path $local_ 'Arduino15'

$python  = First-Command @('python','python3','py')
$pio     = First-Command @('pio','platformio')
if (-not $pio) { $p = Join-Path $home_ '.platformio\penv\Scripts\pio.exe'; if (Test-Path $p) { $pio = $p } }
$esptool = First-Command @('esptool','esptool.py')
$cli     = $env:ARDUINO_CLI_PATH
$cliSource = if ($cli) { 'ARDUINO_CLI_PATH' } else { $null }
if (-not $cli) {
  $cli = First-Command @('arduino-cli')
  if ($cli) { $cliSource = 'PATH' }
}
if (-not $cli) {
  # A freshly added user/machine PATH entry is invisible to an already-running
  # agent process; read the persisted PATH too before falling back to bundles.
  foreach ($scope in @('User','Machine')) {
    $persisted = [Environment]::GetEnvironmentVariable('Path', $scope)
    if (-not $persisted) { continue }
    foreach ($d in ($persisted -split ';' | Where-Object { $_ })) {
      $cand = Join-Path $d 'arduino-cli.exe'
      if (Test-Path $cand) { $cli = $cand; $cliSource = "PATH ($scope, new shell)"; break }
    }
    if ($cli) { break }
  }
}
if (-not $cli) {
  $bundles = @(
    (Join-Path $local_ 'Programs\Arduino IDE\resources\app\lib\backend\resources\arduino-cli.exe'),
    (Join-Path $env:ProgramFiles 'Arduino IDE\resources\app\lib\backend\resources\arduino-cli.exe')
  )
  foreach ($b in $bundles) { if (Test-Path $b) { $cli = $b; $cliSource = 'Arduino IDE bundle'; break } }
  if (-not $cli) {
    # bounded: only the known bundle layout, never a recursive Program Files walk
    $roots = @()
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
      if ($base -and (Test-Path $base)) {
        $roots += Get-ChildItem $base -Directory -Filter 'Arduino*' -ErrorAction SilentlyContinue
      }
    }
    foreach ($root in $roots) {
      $b = Join-Path $root.FullName 'resources\app\lib\backend\resources\arduino-cli.exe'
      if (Test-Path $b) { $cli = $b; $cliSource = 'Arduino IDE bundle'; break }
    }
  }
}

$cores = @()
if (Test-Path (Join-Path $arduino15 'packages')) {
  foreach ($pkg in Get-ChildItem (Join-Path $arduino15 'packages') -Directory) {
    $hw = Join-Path $pkg.FullName 'hardware'
    if (-not (Test-Path $hw)) { continue }
    foreach ($arch in Get-ChildItem $hw -Directory) {
      foreach ($v in Get-ChildItem $arch.FullName -Directory) {
        $cores += [pscustomobject]@{ vendor=$pkg.Name; arch=$arch.Name; version=$v.Name }
      }
    }
  }
}

$platforms = @()
$pioHome = if ($env:PLATFORMIO_CORE_DIR) { Join-Path $env:PLATFORMIO_CORE_DIR 'platforms' }
           else { Join-Path $home_ '.platformio\platforms' }
if (-not (Test-Path $pioHome)) { $pioHome = Join-Path $home_ '.platformio\platforms' }
if (Test-Path $pioHome) {
  foreach ($d in Get-ChildItem $pioHome -Directory) { $platforms += $d.Name }
}

$ports = @()
$pnp = @()
try { $pnp = Get-CimInstance Win32_PnPEntity -Filter "Name LIKE '%(COM%'" -ErrorAction SilentlyContinue } catch { }
foreach ($name in [System.IO.Ports.SerialPort]::GetPortNames()) {
  $desc = $name
  $dev = $pnp | Where-Object { $_.Name -match [regex]::Escape("($name)") } | Select-Object -First 1
  if ($dev) { $desc = "$name  $($dev.Name)" }
  $ports += $desc
}

$report = [ordered]@{
  os         = [Environment]::OSVersion.VersionString
  powershell = $PSVersionTable.PSVersion.ToString()
  python     = if ($python) { "$python  $((Try-Exe $python @('--version')) -join '')" } else { $null }
  pyserial   = if ($python) { (Try-Exe $python @('-c','import serial;print(serial.__version__)')) } else { $null }
  platformio = if ($pio) { "$pio  $((Try-Exe $pio @('--version')) -join '')" } else { $null }
  esptool    = if ($esptool) { "$esptool  $((Try-Exe $esptool @('version')) -join '')" }
               elseif ($python) { (Try-Exe $python @('-m','esptool','version')) } else { $null }
  arduinoCli = if ($cli) { "$cli  [$cliSource]  $((Try-Exe $cli @('version')) -join '')" } else { $null }
  arduino15  = if (Test-Path $arduino15) { $arduino15 } else { $null }
  cores      = $cores
  pioPlatforms = $platforms
  ports      = $ports
}

if ($Json) {
  $report | ConvertTo-Json -Depth 5
} else {
  "OS            : $($report.os)"
  "PowerShell    : $($report.powershell)"
  "Python        : $($report.python)"
  "pyserial      : $($report.pyserial)"
  "PlatformIO    : $($report.platformio)"
  "esptool       : $($report.esptool)"
  "arduino-cli   : $(if ($report.arduinoCli) { $report.arduinoCli } else { '(not found - use the MCP doctor or PlatformIO)' })"
  "Arduino15     : $($report.arduino15)"
  ""
  "Cores installed:"
  if ($cores.Count) { $cores | ForEach-Object { "  {0}:{1} {2}" -f $_.vendor, $_.arch, $_.version } } else { "  (none)" }
  ""
  "PlatformIO platforms:"
  if ($platforms.Count) { $platforms | ForEach-Object { "  $_" } } else { "  (none)" }
  ""
  "Serial ports:"
  if ($ports.Count) { $ports | ForEach-Object { "  $_" } } else { "  (none visible)" }
}
exit 0
