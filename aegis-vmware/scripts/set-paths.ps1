# aegis-vmware: set and validate the two provisioning paths, then re-register clients.
# No hardcoded drive, user, or install path: everything is resolved from parameters,
# the existing environment, or the current user profile.
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$VmRoot = $env:VM_ROOT,
    [string]$IsoLibrary = $env:ISO_LIBRARY,
    [ValidateSet('User', 'Process')]
    [string]$Scope = 'User',
    [switch]$NoRegister,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Resolve-FullPath([string]$Path) {
    if ([string]::IsNullOrWhiteSpace($Path)) { return $null }
    $expanded = [Environment]::ExpandEnvironmentVariables($Path.Trim().Trim('"'))
    if ($expanded -eq '~') { $expanded = $env:USERPROFILE }
    elseif ($expanded.StartsWith('~\')) { $expanded = Join-Path $env:USERPROFILE $expanded.Substring(2) }
    return [IO.Path]::GetFullPath($expanded).TrimEnd('\', '/')
}

function Assert-SafeDirectory([string]$Path, [string]$Label) {
    $full = Resolve-FullPath $Path
    if (-not $full) { throw "$Label is empty. Pass -$Label <path> or set the matching environment variable." }

    if ($full.StartsWith('\\')) {
        if (-not $Force) { throw "$Label points to a network share ($full). VMware stalls on network storage; pass -Force only if you accept that." }
    }

    $root = [IO.Path]::GetPathRoot($full)
    if ($root -and ($full.TrimEnd('\', '/') -eq $root.TrimEnd('\', '/'))) {
        throw "$Label must not be a drive root ($full). Use a dedicated directory."
    }

    if ($root -match '^([A-Za-z]):') {
        $letter = $Matches[1]
        $partition = Get-Partition -DriveLetter $letter -ErrorAction SilentlyContinue
        if ($partition) {
            $disk = Get-Disk -Number $partition.DiskNumber -ErrorAction SilentlyContinue
            if ($disk -and $disk.BusType -in @('USB', 'SD', 'MMC')) {
                if (-not $Force) {
                    throw "$Label is on removable media ($($disk.BusType): $full). VMware installs fail with guest I/O errors on such disks; pass -Force to override."
                }
                Write-Warning "$Label is on $($disk.BusType) media: $full"
            }
        }
    }

    if (-not (Test-Path -LiteralPath $full)) {
        if ($PSCmdlet.ShouldProcess($full, "create $Label directory")) {
            New-Item -ItemType Directory -Force -Path $full | Out-Null
        }
    }

    $probe = Join-Path $full ('.aegis-write-test-{0}' -f $PID)
    try {
        [IO.File]::WriteAllText($probe, 'ok')
        Remove-Item -LiteralPath $probe -Force
    } catch {
        throw "$Label is not writable ($full): $($_.Exception.Message)"
    }

    return $full
}

$vmRootFull = Assert-SafeDirectory $VmRoot 'VmRoot'
$isoFull = Assert-SafeDirectory $IsoLibrary 'IsoLibrary'

if (-not $PSCmdlet.ShouldProcess("$Scope environment", 'set VM_ROOT and ISO_LIBRARY')) {
    Write-Host ("VmRoot     : {0}" -f $vmRootFull)
    Write-Host ("IsoLibrary : {0}" -f $isoFull)
    return
}

$env:VM_ROOT = $vmRootFull
$env:ISO_LIBRARY = $isoFull

if ($Scope -eq 'User') {
    [Environment]::SetEnvironmentVariable('VM_ROOT', $vmRootFull, 'User')
    [Environment]::SetEnvironmentVariable('ISO_LIBRARY', $isoFull, 'User')
}

Write-Host '=== aegis-vmware paths ===' -ForegroundColor Cyan
Write-Host ("Scope      : {0}" -f $Scope)
Write-Host ("VmRoot     : {0}" -f $vmRootFull)
Write-Host ("IsoLibrary : {0}" -f $isoFull)

if (-not $NoRegister) {
    $register = Join-Path $PSScriptRoot 'register-clients.ps1'
    if (-not (Test-Path -LiteralPath $register)) { throw "register-clients.ps1 not found next to this script: $register" }
    & $register -VmRoot $vmRootFull -IsoLibrary $isoFull
    if ($LASTEXITCODE -ne 0) { throw "Client registration failed with exit code $LASTEXITCODE" }
}

Write-Host ''
Write-Host 'CLI-managed clients (Hermes, agy) keep their own env entries.' -ForegroundColor Yellow
Write-Host 'Re-add vmware-provision with the new VM_ROOT/ISO_LIBRARY, then restart any GUI client.'
Write-Host 'Verification: scripts/health.ps1 -Clients ; then list_isos and list_vms in the client.'
