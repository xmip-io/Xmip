# Dot-sourced by Xmip.psm1; the module supplies Read-XmipToml, Get-TomlValue, Get-TomlKey and
# Write-XmipStep. Import-Module ./Xmip.psm1 rather than running this file directly.

<#
.SYNOPSIS
    Reports and installs what a machine needs to run or build Xmip.

.DESCRIPTION
    prerequisite.toml declares what is needed; this decides what to do about it
    on the machine it is running on.

    PowerShell runs on Windows, Linux and macOS and the package manager differs
    on each, so nothing here assumes winget. The manifest declares a package per
    operating system and per manager, and this picks the one actually present.

    Reporting is the default. -Install acts, the same rule as Sync-XmipEstate:
    it installs what is missing and what is below its floor. With -Online it also
    checks the gallery's newest release and permits online acquisition. An optional
    toolchain is taken only with -IncludeOptional; without it, one absent is
    SKIPPED OPTIONAL and one below its floor OUTDATED OPTIONAL, and neither
    fails the run.

    It never elevates. Where a prerequisite needs administrative rights it says
    so and prints the command, because a setup script that silently runs
    elevated installers is the thing an estate blocks.

    PowerShell itself is the one prerequisite Xmip cannot install for you: this
    module is written in it, and Xmip.psd1 states the floor.

.EXAMPLE
    Import-Module -Name ./Xmip/Xmip.psd1
    Install-XmipPrerequisite -Role developer

.EXAMPLE
    Install-XmipPrerequisite -Role developer -Install -Online -WhatIf

.PARAMETER Online
    Permit online checks and acquisition through the configured developer tools.
    Without this switch no gallery or rustup update check is made and no package
    manager is asked to fetch software. This is tooling permission, not a node capability.

.PARAMETER ArchiveDirectory
    Screened local release archives, named by their SHA-256 followed by .zip or .tgz.
    A missing or mismatched archive is refused without an internet fallback.
#>
function Install-XmipPrerequisite {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [OutputType('Xmip.Prerequisite')]
    param(
        [ValidateSet('operator', 'developer', 'build')]
        [string] $Role = 'developer',

        # Report what is missing, or actually install it.
        [switch] $Install,

        [switch] $Online,

        [string] $ArchiveDirectory,

        [string] $ManifestPath = (Get-XmipEstateLayout).Prerequisite,

        [switch] $IncludeOptional,

        [switch] $PassThru
    )


    [hashtable] $reader = @{ Install = $Install; Online = $Online; Caller = $PSCmdlet }
    if (-not (Initialize-XmipPrerequisiteReader @reader)) {
        return
    }

    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new(
            "Prerequisite manifest not found: $ManifestPath", $ManifestPath)
    }

    $manifest = Read-XmipToml -Path $ManifestPath
    $os = Get-XmipOperatingSystem
    $manager = Get-XmipPackageManager -OperatingSystem $os
    $roles = Resolve-XmipRole -RoleTable (Get-TomlValue -Node $manifest -Name 'role') -Name $Role
    $prerequisites = Get-TomlValue -Node $manifest -Name 'prerequisite'

    [string] $managerName = $manager ? $manager : 'no package manager found'
    Write-XmipStep -Message "$os, $managerName, roles: $($roles -join ', ')"
    if (-not $Install) { Write-XmipStep -Message 'Reporting only. Add -Install to act.' }
    Write-Host -Object ''

    $results = [Collections.Generic.List[object]]::new()
    function Add-XmipPrerequisiteResult {
        [CmdletBinding()]
        [OutputType([void])]
        param(
            [Parameter(Mandatory)]
            [string] $Name,

            [Parameter(Mandatory)]
            [string] $Status,

            [Parameter()]
            [AllowEmptyString()]
            [string] $Detail = ''
        )

        $results.Add((New-XmipPrerequisiteResult -Name $Name -Status $Status -Detail $Detail))
    }

    foreach ($name in (Get-TomlKey -Node $prerequisites)) {
        $item = Get-TomlValue -Node $prerequisites -Name $name
        if (-not $roles.Contains([string](Get-TomlValue -Node $item -Name 'role'))) { continue }

        # Get-TomlValue, not PSObject.Properties: ConvertFrom-Toml returns an
        # IDictionary and PSObject.Properties does not enumerate its keys, so the
        # old membership tests were always false and -IncludeOptional did nothing.
        $optional = [bool](Get-TomlValue -Node $item -Name 'optional' -Default $false)
        $minimum = [string](Get-TomlValue -Node $item -Name 'minimum' -Default '')
        [string] $probe = [string](Get-TomlValue -Node $item -Name 'probe' -Default '')
        $found = Get-XmipCommandVersion -Probe $probe

        # Some installers keep what they install off PATH — LLVM's libclang,
        # Visual Studio's link.exe — so a probe by command reported them
        # missing on a machine that builds with them (2026-09-26). A platform
        # entry may name where an installed copy sits; wildcards and
        # %VARIABLES% are expanded, and the first path that exists is enough.
        if (-not $found) {
            $bySystem = Get-TomlValue -Node $item -Name $os -Default $null
            [object[]] $present = @(
                Get-TomlValue -Node $bySystem -Name 'present_path' -Default @()
            )

            foreach ($pattern in $present) {
                [string] $expanded = [Environment]::ExpandEnvironmentVariables([string]$pattern)
                $hit = Get-Item -Path $expanded -ErrorAction Ignore |
                    Select-Object -First 1
                if ($hit) { $found = "present at $($hit.FullName)"; break }
            }
        }

        # Probe before honoring optional. Optional means you need not have it,
        # not that any version will do — a machine with an older .NET installed
        # would otherwise build the GUI surfaces against it and never be told.
        # One below its floor goes on to what installs a missing one, so
        # -Install installs the current one and a report says how.
        [bool] $outdated = $false
        if ($found) {
            if (Test-XmipFloor -Name $name -Found $found -Minimum $minimum) {
                Write-Host -Object "PRESENT: $name  ($found)"
                Add-XmipPrerequisiteResult -Name $name -Status 'present' -Detail $found
            }
            elseif ($optional -and -not $IncludeOptional) {
                # Told, never blocking: every language but Rust is optional
                # (the owner, 2026-10-20), so an old Python on a machine that
                # only wants the Rust side must not refuse it.
                Write-Warning -Message ("OUTDATED OPTIONAL: $name is $found; " +
                    "Xmip requires $minimum or later where it is used. ADR-0021.")
                [string] $below = "$found < $minimum"
                Add-XmipPrerequisiteResult -Name $name -Status 'outdated-optional' -Detail $below
            }
            else {
                Write-Warning -Message ("OUTDATED: $name is $found; " +
                    "Xmip requires $minimum or later. ADR-0021.")
                [string] $below = "$found < $minimum"
                Add-XmipPrerequisiteResult -Name $name -Status 'outdated' -Detail $below
                $outdated = $true
            }
            if (-not $outdated) { continue }
        }

        if ($optional -and -not $IncludeOptional) {
            Write-Host -Object "SKIPPED OPTIONAL: $name (absent)"
            continue
        }

        # Gallery modules install by name and carry no per-system table.
        if ([string](Get-TomlValue -Node $item -Name 'source' -Default '') -eq 'psgallery') {
            $id = [string](Get-TomlValue -Node $item -Name 'id' -Default $name)
            # The gallery's newest is the floor while Xmip is designed.
            $module = Get-XmipGalleryModule -Id $id -Online:$Online
            [string] $newest = $module.Newest
            if ($module.Latest) { $minimum = $module.Latest }
            # A version that does not read as one is not good enough, rather
            # than a cast that throws (powershell-style.md 5a).
            [version] $have = $newest -as [version]
            [version] $need = $minimum -as [version]
            [bool] $good = $null -ne $have -and
            (-not $minimum -or ($null -ne $need -and $have -ge $need))

            if ($good) {
                Write-Host -Object "PRESENT: $name  ($newest)"
                Add-XmipPrerequisiteResult -Name $name -Status 'present' -Detail 'psgallery'
            }
            elseif ($outdated -and -not $Install) {
                Write-Host -Object (
                    "    Install-XmipPrerequisite -Install -Online obtains $id from the gallery")
            }
            elseif (-not $Install) {
                [string] $why = 'MISSING: {0}' -f $name

                if ($newest) {
                    $why = 'OUTDATED: {0} is {1}' -f $name, $newest
                }

                Write-Warning -Message "$why; Xmip requires $minimum or later. ADR-0021."
                [string] $status = $newest ? 'outdated' : 'missing'
                Add-XmipPrerequisiteResult -Name $name -Status $status -Detail 'psgallery'
            }
            elseif (-not $Online) {
                [string] $why = 'REFUSED: online acquisition requires -Online; ' +
                'supply a screened module on PSModulePath for offline use.'
                Write-Warning -Message "$name, $why"
                Add-XmipPrerequisiteResult -Name $name -Status 'unavailable' -Detail $why
            }
            elseif ($PSCmdlet.ShouldProcess($id, 'Install from the PowerShell Gallery')) {
                Write-Host -Object "INSTALL: $name"

                # The gallery named and trusted for this install, so nothing
                # prompts. PSResourceGet checks no publisher, so the
                # Microsoft-signed Pester 3 Windows ships no longer refuses
                # it, as it refused Install-Module without SkipPublisherCheck.
                [hashtable] $fromGallery = @{
                    Name            = $id
                    Repository      = 'PSGallery'
                    Scope           = 'CurrentUser'
                    TrustRepository = $true
                    AcceptLicense   = $true
                }

                Install-PSResource @fromGallery
                Add-XmipPrerequisiteResult -Name $name -Status 'installed' -Detail 'psgallery'
            }
            else {
                Add-XmipPrerequisiteResult -Name $name -Status 'would-install' -Detail 'psgallery'
            }
            continue
        }

        $spec = Get-TomlValue -Node $item -Name $os -Default $null
        if ($null -eq $spec) {
            Write-Host -Object "NOT APPLICABLE: $name on $os"
            Add-XmipPrerequisiteResult -Name $name -Status 'not-applicable' -Detail $os
            continue
        }

        $command = [string](Get-TomlValue -Node $spec -Name 'command' -Default '')
        if ($command) {
            Write-Warning -Message "MANUAL: $name -> $command"
            Add-XmipPrerequisiteResult -Name $name -Status 'manual' -Detail $command
            continue
        }

        [string] $package = ''

        if ($manager) {
            $package = [string](Get-TomlValue -Node $spec -Name $manager -Default '')
        }

        if (-not $package) {
            $fallback = [string](Get-TomlValue -Node $spec -Name 'fallback' -Default '')
            if ($fallback) {
                Write-Warning -Message (
                    "MANUAL: $name is not packaged for $manager on $os. See $fallback")
                Add-XmipPrerequisiteResult -Name $name -Status 'manual' -Detail $fallback
            }
            else {
                Write-Warning -Message "UNAVAILABLE: $name has no entry for $manager on $os"
                [string] $unpackaged = [string] $manager
                Add-XmipPrerequisiteResult -Name $name -Status 'unavailable' -Detail $unpackaged
            }
            continue
        }

        [string[]] $wingetArguments = @(
            'install'
            '--id', $package
            '--exact'
            '--accept-package-agreements'
            '--accept-source-agreements'
        )

        $arguments = switch ($manager) {
            'winget' { $wingetArguments }
            'brew' { @('install', $package) }
            'apt' { @('install', '-y', $package) }
            'dnf' { @('install', '-y', $package) }
            'zypper' { @('install', '-y', $package) }
            'pacman' { @('-S', '--noconfirm', $package) }
        }
        $override = [string](Get-TomlValue -Node $spec -Name 'override' -Default '')
        if ($override) { $arguments += @('--override', $override) }

        $line = "$manager $($arguments -join ' ')"
        $needsElevation = [bool](Get-TomlValue -Node $spec -Name 'elevation' -Default $false) -or
        ($os -eq 'linux' -and $manager -ne 'brew')

        if ($needsElevation) {
            Write-Warning -Message "NEEDS ELEVATION: $name"
            Write-Host -Object "    $line"
            Add-XmipPrerequisiteResult -Name $name -Status 'needs-elevation' -Detail $line
            continue
        }
        if (-not $Install) {
            if (-not $outdated) {
                Write-Warning -Message "MISSING: $name"
                Add-XmipPrerequisiteResult -Name $name -Status 'missing' -Detail $line
            }
            Write-Host -Object "    $line"
            continue
        }
        if (-not $Online) {
            [string] $why = 'REFUSED: package-manager acquisition requires -Online. ' +
            'Install the screened prerequisites through the local system package manager.'
            Write-Warning -Message "$name, $why"
            Add-XmipPrerequisiteResult -Name $name -Status 'unavailable' -Detail $why
            continue
        }
        if ($PSCmdlet.ShouldProcess($name, $line)) {
            Write-Host -Object "INSTALL: $name"
            # The exit code is the install's verdict: one that failed is a
            # line that blocks, and the rest still install (powershell-style.md
            # 5a). Until 2026-12-09 it went unread and was reported installed.
            $PSNativeCommandUseErrorActionPreference = $false
            & $manager @arguments | Out-Host

            if ($LASTEXITCODE -eq 0) {
                Add-XmipPrerequisiteResult -Name $name -Status 'installed' -Detail $line
            }
            else {
                [string] $failed = "$line exited $LASTEXITCODE"
                Write-Warning -Message "FAILED: $name, $failed"
                Add-XmipPrerequisiteResult -Name $name -Status 'failed' -Detail $failed
            }
        }
        else { Add-XmipPrerequisiteResult -Name $name -Status 'would-install' -Detail $line }
    }

    # The Rust toolchain's channel and components, a second step: rustup
    # installs the toolchain, and the components come from rustup rather than
    # from any package manager (Install-XmipRustToolchain.ps1). Then the event
    # source the audit fallback writes under (ADR-0062), the RocksDB library
    # every build under the root links (.cargo/config.toml), and the archived
    # tools (Install-XmipArchive.ps1).
    [hashtable] $rust = @{
        Rust    = Get-TomlValue -Node $prerequisites -Name 'rust' -Default $null
        Role    = @($roles)
        Install = $Install
        Caller  = $PSCmdlet
    }
    [hashtable] $source = @{
        Manifest     = $manifest
        ManifestPath = $ManifestPath
        Role         = @($roles)
        Install      = $Install
        Caller       = $PSCmdlet
    }
    [hashtable] $archives = $source.Clone()
    $archives.Online = $Online
    $archives.ArchiveDirectory = $ArchiveDirectory
    $archives.IncludeOptional = $IncludeOptional

    [object[]] $stepped = @(
        Install-XmipRustToolchain @rust -Online:$Online
        Install-XmipEventSource @source
        Install-XmipNativeLibrary @source -Offline:(-not $Online)
        Install-XmipArchive @archives
    )
    $results.AddRange($stepped)

    Write-Host -Object ''
    [string] $summary = $results | Group-Object -Property status |
        Join-String -Separator '  ' -Property { "$($_.Name)=$($_.Count)" }
    Write-XmipStep -Message "Prerequisites: $summary"

    if ($PassThru) { Write-Output -InputObject $results }

    # A machine below the floor is not a machine Xmip runs on. Reporting it and
    # returning success would make the floor advisory, which is exactly what
    # ADR-0021 rejects: the caller, and CI, must be able to tell from the
    # outcome and not from reading the output.
    [string[]] $unmet = 'outdated', 'missing', 'unavailable', 'failed'
    [object[]] $blocking = @($results | Where-Object { $_.status -in $unmet })
    if ($blocking.Count -gt 0) {
        [string] $detail = $blocking | Join-String -Separator ', ' -Property {
            "$($_.name) ($($_.status))"
        }
        [string] $refusal = "Xmip prerequisites are not satisfied: $detail. " +
        'ADR-0021: current platforms only.'

        Write-Error -Message $refusal -ErrorAction Stop
    }
}
