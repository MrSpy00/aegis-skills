# aegis-vmware: idempotent MCP registration across detected clients.
# Backups first. No secrets. No absolute host paths.
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [switch]$PrimaryOnly,
  [switch]$KiloProvision,
  [switch]$IncludeCli,
  [string]$VmRoot = $env:VM_ROOT,
  [string]$IsoLibrary = $env:ISO_LIBRARY,
  [int]$TimeoutSec = 60
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\common.ps1')

$mcpRoot = Get-AegisMcpRoot
$vmware = Get-VmwareInfo
if (-not $vmware.InstallDir) {
  throw 'VMware Workstation not found. Set VMWARE_INSTALL_DIR or repair the install.'
}

$primaryDir = Join-Path $mcpRoot 'vmware-mcp'
$primaryPy = Join-Path $primaryDir '.venv\Scripts\python.exe'
if (-not (Test-Path -LiteralPath $primaryPy)) {
  throw "Primary MCP venv missing: $primaryPy (see references/install.md)"
}

$provisionDir = Join-Path $mcpRoot 'vmware-provision'
$provisionEntry = Join-Path $provisionDir 'dist\index.js'
$node = Get-CommandPath node
if (-not $PrimaryOnly -and (-not $node -or -not (Test-Path -LiteralPath $provisionEntry))) {
  throw "Provisioning server not built: node=$(if ($node) { $node } else { 'missing' }) entry=$provisionEntry"
}

$vmRoot = if ($VmRoot) { $VmRoot } else { Join-Path $env:USERPROFILE 'VMs' }
$isoLibrary = if ($IsoLibrary) { $IsoLibrary } else { Join-Path $env:USERPROFILE 'iso' }
$provisionEnv = [ordered]@{
  VMWARE_DIR  = $vmware.InstallDir
  VM_ROOT     = $vmRoot
  ISO_LIBRARY = $isoLibrary
}

function New-PrimaryArgs { return @('-m', 'vmware_mcp.server') }

$results = New-Object System.Collections.Generic.List[object]
function Add-Result([string]$Client, [string]$Server, [string]$Action, [string]$Detail = '') {
  $results.Add([pscustomobject]@{ Client = $Client; Server = $Server; Action = $Action; Detail = $Detail })
}

function Get-DesiredJsonEntry {
  param([string]$ClientName, [string]$ServerName)
  $isPrimary = $ServerName -eq 'vmware'
  if ($ClientName -eq 'opencode') {
    if ($isPrimary) {
      return [ordered]@{
        type        = 'local'
        command     = @($primaryPy, '-m', 'vmware_mcp.server')
        cwd         = $primaryDir
        environment = [ordered]@{ PYTHONUNBUFFERED = '1' }
        enabled     = $true
      }
    }
    return [ordered]@{
      type        = 'local'
      command     = @($node, $provisionEntry)
      environment = $provisionEnv
      enabled     = $true
    }
  }
  if ($ClientName -eq 'kilo') {
    return [ordered]@{
      type    = 'local'
      command = @($primaryPy, '-m', 'vmware_mcp.server')
      enabled = $true
    }
  }
  if ($ClientName -eq 'commandcode') {
    if ($isPrimary) {
      return [ordered]@{
        transport = 'stdio'
        enabled   = $true
        command   = $primaryPy
        args      = @(New-PrimaryArgs)
        env       = [ordered]@{ PYTHONUNBUFFERED = '1' }
      }
    }
    return [ordered]@{
      transport = 'stdio'
      enabled   = $true
      command   = $node
      args      = @($provisionEntry)
      env       = $provisionEnv
    }
  }
  # Generic mcpServers clients: gemini, antigravity, antigravityide, cursor, claude.
  $entry = [ordered]@{}
  if ($ClientName -eq 'claude') { $entry['type'] = 'stdio' }
  if ($isPrimary) {
    $entry['command'] = $primaryPy
    $entry['args'] = @(New-PrimaryArgs)
    $entry['env'] = [ordered]@{ PYTHONUNBUFFERED = '1' }
  } else {
    $entry['command'] = $node
    $entry['args'] = @($provisionEntry)
    $entry['env'] = $provisionEnv
  }
  return $entry
}

function Get-TomlBlock {
  param([string]$ServerName)
  $esc = { param($s) $s.Replace("'", "''") }
  $lines = New-Object System.Collections.Generic.List[string]
  $lines.Add("[mcp_servers.$ServerName]")
  if ($ServerName -eq 'vmware') {
    $lines.Add("command = '$(& $esc $primaryPy)'")
    $lines.Add("args = ['-m', 'vmware_mcp.server']")
    $lines.Add('enabled = true')
    $lines.Add('startup_timeout_sec = 60')
    $lines.Add('')
    $lines.Add("  [mcp_servers.$ServerName.env]")
    $lines.Add("  PYTHONUNBUFFERED = '1'")
  } else {
    $lines.Add("command = '$(& $esc $node)'")
    $lines.Add("args = ['$(& $esc $provisionEntry)']")
    $lines.Add('enabled = true')
    $lines.Add('startup_timeout_sec = 60')
    $lines.Add('')
    $lines.Add("  [mcp_servers.$ServerName.env]")
    foreach ($key in $provisionEnv.Keys) {
      $lines.Add("  $key = '$(& $esc ([string]$provisionEnv[$key]))'")
    }
  }
  return $lines.ToArray()
}

function Get-TomlSection {
  param([string[]]$Lines, [string]$ServerName)
  $collect = $false
  $result = New-Object System.Collections.Generic.List[string]
  foreach ($line in $Lines) {
    if ($line -match '^\s*\[') {
      if ($line -match ('^\s*\[' + [regex]::Escape("mcp_servers.$ServerName") + '(\]|\.)')) {
        $collect = $true
      } elseif ($collect) {
        break
      }
    }
    if ($collect) { $result.Add($line) }
  }
  return $result.ToArray()
}

function Remove-TomlSection {
  param([string[]]$Lines, [string]$ServerName)
  $skip = $false
  $result = New-Object System.Collections.Generic.List[string]
  $prefix = [regex]::Escape("mcp_servers.$ServerName")
  foreach ($line in $Lines) {
    if ($line -match '^\s*\[') {
      if ($line -match ('^\s*\[' + $prefix + '(\]|\.)')) { $skip = $true; continue }
      if ($skip) { $skip = $false }
    }
    if (-not $skip) { $result.Add($line) }
  }
  return $result.ToArray()
}

function Update-JsonClient {
  param($Client, [string[]]$ServerNames)
  $path = $Client.Mcp
  if (-not (Test-Path -LiteralPath $path)) {
    if (-not $PSCmdlet.ShouldProcess($path, 'create MCP config')) { return }
    Write-JsonFile -Path $path -Object ([ordered]@{})
  }
  $json = Read-JsonFile -Path $path
  if (-not ($json.PSObject.Properties.Name -contains $Client.RootKey) -or $null -eq $json.($Client.RootKey)) {
    if (-not $PSCmdlet.ShouldProcess($path, "add root '$($Client.RootKey)'")) { return }
    if ($json.PSObject.Properties.Name -contains $Client.RootKey) {
      $json.($Client.RootKey) = [pscustomobject]@{}
    } else {
      $json | Add-Member -NotePropertyName $Client.RootKey -NotePropertyValue ([pscustomobject]@{})
    }
  }
  $servers = $json.($Client.RootKey)
  $changed = $false
  foreach ($serverName in $ServerNames) {
    $desired = ConvertTo-NormalizedObject (Get-DesiredJsonEntry -ClientName $Client.Name -ServerName $serverName)
    $existing = $null
    if ($servers.PSObject.Properties.Name -contains $serverName) { $existing = $servers.$serverName }
    if ($existing -and (Test-DeepEqual (ConvertTo-NormalizedObject $existing) $desired)) {
      Add-Result $Client.Name $serverName 'present'
      continue
    }
    $action = if ($existing) { 'update' } else { 'add' }
    if ($PSCmdlet.ShouldProcess("$($Client.Mcp)::$serverName", "$action MCP entry")) {
      if ($existing) { $servers.$serverName = $desired }
      else { $servers | Add-Member -NotePropertyName $serverName -NotePropertyValue $desired }
      $changed = $true
      Add-Result $Client.Name $serverName $action
    } else {
      Add-Result $Client.Name $serverName 'planned' $action
    }
  }
  if ($changed) {
    Backup-File -Path $path | Out-Null
    Write-JsonFile -Path $path -Object $json
  }
}

function Update-TomlClient {
  param($Client, [string[]]$ServerNames)
  $path = $Client.Mcp
  $raw = if (Test-Path -LiteralPath $path) { [IO.File]::ReadAllText($path) } else { '' }
  if ($raw.Length -gt 0 -and [int][char]$raw[0] -eq 0xFEFF) { $raw = $raw.Substring(1) }
  $lines = @($raw -split "`r?`n")
  $changed = $false
  foreach ($serverName in $ServerNames) {
    $desired = Get-TomlBlock -ServerName $serverName
    $existing = Get-TomlSection -Lines $lines -ServerName $serverName
    if (($existing -join "`n").Trim() -eq ($desired -join "`n").Trim()) {
      Add-Result $Client.Name $serverName 'present'
      continue
    }
    if (-not $PSCmdlet.ShouldProcess("$path::$serverName", "$(if ($existing.Count) { 'update' } else { 'add' }) TOML entry")) {
      Add-Result $Client.Name $serverName 'planned'
      continue
    }
    $lines = @(Remove-TomlSection -Lines $lines -ServerName $serverName)
    while ($lines.Count -gt 0 -and -not $lines[-1].Trim()) {
      $lines = if ($lines.Count -gt 1) { @($lines[0..($lines.Count - 2)]) } else { @() }
    }
    $lines = @($lines) + @($desired) + @('')
    $changed = $true
    $action = if ($existing.Count) { 'update' } else { 'add' }
    Add-Result $Client.Name $serverName $action
  }
  if ($changed) {
    Backup-File -Path $path | Out-Null
    $text = ($lines -join "`n").TrimEnd() + "`n"
    [IO.File]::WriteAllText($path, $text, (New-Object Text.UTF8Encoding($false)))
  }
}

$fleet = Get-ClientFleet
$jsonClients = @('opencode', 'commandcode', 'gemini', 'antigravity', 'antigravityide', 'claude', 'cursor', 'kilo')
$serverNames = if ($PrimaryOnly) { @('vmware') } else { @('vmware', 'vmware-provision') }

foreach ($client in $fleet | Where-Object Present) {
  if ($client.Name -eq 'hermes' -or $client.Name -eq 'agy') {
    if (-not $IncludeCli) { Add-Result $client.Name '-' 'skipped' 'managed by CLI (use -IncludeCli)' }
    continue
  }
  if ($client.Kind -eq 'none') {
    Add-Result $client.Name '-' 'skipped' 'no standard MCP config'
    continue
  }
  if ($client.Kind -eq 'json' -and $jsonClients -contains $client.Name) {
    $names = $serverNames
    if ($client.Name -eq 'kilo' -and -not $KiloProvision) { $names = @('vmware') }
    Update-JsonClient -Client $client -ServerNames $names
  } elseif ($client.Kind -eq 'toml') {
    Update-TomlClient -Client $client -ServerNames $serverNames
  } else {
    Add-Result $client.Name '-' 'skipped' "unsupported kind: $($client.Kind)"
  }
}

if ($IncludeCli) {
  $hermes = Get-CommandPath hermes
  if ($hermes) {
    $listed = (& $hermes mcp list 2>$null | Out-String)
    foreach ($name in $serverNames) {
      if ($listed -match [regex]::Escape($name)) {
        Add-Result 'hermes' $name 'present'
        continue
      }
      if ($name -eq 'vmware') {
        $cliArgs = @('mcp', 'add', $name, '--command', $primaryPy, '--env', 'PYTHONUNBUFFERED=1', '--connect-timeout', '60', '--args', '-m', 'vmware_mcp.server')
      } else {
        $cliArgs = @('mcp', 'add', $name, '--command', $node, '--connect-timeout', '60', '--args', $provisionEntry)
        foreach ($key in $provisionEnv.Keys) { $cliArgs += @('--env', "$key=$($provisionEnv[$key])") }
      }
      if ($PSCmdlet.ShouldProcess("hermes::$name", 'add MCP server')) {
        'Y' | & $hermes @cliArgs | Out-Null
        Add-Result 'hermes' $name 'add'
      } else {
        Add-Result 'hermes' $name 'planned'
      }
    }
  } else {
    Add-Result 'hermes' '-' 'skipped' 'CLI not on PATH'
  }

  $agy = Get-CommandPath agy
  if ($agy) {
    $listed = (& $agy mcp list 2>$null | Out-String)
    foreach ($name in $serverNames) {
      if ($listed -match [regex]::Escape($name)) {
        Add-Result 'agy' $name 'present'
        continue
      }
      if ($PSCmdlet.ShouldProcess("agy::$name", 'add MCP server')) {
        if ($name -eq 'vmware') {
          & $agy mcp add --env PYTHONUNBUFFERED=1 $name -- $primaryPy -m vmware_mcp.server | Out-Null
        } else {
          $agyArgs = @('mcp', 'add')
          foreach ($key in $provisionEnv.Keys) { $agyArgs += @('--env', "$key=$($provisionEnv[$key])") }
          $agyArgs += @($name, '--', $node, $provisionEntry)
          & $agy @agyArgs | Out-Null
        }
        Add-Result 'agy' $name 'add'
      } else {
        Add-Result 'agy' $name 'planned'
      }
    }
  } else {
    Add-Result 'agy' '-' 'skipped' 'CLI not on PATH'
  }
}

Write-Host '=== aegis-vmware client registration ===' -ForegroundColor Cyan
Write-Host ("MCP root : {0}" -f $mcpRoot)
Write-Host ("Primary  : {0}" -f $primaryPy)
if (-not $PrimaryOnly) { Write-Host ("Provision: {0} via {1}" -f $provisionEntry, $node) }
Write-Host ''
$results | Format-Table Client, Server, Action, Detail -AutoSize

$failures = @($results | Where-Object { $_.Action -in @('error', 'failed') })
if ($failures.Count -gt 0) {
  Write-Host 'REGISTRATION FAILED' -ForegroundColor Red
  exit 1
}
Write-Host 'REGISTRATION OK' -ForegroundColor Green
exit 0
