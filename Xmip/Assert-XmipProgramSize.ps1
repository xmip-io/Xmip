<#
.SYNOPSIS
    The size a released program ships at, asked before it goes in a package
    (New-XmipPackage; problem 749).

.DESCRIPTION
    Style: doc/governance/powershell-style.md
#>

function Assert-XmipProgramSize {
    <#
        .SYNOPSIS
            Refuses a released program larger than it ships at. What makes one
            suddenly larger is the debugging information of a library linked
            into it, nine tenths of xmip-service on Linux until 2027-01-02
            (problem 749).

        .PARAMETER Path
            The program, where cargo built it.

        .PARAMETER Most
            The most megabytes it ships at, Get-XmipPackageProgram's.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [int] $Most
    )

    [double] $size = [System.IO.FileInfo]::new($Path).Length / 1MB

    if ($size -gt $Most) {
        throw [System.InvalidOperationException]::new(
            "REFUSED: $Path is $([Math]::Ceiling($size)) MB, and ships at $Most MB at most. " +
            'Look first for the debugging information of a library linked into it; where ' +
            'Xmip itself has grown, raise Most in Get-XmipPackageProgram.')
    }
}
