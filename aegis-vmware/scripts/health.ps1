# aegis-vmware: read-only health gate.
[CmdletBinding()]
param(
  [switch]$Json,
  [switch]$Clients,
  [switch]$SkipProvision,
  [int]$TimeoutSec = 60
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\common.ps1')

$checks = New-Object System.Collections.Generic.List[object]
function Add-Check {
  param([string]$Name, [string]$Status, [string]$Detail)
  $checks.Add([pscustomobject]@{ Name = $Name; Status = $Status; Detail = $Detail })
}

$vmware = Get-VmwareInfo
if ($vmware.InstallDir -and $vmware.VmrunExists) {
  Add-Check 'VMware' 'OK' ("{0} ({1})" -f $vmware.InstallDir, $vmware.Version)
} else {
  Add-Check 'VMware' 'FAIL' 'Workstation install dir or vmrun.exe not found'
}

$vmrest = Get-VmrestConfig
$credential = Get-VmrestCredential
$listening = Test-TcpPort -Port $vmrest.Port
if (-not $vmrest.Exists) {
  Add-Check 'vmrest.cfg' 'FAIL' ("missing: {0} (run vmrest.exe -C)" -f $vmrest.Path)
} else {
  Add-Check 'vmrest.cfg' 'OK' ("{0} (port {1}, user {2})" -f $vmrest.Path, $vmrest.Port, ($(if ($vmrest.Username) { $vmrest.Username } else { 'unknown' })))
}
if ($listening) {
  Add-Check 'vmrest.listener' 'OK' ("127.0.0.1:{0}" -f $vmrest.Port)
} else {
  Add-Check 'vmrest.listener' 'FAIL' ("not listening on 127.0.0.1:{0}" -f $vmrest.Port)
}
if ($listening) {
  $noAuth = Get-HttpStatus -Uri "http://127.0.0.1:$($vmrest.Port)/api/vms"
  if ($noAuth -eq 401) {
    Add-Check 'vmrest.auth' 'OK' 'unauthenticated request returns 401'
  } elseif ($noAuth -eq 200) {
    Add-Check 'vmrest.auth' 'WARN' 'unauthenticated request returns 200 (auth disabled)'
  } else {
    Add-Check 'vmrest.auth' 'FAIL' ("unexpected unauthenticated status: {0}" -f $noAuth)
  }
  if ($credential) {
    $auth = Get-HttpStatus -Uri "http://127.0.0.1:$($vmrest.Port)/api/vms" -Credential $credential
    if ($auth -eq 200) {
      Add-Check 'vmrest.credentials' 'OK' 'authenticated request returns 200'
    } else {
      Add-Check 'vmrest.credentials' 'FAIL' ("authenticated request returned {0}" -f $auth)
    }
  } else {
    Add-Check 'vmrest.credentials' 'WARN' 'no VMWARE_USERNAME/PASSWORD or .env found'
  }
}

$mcpRoot = Get-AegisMcpRoot
$primaryDir = Join-Path $mcpRoot 'vmware-mcp'
$primaryPy = Join-Path $primaryDir '.venv\Scripts\python.exe'
if (Test-Path -LiteralPath $primaryPy) {
  $probe = Invoke-McpProbe -Command $primaryPy -Arguments @('-m', 'vmware_mcp.server') -TimeoutSec $TimeoutSec
  if ($probe.Ok -and $probe.Count -ge 100 -and (@($probe.Tools) -contains 'vmware_health')) {
    Add-Check 'mcp.vmware' 'OK' ("{0} tools, vmware_health present" -f $probe.Count)
  } else {
    Add-Check 'mcp.vmware' 'FAIL' ("handshake failed: {0}" -f ($(if ($probe.Error) { $probe.Error } else { "count=$($probe.Count) health=$(if (@($probe.Tools) -contains 'vmware_health') { 'yes' } else { 'no' })" })))
  }
} else {
  Add-Check 'mcp.vmware' 'FAIL' ("missing venv python: {0}" -f $primaryPy)
}

if (-not $SkipProvision) {
  $provisionDir = Join-Path $mcpRoot 'vmware-provision'
  $provisionEntry = Join-Path $provisionDir 'dist\index.js'
  $node = Get-CommandPath node
  if ($node -and (Test-Path -LiteralPath $provisionEntry)) {
    $vmRoot = if ($env:VM_ROOT) { $env:VM_ROOT } else { Join-Path $env:USERPROFILE 'VMs' }
    $isoLibrary = if ($env:ISO_LIBRARY) { $env:ISO_LIBRARY } else { Join-Path $env:USERPROFILE 'iso' }
    $envMap = @{
      VMWARE_DIR  = $vmware.InstallDir
      VM_ROOT     = $vmRoot
      ISO_LIBRARY = $isoLibrary
    }
    $probe = Invoke-McpProbe -Command $node -Arguments @($provisionEntry) -Environment $envMap -TimeoutSec $TimeoutSec
    if ($probe.Ok -and $probe.Count -ge 50 -and (@($probe.Tools) -contains 'list_vms')) {
      Add-Check 'mcp.vmware-provision' 'OK' ("{0} tools, list_vms present" -f $probe.Count)
    } else {
      Add-Check 'mcp.vmware-provision' 'FAIL' ("handshake failed: {0}" -f ($(if ($probe.Error) { $probe.Error } else { "count=$($probe.Count) list_vms=$(if (@($probe.Tools) -contains 'list_vms') { 'yes' } else { 'no' })" })))
    }
  } else {
    Add-Check 'mcp.vmware-provision' 'FAIL' 'node or dist/index.js missing'
  }
}

$skillRoot = Get-AegisSkillRoot
$canonical = Join-Path $skillRoot 'aegis-vmware\SKILL.md'
if (Test-Path -LiteralPath $canonical) {
  Add-Check 'skill.canonical' 'OK' $canonical
} else {
  Add-Check 'skill.canonical' 'FAIL' ("missing: {0}" -f $canonical)
}
$fleet = Get-ClientFleet
$missingLinks = @()
foreach ($client in $fleet | Where-Object Present) {
  $link = Join-Path $client.Skills 'aegis-vmware\SKILL.md'
  if (-not (Test-Path -LiteralPath $link)) { $missingLinks += $client.Name }
}
if ($missingLinks.Count -eq 0) {
  Add-Check 'skill.links' 'OK' 'all present clients resolve aegis-vmware'
} else {
  Add-Check 'skill.links' 'WARN' ("missing in: {0}" -f ($missingLinks -join ', '))
}

if ($Clients) {
  $clientCommands = @(
    @{ Name = 'opencode';  Exe = 'opencode';  Args = @('mcp', 'list') },
    @{ Name = 'commandcode'; Exe = 'commandcode'; Args = @('mcp', 'list') },
    @{ Name = 'hermes';    Exe = 'hermes';    Args = @('mcp', 'list') },
    @{ Name = 'agy';       Exe = 'agy';       Args = @('mcp', 'list') }
  )
  foreach ($entry in $clientCommands) {
    $exe = Get-CommandPath $entry.Exe
    if (-not $exe) {
      Add-Check ("client.{0}" -f $entry.Name) 'WARN' 'CLI not on PATH'
      continue
    }
    try {
      $cliArgs = @($entry.Args)
      $output = (& $exe @cliArgs 2>&1 | ForEach-Object { "$_" }) -join "`n"
      if ($output -match 'vmware') {
        Add-Check ("client.{0}" -f $entry.Name) 'OK' 'vmware entry reported'
      } else {
        Add-Check ("client.{0}" -f $entry.Name) 'WARN' 'vmware entry not found in CLI output'
      }
    } catch {
      Add-Check ("client.{0}" -f $entry.Name) 'WARN' $_.Exception.Message
    }
  }
}

$summary = [pscustomobject]@{
  Ok    = @($checks | Where-Object Status -eq 'OK').Count
  Warn  = @($checks | Where-Object Status -eq 'WARN').Count
  Fail  = @($checks | Where-Object Status -eq 'FAIL').Count
  Total = $checks.Count
}
$result = [pscustomobject]@{
  Ok      = ($summary.Fail -eq 0)
  Summary = $summary
  Checks  = $checks.ToArray()
}

if ($Json) {
  $result | ConvertTo-Json -Depth 10
  if ($result.Ok) { exit 0 } else { exit 1 }
}

foreach ($check in $checks) {
  $color = switch ($check.Status) {
    'OK'   { 'Green' }
    'WARN' { 'Yellow' }
    'FAIL' { 'Red' }
    default { 'Gray' }
  }
  Write-Host ("[{0,-4}] {1,-24} {2}" -f $check.Status, $check.Name, $check.Detail) -ForegroundColor $color
}
Write-Host ("`nSummary: {0} ok, {1} warn, {2} fail" -f $summary.Ok, $summary.Warn, $summary.Fail)
if ($result.Ok) {
  Write-Host 'HEALTH OK' -ForegroundColor Green
  exit 0
}
Write-Host 'HEALTH FAILED' -ForegroundColor Red
exit 1
