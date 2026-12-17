#!/usr/bin/env pwsh
<#
  aegis-gamedev / discover.ps1
  Read-only toolchain discovery for game development on this machine.

  Resolution order (no hardcoded install paths):
    1. environment variable
    2. Get-Command (PATH)
    3. vendor registry / Hub config
    4. bounded scan of candidate roots (env AEGIS_TOOL_ROOTS, -Roots, Program Files, per-drive top level)

  Usage:
    pwsh -NoProfile -File discover.ps1
    pwsh -NoProfile -File discover.ps1 -Json
    pwsh -NoProfile -File discover.ps1 -Json -Roots "D:\Tools;E:\Apps"
#>
[CmdletBinding()]
param(
  [switch]$Json,
  [string[]]$Roots = @()
)

$ErrorActionPreference = 'SilentlyContinue'

function Get-FirstPath {
  param([string[]]$Candidates)
  foreach ($c in $Candidates) {
    if ($c -and (Test-Path -LiteralPath $c)) { return $c }
  }
  return $null
}

function Get-CommandPath {
  param([string[]]$Names)
  foreach ($n in $Names) {
    $cmd = Get-Command $n -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source) { return $cmd.Source }
  }
  return $null
}

function Get-FileVersion {
  param([string]$Path)
  try { $v = (Get-Item -LiteralPath $Path).VersionInfo; if ($v -and $v.FileVersion) { return $v.FileVersion.Trim() } } catch {}
  return $null
}

function New-ToolResult {
  param([string]$Name, [string]$Path, [string]$Source)
  $version = $null
  if ($Path -and $Path -match '\.(exe|cmd|bat)$') { $version = Get-FileVersion $Path }
  [pscustomobject]@{
    tool    = $Name
    found   = [bool]$Path
    path    = $Path
    version = $version
    source  = if ($Path) { $Source } else { 'missing' }
  }
}

# ---------------------------------------------------------------- candidate roots
$candidateRoots = New-Object System.Collections.Generic.List[string]
foreach ($r in $Roots) { if ($r) { foreach ($part in ($r -split ';')) { if ($part) { $candidateRoots.Add($part.Trim()) } } } }
if ($env:AEGIS_TOOL_ROOTS) {
  foreach ($part in ($env:AEGIS_TOOL_ROOTS -split ';')) { if ($part) { $candidateRoots.Add($part.Trim()) } }
}
foreach ($r in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, "$env:LOCALAPPDATA\Programs", "$env:USERPROFILE")) {
  if ($r -and (Test-Path -LiteralPath $r)) { $candidateRoots.Add($r) }
}

# Per-drive top level (depth 0 only, cheap): finds UE_*, Blender*, Godot*, Aseprite*, Unity* on
# secondary drives without hardcoding a drive letter.
$driveEntries = @()
foreach ($d in (Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -match '^[A-Za-z]:\\$' })) {
  $top = Get-ChildItem -LiteralPath $d.Root -Directory -Depth 0 -ErrorAction SilentlyContinue
  if ($top) { $driveEntries += $top }
}

function Find-InRoots {
  param([string]$Pattern)
  foreach ($root in $candidateRoots) {
    $hit = Get-ChildItem -LiteralPath $root -Filter $Pattern -Directory -Depth 0 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($hit) { return $hit.FullName }
  }
  foreach ($dir in $driveEntries) {
    if ($dir.Name -like $Pattern) { return $dir.FullName }
  }
  # Second pass: containers such as <drive>:\Apps\UE_5.8 or <drive>:\Tools\Blender 5.2.
  # Depth 0 only inside each top-level folder, so the cost stays bounded.
  foreach ($dir in $driveEntries) {
    $hit = Get-ChildItem -LiteralPath $dir.FullName -Filter $Pattern -Directory -Depth 0 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($hit) { return $hit.FullName }
  }
  return $null
}

function Find-FileInTree {
  param([string]$Root, [string]$Filter, [int]$Depth = 3)
  if (-not $Root -or -not (Test-Path -LiteralPath $Root)) { return $null }
  $hit = Get-ChildItem -LiteralPath $Root -Filter $Filter -File -Depth $Depth -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($hit) { return $hit.FullName }
  return $null
}

# ---------------------------------------------------------------- Godot
$godot = Get-FirstPath @($env:GODOT_BIN)
$godotSource = 'env:GODOT_BIN'
if (-not $godot) { $godot = Get-CommandPath @('godot', 'godot4'); $godotSource = 'path' }
if (-not $godot) {
  $godotDir = Find-InRoots 'Godot*'
  $godot = Find-FileInTree $godotDir 'Godot_v*-stable_win64_console.exe' 1
  if (-not $godot) { $godot = Find-FileInTree $godotDir 'Godot_v*.exe' 1 }
  $godotSource = 'scan'
}
$godotProjects = Get-FirstPath @($env:GODOT_PROJECTS)
$godotTemplates = $null
if ($env:APPDATA) {
  $tpl = "$env:APPDATA\Godot\export_templates"
  if (Test-Path -LiteralPath $tpl) {
    $godotTemplates = (Get-ChildItem -LiteralPath $tpl -Directory | Select-Object -ExpandProperty Name) -join ', '
  }
}

# ---------------------------------------------------------------- Aseprite
$aseprite = Get-FirstPath @($env:ASEPRITE_BIN)
$asepriteSource = 'env:ASEPRITE_BIN'
if (-not $aseprite) { $aseprite = Get-CommandPath @('aseprite'); $asepriteSource = 'path' }
if (-not $aseprite) {
  $aseDir = Find-InRoots 'Aseprite*'
  $aseprite = Find-FileInTree $aseDir 'Aseprite.exe' 2
  $asepriteSource = 'scan'
}

# ---------------------------------------------------------------- Blender
$blender = Get-FirstPath @($env:BLENDER_BIN)
$blenderSource = 'env:BLENDER_BIN'
if (-not $blender) { $blender = Get-CommandPath @('blender'); $blenderSource = 'path' }
if (-not $blender) {
  foreach ($base in @('HKLM:\SOFTWARE\BlenderFoundation\Blender', 'HKCU:\SOFTWARE\BlenderFoundation\Blender')) {
    if (Test-Path $base) {
      $ver = Get-ChildItem $base -ErrorAction SilentlyContinue | Select-Object -Last 1
      if ($ver) {
        $install = (Get-ItemProperty -LiteralPath $ver.PSPath -ErrorAction SilentlyContinue).InstallPath
        if ($install) { $blender = (Join-Path $install 'blender.exe'); $blenderSource = 'registry'; break }
      }
    }
  }
}
if (-not $blender) {
  $blDir = Find-InRoots 'Blender*'
  $blender = Find-FileInTree $blDir 'blender.exe' 2
  $blenderSource = 'scan'
}

# ---------------------------------------------------------------- Unreal
$unrealRoot = Get-FirstPath @($env:UE_ROOT)
$unrealSource = 'env:UE_ROOT'
$unrealEditor = $null
if (-not $unrealRoot) {
  $reg = 'HKLM:\SOFTWARE\EpicGames\Unreal Engine'
  if (Test-Path $reg) {
    $ver = Get-ChildItem $reg -ErrorAction SilentlyContinue | Select-Object -Last 1
    if ($ver) {
      $dir = (Get-ItemProperty -LiteralPath $ver.PSPath -ErrorAction SilentlyContinue).InstalledDirectory
      if ($dir -and (Test-Path -LiteralPath $dir)) { $unrealRoot = $dir; $unrealSource = 'registry' }
    }
  }
}
if (-not $unrealRoot) {
  $ueDir = Find-InRoots 'UE_*'
  if (-not $ueDir) { $ueDir = Find-InRoots 'UnrealEngine*' }
  $candidate = Find-FileInTree $ueDir 'UnrealEditor.exe' 4
  if ($candidate) {
    $unrealRoot = Split-Path (Split-Path (Split-Path (Split-Path $candidate -Parent) -Parent) -Parent) -Parent
    $unrealSource = 'scan'
  }
}
if ($unrealRoot) {
  $unrealEditor = Get-FirstPath @(
    (Join-Path $unrealRoot 'Engine\Binaries\Win64\UnrealEditor.exe'),
    (Join-Path $unrealRoot 'Engine\Binaries\Win64\UnrealEditor-Cmd.exe')
  )
}

# ---------------------------------------------------------------- Unity
$unityHub = $null
foreach ($c in @("$env:ProgramFiles\Unity Hub\Unity Hub.exe", "$env:LOCALAPPDATA\Programs\Unity Hub\Unity Hub.exe", "$env:ProgramFiles\Unity\Hub\Unity Hub.exe")) {
  if (Test-Path -LiteralPath $c) { $unityHub = $c; break }
}
if (-not $unityHub) { $unityHub = Get-CommandPath @('Unity Hub', 'unity-hub') }

$unityEditors = @()
$hubEditorsJson = "$env:APPDATA\UnityHub\editors-v2.json"
if (Test-Path -LiteralPath $hubEditorsJson) {
  try {
    $parsed = Get-Content -LiteralPath $hubEditorsJson -Raw | ConvertFrom-Json
    foreach ($e in $parsed) { if ($e.location) { $unityEditors += $e.location } }
  } catch {}
}
if (-not $unityEditors) {
  $editorRoots = @("$env:ProgramFiles\Unity\Hub\Editor", "$env:LOCALAPPDATA\Unity\Hub\Editor")
  $secondary = "$env:APPDATA\UnityHub\secondaryInstallPath.json"
  if (Test-Path -LiteralPath $secondary) {
    try {
      $sp = (Get-Content -LiteralPath $secondary -Raw | ConvertFrom-Json).directoryPath
      if ($sp) { $editorRoots += $sp }
    } catch {}
  }
  foreach ($root in $editorRoots) {
    if (Test-Path -LiteralPath $root) {
      foreach ($v in (Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue)) {
        $exe = Join-Path $v.FullName 'Editor\Unity.exe'
        if (Test-Path -LiteralPath $exe) { $unityEditors += $exe }
      }
    }
  }
}
$unityEditor = $unityEditors | Select-Object -Last 1
$unityProjects = $null
$projJson = "$env:APPDATA\UnityHub\projectDir.json"
if (Test-Path -LiteralPath $projJson) {
  try { $unityProjects = (Get-Content -LiteralPath $projJson -Raw | ConvertFrom-Json).directoryPath } catch {}
}

# ---------------------------------------------------------------- generic tools
$node       = Get-CommandPath @('node')
$npx        = Get-CommandPath @('npx')
$python     = Get-CommandPath @('python', 'python3')
$ffmpeg     = Get-CommandPath @('ffmpeg')
$ffprobe    = Get-CommandPath @('ffprobe')
$git        = Get-CommandPath @('git')
$pwshExe    = Get-CommandPath @('pwsh')
$whisper    = Get-FirstPath @($env:WHISPER_BIN)
if (-not $whisper) {
  $wDir = Find-InRoots 'whisper*'
  $whisper = Find-FileInTree $wDir 'whisper-cli.exe' 3
}
$piper      = Get-FirstPath @($env:PIPER_BIN)
if (-not $piper) {
  $pDir = Find-InRoots 'piper*'
  $piper = Find-FileInTree $pDir 'piper.exe' 3
}
$hyperframes = Get-FirstPath @($env:HYPERFRAMES_DIR)
if (-not $hyperframes) { $hyperframes = Find-InRoots 'hyperframes' }
$openmotion  = Get-FirstPath @($env:MOTION_DATA_DIR)
if (-not $openmotion) { $openmotion = Find-InRoots 'openmotion' }
$comfy       = Find-InRoots 'comfy-3d-pipeline'

# ---------------------------------------------------------------- MCP config presence
$hostConfigs = [ordered]@{
  opencode     = "$env:XDG_CONFIG_HOME\opencode\opencode.json"
  commandcode  = "$env:USERPROFILE\.commandcode\mcp.json"
  codex        = "$env:USERPROFILE\.codex\config.toml"
  claude       = "$env:USERPROFILE\.claude.json"
  cursor       = "$env:USERPROFILE\.cursor\mcp.json"
  gemini       = "$env:USERPROFILE\.gemini\settings.json"
  antigravity  = "$env:USERPROFILE\.gemini\config\mcp_config.json"
  antigravityIde = "$env:USERPROFILE\.gemini\antigravity-ide\mcp_config.json"
  hermes       = "$env:LOCALAPPDATA\hermes\config.yaml"
  cline        = "$env:USERPROFILE\.cline\data\settings\cline_mcp_settings.json"
}
if (-not $env:XDG_CONFIG_HOME) { $hostConfigs.opencode = "$env:USERPROFILE\.config\opencode\opencode.json" }
$mcp = [ordered]@{}
foreach ($k in $hostConfigs.Keys) { $mcp[$k] = [bool](Test-Path -LiteralPath $hostConfigs[$k]) }

# ---------------------------------------------------------------- result
$result = [ordered]@{
  host          = $env:COMPUTERNAME
  generatedAt   = (Get-Date).ToString('o')
  tools = [ordered]@{
    godot         = New-ToolResult 'godot'         $godot         $godotSource
    aseprite      = New-ToolResult 'aseprite'      $aseprite      $asepriteSource
    blender       = New-ToolResult 'blender'       $blender       $blenderSource
    unrealEditor  = New-ToolResult 'unrealEditor'  $unrealEditor  $unrealSource
    unityEditor   = New-ToolResult 'unityEditor'   $unityEditor   'hub'
    unityHub      = New-ToolResult 'unityHub'      $unityHub      'path'
    node          = New-ToolResult 'node'          $node          'path'
    npx           = New-ToolResult 'npx'           $npx           'path'
    python        = New-ToolResult 'python'        $python        'path'
    ffmpeg        = New-ToolResult 'ffmpeg'        $ffmpeg        'path'
    ffprobe       = New-ToolResult 'ffprobe'       $ffprobe       'path'
    git           = New-ToolResult 'git'           $git           'path'
    pwsh          = New-ToolResult 'pwsh'          $pwshExe       'path'
    whisper       = New-ToolResult 'whisper'       $whisper       'scan'
    piper         = New-ToolResult 'piper'         $piper         'scan'
  }
  projectRoots = [ordered]@{
    godot  = $godotProjects
    unity  = $unityProjects
  }
  godotExportTemplates = $godotTemplates
  unrealRoot = $unrealRoot
  unityEditors = $unityEditors
  extras = [ordered]@{
    hyperframes = $hyperframes
    openmotionData = $openmotion
    comfy3d = $comfy
    unityHubConfig = $(if ($env:APPDATA -and (Test-Path -LiteralPath "$env:APPDATA\UnityHub")) { "$env:APPDATA\UnityHub" } else { $null })
  }
  mcpConfigPresent = $mcp
  missing = @()
}
foreach ($t in $result.tools.Values) { if (-not $t.found) { $result.missing += $t.tool } }

if ($Json) {
  $result | ConvertTo-Json -Depth 8
} else {
  Write-Host "aegis-gamedev toolchain ($($result.host))" -ForegroundColor Cyan
  Write-Host ("{0,-14} {1,-6} {2}" -f 'TOOL', 'FOUND', 'PATH / VERSION')
  foreach ($t in $result.tools.Values) {
    $mark = if ($t.found) { 'yes' } else { 'NO' }
    $color = if ($t.found) { 'Green' } else { 'DarkYellow' }
    Write-Host ("{0,-14} {1,-6} {2} {3}" -f $t.tool, $mark, $t.path, $t.version) -ForegroundColor $color
  }
  Write-Host ''
  Write-Host ("Godot projects : {0}" -f $result.projectRoots.godot)
  Write-Host ("Godot templates: {0}" -f $result.godotExportTemplates)
  Write-Host ("Unity projects : {0}" -f $result.projectRoots.unity)
  Write-Host ("Unity editors  : {0}" -f (($result.unityEditors) -join ', '))
  Write-Host ("Unreal root    : {0}" -f $result.unrealRoot)
  Write-Host ''
  Write-Host 'MCP configs:'
  foreach ($k in $result.mcpConfigPresent.Keys) {
    Write-Host ("  {0,-16} {1}" -f $k, $(if ($result.mcpConfigPresent[$k]) { 'present' } else { '-' }))
  }
  if ($result.missing.Count -gt 0) {
    Write-Host ''
    Write-Host ("Missing: {0}" -f ($result.missing -join ', ')) -ForegroundColor Yellow
  }
}
