# aegis-vmware shared resolver library.
# Dot-source this file from every script. No absolute host paths.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:ProbePath = Join-Path $PSScriptRoot 'mcp-probe.cjs'
$script:BackupCache = @{}

function Get-AegisMcpRoot {
  if ($env:AEGIS_MCP_ROOT -and $env:AEGIS_MCP_ROOT.Trim()) {
    return [IO.Path]::GetFullPath($env:AEGIS_MCP_ROOT.Trim())
  }
  return (Join-Path $env:USERPROFILE '.mcp-servers')
}

function Get-AegisSkillRoot {
  return (Join-Path $env:USERPROFILE '.agents\skills')
}

function Get-CommandPath {
  param([Parameter(Mandatory)][string]$Name)
  $cmd = Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1
  if (-not $cmd) { return $null }
  if ($cmd.PSObject.Properties.Name -contains 'Source' -and $cmd.Source) {
    return [string]$cmd.Source
  }
  return [string]$cmd.Name
}

function Get-VmwareInstallDir {
  $candidates = New-Object System.Collections.Generic.List[string]

  if ($env:VMWARE_INSTALL_DIR -and $env:VMWARE_INSTALL_DIR.Trim()) {
    $candidates.Add($env:VMWARE_INSTALL_DIR.Trim())
  }

  foreach ($key in @(
      'HKLM:\SOFTWARE\VMware, Inc.\VMware Workstation',
      'HKLM:\SOFTWARE\WOW6432Node\VMware, Inc.\VMware Workstation'
    )) {
    try {
      $value = (Get-ItemProperty -LiteralPath $key -ErrorAction Stop).InstallPath
      if ($value) { $candidates.Add($value.TrimEnd('\')) }
    } catch { }
  }

  foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
    if ($base) { $candidates.Add((Join-Path $base 'VMware\VMware Workstation')) }
  }

  $vmrun = Get-Command 'vmrun.exe' -CommandType Application -ErrorAction SilentlyContinue
  if ($vmrun -and $vmrun.Source) { $candidates.Add((Split-Path -Parent $vmrun.Source)) }

  foreach ($candidate in $candidates) {
    if ($candidate -and (Test-Path -LiteralPath (Join-Path $candidate 'vmrun.exe'))) {
      return (Resolve-Path -LiteralPath $candidate).Path.TrimEnd('\')
    }
  }
  return $null
}

function Get-VmwareInfo {
  $dir = Get-VmwareInstallDir
  $exe = @{
    Vmrun          = $null
    Vmcli          = $null
    Vmrest         = $null
    Vmware         = $null
    Vdiskmanager   = $null
  }
  $version = $null
  if ($dir) {
    $exe.Vmrun = Join-Path $dir 'vmrun.exe'
    $exe.Vmcli = Join-Path $dir 'vmcli.exe'
    $exe.Vmrest = Join-Path $dir 'vmrest.exe'
    $exe.Vmware = Join-Path $dir 'vmware.exe'
    $exe.Vdiskmanager = Join-Path $dir 'vmware-vdiskmanager.exe'
    if (Test-Path -LiteralPath $exe.Vmware) {
      $version = (Get-Item -LiteralPath $exe.Vmware).VersionInfo.ProductVersion
    }
  }
  if (-not $version) {
    foreach ($key in @(
        'HKLM:\SOFTWARE\VMware, Inc.\VMware Workstation',
        'HKLM:\SOFTWARE\WOW6432Node\VMware, Inc.\VMware Workstation'
      )) {
      try {
        $value = (Get-ItemProperty -LiteralPath $key -ErrorAction Stop).ProductVersion
        if ($value) { $version = $value; break }
      } catch { }
    }
  }
  return [pscustomobject]@{
    InstallDir    = $dir
    Version       = $version
    Vmrun         = $exe.Vmrun
    Vmcli         = $exe.Vmcli
    Vmrest        = $exe.Vmrest
    Vmware        = $exe.Vmware
    Vdiskmanager  = $exe.Vdiskmanager
    VmrunExists   = if ($exe.Vmrun) { Test-Path -LiteralPath $exe.Vmrun } else { $false }
    VmcliExists   = if ($exe.Vmcli) { Test-Path -LiteralPath $exe.Vmcli } else { $false }
    VmrestExists  = if ($exe.Vmrest) { Test-Path -LiteralPath $exe.Vmrest } else { $false }
  }
}

function Get-VmrestConfig {
  $path = if ($env:VMWARE_VMREST_CFG -and $env:VMWARE_VMREST_CFG.Trim()) {
    $env:VMWARE_VMREST_CFG.Trim()
  } else {
    Join-Path $env:USERPROFILE 'vmrest.cfg'
  }
  $port = if ($env:VMWARE_PORT) { [int]$env:VMWARE_PORT } else { 8697 }
  $username = $null
  $exists = Test-Path -LiteralPath $path
  if ($exists) {
    foreach ($line in Get-Content -LiteralPath $path -ErrorAction Stop) {
      if ($line -match '^\s*port\s*=\s*(\d+)') { $port = [int]$Matches[1] }
      elseif ($line -match '^\s*username\s*=\s*(.+?)\s*$') { $username = $Matches[1] }
    }
  }
  return [pscustomobject]@{
    Path     = $path
    Exists   = $exists
    Port     = $port
    Username = $username
  }
}

function Test-TcpPort {
  param([int]$Port, [string]$TargetHost = '127.0.0.1', [int]$TimeoutMs = 1000)
  $client = [System.Net.Sockets.TcpClient]::new()
  try {
    $task = $client.ConnectAsync($TargetHost, $Port)
    if (-not $task.Wait($TimeoutMs)) { return $false }
    return $client.Connected
  } catch {
    return $false
  } finally {
    $client.Dispose()
  }
}

function Get-HttpStatus {
  param(
    [Parameter(Mandatory)][string]$Uri,
    [pscredential]$Credential,
    [int]$TimeoutSec = 5
  )
  $request = [System.Net.WebRequest]::Create($Uri)
  $request.Method = 'GET'
  $request.Timeout = $TimeoutSec * 1000
  if ($Credential) {
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Credential.Password)
    try {
      $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
      $pair = '{0}:{1}' -f $Credential.UserName, $plain
      $token = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes($pair))
      $request.Headers['Authorization'] = "Basic $token"
    } finally {
      [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
  }
  try {
    $response = $request.GetResponse()
    $status = [int]$response.StatusCode
    $response.Close()
    return $status
  } catch [System.Net.WebException] {
    if ($_.Exception.Response) { return [int]$_.Exception.Response.StatusCode }
    return $null
  } catch {
    return $null
  }
}

function Get-VmrestCredential {
  $username = $env:VMWARE_USERNAME
  $password = $env:VMWARE_PASSWORD
  if (-not $username -or -not $password) {
    $envFile = Join-Path (Get-AegisMcpRoot) 'vmware-mcp\.env'
    if (Test-Path -LiteralPath $envFile) {
      foreach ($line in Get-Content -LiteralPath $envFile -ErrorAction SilentlyContinue) {
        if (-not $username -and $line -match '^\s*VMWARE_USERNAME\s*=\s*(.*)$') {
          $username = $Matches[1].Trim().Trim('"').Trim("'")
        }
        if (-not $password -and $line -match '^\s*VMWARE_PASSWORD\s*=\s*(.*)$') {
          $password = $Matches[1].Trim().Trim('"').Trim("'")
        }
      }
    }
  }
  if ($username -and $password) {
    return [pscredential]::new($username, (ConvertTo-SecureString $password -AsPlainText -Force))
  }
  return $null
}

function Get-ClientFleet {
  $homeDir = $env:USERPROFILE
  $localDir = $env:LOCALAPPDATA

  $defs = [ordered]@{
    opencode       = @{ cli = 'opencode';     dir = (Join-Path $homeDir '.config\opencode');            skills = (Join-Path $homeDir '.config\opencode\skills');            mcp = (Join-Path $homeDir '.config\opencode\opencode.json');            kind = 'json';   root = 'mcp' }
    commandcode    = @{ cli = 'commandcode';  dir = (Join-Path $homeDir '.commandcode');                skills = (Join-Path $homeDir '.commandcode\skills');                mcp = (Join-Path $homeDir '.commandcode\mcp.json');                     kind = 'json';   root = 'mcpServers' }
    hermes         = @{ cli = 'hermes';       dir = (Join-Path $localDir 'hermes');                     skills = (Join-Path $localDir 'hermes\skills');                     mcp = (Join-Path $localDir 'hermes\config.yaml');                       kind = 'hermes'; root = 'mcp_servers' }
    agy            = @{ cli = 'agy';          dir = (Join-Path $homeDir '.gemini\antigravity-cli');    skills = (Join-Path $homeDir '.gemini\antigravity-cli\skills');    mcp = $null;                                                           kind = 'agy';    root = $null }
    antigravity     = @{ cli = $null;          dir = (Join-Path $homeDir '.gemini\antigravity');        skills = (Join-Path $homeDir '.gemini\antigravity\skills');        mcp = (Join-Path $homeDir '.gemini\antigravity\mcp_config.json');       kind = 'json';   root = 'mcpServers' }
    antigravityide  = @{ cli = $null;          dir = (Join-Path $homeDir '.gemini\antigravity-ide');    skills = (Join-Path $homeDir '.gemini\antigravity-ide\skills');    mcp = (Join-Path $homeDir '.gemini\antigravity-ide\mcp_config.json');   kind = 'json';   root = 'mcpServers' }
    gemini         = @{ cli = 'gemini';       dir = (Join-Path $homeDir '.gemini');                     skills = (Join-Path $homeDir '.gemini\skills');                     mcp = (Join-Path $homeDir '.gemini\settings.json');                     kind = 'json';   root = 'mcpServers' }
    codex          = @{ cli = 'codex';        dir = (Join-Path $homeDir '.codex');                      skills = (Join-Path $homeDir '.codex\skills');                      mcp = (Join-Path $homeDir '.codex\config.toml');                        kind = 'toml';   root = 'mcp_servers' }
    claude         = @{ cli = 'claude';       dir = (Join-Path $homeDir '.claude');                     skills = (Join-Path $homeDir '.claude\skills');                     mcp = (Join-Path $homeDir '.claude.json');                              kind = 'json';   root = 'mcpServers' }
    cursor         = @{ cli = 'cursor';       dir = (Join-Path $homeDir '.cursor');                     skills = (Join-Path $homeDir '.cursor\skills');                     mcp = (Join-Path $homeDir '.cursor\mcp.json');                          kind = 'json';   root = 'mcpServers' }
    goose          = @{ cli = 'goose';        dir = (Join-Path $homeDir '.config\goose');               skills = (Join-Path $homeDir '.config\goose\skills');               mcp = $null;                                                           kind = 'none';   root = $null }
    crush          = @{ cli = 'crush';        dir = (Join-Path $homeDir '.config\crush');               skills = (Join-Path $homeDir '.config\crush\skills');               mcp = $null;                                                           kind = 'none';   root = $null }
    kilo           = @{ cli = 'kilo';         dir = (Join-Path $homeDir '.config\kilo');                skills = (Join-Path $homeDir '.config\kilo\skills');                mcp = (Join-Path $homeDir '.config\kilo\kilo.json');                    kind = 'json';   root = 'mcp' }
    devin          = @{ cli = 'devin';        dir = (Join-Path $homeDir '.config\devin');               skills = (Join-Path $homeDir '.config\devin\skills');               mcp = $null;                                                           kind = 'none';   root = $null }
  }

  $fleet = foreach ($name in $defs.Keys) {
    $d = $defs[$name]
    $cli = if ($d.cli) { Get-CommandPath $d.cli } else { $null }
    [pscustomobject]@{
      Name      = $name
      Present   = Test-Path -LiteralPath $d.dir
      Cli       = $cli
      Dir       = $d.dir
      Skills    = $d.skills
      Mcp       = $d.mcp
      Kind      = $d.kind
      RootKey   = $d.root
      McpExists = if ($d.mcp) { Test-Path -LiteralPath $d.mcp } else { $false }
    }
  }
  return @($fleet)
}

function Read-JsonFile {
  param([Parameter(Mandatory)][string]$Path)
  $raw = [IO.File]::ReadAllText($Path)
  if ($raw.Length -gt 0 -and [int][char]$raw[0] -eq 0xFEFF) { $raw = $raw.Substring(1) }
  return ($raw | ConvertFrom-Json)
}

function Write-JsonFile {
  param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)]$Object)
  $json = $Object | ConvertTo-Json -Depth 100
  [IO.File]::WriteAllText($Path, $json + "`n", (New-Object Text.UTF8Encoding($false)))
}

function Backup-File {
  param([Parameter(Mandatory)][string]$Path, [string]$Topic = 'aegis-vmware')
  if (-not (Test-Path -LiteralPath $Path)) { return $null }
  if ($script:BackupCache.ContainsKey($Path)) { return $script:BackupCache[$Path] }
  $stamp = Get-Date -Format 'yyyyMMddHHmmssfff'
  $dest = "$Path.bak-$Topic-$stamp"
  Copy-Item -LiteralPath $Path -Destination $dest -Force
  $script:BackupCache[$Path] = $dest
  return $dest
}

function ConvertTo-StableJson {
  param($Value)
  if ($null -eq $Value) { return 'null' }
  return ($Value | ConvertTo-Json -Compress -Depth 100)
}

function ConvertTo-NormalizedObject {
  param($Value)
  if ($null -eq $Value) { return $null }
  return ($Value | ConvertTo-Json -Depth 100 | ConvertFrom-Json)
}

function Test-DeepEqual {
  param($Left, $Right)
  if ($null -eq $Left -and $null -eq $Right) { return $true }
  if ($null -eq $Left -or $null -eq $Right) { return $false }
  if ($Left -is [string] -or $Right -is [string] -or
      $Left -is [ValueType] -or $Right -is [ValueType]) {
    return ([string]$Left -ceq [string]$Right)
  }
  if ($Left -is [System.Collections.IDictionary] -and $Right -is [System.Collections.IDictionary]) {
    $lk = @($Left.Keys | ForEach-Object { [string]$_ } | Sort-Object)
    $rk = @($Right.Keys | ForEach-Object { [string]$_ } | Sort-Object)
    if (($lk -join "`n") -ne ($rk -join "`n")) { return $false }
    foreach ($key in $lk) { if (-not (Test-DeepEqual $Left[$key] $Right[$key])) { return $false } }
    return $true
  }
  if ($Left -is [System.Collections.IEnumerable] -and $Right -is [System.Collections.IEnumerable]) {
    $l = @($Left); $r = @($Right)
    if ($l.Count -ne $r.Count) { return $false }
    for ($i = 0; $i -lt $l.Count; $i++) {
      if (-not (Test-DeepEqual $l[$i] $r[$i])) { return $false }
    }
    return $true
  }
  $leftNames = @($Left.PSObject.Properties.Name | Sort-Object)
  $rightNames = @($Right.PSObject.Properties.Name | Sort-Object)
  if (($leftNames -join "`n") -ne ($rightNames -join "`n")) { return $false }
  foreach ($name in $leftNames) {
    if (-not (Test-DeepEqual $Left.$name $Right.$name)) { return $false }
  }
  return $true
}

function Test-ObjectContains {
  param($Object, $Expected)
  $left = ConvertTo-NormalizedObject $Object
  $right = ConvertTo-NormalizedObject $Expected
  if ($null -eq $right) { return $false }
  if ($null -eq $left) { return $false }
  $rightNames = @($right.PSObject.Properties.Name)
  foreach ($name in $rightNames) {
    $leftProps = $left.PSObject.Properties
    if (-not ($leftProps.Name -contains $name)) { return $false }
    if (-not (Test-DeepEqual $left.$name $right.$name)) { return $false }
  }
  return $true
}

function Invoke-McpProbe {
  param(
    [Parameter(Mandatory)][string]$Command,
    [string[]]$Arguments = @(),
    [hashtable]$Environment = @{},
    [int]$TimeoutSec = 60
  )
  if (-not (Test-Path -LiteralPath $script:ProbePath)) {
    return [pscustomobject]@{ Ok = $false; Count = 0; Tools = @(); Error = "Probe missing: $($script:ProbePath)" }
  }
  $node = Get-CommandPath node
  $saved = @{}
  $probeEnv = @{} + $Environment
  $probeEnv['MCP_PROBE_TIMEOUT_MS'] = [string]($TimeoutSec * 1000)
  foreach ($key in $probeEnv.Keys) {
    $saved[$key] = [Environment]::GetEnvironmentVariable($key, 'Process')
    [Environment]::SetEnvironmentVariable($key, [string]$probeEnv[$key], 'Process')
  }
  try {
    $lines = & $node $script:ProbePath $Command @Arguments 2>$null
    $text = @($lines) -join "`n"
    if (-not $text.Trim()) {
      return [pscustomobject]@{ Ok = $false; Count = 0; Tools = @(); Error = 'Probe produced no output' }
    }
    return ($text | ConvertFrom-Json)
  } catch {
    return [pscustomobject]@{ Ok = $false; Count = 0; Tools = @(); Error = $_.Exception.Message }
  } finally {
    foreach ($key in $saved.Keys) {
      [Environment]::SetEnvironmentVariable($key, $saved[$key], 'Process')
    }
  }
}
