<#
.SYNOPSIS
    Where cargo puts a build its arguments ask for: the target directory,
    the triple's folder and the profile's, `measured` among them.

.DESCRIPTION
    Apart from New-XmipPackage.ps1 since 2026-11-20: the service's build,
    the package's and the System Tests' service read it.

    Style: doc/governance/powershell-style.md
#>

function Get-XmipPackageBinary {
    <#
        .SYNOPSIS
            Where cargo puts the build its arguments ask for — the target
            directory, and under it the triple's folder with --target and the
            profile's — and the architecture it is for.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $CargoArgument
    )

    [string] $triple = Get-XmipCargoTarget -CargoArgument $CargoArgument

    # The triple's architecture where one is given, else this machine's.
    [string] $os = [Runtime.InteropServices.RuntimeInformation]::OSArchitecture
    [bool] $arm = $triple ? $triple -like 'aarch64-*' : $os -eq 'Arm64'
    [string] $architecture = $arm ? 'arm64' : 'x64'

    # cargo's folder for the profile: `--profile <name>` builds in <name>
    # (`measured` among them), `dev` and no profile in debug.
    [int] $named = [Array]::IndexOf($CargoArgument, '--profile')
    [string] $profileName = if ($named -ge 0 -and $named + 1 -lt $CargoArgument.Count -and
        $CargoArgument[$named + 1] -ne 'dev') {
        $CargoArgument[$named + 1]
    }
    elseif ($CargoArgument -contains '--release') { 'release' }
    else { 'debug' }
    [string] $target = (Get-XmipEstateLayout -Root $Root).Build

    [string] $folder = $triple ? "$triple/$profileName" : $profileName

    [pscustomobject] @{
        Target       = $target
        Folder       = $folder
        Architecture = $architecture
    }
}


function Get-XmipCargoTarget {
    <#
        .SYNOPSIS
            The requested target triple, or an empty string for a native build.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $CargoArgument = @()
    )

    [int] $at = [Array]::IndexOf($CargoArgument, '--target')

    if ($at -ge 0 -and $at + 1 -lt $CargoArgument.Count) {
        return $CargoArgument[$at + 1]
    }

    foreach ($word in $CargoArgument) {
        if ($word.StartsWith('--target=', [StringComparison]::Ordinal)) {
            return $word.Substring('--target='.Length)
        }
    }

    return [string] $env:CARGO_BUILD_TARGET
}


function Get-XmipBuildPlatform {
    <#
        .SYNOPSIS
            Platform differences for the requested build, independent of the site's roles.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $CargoArgument = @()
    )

    [string] $triple = Get-XmipCargoTarget -CargoArgument $CargoArgument

    if ($triple) {
        $system = $triple
    }
    elseif ($IsWindows) {
        $system = 'windows'
    }
    elseif ($IsLinux) {
        $system = 'linux'
    }
    elseif ($IsMacOS) {
        $system = 'darwin'
    }
    else {
        $system = 'unknown'
    }

    switch -Regex ($system) {
        '(^|-)windows(-|$)' {
            return 'Windows runtime | TCP via Winsock | local named pipes | ' +
            'Unix socket transport unavailable in this Rust implementation'
        }
        '(^|-)linux(-|$)' {
            return 'Linux runtime | local named pipes via FIFOs | Unix socket transport available'
        }
        '(^|-)darwin$' {
            return 'macOS | development and Operations only | no runtime deployment'
        }
        default {
            return "Platform $system | runtime capabilities unverified"
        }
    }
}
