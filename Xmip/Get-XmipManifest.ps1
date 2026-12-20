<#
.SYNOPSIS
    Reading architecture.toml, checking its version, and validating what it declares.

.DESCRIPTION
    Apart from Xmip.psm1 since 2026-09-22, when that file was 977 lines against the
    400 the estate allows a file and the owner asked for the estate to be
    consolidated. One subject per file.

    Style: doc/governance/powershell-style.md
#>

# One segment of a repository's name: lowercase words and digits, an
# underscore joining two words within it.
[string] $script:XmipNameSegment = '[a-z0-9]+(?:_[a-z0-9]+)*'

function Expand-XmipManifestFromTree {
    <#
        Turns the parsed TOML into a manifest object carrying a flat
        repositories array alongside its original top-level keys.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        $Source
    )

    $default = Get-TomlValue -Node $Source -Name 'default' -Default ([pscustomobject]@{})
    $crate = Get-TomlValue -Node $Source -Name 'crate' -Default ([pscustomobject]@{})
    $estate = Get-TomlValue -Node $Source -Name 'xmip' -Default $null

    if ($null -eq $estate) {
        throw [System.IO.InvalidDataException]::new(
            'The manifest has no [xmip] estate. Is it schema 2.0?')
    }

    # Expand-XmipEstate adds each repository it walks to this list.
    $repositories = [Collections.Generic.List[object]]::new()

    [hashtable] $walk = @{
        Node    = $estate
        Default = $default
        Crate   = $crate
        Into    = $repositories
    }

    Expand-XmipEstate @walk

    if ($repositories.Count -eq 0) {
        throw [System.IO.InvalidDataException]::new(
            'The manifest tree produced no repositories. Is it schema 2.0?')
    }

    # Every top-level key, then the flat repositories: one object made once.
    [Collections.Specialized.OrderedDictionary] $member = [ordered] @{}

    foreach ($key in (Get-TomlKey -Node $Source)) {
        $member[$key] = Get-TomlValue -Node $Source -Name $key
    }

    $member['modules'] = @($repositories | Where-Object repositoryRole -NE 'crate-group')
    foreach ($group in ($repositories | Where-Object repositoryRole -EQ 'crate-group')) {
        if (-not $group.mount -or $group.name -ne $group.repositoryOwner -or
            $group.name -notin $member['modules'].repositoryOwner) {
            throw "Missing mount or members for crate group $($group.name)"
        }
    }
    $member['repositories'] = @($repositories | Where-Object { $_.repositoryOwner -eq $_.name })
    $owners = $member['repositories'].name
    foreach ($module in $repositories) {
        if ($module.repositoryOwner -ne $module.name -and
            -not $module.name.StartsWith("$($module.repositoryOwner)-") -and
            $module.repositoryOwner -in $member['modules'].name) {
            throw "Expected a crate group for $($module.name)"
        }
        if ($module.repositoryOwner -notin $owners) {
            throw "Missing repository for $($module.name)"
        }
    }

    return [pscustomobject] $member
}


function Assert-XmipManifestVersion {
    <#
        Two gates, failing in opposite directions.

            minimumScriptVersion  the manifest needs a newer reader than this
            schemaVersion         the manifest is shaped in a way this reader
                                  does not understand

        A newer minor schema is accepted deliberately: 2.1 may add keys, and a
        reader that ignores unknown keys still reads the estate correctly. A
        newer major is refused, because it may have moved something this reader
        would then silently misread.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        $Source,

        [Parameter(Mandatory)]
        [string] $Path
    )

    [string] $required = [string](
        Get-TomlValue -Node $Source -Name 'minimumScriptVersion' -Default ''
    )

    if (-not [string]::IsNullOrWhiteSpace($required)) {
        # Xmip.psd1 holds the number; the module object carries it.
        [version] $version = $ExecutionContext.SessionState.Module.Version

        if ($version -lt [version]::Parse($required)) {
            throw [System.NotSupportedException]::new(
                "Manifest requires script version $required; this module is $version.")
        }
    }

    [string] $schemaVersion = [string](
        Get-TomlValue -Node $Source -Name 'schemaVersion' -Default ''
    )

    if ([string]::IsNullOrWhiteSpace($schemaVersion)) {
        throw [System.IO.InvalidDataException]::new(
            "The manifest declares no schemaVersion: $Path")
    }

    [int] $schemaMajor = [int]::Parse(($schemaVersion -split '\.')[0])

    if ($schemaMajor -eq $script:XmipSchemaMajor) {
        return
    }

    [string] $remedy = $schemaMajor -gt $script:XmipSchemaMajor ? 'Update the module.' :
    'The manifest predates the tree schema and must be migrated.'

    throw [System.NotSupportedException]::new(
        "The manifest is schema $schemaVersion; this module reads " +
        "$($script:XmipSchemaMajor).x. $remedy")
}


function Get-XmipManifest {
    <#
        Reads architecture.toml and returns it with the estate flattened.

        TOML only. architecture.json was schema 1 and is deleted; keeping a
        fallback would keep a second reader alive for a file that no longer
        exists, which is how the two drifted in the first place.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [string] $Path = (Get-XmipEstateLayout).Manifest
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new("Manifest not found: $Path", $Path)
    }

    if ([IO.Path]::GetExtension($Path) -ine '.toml') {
        throw [System.ArgumentException]::new("The manifest must be TOML: $Path")
    }

    $source = Read-XmipToml -Path $Path

    Assert-XmipManifestVersion -Source $source -Path $Path

    return (Expand-XmipManifestFromTree -Source $source)
}


function Assert-XmipRepositoryEntry {
    <#
        Validates one flattened repository against the naming, crate and
        maturity rules. Throws on the first violation, naming the repository.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        $Repository,

        [Parameter(Mandatory)]
        [Collections.Generic.HashSet[string]] $KnownNames,

        [Parameter()]
        [switch] $CrateMustMatchRepository
    )

    [string] $name = [string](Get-XmipPropertyValue -Object $Repository -Name 'name')
    [string] $description = [string](Get-XmipPropertyValue -Object $Repository -Name 'description')
    [string] $maturity = [string](
        Get-XmipPropertyValue -Object $Repository -Name 'maturity' -Default 'reserved'
    )

    $primaryCrate = Get-XmipPropertyValue -Object $Repository -Name 'primaryCrate' -Default @{}
    [string] $crateName = [string](Get-XmipPropertyValue -Object $primaryCrate -Name 'name')

    # A segment may join two words with an underscore, as the owner named
    # xmip-core-contract-c_cpp, one segment for C and C++ together (ADR-0016,
    # amendment 2026-11-28); a hyphen still parts the segments.
    if ($name -notmatch "^xmip-$script:XmipNameSegment(?:-$script:XmipNameSegment)*$") {
        throw [System.IO.InvalidDataException]::new("Invalid repository name: $name")
    }

    if ([string]::IsNullOrWhiteSpace($description)) {
        throw [System.IO.InvalidDataException]::new("Description missing: $name")
    }

    if ([string]::IsNullOrWhiteSpace($crateName)) {
        throw [System.IO.InvalidDataException]::new("Primary crate missing: $name")
    }

    if ($crateName -notmatch "^$script:XmipNameSegment(?:-$script:XmipNameSegment)*$") {
        throw [System.IO.InvalidDataException]::new(
            "Invalid primary crate name '$crateName' for '$name'")
    }

    if ($CrateMustMatchRepository -and $crateName -cne $name) {
        throw [System.IO.InvalidDataException]::new(
            "Primary crate '$crateName' must match repository '$name'.")
    }

    if ($script:XmipMaturity -notcontains $maturity) {
        throw [System.IO.InvalidDataException]::new("Invalid maturity '$maturity' for '$name'")
    }

    [object[]] $dependencies = @(
        Get-XmipPropertyValue -Object $Repository -Name 'dependencies' -Default @()
    )

    foreach ($dependency in $dependencies) {
        if (-not $KnownNames.Contains([string] $dependency)) {
            throw [System.IO.InvalidDataException]::new(
                "Unknown dependency '$dependency' for '$name'")
        }

        if ($dependency -eq $name) {
            throw [System.IO.InvalidDataException]::new("Self dependency: $name")
        }
    }
}


function Test-XmipManifest {
    <#
        Validates the whole manifest. Throws on the first problem rather than
        collecting them, because a manifest with one bad entry is not a manifest
        anything should act on.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        $Manifest
    )

    Write-XmipStep -Message 'Validating architecture manifest'

    [string] $owner = [string](Get-XmipPropertyValue -Object $Manifest -Name 'owner')
    [object[]] $repositories = @(
        $fallback = Get-XmipPropertyValue -Object $Manifest -Name 'repositories' -Default @()
        Get-XmipPropertyValue -Object $Manifest -Name 'modules' -Default $fallback
    )

    if ([string]::IsNullOrWhiteSpace($owner)) {
        throw [System.IO.InvalidDataException]::new('Manifest owner is missing.')
    }

    if ($repositories.Count -eq 0) {
        throw [System.IO.InvalidDataException]::new('Manifest contains no repositories.')
    }

    [string[]] $names = @(
        $repositories | ForEach-Object { [string](Get-XmipPropertyValue -Object $_ -Name 'name') }
    )

    [object[]] $duplicates = @($names | Group-Object | Where-Object { $_.Count -gt 1 })

    if ($duplicates.Count -gt 0) {
        throw [System.IO.InvalidDataException]::new(
            "Duplicate repositories: $($duplicates.Name -join ', ')")
    }

    $knownNames = [Collections.Generic.HashSet[string]]::new(
        [string[]] $names,
        [StringComparer]::OrdinalIgnoreCase
    )

    # `[crate]`, where the manifest keeps it. This read schema 1's
    # `cratePolicy` until 2026-09-21, a table the manifest had not had for
    # weeks, so the default of false answered for it and the rule was never
    # checked; found while deleting the reader of the old shape.
    $crate = Get-TomlValue -Node $Manifest -Name 'crate' -Default $null

    [bool] $crateMustMatch = [bool](
        Get-TomlValue -Node $crate -Name 'primaryCrateMatchesRepository' -Default $false
    )

    foreach ($repository in $repositories) {
        [hashtable] $check = @{
            Repository               = $repository
            KnownNames               = $knownNames
            CrateMustMatchRepository = $crateMustMatch
        }

        Assert-XmipRepositoryEntry @check
    }
}
