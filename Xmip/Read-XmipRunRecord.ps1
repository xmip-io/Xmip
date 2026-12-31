<#
.SYNOPSIS
    The records a run, a roll or a build leaves in its area, read in one
    place: `<kind>-<name>.toml`, each as a file and what it says.

    Style: doc/governance/powershell-style.md
#>


function Read-XmipRunRecord {
    <#
        .SYNOPSIS
            Each `<Kind>-*.toml` record in -Path: Name, what follows the
            kind in its file name; File; and Record, as Read-XmipToml read
            it. With -Name, that record alone, and nothing when it is not
            there.

        .PARAMETER Path
            The area.

        .PARAMETER Kind
            The record's kind, the start of its file name: roll, estate,
            build or check.

        .PARAMETER Name
            One record's name, such as a roll's pid.

        .PARAMETER Suite
            Only records of these suites, and those that name none. A record
            of a suite there is no more was written under a name since retired
            (ADR-0059, amendment 2026-12-30), and is not read.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [ValidateSet('roll', 'estate', 'build', 'check')]
        [string] $Kind,

        [string] $Name = '*',

        [string[]] $Suite = @()
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        return
    }

    foreach ($file in @(Get-ChildItem -LiteralPath $Path -Filter "$Kind-$Name.toml" -File)) {
        $record = Read-XmipToml -Path $file.FullName
        [string] $of = [string](Get-TomlValue -Node $record -Name 'suite' -Default '')

        if ($Suite.Count -gt 0 -and $of -ne '' -and $of -notin $Suite) {
            continue
        }

        [pscustomobject] @{
            Name   = $file.BaseName.Substring($Kind.Length + 1)
            File   = $file.FullName
            Record = $record
        }
    }
}
