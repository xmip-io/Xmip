<#
.SYNOPSIS
    One file written where its bytes differ, said so: what the estate makes
    or copies from one source, the brand's (Write-XmipBrand), what each
    module keeps from its template (Write-XmipWorkflow) and the estate's .NET
    solution (Write-XmipSolution).

    Style: doc/governance/powershell-style.md
#>

function Write-XmipChangedFile {
    <#
        .SYNOPSIS
            One file written where its bytes differ, said so.

        .PARAMETER Path
            The file.

        .PARAMETER Content
            Its bytes as they should be.

        .PARAMETER What
            What the file is, as the line that says it was written names it.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [byte[]] $Content,

        [Parameter(Mandatory)]
        [string] $What
    )

    if (Test-Path -LiteralPath $Path) {
        [byte[]] $held = [System.IO.File]::ReadAllBytes($Path)
        if ([System.Linq.Enumerable]::SequenceEqual($held, $Content)) { return }
    }

    if ($PSCmdlet.ShouldProcess($Path, "Write the $($What.ToLowerInvariant())")) {
        $null = New-Item -ItemType Directory -Force -Path (Split-Path -Path $Path -Parent)
        [System.IO.File]::WriteAllBytes($Path, $Content)
        Write-XmipStep -Message "${What}: $Path"
    }
}
