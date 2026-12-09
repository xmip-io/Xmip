<#
    Dot-sourced by Xmip.psm1. Style: doc/governance/powershell-style.md
#>

function Get-XmipUserModulePath {
    <#
        The per-user module directory PowerShell searches, taken from
        PSModulePath rather than assumed. On Windows that is normally
        Documents\PowerShell\Modules; on Linux and macOS it is
        ~/.local/share/powershell/Modules. Neither is hard-coded here, because
        OneDrive redirection moves the Windows one and a hard-coded path would
        link into a directory nothing searches.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param()

    # Not $home: that is PowerShell's own, read-only in every scope, and
    # assigning it failed under 'Stop' (2026-12-09).
    [string] $own = [Environment]::GetFolderPath([Environment+SpecialFolder]::UserProfile)
    [string[]] $candidates = $env:PSModulePath -split [IO.Path]::PathSeparator

    foreach ($candidate in $candidates) {
        if ([string]::IsNullOrWhiteSpace($candidate)) {
            continue
        }

        if ($candidate.StartsWith($own, [StringComparison]::OrdinalIgnoreCase)) {
            return $candidate
        }
    }

    throw [System.InvalidOperationException]::new(
        'No per-user directory found on PSModulePath. Xmip cannot decide where to link itself.')
}


function Install-XmipModule {
    <#
    .SYNOPSIS
        Links this module into your per-user module directory so that
        Import-Module Xmip works from anywhere.

    .DESCRIPTION
        Creates a directory link from the per-user module directory to the copy
        in this repository. A link rather than a copy, deliberately: edits in the
        repository are live in the next session, and there is never a second
        version of the module to wonder about.

        On Windows a junction is used rather than a symbolic link, because a
        junction needs no elevation and no Developer Mode. On Linux and macOS a
        symbolic link is used.

        Run once, by path. Everything after that is Import-Module Xmip.

    .EXAMPLE
        Import-Module -Name ./Xmip/Xmip.psd1
        Install-XmipModule

    .EXAMPLE
        Install-XmipModule -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType([void])]
    param(
        # Replace an existing link or directory of the same name.
        [Parameter()]
        [switch] $Force
    )


    [string] $source = $PSScriptRoot
    [string] $modulePath = Get-XmipUserModulePath
    [string] $target = Join-Path -Path $modulePath -ChildPath 'Xmip'

    Write-XmipStep -Message "Linking $target to $source"

    if (Test-Path -LiteralPath $target) {
        [System.IO.DirectoryInfo] $existing = [System.IO.DirectoryInfo]::new($target)
        [bool] $isLink = ($null -ne $existing.LinkTarget)

        if (-not $isLink -and -not $Force) {
            throw [System.InvalidOperationException]::new(
                "$target exists and is a real directory, not a link. Move it, or pass -Force.")
        }

        if (-not $PSCmdlet.ShouldProcess($target, 'Remove the existing module directory')) {
            return
        }

        Remove-Item -LiteralPath $target -Recurse -Force
    }

    if (-not (Test-Path -LiteralPath $modulePath)) {
        if ($PSCmdlet.ShouldProcess($modulePath, 'Create the per-user module directory')) {
            $null = New-Item -ItemType Directory -Path $modulePath -Force
        }
    }

    # Junction on Windows: no elevation, no Developer Mode. SymbolicLink
    # elsewhere, where it needs neither.
    [string] $linkType = $IsWindows ? 'Junction' : 'SymbolicLink'

    if (-not $PSCmdlet.ShouldProcess($target, "Create $linkType to $source")) {
        return
    }

    [hashtable] $link = @{
        ItemType = $linkType
        Path     = $target
        Value    = $source
    }

    $null = New-Item @link

    Write-XmipStep -Message 'Linked. Import-Module Xmip now works from any location.'
}
