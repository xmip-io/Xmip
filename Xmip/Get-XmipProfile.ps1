<#
.SYNOPSIS
    The deploy profiles: targets and roles under deploy/profile, and what the
    root crate's Cargo.toml says a build can link.

.DESCRIPTION
    A target is what a build runs on, a role what its node is for (ADR-0015,
    amendment 2026-10-01). Each is a TOML file named by its word; a site
    under deploy/site picks one target, its roles and the technologies its
    user chose (amendment 2026-10-19), archive targets among them
    (amendment 2026-10-20), and Resolve-XmipSite turns that into features.

    Style: doc/governance/powershell-style.md
#>

# Where the profiles and the sites are, relative to the estate root.
[string] $script:XmipProfileDirectory = 'deploy/profile'
[string] $script:XmipSiteDirectory = 'deploy/site'


function Get-XmipProfileName {
    <#
        .SYNOPSIS
            Every profile of one kind, by its word: the file names under
            deploy/profile/<kind>, sorted.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [ValidateSet('target', 'role')]
        [string] $Kind
    )

    [string] $directory = Join-Path -Path $Root -ChildPath "$script:XmipProfileDirectory/$Kind"
    [object[]] $file = @(Get-ChildItem -LiteralPath $directory -Filter '*.toml' -File)

    return [string[]] @($file.BaseName | Sort-Object)
}


function Get-XmipProfile {
    <#
        .SYNOPSIS
            One profile, read; REFUSED in words naming the ones there are
            when no profile of that kind has the word.
    #>
    [CmdletBinding()]
    [OutputType([object])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [ValidateSet('target', 'role')]
        [string] $Kind,

        [Parameter(Mandatory)]
        [string] $Name
    )

    [string[]] $known = @(Get-XmipProfileName -Root $Root -Kind $Kind)

    if ($Name -cnotin $known) {
        throw [System.ArgumentException]::new(
            "REFUSED: there is no $Kind called '$Name'; the ${Kind}s are $($known -join ', ').")
    }

    return (Read-XmipToml -Path (
            Join-Path -Path $Root -ChildPath "$script:XmipProfileDirectory/$Kind/$Name.toml"))
}


function Get-XmipRoleComposition {
    <#
        .SYNOPSIS
            One role and every role it is composed of, each read once
            (development is receiving, work-processing, sending and more):
            Role and Read.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string] $Role
    )

    $read = Get-XmipProfile -Root $Root -Kind 'role' -Name $Role

    [pscustomobject] @{ Role = $Role; Read = $read }

    foreach ($composed in @(Get-TomlValue -Node $read -Name 'roles' -Default @())) {
        Get-XmipRoleComposition -Root $Root -Role ([string] $composed)
    }
}


function Get-XmipRoleFeature {
    <#
        .SYNOPSIS
            The root crate features one role is built with, its composed
            roles expanded, each with the role that brought it.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string] $Role
    )

    foreach ($each in @(Get-XmipRoleComposition -Root $Root -Role $Role)) {
        foreach ($feature in @(Get-TomlValue -Node $each.Read -Name 'features' -Default @())) {
            [pscustomobject] @{ Feature = [string] $feature; From = "role $($each.Role)" }
        }
    }
}


function Get-XmipRootCargo {
    <#
        .SYNOPSIS
            What the root crate's Cargo.toml says a build can be: its
            features, the technology each links, and the features
            xmip-service always needs.

        .DESCRIPTION
            Features is every name in [features] but default. Linked maps a
            technology to the feature that links it: a feature listing
            `dep:<alias>` where [dependencies], or a platform's own
            dependencies table, names the estate's package <technology>
            under <alias>, through the root's [workspace.dependencies]
            (Resolve-XmipCargoPackage; transport-tcp links
            xmip-core-transport-tcp; audit links xmip-core-audit-syslog on
            Unix). A feature that only passes one on, `<alias>/<feature>`, links
            what the crate passed to links by it: path-edi turns on
            `standard_units/path-edi`, by which xmip-core-unit links
            xmip-core-path-edi (Get-XmipPassedTechnology).
            Required is xmip-service's [[bin]] required-features, the one
            place that says what the program cannot be built without.
            Enables maps each feature to what it turns on, as [features]
            lists it: other features, `dep:<alias>` and `<alias>/<feature>`.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Root
    )

    [string] $manifest = Join-Path -Path $Root -ChildPath 'Cargo.toml'
    $cargo = Read-XmipToml -Path $manifest
    $features = Get-TomlValue -Node $cargo -Name 'features' -Default @{}
    [hashtable] $workspace = Get-XmipWorkspaceDependency -RepositoryRoot $Root
    [hashtable] $packageOf = @{}
    [object[]] $entries = @(Read-XmipCargoDependency -Path $manifest)

    foreach ($entry in $entries) {
        if ($entry.Table -match '^(target\..+\.)?dependencies$') {
            [hashtable] $named = @{ Key = $entry.Key; Pair = $entry.Pair; Workspace = $workspace }
            $packageOf[$entry.Key] = Resolve-XmipCargoPackage @named
        }
    }

    [hashtable] $linked = @{}
    [hashtable] $enables = @{}

    foreach ($feature in @(Get-TomlKey -Node $features)) {
        [string[]] $turnsOn = @(Get-TomlValue -Node $features -Name $feature -Default @())
        $enables[$feature] = $turnsOn

        foreach ($item in $turnsOn) {
            if ($item -match '^dep:(.+)$' -and $packageOf[$Matches[1]] -like 'xmip-*') {
                $linked[$packageOf[$Matches[1]]] = $feature
            }
        }
    }

    [hashtable] $passing = @{
        Root = $Root; Entry = $entries; Workspace = $workspace; Enables = $enables
    }

    foreach ($passed in @(Get-XmipPassedTechnology @passing)) {
        if (-not $linked.ContainsKey($passed.Technology)) {
            $linked[$passed.Technology] = $passed.Feature
        }
    }

    $service = @(Get-TomlValue -Node $cargo -Name 'bin' -Default @()) |
        Where-Object { (Get-TomlValue -Node $_ -Name 'name') -ceq 'xmip-service' }

    return [pscustomobject] @{
        Features = @(Get-TomlKey -Node $features | Where-Object { $_ -cne 'default' })
        Linked   = $linked
        Required = @(Get-TomlValue -Node $service -Name 'required-features' -Default @())
        Enables  = $enables
    }
}


function Get-XmipPassedTechnology {
    <#
        .SYNOPSIS
            Each technology a feature of the root links through another crate
            of the estate, and that feature: Technology and Feature.

        .DESCRIPTION
            Only a feature that links nothing of its own, no `dep:`, is read
            so: transport-http turns on a presenter of its transport's too,
            and is the transport's feature, not the presenter's.

        .PARAMETER Entry
            The root manifest's dependency entries, as read
            (Read-XmipCargoDependency).

        .PARAMETER Workspace
            The root's [workspace.dependencies], each key to its package.

        .PARAMETER Enables
            Each feature of the root to what it turns on.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [object[]] $Entry,

        [Parameter(Mandatory)]
        [hashtable] $Workspace,

        [Parameter(Mandatory)]
        [hashtable] $Enables
    )

    [hashtable] $mount = @{}
    [hashtable] $read = @{}

    foreach ($one in $Entry) {
        if ($one.Table -eq 'workspace.dependencies') {
            $mount[$one.Key] = Get-XmipCargoValue -Pair $one.Pair -Name 'path'
        }
    }

    foreach ($feature in $Enables.Keys) {
        if (@($Enables[$feature] -like 'dep:*').Count -gt 0) {
            continue
        }

        foreach ($item in $Enables[$feature]) {
            if ($item -notmatch '^(?<alias>[^/?]+)/(?<feature>.+)$' -or
                -not $mount[$Matches['alias']]) {
                continue
            }

            [string] $alias = $Matches['alias']
            [string] $passed = $Matches['feature']

            if (-not $read.ContainsKey($alias)) {
                [string] $path = Join-Path -Path $Root -ChildPath $mount[$alias] 'Cargo.toml'
                $read[$alias] = Get-TomlValue -Node (Read-XmipToml -Path $path) -Name 'features'
            }

            foreach ($link in @(Get-TomlValue -Node $read[$alias] -Name $passed -Default @())) {
                if ($link -match '^dep:(.+)$' -and $Workspace[$Matches[1]] -like 'xmip-*') {
                    [pscustomobject] @{
                        Technology = $Workspace[$Matches[1]]
                        Feature    = $feature
                    }
                }
            }
        }
    }
}
