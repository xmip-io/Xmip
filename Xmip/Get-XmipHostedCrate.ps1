# A hosted crate has its own Cargo build and shares its parent's Git history.
function Get-XmipHostedCrate {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot
    )

    $path = (Get-XmipEstateLayout -Root $RepositoryRoot).Manifest
    if (-not (Test-Path -LiteralPath $path)) { return }
    $manifest = Get-XmipManifest -Path $path
    $mounted = Get-XmipMountedPath -Root $RepositoryRoot -Recurse
    # Member access, never ForEach-Object: under -WhatIf that reads no name.
    $groups = @($manifest.repositories.Where{ $_.repositoryRole -eq 'crate-group' }.name)
    foreach ($entry in $manifest.modules) {
        $owner = $entry.repositoryOwner
        if ($entry.name -eq $owner -or -not $mounted[$owner]) { continue }
        $folder = $mounted[$owner]
        $peer = $owner -in $groups
        $leaf = $peer ? ($entry.name -replace '^xmip-[^-]+-', '') :
        $entry.name.Substring($owner.Length + 1)
        $relative = "$folder/$leaf"
        $cargo = Join-Path $RepositoryRoot "$relative/Cargo.toml"
        $git = Join-Path $RepositoryRoot "$relative/.git"
        if ($mounted[$entry.name] -or (Test-Path -LiteralPath $git)) {
            throw "Hosted crate still has a separate repository at $relative"
        }
        if (-not (Test-Path -LiteralPath $cargo -PathType Leaf) -or
            (Read-XmipModuleManifest -RepositoryRoot $RepositoryRoot -Module $relative).Package -ne
            $entry.name) {
            throw "Missing or mismatched hosted crate at $relative"
        }
        [pscustomobject]@{ Owner = $folder; Path = $relative; Name = $entry.name; Peer = $peer }
    }
}

function Get-XmipRepositoryOwner {
    <#
        .SYNOPSIS
            Resolve ownership from the manifest tree, preserving hyphenated technology names.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        $Node,

        [Parameter(Mandatory)]
        [string[]] $Path,

        [Parameter(Mandatory)]
        [string] $Name
    )

    $shared = Get-TomlValue -Node $Node -Name 'inParentRepository' -Default $false
    if ($shared -isnot [bool] -or ($shared -and $Path.Count -lt 3)) {
        throw "Invalid inParentRepository on $Name"
    }

    $group = Get-TomlValue -Node $Node -Name 'hostedBy' -Default ''
    if ($group -ne '') {
        if ($shared -or $Path.Count -ne 2 -or $group -isnot [string] -or
            $group -notlike "xmip-$($Path[0])-*" -or $group -eq $Name) {
            throw "Invalid hostedBy on $Name"
        }
        return $group
    }
    if ($shared) {
        return 'xmip-' + ($Path[0..($Path.Count - 2)] -join '-')
    }

    return $Name
}
