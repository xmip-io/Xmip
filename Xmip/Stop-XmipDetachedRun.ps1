<#
.SYNOPSIS
    Ending a run that is one detached pwsh, for Stop-XmipTest.

.DESCRIPTION
    Apart from Stop-XmipTest.ps1 since 2026-11-23, when -ComputerName took the
    room that file had left.

    Style: doc/governance/powershell-style.md
#>


function Stop-XmipDetachedRun {
    <#
        .SYNOPSIS
            Ends a run that is one detached pwsh — an estate run, a run of
            the internal tests, or a roll still building: that pwsh and
            everything it started, then its record.

        .DESCRIPTION
            A test may start a process of its own — cargo, a node, a host —
            and a build is cargo and its compilers, so ending only the pwsh
            would orphan them: the whole tree is ended, as Stop-XmipTest ends
            a roll's tree. The log is kept, for what the run said before it
            was stopped.

        .PARAMETER Run
            The run, from Get-XmipEstateRun or Get-XmipSystemTestBuild.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Stop-XmipTest, its one caller, asks ShouldProcess before it.')]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [PSObject] $Run
    )

    # Get-Process, since GetProcessById throws for a pid that has ended.
    [System.Diagnostics.Process] $process = Get-Process -Id $Run.Id -ErrorAction Ignore

    if ($null -eq $process) {
        Write-Error -Message (
            "REFUSED: $($Run.Suite) run $($Run.Id) could not be stopped: its pwsh has ended.")
        return
    }

    $process.Kill($true)
    $null = $process.WaitForExit(5000)
    Remove-Item -LiteralPath $Run.Record -Force -ErrorAction Ignore
    Write-Verbose -Message "stopped the $($Run.Suite) run $($Run.Id)"
}
