<#
.SYNOPSIS
    Stopping what a run of the checks over a roll started: the one
    implementation its own last part, Stop, and Stop-XmipTest both call.

.DESCRIPTION
    A run names in its record what it launched, as it launches it
    (New-XmipReferenceCheckState): the web host, the desktop app with when
    it started and its program, and the desktop app's deployed gui.toml with
    the source the build deploys it from. Each is ended the estate's way, and
    only where it is still what the run started: the web host by
    Stop-XmipOperationWeb, where Get-XmipOperationWeb still lists it; the
    desktop app by Stop-XmipProcess, where its pid is still that program
    started then (Test-XmipDetachedAlive); the document given back by copying
    its source over it. One that fails is said and never keeps the others
    from being stopped (ADR-0028, amendment 2026-11-10). The roll is never
    among them: it is the suite's, and rolls until Stop-XmipTest stops it
    (amendment 2026-12-08).

    Style: doc/governance/powershell-style.md
#>

using namespace System.Collections.Generic


function Stop-XmipCheckLaunched {
    <#
        .SYNOPSIS
            Stops everything a run of the checks launched and returns the
            part Stop: OK saying what was stopped, or FAILED saying what was
            not and why. Never throws.

        .PARAMETER Launched
            The run's launched table, from its record or
            New-XmipReferenceCheckState.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Its callers, the run''s Stop part and Stop-XmipTest, have asked.')]
    [OutputType('Xmip.CheckPart')]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        [System.Collections.IDictionary] $Launched
    )

    [int] $web = [int](Get-TomlValue -Node $Launched -Name 'web' -Default 0)
    [int] $desktop = [int](Get-TomlValue -Node $Launched -Name 'desktop' -Default 0)
    [string] $document = [string](Get-TomlValue -Node $Launched -Name 'document' -Default '')
    [string] $source = [string](Get-TomlValue -Node $Launched -Name 'source' -Default '')
    # Two lists, since each stop below adds to one or the other.
    [List[string]] $said = [List[string]]::new()
    [List[string]] $failed = [List[string]]::new()

    # Named by id, never piped: an empty pipeline leaves Stop-XmipOperationWeb
    # its default, which is every host.
    if ($web -gt 0) {
        try {
            [bool] $hosting = @(Get-XmipOperationWeb | Where-Object { $_.Id -eq $web }).Count -gt 0

            if ($hosting) {
                Stop-XmipOperationWeb -Id $web -Confirm:$false -ErrorAction Stop
                $said.Add("stopped the web host, pid $web")
            }
            else {
                $said.Add("the web host, pid $web, had ended")
            }
        }
        catch {
            # Any failure is said, and never keeps the rest from being stopped.
            $failed.Add("the web host, pid $web, was not stopped: $($_.Exception.Message)")
        }
    }

    if ($desktop -gt 0) {
        try {
            [string] $since = Get-TomlValue -Node $Launched -Name 'desktop_started' -Default ''
            [string] $program = Get-TomlValue -Node $Launched -Name 'desktop_program' -Default ''
            [hashtable] $same = @{
                Id      = $desktop
                Started = ($since -ne '') ? [datetime] $since : [datetime]::MinValue
                Program = $program
            }

            if (Test-XmipDetachedAlive @same) {
                Stop-XmipProcess -Id $desktop -ErrorAction Stop
                $said.Add("stopped the desktop app, pid $desktop")
            }
            else {
                $said.Add("the desktop app, pid $desktop, had ended")
            }
        }
        catch {
            # Any failure is said, and never keeps the rest from being stopped.
            $failed.Add("the desktop app, pid $desktop, was not stopped: $($_.Exception.Message)")
        }
    }

    if ($document -ne '') {
        try {
            Copy-Item -LiteralPath $source -Destination $document -Force -ErrorAction Stop
            $said.Add("gave $document back as the build deploys it")
        }
        catch {
            # Any failure is said, and never keeps the rest from being stopped.
            $failed.Add("$document was not given back: $($_.Exception.Message)")
        }
    }

    if ($said.Count -eq 0 -and $failed.Count -eq 0) {
        $said.Add('it had started nothing')
    }

    [string] $state = ($failed.Count -eq 0) ? 'OK' : 'FAILED'
    [string] $reason = (@($failed) + @($said)) -join '; '

    return New-XmipCheckPart -Name 'Stop' -State $state -Reason $reason
}


function Stop-XmipCheckRun {
    <#
        .SYNOPSIS
            Stops what a run of the checks launched, as its record names it,
            and says so in words: Stop-XmipTest's half before it ends a
            running run's pwsh, and what is left of a run that ended without
            a verdict.

        .DESCRIPTION
            A run whose pwsh died or was killed outside Stop-XmipTest never
            ran its Stop part, so its web host, desktop app and rewritten
            gui.toml may still be there; its record still names them, and
            this stops them as the run would have.

        .PARAMETER Run
            The run, from Get-XmipTestStatus or Get-XmipCheckRun.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Its callers, Start-XmipReferenceCheck and Stop-XmipTest, have asked.')]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [PSObject] $Run
    )

    [System.Collections.IDictionary] $launched = [ordered]@{}

    if (-not [string]::IsNullOrWhiteSpace($Run.Record) -and (Test-Path -LiteralPath $Run.Record)) {
        $read = Read-XmipToml -Path $Run.Record
        $launched = ConvertTo-XmipTomlTable -Node (
            Get-TomlValue -Node $read -Name 'launched' -Default ([ordered]@{}))
    }

    $part = Stop-XmipCheckLaunched -Launched $launched
    Write-Host -Object "$($Run.Suite) run $($Run.Id): $(Format-XmipCheckPart -Part $part)"
}
