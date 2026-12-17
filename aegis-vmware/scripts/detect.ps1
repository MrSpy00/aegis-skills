# aegis-vmware: read-only inventory. No writes, no secrets printed.
[CmdletBinding()]
param([switch]$Json)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\common.ps1')

$vmware = Get-VmwareInfo
$vmrest = Get-VmrestConfig
$vmrestProcess = Get-Process vmrest -ErrorAction SilentlyContinue | Select-Object -First 1
$listening = Test-TcpPort -Port $vmrest.Port
$noAuthStatus = if ($listening) {
  Get-HttpStatus -Uri "http://127.0.0.1:$($vmrest.Port)/api/vms"
} else { $null }
$credential = Get-VmrestCredential
$authStatus = if ($listening -and $credential) {
  Get-HttpStatus -Uri "http://127.0.0.1:$($vmrest.Port)/api/vms" -Credential $credential
} else { $null }

$runningVms = @()
if ($vmware.VmrunExists) {
  $output = & $vmware.Vmrun list 2>$null
  $runningVms = @($output | Where-Object { $_ -and $_ -notmatch '^Total running VMs:' })
}

$mcpRoot = Get-AegisMcpRoot
$primaryDir = Join-Path $mcpRoot 'vmware-mcp'
$primaryPy = Join-Path $primaryDir '.venv\Scripts\python.exe'
$provisionDir = Join-Path $mcpRoot 'vmware-provision'
$provisionEntry = Join-Path $provisionDir 'dist\index.js'
$node = Get-CommandPath node

$mcpVersion = $null
if (Test-Path -LiteralPath $primaryPy) {
  try {
    $mcpVersion = (& $primaryPy -c "import importlib.metadata as m; print(m.version('mcp'))" 2>$null).Trim()
  } catch { $mcpVersion = $null }
}
$nodeVersion = if ($node) { (& $node --version 2>$null).Trim() } else { $null }

$fleet = Get-ClientFleet
$clientRows = foreach ($client in $fleet) {
  $mcpEntry = ''
  if ($client.Present) {
    if ($client.Kind -eq 'json' -and $client.McpExists) {
      try {
        $doc = Read-JsonFile -Path $client.Mcp
        $servers = $doc.($client.RootKey)
        if ($servers) {
          $mcpEntry = (@($servers.PSObject.Properties.Name | Where-Object { $_ -like 'vmware*' }) -join ',')
        }
      } catch { $mcpEntry = 'parse-error' }
    } elseif ($client.Kind -eq 'toml' -and $client.McpExists) {
      $matches = Select-String -LiteralPath $client.Mcp -Pattern '^\[mcp_servers\.(vmware(?:-provision)?)\]' -AllMatches
      $mcpEntry = (@($matches | ForEach-Object { $_.Matches[0].Groups[1].Value }) -join ',')
    } elseif ($client.Kind -eq 'hermes' -and $client.McpExists) {
      $names = @()
      $inBlock = $false
      foreach ($line in Get-Content -LiteralPath $client.Mcp -ErrorAction SilentlyContinue) {
        if ($line -match '^mcp_servers:\s*$') { $inBlock = $true; continue }
        if ($inBlock -and $line -match '^\S') { break }
        if ($inBlock -and $line -match '^  (vmware(?:-provision)?):\s*$') { $names += $Matches[1] }
      }
      $mcpEntry = ($names -join ',')
    } elseif ($client.Kind -eq 'agy') {
      if ($client.Cli) {
        $lines = & $client.Cli mcp list 2>$null
        $mcpEntry = (@($lines | Select-String '^\s*(vmware(?:-provision)?)\s' -AllMatches | ForEach-Object { $_.Matches[0].Groups[1].Value }) -join ',')
      } else {
        $mcpEntry = 'cli-missing'
      }
    }
  }
  $skillPath = Join-Path $client.Skills 'aegis-vmware\SKILL.md'
  [pscustomobject]@{
    Name      = $client.Name
    Present   = $client.Present
    Cli       = $client.Cli
    McpFile   = $client.Mcp
    McpEntry  = $mcpEntry
    SkillLink = (Test-Path -LiteralPath $skillPath)
    SkillPath = $skillPath
  }
}

$canonicalSkill = Join-Path (Get-AegisSkillRoot) 'aegis-vmware\SKILL.md'
$data = [pscustomobject]@{
  VMware = [pscustomobject]@{
    InstallDir   = $vmware.InstallDir
    Version      = $vmware.Version
    Vmrun        = $vmware.Vmrun
    Vmcli        = $vmware.Vmcli
    Vmrest       = $vmware.Vmrest
    VmrunExists  = $vmware.VmrunExists
    VmcliExists  = $vmware.VmcliExists
    VmrestExists = $vmware.VmrestExists
    RunningVms   = @($runningVms)
  }
  Vmrest = [pscustomobject]@{
    ConfigPath   = $vmrest.Path
    ConfigExists = $vmrest.Exists
    Port         = $vmrest.Port
    Username     = $vmrest.Username
    ProcessId    = if ($vmrestProcess) { $vmrestProcess.Id } else { $null }
    Listening    = $listening
    NoAuthStatus = $noAuthStatus
    AuthStatus   = $authStatus
    AuthTested   = [bool]$credential
  }
  Mcp = [pscustomobject]@{
    Root           = $mcpRoot
    PrimaryDir     = $primaryDir
    PrimaryPython  = $primaryPy
    PrimaryPresent = (Test-Path -LiteralPath $primaryPy)
    PrimaryMcp     = $mcpVersion
    ProvisionDir   = $provisionDir
    ProvisionEntry = $provisionEntry
    ProvisionBuilt = (Test-Path -LiteralPath $provisionEntry)
    Node           = $node
    NodeVersion    = $nodeVersion
  }
  Skill = [pscustomobject]@{
    Canonical = $canonicalSkill
    Present   = (Test-Path -LiteralPath $canonicalSkill)
  }
  Clients = @($clientRows)
}

$ok = [bool]($vmware.InstallDir -and $vmware.VmrunExists)

if ($Json) {
  $data | ConvertTo-Json -Depth 10
  if ($ok) { exit 0 } else { exit 1 }
}

function Format-Status([bool]$Condition) { if ($Condition) { 'ok' } else { 'MISSING' } }

Write-Host '=== VMware Workstation ===' -ForegroundColor Cyan
Write-Host ("Install dir : {0}" -f ($(if ($vmware.InstallDir) { $vmware.InstallDir } else { 'NOT FOUND' })))
Write-Host ("Version     : {0}" -f ($(if ($vmware.Version) { $vmware.Version } else { 'unknown' })))
Write-Host ("Binaries    : vmrun={0} vmcli={1} vmrest={2}" -f (Format-Status $vmware.VmrunExists), (Format-Status $vmware.VmcliExists), (Format-Status $vmware.VmrestExists))
Write-Host ("Running VMs : {0}" -f $runningVms.Count)

Write-Host "`n=== vmrest ===" -ForegroundColor Cyan
Write-Host ("Config      : {0} ({1})" -f $vmrest.Path, (Format-Status $vmrest.Exists))
Write-Host ("Port        : {0}" -f $vmrest.Port)
Write-Host ("Process     : {0}" -f ($(if ($vmrestProcess) { "pid $($vmrestProcess.Id)" } else { 'not running' })))
Write-Host ("Listening   : {0}" -f (Format-Status $listening))
Write-Host ("No auth     : {0}" -f ($(if ($null -eq $noAuthStatus) { 'n/a' } elseif ($noAuthStatus -eq 401) { '401 (correct)' } elseif ($noAuthStatus -eq 200) { '200 (WARNING: auth disabled)' } else { "HTTP $noAuthStatus" })))
Write-Host ("Auth test   : {0}" -f ($(if (-not $credential) { 'no credentials found' } elseif ($null -eq $authStatus) { 'unreachable' } elseif ($authStatus -eq 200) { '200 (ok)' } else { "HTTP $authStatus" })))

Write-Host "`n=== MCP installs ===" -ForegroundColor Cyan
Write-Host ("Root        : {0}" -f $mcpRoot)
Write-Host ("Primary     : {0} (python {1}, mcp {2})" -f $primaryDir, (Format-Status (Test-Path -LiteralPath $primaryPy)), ($(if ($mcpVersion) { $mcpVersion } else { 'unknown' })))
Write-Host ("Provision   : {0} (dist {1}, node {2})" -f $provisionDir, (Format-Status (Test-Path -LiteralPath $provisionEntry)), ($(if ($nodeVersion) { $nodeVersion } else { 'missing' })))

Write-Host "`n=== Clients ===" -ForegroundColor Cyan
$clientRows | Format-Table Name, Present, McpEntry, SkillLink -AutoSize

Write-Host '=== Skill ===' -ForegroundColor Cyan
Write-Host ("Canonical   : {0} ({1})" -f $canonicalSkill, (Format-Status (Test-Path -LiteralPath $canonicalSkill)))

Write-Host ''
if ($ok) {
  Write-Host 'DETECT OK' -ForegroundColor Green
  exit 0
}
Write-Host 'VMware Workstation not resolved' -ForegroundColor Red
exit 1
