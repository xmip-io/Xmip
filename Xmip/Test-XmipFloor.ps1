<#
.SYNOPSIS
    What this machine is, what it has, whether a version is new enough or
    current, and which roles a role implies.

.DESCRIPTION
    Nested inside Install-XmipPrerequisite until 2026-09-22, when that function
    was 400 lines and its file 434 against the 400 the estate allows. None of
    these read anything from it; Record, which writes its results, stays.

    Style: doc/governance/powershell-style.md
#>

using namespace System.Collections.Generic

function Get-XmipOperatingSystem {
    <#
        The operating system this runs on, by the name the manifest uses:
        windows, macos or linux.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param()

    if ($IsWindows) { return 'windows' }
    if ($IsMacOS) { return 'macos' }
    if ($IsLinux) { return 'linux' }
    throw [System.PlatformNotSupportedException]::new(
        'Unrecognized operating system. Xmip tooling supports Windows, Linux and macOS.')
}

function Get-XmipPackageManager {
    <#
        The package manager on PATH for an operating system, or $null where
        none is.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter()]
        [string] $OperatingSystem
    )

    # The first manager on PATH wins. The order is deliberate: a machine with
    # both apt and dnf is unusual, and apt is the likelier intent on such a box.
    [string[]] $candidates = switch ($OperatingSystem) {
        'windows' { @('winget') }
        'macos' { @('brew') }
        'linux' { @('apt', 'dnf', 'zypper', 'pacman') }
    }
    foreach ($candidate in $candidates) {
        if (Get-Command -Name $candidate -ErrorAction Ignore) { return $candidate }
    }
    return $null
}

function Get-XmipCommandVersion {
    <#
        The first line a probe's command says to --version; 'present' where it
        is on PATH and cannot be run; $null where it is not on PATH.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter()]
        [AllowEmptyString()]
        [AllowNull()]
        [string] $Probe
    )

    if (-not $Probe) { return $null }
    [string] $name = ($Probe -split '\s+')[0]
    if (-not (Get-Command -Name $name -ErrorAction Ignore)) { return $null }
    # What it says is the answer, whatever its exit code (powershell-style.md 5a).
    $PSNativeCommandUseErrorActionPreference = $false
    try { return (& $name --version 2>$null | Select-Object -First 1) }
    catch [System.Management.Automation.ApplicationFailedException] { return 'present' }
}

function Get-XmipReportedVersion {
    <#
        Extracts a comparable version from whatever a tool prints for
        --version. The shapes differ and few of them are a bare version:

            pwsh    PowerShell 7.7.0-rc.1
            dotnet  11.0.100
            git     git version 2.45.1
            rustup  rustup 1.27.1 (28d1352db 2026-03-05)

        Returns $null when there is nothing comparable, which the caller
        must treat as unverifiable rather than as a failure.
    #>
    [CmdletBinding()]
    [OutputType([version])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [AllowNull()]
        [string] $Text
    )

    if ([string]::IsNullOrWhiteSpace($Text)) {
        return $null
    }

    [regex] $pattern = [regex]::new('\d+(?:\.\d+)+')
    [System.Text.RegularExpressions.Match] $match = $pattern.Match($Text)

    if ($match.Success -eq $false) {
        return $null
    }

    # Five parts, or a part past Int32, is no version: tested, not caught.
    [version] $version = $null

    if ([version]::TryParse($match.Value, [ref] $version)) {
        return $version
    }

    return $null
}

function Test-XmipFloor {
    <#
        ADR-0021 is enforced here, not stated in a comment. A prerequisite
        that declares a minimum and reports a lower version is a failure,
        not a warning, and not something the caller can miss.

        Returns $true when the floor is satisfied or cannot be evaluated.
        Returns $false only when a version was read and is genuinely below
        the floor.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [AllowNull()]
        [string] $Found,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Minimum
    )

    if ([string]::IsNullOrWhiteSpace($Minimum)) {
        return $true
    }

    [version] $actual = Get-XmipReportedVersion -Text $Found

    if ($null -eq $actual) {
        Write-Warning -Message ("UNVERIFIABLE: $Name reports '$Found', " +
            "which carries no version to compare against $Minimum.")
        return $true
    }

    # A floor may be written the way a person says it: Java's is "21", and
    # [version] needs two components, so [version]'21' throws. Before
    # 2026-09-19 that exception ended the whole run at the first such
    # entry, and every prerequisite after it went unreported — javac was
    # installed, and python and libudev were never reached. A floor this
    # cannot read is the manifest's defect and is said so (ADR-0055); it
    # never stops the machine being surveyed.
    [string] $floor = $Minimum.Trim()

    # A preview floor, while Xmip adopts previews (CONTRIBUTING): DSC's is
    # 3.4.0-preview.3, and its preview.2 is below it, which the numbers
    # alone cannot tell. Such a floor is compared as a semantic version, and
    # a release is above every preview of it.
    if ($floor -match '^\d+\.\d+\.\d+-') {
        return Test-XmipPreviewFloor -Name $Name -Found $Found -Floor $floor
    }

    if ($floor -match '^\d+$') {
        $floor = "$floor.0"
    }

    [version] $required = $null

    if (-not [version]::TryParse($floor, [ref] $required)) {
        Write-Warning -Message "UNREADABLE FLOOR: $Name declares '$Minimum', which is no version."
        return $true
    }

    # A release floor is above every preview of that release, whose numbers
    # alone are the floor's: .NET's floor became 11.0.100 on 2026-11-12, and
    # its release candidate, 11.0.100-rc.3.26522.148, reads 11.0.100.
    if ($actual -eq $required -and $floor -match '^\d+\.\d+\.\d+$') {
        return Test-XmipPreviewFloor -Name $Name -Found $Found -Floor $floor
    }

    return $actual -ge $required
}

function Test-XmipPreviewFloor {
    <#
        Test-XmipFloor for a floor with a preview label, 3.4.0-preview.3,
        and for a release floor a version meets in numbers alone: the
        version a tool reports, its label included, compared as a semantic
        version. Returns $true where none can be read, as Test-XmipFloor
        does.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [AllowNull()]
        [string] $Found,

        [Parameter(Mandatory)]
        [string] $Floor
    )

    [semver] $required = $null

    if (-not [semver]::TryParse($Floor, [ref] $required)) {
        Write-Warning -Message "UNREADABLE FLOOR: $Name declares '$Floor', which is no version."
        return $true
    }

    [regex] $pattern = [regex]::new('\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?')
    [System.Text.RegularExpressions.Match] $match = $pattern.Match([string] $Found)
    [semver] $actual = $null

    if (-not $match.Success -or -not [semver]::TryParse($match.Value, [ref] $actual)) {
        Write-Warning -Message ("UNVERIFIABLE: $Name reports '$Found', " +
            "which carries no version to compare against $Floor.")
        return $true
    }

    return $actual -ge $required
}

function Resolve-XmipRole {
    <#
        The role asked for and every role it includes, transitively. Roles
        are cumulative and declared in the manifest, not here.
    #>
    [CmdletBinding()]
    [OutputType([List[string]])]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        $RoleTable,

        [Parameter(Mandatory)]
        [string] $Name
    )

    [List[string]] $seen = [List[string]]::new()
    [Stack[string]] $pending = [Stack[string]]::new()
    $pending.Push($Name)

    while ($pending.Count -gt 0) {
        [string] $current = $pending.Pop()

        if ($seen.Contains($current)) {
            continue
        }

        $seen.Add($current)
        $role = Get-TomlValue -Node $RoleTable -Name $current

        # Pushed last first, so they are walked in the order they are declared.
        [object[]] $includes = @(Get-TomlValue -Node $role -Name 'include' -Default @())

        for ([int] $index = $includes.Count - 1; $index -ge 0; $index--) {
            if ($includes[$index]) {
                $pending.Push([string] $includes[$index])
            }
        }
    }

    return $seen
}

function Get-XmipGalleryModule {
    <#
        A PowerShell Gallery module: the newest version installed, empty where
        none is, and the gallery's newest release, the floor while Xmip is
        designed (CONTRIBUTING). Only -Online asks the gallery. Otherwise Latest
        stays empty and the installed version is compared with the declared floor.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Id,

        [switch] $Online
    )

    [string] $newest = Get-Module -ListAvailable -Name $Id |
        Sort-Object -Property Version -Descending |
        Select-Object -First 1 -ExpandProperty Version
    [string] $latest = ''
    # The gallery named: PSResourceGet asks every registered repository in
    # turn otherwise. Silence, offline or a name it lacks, is an answer
    # tested here, not an error caught (powershell-style.md 5a).
    $released = $null
    if ($Online) {
        $released = Find-PSResource -Name $Id -Repository PSGallery -ErrorAction Ignore |
            Select-Object -First 1
    }

    if ($null -ne $released) {
        $latest = [string] $released.Version
    }
    elseif ($Online) {
        Write-Host -Object "    the gallery did not answer; $Id is judged by its declared floor"
    }

    [pscustomobject]@{
        Id     = $Id
        Newest = $newest
        Latest = $latest
    }
}
