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

    [int] $at = [Array]::IndexOf($CargoArgument, '--target')
    [string] $triple = $at -ge 0 -and $at + 1 -lt $CargoArgument.Count ?
    $CargoArgument[$at + 1] : ''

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
