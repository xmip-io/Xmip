#requires -PSEdition Core
#requires -Version 7.7.0

<#
.SYNOPSIS
    What each formatter that is a program is run as, over the files
    Format-XmipSource gives it: cargo fmt over the crates the Rust files are
    of, dotnet format's whitespace over one repository's folder, dprint over
    the files themselves.

.DESCRIPTION
    Format-XmipToolSource runs what this says, a batch at a time, through
    Invoke-XmipTool (ADR-0021, amendment 2026-12-09).

    Style: doc/governance/powershell-style.md
#>


function Get-XmipFormatCommand {
    <#
        .SYNOPSIS
            What a formatter that is a program is run as, from the root: Tool;
            Argument, before what it is given; Item, the files or the crates,
            each after Each where it takes a flag apiece.

        .PARAMETER Repository
            The repository the files are of: dotnet's folder. Empty where
            they are of many.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Repository,

        [Parameter(Mandatory)]
        [string] $Formatter,

        [Parameter(Mandatory)]
        [string[]] $Path,

        [Parameter(Mandatory)]
        [bool] $Write
    )

    switch ($Formatter) {
        'rustfmt' {
            [string[]] $asked = @(if ($Write) { 'fmt' } else { 'fmt', '--check' })
            [string[]] $crates = @(Get-XmipFormatCrate -RepositoryRoot $RepositoryRoot -Path $Path)
            return [pscustomobject]@{
                Tool = 'cargo'; Argument = $asked; Item = $crates; Each = '-p'
            }
        }
        'dotnet' {
            # The repository's files from its folder, as --folder reads them.
            [string] $folder = [IO.Path]::GetFullPath(
                (Join-Path -Path $RepositoryRoot -ChildPath $Repository))
            [string[]] $asked = @(
                'format', 'whitespace', $folder, '--folder'
                if (-not $Write) { '--verify-no-changes' }
                '--include'
            )
            [string[]] $files = @($Path | ForEach-Object {
                    [string] $full = Join-Path -Path $RepositoryRoot -ChildPath $_
                    [IO.Path]::GetRelativePath($folder, $full)
                })
            return [pscustomobject]@{ Tool = 'dotnet'; Argument = $asked; Item = $files; Each = '' }
        }
        'dprint' {
            [string] $settings = (Get-XmipEstateLayout -Root $RepositoryRoot).Dprint
            [string[]] $asked = @(
                if ($Write) { 'fmt' } else { 'check' }
                '--allow-no-files', '--config', $settings
            )
            return [pscustomobject]@{ Tool = 'dprint'; Argument = $asked; Item = $Path; Each = '' }
        }
    }

    throw "No formatter is called $Formatter."
}


function Get-XmipFormatCrate {
    <#
        .SYNOPSIS
            The package of each crate the Rust files are of, the crate whose
            folder holds a file nearest; none for a file no crate holds.

        .PARAMETER Path
            The files, from the root.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [string[]] $Path
    )

    # Each crate's folder from the root, to its package: the root's own, and
    # every member of the workspace, as the Rust part names them
    # (Test-XmipRustChange).
    [hashtable] $package = @{
        '.' = (Read-XmipModuleManifest -RepositoryRoot $RepositoryRoot -Module '.').Package
    }

    foreach ($member in @(Get-XmipWorkspaceMember -Root $RepositoryRoot)) {
        $package[$member.Folder] = $member.Name
    }

    [string[]] $held = @(foreach ($file in $Path) {
            [string] $folder = Split-Path -Parent $file

            while ($folder -and -not $package.ContainsKey($folder.Replace('\', '/'))) {
                $folder = Split-Path -Parent $folder
            }

            [string] $key = if ($folder) { $folder.Replace('\', '/') } else { '.' }

            if ($package[$key]) {
                $package[$key]
            }
        })

    return @($held | Sort-Object -Unique)
}
