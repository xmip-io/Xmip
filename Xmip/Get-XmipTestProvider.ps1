#requires -PSEdition Core
#requires -Version 7.7.0

<#
.SYNOPSIS
    The providers whose two standard suites every estate has, and the
    provider a module is: what <Provider>.Core and <Provider>.Internal run.

.DESCRIPTION
    The owner, 2026-12-08: "everyone else has <Provider>.Core,
    <Provider>.Internals and <Provider>.[What ever they want]" (ADR-0059,
    amendment 2026-12-08). Every provider that declares modules in the
    estate's architecture.toml, Xmip's own and a third party's alike, has
    <Provider>.Core, its Pester suite, and <Provider>.Internal, its modules'
    own tests by -Test <module path>, by convention and with nothing
    declared; beyond those a provider declares suites of its own under
    test/suite. A provider is told by what the estate declares, the
    xmip.<provider> table holding modules, and a module by the repository it
    is, xmip-<provider>-<...> (ADR-0011), never by where it is mounted.

    Style: doc/governance/powershell-style.md
#>


function Get-XmipTestProvider {
    <#
        .SYNOPSIS
            Every provider that declares modules in architecture.toml, Xmip's
            own first: its name as a suite spells it, its key in the file and
            the folder its Pester suite is in.

        .DESCRIPTION
            Xmip's Pester suite is the estate root's test folder; another
            provider's is test/<provider>, where its test repositories mount
            beside Xmip's test/core (architecture.toml, xmip.core.test). Core
            is returned whatever the file says, so the estate's own gate runs
            where the file cannot be read.

        .PARAMETER Root
            The estate's root. Defaults to the repository this module is in.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter()]
        [string] $Root
    )

    if ([string]::IsNullOrWhiteSpace($Root)) {
        $Root = Get-XmipRepositoryRoot
    }

    [pscustomobject]@{ Provider = 'Core'; Key = 'core'; Folder = 'test' }

    [string] $file = Join-Path -Path $Root -ChildPath $script:XmipManifestName

    if (-not (Test-Path -LiteralPath $file)) {
        return
    }

    $estate = Get-TomlValue -Node (Read-XmipToml -Path $file) -Name 'xmip' -Default $null

    if ($null -eq $estate) {
        return
    }

    foreach ($key in @(Get-TomlKey -Node $estate | Where-Object { $_ -ine 'core' } | Sort-Object)) {
        $provider = Get-TomlValue -Node $estate -Name $key
        [bool] $modules = @(
            Get-TomlKey -Node $provider |
                Where-Object { Test-XmipTable -Value (Get-TomlValue -Node $provider -Name $_) }
        ).Count -gt 0

        if ($modules) {
            [pscustomobject]@{
                Provider = $key.Substring(0, 1).ToUpperInvariant() + $key.Substring(1)
                Key      = $key.ToLowerInvariant()
                Folder   = "test/$($key.ToLowerInvariant())"
            }
        }
    }
}


function Get-XmipModuleProvider {
    <#
        .SYNOPSIS
            The provider a module is, by its key: the provider of the
            repository it is in, xmip-<provider>-<...>, the estate root's
            own being Xmip's. Pure.

        .PARAMETER Path
            The module, as -Test names it: a path relative to the estate root,
            . for the root.

        .PARAMETER Submodule
            The estate's submodules, from Get-XmipSubmodule: each Path
            relative to the root, and its Repository or Url.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter()]
        [AllowEmptyCollection()]
        [object[]] $Submodule = @()
    )

    [string] $module = ($Path -replace '\\', '/').TrimEnd('/')

    # The deepest repository holding the module is the one it is in.
    $holder = $Submodule |
        Where-Object {
            [string] $at = ("$($_.Path)" -replace '\\', '/').TrimEnd('/')
            $module -eq $at -or $module.StartsWith("$at/")
        } |
        Sort-Object -Property { "$($_.Path)".Length } -Descending |
        Select-Object -First 1

    if ($null -eq $holder) {
        return 'core'
    }

    $named = $holder.PSObject.Properties['Repository']
    [string] $repository = if ($null -ne $named) { "$($named.Value)" } else { '' }

    if ($repository -eq '') {
        $repository = ("$($holder.Url)".TrimEnd('/') -split '[/:]')[-1] -replace '\.git$', ''
    }

    [string[]] $part = @($repository -split '-')

    # xmip-core is Xmip's own root crate's repository, one segment past xmip.
    if ($part.Count -lt 2 -or $part[0] -ne 'xmip') {
        return 'core'
    }

    return $part[1].ToLowerInvariant()
}
