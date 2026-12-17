<#
.SYNOPSIS
  Read-only fleet audit: which AI clients exist, which skills they resolve,
  and whether any symlink is dead. Writes nothing.

.NOTES
  No hardcoded absolute paths. Everything resolves from the environment.
  Exit 0 = clean, 1 = problems found.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$Home_    = $env:USERPROFILE
$Local_   = $env:LOCALAPPDATA
$Central  = Join-Path $Home_ '.agents\skills'

$Clients = [ordered]@{
  opencode       = @{ cli='opencode';     dir="$Home_\.config\opencode";         skills="$Home_\.config\opencode\skills" }
  commandcode    = @{ cli='commandcode';  dir="$Home_\.commandcode";             skills="$Home_\.commandcode\skills" }
  hermes         = @{ cli='hermes';       dir="$Local_\hermes";                  skills="$Local_\hermes\skills" }
  agy            = @{ cli='agy';          dir="$Home_\.gemini\antigravity-cli";   skills="$Home_\.gemini\antigravity-cli\skills" }
  antigravity    = @{ cli=$null;          dir="$Home_\.gemini\antigravity";       skills="$Home_\.gemini\antigravity\skills" }
  antigravityide = @{ cli=$null;          dir="$Home_\.gemini\antigravity-ide";   skills="$Home_\.gemini\antigravity-ide\skills" }
  gemini         = @{ cli='gemini';       dir="$Home_\.gemini";                  skills="$Home_\.gemini\skills" }
  codex          = @{ cli='codex';        dir="$Home_\.codex";                   skills="$Home_\.codex\skills" }
  claude         = @{ cli='claude';       dir="$Home_\.claude";                  skills="$Home_\.claude\skills" }
  cursor         = @{ cli='cursor';       dir="$Home_\.cursor";                  skills="$Home_\.cursor\skills" }
  goose          = @{ cli='goose';        dir="$Home_\.config\goose";            skills="$Home_\.config\goose\skills" }
  crush          = @{ cli='crush';        dir="$Home_\.config\crush";            skills="$Home_\.config\crush\skills" }
  kilo           = @{ cli='kilo';         dir="$Home_\.config\kilo";             skills="$Home_\.config\kilo\skills" }
  devin          = @{ cli='devin';        dir="$Home_\.config\devin";            skills="$Home_\.config\devin\skills" }
}

$problems = 0

# A skills directory holds more than skills: category folders, a skill's own
# subdirectories and hidden state. Only a directory with SKILL.md is a skill.
function Test-SkillDir([string]$path) { Test-Path -LiteralPath (Join-Path $path 'SKILL.md') }
function Test-Link($item) { $item.LinkType -eq 'SymbolicLink' -or $item.LinkType -eq 'Junction' }

Write-Host "=== Clients ===" -ForegroundColor Cyan
$present = @()
foreach ($name in $Clients.Keys) {
  $c = $Clients[$name]
  if (-not (Test-Path -LiteralPath $c.dir)) { continue }
  $present += $name
  $exe = if ($c.cli) { (Get-Command $c.cli -ErrorAction SilentlyContinue).Source } else { $null }
  $skillCount = if (Test-Path -LiteralPath $c.skills) {
    @(Get-ChildItem $c.skills -Directory -ErrorAction SilentlyContinue | Where-Object { Test-SkillDir $_.FullName }).Count
  } else { 0 }
  Write-Host ("{0,-16} cli={1,-40} skills={2}" -f $name, ($(if($exe){$exe}else{'(gui)'})), $skillCount)
}

if (-not (Test-Path -LiteralPath $Central)) {
  Write-Host "Canonical skill root missing: $Central" -ForegroundColor Red
  exit 1
}
$canonical = @(Get-ChildItem $Central -Directory | Where-Object { Test-SkillDir $_.FullName } | Select-Object -ExpandProperty Name)
Write-Host "`n=== Canonical skills: $($canonical.Count) ===" -ForegroundColor Cyan

Write-Host "`n=== Broken symlinks ===" -ForegroundColor Cyan
$broken = 0
foreach ($name in $present) {
  $skillsDir = $Clients[$name].skills
  if (-not (Test-Path -LiteralPath $skillsDir)) { continue }
  Get-ChildItem $skillsDir -Directory -ErrorAction SilentlyContinue |
    Where-Object { Test-Link $_ } |
    ForEach-Object {
      if (-not (Test-Path -LiteralPath $_.FullName)) {
        Write-Host ("BROKEN {0}" -f $_.FullName) -ForegroundColor Red
        $broken++
      }
    }
}
if ($broken -eq 0) { Write-Host "none" -ForegroundColor Green } else { $problems += $broken }

Write-Host "`n=== Skills missing per client ===" -ForegroundColor Cyan
$missingTotal = 0
foreach ($name in $present) {
  $skillsDir = $Clients[$name].skills
  if (-not (Test-Path -LiteralPath $skillsDir)) { continue }
  $missing = @($canonical | Where-Object { -not (Test-Path -LiteralPath (Join-Path $skillsDir "$_\SKILL.md")) })
  if ($missing.Count -gt 0) {
    $sample = ($missing | Select-Object -First 8) -join ', '
    Write-Host ("{0}: {1} missing -> {2}" -f $name, $missing.Count, $sample) -ForegroundColor Yellow
    $missingTotal += $missing.Count
  }
}
if ($missingTotal -eq 0) { Write-Host "none" -ForegroundColor Green } else { $problems += $missingTotal }

Write-Host "`n=== Copies instead of links (drift risk) ===" -ForegroundColor Cyan
$copiesTotal = 0
foreach ($name in $present) {
  $skillsDir = $Clients[$name].skills
  if (-not (Test-Path -LiteralPath $skillsDir)) { continue }
  Get-ChildItem $skillsDir -Directory -ErrorAction SilentlyContinue |
    Where-Object { -not (Test-Link $_) -and (Test-SkillDir $_.FullName) -and ($canonical -contains $_.Name) } |
    ForEach-Object {
      Write-Host ("COPY {0}" -f $_.FullName) -ForegroundColor Yellow
      $copiesTotal++
    }
}
if ($copiesTotal -eq 0) { Write-Host "none" -ForegroundColor Green } else { $problems += $copiesTotal }

Write-Host ""
if ($problems -eq 0) {
  Write-Host "AUDIT CLEAN" -ForegroundColor Green
  exit 0
}
Write-Host "AUDIT FOUND $problems PROBLEM(S)" -ForegroundColor Red
exit 1
