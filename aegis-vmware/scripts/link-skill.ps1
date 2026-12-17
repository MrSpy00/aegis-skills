# aegis-vmware: link the canonical skill into every detected client.
# Never deletes a client's real directory unless -ReplaceCopies is explicit.
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [string]$Source,
  [switch]$ReplaceCopies,
  [switch]$Json
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\common.ps1')

$canonical = if ($Source) { [IO.Path]::GetFullPath($Source) } else { Split-Path -Parent $PSScriptRoot }
if (-not (Test-Path -LiteralPath (Join-Path $canonical 'SKILL.md'))) {
  throw "Canonical skill missing SKILL.md: $canonical"
}

$skillName = Split-Path -Leaf $canonical
$front = Get-Content -LiteralPath (Join-Path $canonical 'SKILL.md') -TotalCount 10
$declared = $null
foreach ($line in $front) {
  if ($line -match '^name:\s*(.+?)\s*$') { $declared = $Matches[1].Trim().Trim('"').Trim("'"); break }
}
if (-not $declared) { throw "SKILL.md has no frontmatter name: $canonical" }
if ($declared -ne $skillName) {
  throw "Frontmatter name '$declared' does not match directory '$skillName'"
}

$rows = New-Object System.Collections.Generic.List[object]
function Add-Row([string]$Client, [string]$Status, [string]$Detail) {
  $rows.Add([pscustomobject]@{ Client = $Client; Status = $Status; Detail = $Detail })
}

$fleet = Get-ClientFleet
foreach ($client in $fleet | Where-Object Present) {
  $skillsDir = $client.Skills
  $link = Join-Path $skillsDir $skillName
  try {
    if (-not (Test-Path -LiteralPath $skillsDir)) {
      if ($PSCmdlet.ShouldProcess($skillsDir, 'create skills directory')) {
        New-Item -ItemType Directory -Force -Path $skillsDir | Out-Null
      }
    }

    $resolved = Test-Path -LiteralPath (Join-Path $link 'SKILL.md')
    $exists = $false
    $isLink = $false
    try {
      $attrs = [IO.File]::GetAttributes($link)
      $exists = $true
      $isLink = [bool]($attrs -band [IO.FileAttributes]::ReparsePoint)
    } catch {
      $item = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
      if ($item) { $exists = $true; $isLink = $true }
    }

    if ($exists -and $resolved) {
      if ($isLink) {
        $item = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
        $target = $null
        if ($item -and $item.PSObject.Properties.Name -contains 'Target') { $target = @($item.Target)[0] }
        if (-not $target -or ([IO.Path]::GetFullPath($target) -eq [IO.Path]::GetFullPath($canonical))) {
          Add-Row $client.Name 'present' $link
          continue
        }
        if (-not $PSCmdlet.ShouldProcess($link, "relink to $canonical")) { continue }
        Remove-Item -LiteralPath $link -Force
      } elseif (-not $ReplaceCopies) {
        Add-Row $client.Name 'conflict' "$link (real directory; use -ReplaceCopies)"
        continue
      } else {
        if (-not $PSCmdlet.ShouldProcess($link, 'move existing copy to backup')) { continue }
        $backup = "$link.bak-$(Get-Date -Format 'yyyyMMddHHmmssfff')"
        Move-Item -LiteralPath $link -Destination $backup
      }
    } elseif ($exists) {
      if (-not $PSCmdlet.ShouldProcess($link, 'remove stale link')) { continue }
      Remove-Item -LiteralPath $link -Force -Recurse
    }

    if (-not $PSCmdlet.ShouldProcess($link, "link $skillName")) { continue }
    try {
      New-Item -ItemType SymbolicLink -Path $link -Target $canonical -ErrorAction Stop | Out-Null
      Add-Row $client.Name 'linked' $link
    } catch {
      Copy-Item -LiteralPath $canonical -Destination $link -Recurse -Force
      Add-Row $client.Name 'copied' "$link (symlink unavailable: $($_.Exception.Message))"
    }
  } catch {
    Add-Row $client.Name 'failed' $_.Exception.Message
  }
}

$failed = @($rows | Where-Object { $_.Status -in @('failed', 'broken', 'conflict') })
$result = [pscustomobject]@{
  Ok        = ($failed.Count -eq 0)
  Canonical = $canonical
  Name      = $skillName
  Clients   = $rows.ToArray()
}

if ($Json) {
  $result | ConvertTo-Json -Depth 10
  if ($result.Ok) { exit 0 } else { exit 1 }
}

Write-Host '=== aegis-vmware skill links ===' -ForegroundColor Cyan
Write-Host ("Canonical : {0}" -f $canonical)
Write-Host ("Name      : {0}" -f $skillName)
Write-Host ''
$rows | Format-Table Client, Status, Detail -AutoSize
if ($result.Ok) {
  Write-Host 'SKILL LINKS OK' -ForegroundColor Green
  exit 0
}
Write-Host 'SKILL LINKS INCOMPLETE' -ForegroundColor Red
exit 1
