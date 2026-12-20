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
    foreach ($entry in $manifest.modules) {
        $owner = $entry.repositoryOwner
        if ($entry.name -eq $owner -or -not $mounted[$owner]) { continue }
        $folder = $mounted[$owner]
        $leaf = $entry.name.Substring($owner.Length + 1)
        $relative = "$folder/$leaf"
        $cargo = Join-Path $RepositoryRoot "$relative/Cargo.toml"
        if ($mounted[$entry.name] -or (Test-Path -LiteralPath (Join-Path $RepositoryRoot "$relative/.git"))) {
            throw "Hosted crate still has a separate repository at $relative"
        }
        if (-not (Test-Path -LiteralPath $cargo -PathType Leaf) -or
            (Read-XmipModuleManifest -RepositoryRoot $RepositoryRoot -Module $relative).Package -ne $entry.name) {
            throw "Missing or mismatched hosted crate at $relative"
        }
        [pscustomobject]@{ Owner = $folder; Path = $relative; Name = $entry.name }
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

    if ($shared) {
        return 'xmip-' + ($Path[0..($Path.Count - 2)] -join '-')
    }

    return $Name
}
