#requires -PSEdition Core
#requires -Version 7.7.0

<#
.SYNOPSIS
    Running a step at Idle priority on Windows: the Desktop and the Extension
    checks over a Reference Environment roll, so they leave the computer to
    what else runs there (ADR-0028, amendment 2026-12-08).

    Style: doc/governance/powershell-style.md
#>


function Invoke-XmipAtIdle {
    <#
        .SYNOPSIS
            Runs a script with this process at Idle priority on Windows, so
            every build and program it starts is Idle too, and gives the
            process its priority back however it ends; elsewhere it runs it
            as it is.

        .DESCRIPTION
            Windows gives a child process the Idle class of its parent, so the
            builds the Desktop and the Extension checks run and the app the
            Desktop check starts leave the computer to what else runs there.

        .PARAMETER Script
            What to run.
    #>
    [CmdletBinding()]
    [OutputType([object])]
    param(
        [Parameter(Mandatory)]
        [scriptblock] $Script
    )

    if (-not $IsWindows) {
        return & $Script
    }

    $self = [System.Diagnostics.Process]::GetCurrentProcess()
    [System.Diagnostics.ProcessPriorityClass] $was = $self.PriorityClass

    try {
        $self.PriorityClass = [System.Diagnostics.ProcessPriorityClass]::Idle
        return & $Script
    }
    finally {
        $self.PriorityClass = $was
    }
}
