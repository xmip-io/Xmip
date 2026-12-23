<#
.SYNOPSIS
    The one place a site becomes a build: the features its target, roles and
    technologies need, refused where the target cannot have one.

.DESCRIPTION
    A site (deploy/site/<name>.xmip) picks a target, its roles and the
    technologies its user chose, by repository name (ADR-0015, amendment
    2026-10-19). The build carries the target's features, every role's, and
    each chosen technology, archive targets among them (amendment
    2026-10-20), that the root crate links through a feature; xmip-service's
    own required features are always on. A name that is no built
    technology is REFUSED. The target vetoes: a role or a technology needing
    a feature the target refuses is REFUSED, in words naming what needs it,
    the feature and the target's reason (ADR-0055). The build sets what is
    possible; the node's TOML picks from it at run time (ADR-0015, amendment
    2026-10-01).

    Style: doc/governance/powershell-style.md
#>


function Resolve-XmipSite {
    <#
        .SYNOPSIS
            A site's build plan: Site, Target, Roles, Technologies, Features,
            Unlinked and Command. Throws REFUSED in words when the site cannot
            be built.

        .PARAMETER Root
            The estate root.

        .PARAMETER Site
            A site's name under deploy/site, or the path of a site file.

        .PARAMETER Manifest
            The manifest, from Get-XmipManifest.

        .PARAMETER CargoArgument
            Further arguments for cargo, after the subcommand.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string] $Site,

        [Parameter(Mandatory)]
        $Manifest,

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $CargoArgument = @()
    )

    [string] $path = Find-XmipSiteFile -Root $Root -Site $Site
    [string] $siteName = Split-Path -Path $path -LeafBase
    $read = Read-XmipToml -Path $path
    [string] $target = Get-TomlValue -Node $read -Name 'target' -Default ''
    [string[]] $roles = @(Get-TomlValue -Node $read -Name 'roles' -Default @())
    [string[]] $chosen = @(Get-TomlValue -Node $read -Name 'technologies' -Default @())
    $targetRead = Get-XmipProfile -Root $Root -Kind 'target' -Name $target

    Assert-XmipTargetBuildsService -Site $siteName -Target $target -Read $targetRead

    $cargo = Get-XmipRootCargo -Root $Root
    [string[]] $built = @(
        Get-XmipBuiltTechnology -Manifest $Manifest | ForEach-Object -Process { $_.Name }
    )
    [string[]] $unknown = @($chosen | Where-Object { $_ -cnotin $built })

    if ($unknown.Count -gt 0) {
        throw [System.IO.InvalidDataException]::new(
            "REFUSED: site $siteName names $($unknown -join ', '), " +
            "which is no built technology ($script:XmipManifestName).")
    }

    [object[]] $needed = @(
        foreach ($feature in @(Get-TomlValue -Node $targetRead -Name 'features' -Default @())) {
            [pscustomobject] @{ Feature = [string] $feature; From = "target $target" }
        }
        foreach ($role in $roles) {
            Get-XmipRoleFeature -Root $Root -Role $role
        }
        # Each technology the site chose that the root crate links, with the
        # feature that links it.
        foreach ($name in $chosen) {
            if ($cargo.Linked.ContainsKey($name)) {
                [pscustomobject] @{
                    Feature = $cargo.Linked[$name]
                    From    = "site $siteName (through $name)"
                }
            }
        }
    )

    [string[]] $member = @($chosen | Sort-Object -Unique)

    Assert-XmipTargetVeto -Site $siteName -Target $target -Read $targetRead -Needed $needed

    # ForEach-Object, not $needed.Feature: strict mode refuses a member of an
    # empty array, and a site may need no feature at all.
    [string[]] $features = @(
        @($cargo.Required) + @($needed | ForEach-Object -Process { $_.Feature }) |
            Sort-Object -Unique)
    [string[]] $argument = @(
        'build', '--bin', 'xmip-service', '--no-default-features',
        '--features', ($features -join ',')
    ) + $CargoArgument

    $plan = [pscustomobject] @{
        PSTypeName   = 'Xmip.SiteBuild'
        Site         = $siteName
        Target       = $target
        Platform     = Get-XmipBuildPlatform -CargoArgument $CargoArgument
        Roles        = $roles
        Technologies = $chosen
        Features     = $features
        Unlinked     = @($member | Where-Object { -not $cargo.Linked.ContainsKey($_) })
        Command      = 'cargo ' + ($argument -join ' ')
        Argument     = $argument
    }

    # Argument is what Build-XmipService hands cargo; Command says it.
    [string[]] $shown = @(
        'Site', 'Target', 'Platform', 'Roles', 'Technologies', 'Features', 'Unlinked', 'Command'
    )
    [System.Management.Automation.PSMemberInfo[]] $standard = @(
        [System.Management.Automation.PSPropertySet]::new('DefaultDisplayPropertySet', $shown)
    )
    $plan.PSObject.Members.Add(
        [System.Management.Automation.PSMemberSet]::new('PSStandardMembers', $standard))

    return $plan
}


function Find-XmipSiteFile {
    <#
        .SYNOPSIS
            The file a -Site names: a path to one, or a name under deploy/site.
            REFUSED in words naming the sites there are when neither is found.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string] $Site
    )

    if ($Site.EndsWith('.xmip') -and (Test-Path -LiteralPath $Site -PathType Leaf)) {
        return (Resolve-Path -LiteralPath $Site).ProviderPath
    }

    [string] $directory = Join-Path -Path $Root -ChildPath $script:XmipSiteDirectory
    [string] $named = Join-Path -Path $directory -ChildPath "$Site.xmip"

    if (Test-Path -LiteralPath $named -PathType Leaf) {
        return $named
    }

    [string] $known = Get-ChildItem -LiteralPath $directory -Filter '*.xmip' -File |
        Join-String -Property BaseName -Separator ', '

    throw [System.IO.FileNotFoundException]::new(
        "REFUSED: there is no site called '$Site'; the sites are $known.", $named)
}


function Assert-XmipTargetBuildsService {
    <#
        .SYNOPSIS
            REFUSED when the target cannot run xmip-service at all, saying
            why and the command that builds what it can run instead.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Site,

        [Parameter(Mandatory)]
        [string] $Target,

        [Parameter(Mandatory)]
        $Read
    )

    $instead = Get-TomlValue -Node $Read -Name 'instead' -Default $null

    if ($null -eq $instead) {
        return
    }

    [string] $triple = @(Get-TomlValue -Node $Read -Name 'triples' -Default @())[0]
    [string[]] $feature = @(Get-TomlValue -Node $instead -Name 'features' -Default @())
    [string] $command = 'cargo build --manifest-path {0} --no-default-features{1} --target {2}' -f
    (Get-TomlValue -Node $instead -Name 'manifest'),
    (($feature.Count -gt 0) ? " --features $($feature -join ',')" : ''),
    $triple

    throw [System.NotSupportedException]::new(
        "REFUSED: site $Site is on the $Target target, which cannot run xmip-service: " +
        "$((Get-TomlValue -Node $instead -Name 'reason').Trim()) What builds for it: $command")
}


function Assert-XmipTargetVeto {
    <#
        .SYNOPSIS
            REFUSED when a role or a chosen technology needs a feature the
            target refuses, naming each: what needs it, the feature and the
            target's reason. A role needs a feature by naming it, a site's
            technology by the feature that links it.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Site,

        [Parameter(Mandatory)]
        [string] $Target,

        [Parameter(Mandatory)]
        $Read,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]] $Needed
    )

    $refuses = Get-TomlValue -Node $Read -Name 'refuses' -Default @{}
    [string[]] $refused = @(Get-TomlKey -Node $refuses)

    [string[]] $said = @(
        foreach ($need in @($Needed | Where-Object { $_.Feature -cin $refused })) {
            [string] $reason = (Get-TomlValue -Node $refuses -Name $need.Feature).Trim()
            "$($need.From) needs $($need.Feature), which the $Target target refuses: $reason"
        }
    )
    $said = @($said | Sort-Object -Unique)

    if ($said.Count -gt 0) {
        throw [System.NotSupportedException]::new(
            "REFUSED: site $Site cannot be built. $($said -join ' ')")
    }
}
