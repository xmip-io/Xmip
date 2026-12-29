using namespace System.Collections.Generic

function Get-XmipWorkspaceMember {
    <#
        .SYNOPSIS
            Every member of the workspace, each estate crate on disk but the
            root's: Name, its package, and Folder, relative and
            `/`-separated, sorted ordinally. The plan's members without the
            rest of the plan, for what needs no more. A crate the root's
            [patch.crates-io] takes by path is one too: it bears the name of
            the registry's crate it replaces, so its name says no estate.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Root
    )

    [List[pscustomobject]] $crates = [List[pscustomobject]]::new()

    foreach ($crate in @(Get-XmipEstateCrate -RepositoryRoot $Root)) {
        [string] $folder = [IO.Path]::GetRelativePath($Root, $crate.Directory).Replace('\', '/')

        if ($folder -ne '.') {
            $crates.Add([pscustomobject]@{ Name = $crate.Name; Folder = $folder })
        }
    }

    [string] $manifest = Join-Path -Path $Root -ChildPath 'Cargo.toml'
    [string] $text = ''

    if (Test-Path -LiteralPath $manifest) {
        $text = Get-Content -LiteralPath $manifest -Raw
    }

    [string] $table = '(?ms)^\[patch\.crates-io\]\s*$(.*?)(?=^\[|\z)'
    [string] $patch = [regex]::Match($text, $table).Groups[1].Value

    foreach ($line in [regex]::Matches($patch, '(?m)^([\w-]+)\s*=.*\bpath\s*=\s*"([^"]+)"')) {
        $crates.Add([pscustomobject]@{
                Name   = $line.Groups[1].Value
                Folder = $line.Groups[2].Value
            })
    }

    $crates.Sort([Comparison[pscustomobject]] {
            param([pscustomobject] $Left, [pscustomobject] $Right)
            [string]::CompareOrdinal($Left.Folder, $Right.Folder)
        })

    return $crates.ToArray()
}
