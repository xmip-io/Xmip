<#
.SYNOPSIS
    What a run of the checks over a Reference Environment roll does in its
    own pwsh: each check in turn, said OK, FAILED or SKIPPED in words with
    the reason, then everything it started stopped, whatever failed.

.DESCRIPTION
    Started by Start-XmipReferenceCheck, never by the console that asked for
    it (ADR-0028, amendments 2026-11-10 and 2026-12-08). The checks are the
    tests of Xmip.ReferenceEnvironment beside the roll's scenarios: Coverage,
    the roll this run follows published and every node, Receive Location
    and Send Port the Reference Environment declares exercised
    (Test-XmipCoveragePart.ps1); Web, the web operations tool over the roll
    (Test-XmipWebPart.ps1); Desktop, the Desktop operations app over the
    same snapshot (Test-XmipDesktopPart.ps1); Extension, the VS Code
    extension with its language server (Test-XmipExtensionPart.ps1); last,
    Stop, which ends what the run started and never the roll
    (Stop-XmipCheckLaunched.ps1), which rolls until Stop-XmipTest, -Rounds
    or -Duration ends it. A check that reads the roll is SKIPPED, saying
    so, where the roll published nothing; the run is OK where no part
    FAILED.

    The Desktop and the Extension are built and started at Idle priority on
    Windows, so they leave the computer to what else runs there; on Linux
    and macOS the Desktop is SKIPPED, saying so, since the app is built for
    Windows alone (Start-XmipOperationDesktop).

    The record, check-<start time>.toml, is written whole after every launch
    and every part: Get-XmipTestStatus says which part runs,
    Get-XmipTestResult -Suite Xmip.ReferenceEnvironment what each said, and
    Stop-XmipTest finds in it what to stop. The console writes it once, at
    the start, and never again, so the two never race over one file.

    Style: doc/governance/powershell-style.md
#>

using namespace System.Collections.Generic


# The check runs in its own PowerShell process. Both clients must build
# apart from the operator's open programs and their deployed settings.
[string] $script:XmipCheckOutput = ''

function Test-XmipReferenceCheck {
    <#
        .SYNOPSIS
            Runs the checks over a roll and writes their verdict into the
            run's record, stopping everything it started however it ends.

        .PARAMETER Record
            The run's record.

        .PARAMETER Cluster
            The cluster the roll rolls.

        .PARAMETER Check
            The checks to make: Coverage, Web, Desktop, Extension.

        .PARAMETER Since
            When Start-XmipTest started the roll this run follows; a roll of
            the cluster spawned before it is another's.

        .PARAMETER Tester
            The person the web host lets act, as Start-XmipOperationWeb
            -Tester takes them; empty for none.

        .PARAMETER Path
            Where the roll writes, as Start-XmipTest -Path named it; empty
            for the System Tests' own area.

        .PARAMETER Log
            The run's log.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Record,

        [Parameter(Mandatory)]
        [string] $Cluster,

        [Parameter(Mandatory)]
        [string[]] $Check,

        [Parameter(Mandatory)]
        [datetime] $Since,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Tester = '',

        [Parameter()]
        [AllowEmptyString()]
        [string] $Path = '',

        [Parameter(Mandatory)]
        [string] $Log
    )

    [datetime] $began = (Get-Process -Id $PID).StartTime
    $state = New-XmipReferenceCheckState @PSBoundParameters -Id $PID -Started $began
    [hashtable] $said = @{ Cluster = $Cluster; Check = $Check -join ', '; Tester = $Tester }
    Write-XmipAudit -Action 'Test-XmipReferenceCheck' -Phase Begin -Property $said
    Write-XmipReferenceCheckRecord -Run $state
    [string] $broke = ''

    try {
        $script:XmipCheckOutput = Split-Path (Get-XmipSystemTestLayout).Target
        Invoke-XmipReferenceCheck -Run $state -Check $Check
    }
    catch {
        # A run that breaks off is FAILED, whatever its parts said so far.
        $broke = $_.Exception.Message
        throw
    }
    finally {
        try {
            Complete-XmipReferenceCheck -Run $state -Broke $broke
        }
        finally {
            $script:XmipCheckOutput = ''
        }
    }
}


function Invoke-XmipReferenceCheck {
    <#
        .SYNOPSIS
            Each check asked for, in order, added to the run as it ends.

        .PARAMETER Run
            The run, from New-XmipReferenceCheckState.

        .PARAMETER Check
            The checks to make.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Run,

        [Parameter(Mandatory)]
        [string[]] $Check
    )

    [string] $waited = ''

    if ('Coverage' -in $Check) {
        $waited = (Confirm-XmipCheckPart -Run $Run -Name 'Coverage' -Check {
                Test-XmipCoveragePart -Run $Run
            }).Reason
    }

    # The web host and the desktop app read the snapshot the roll
    # publishes; one failing never keeps the other from being tried.
    foreach ($name in @('Web', 'Desktop' | Where-Object { $_ -in $Check })) {
        [string] $skipped = if ([string] $Run['snapshot'] -eq '') {
            "Not tried: the roll published no snapshot ($waited)."
        }
        elseif ($name -eq 'Desktop' -and -not $IsWindows) {
            ('Not tried: the Desktop operations app is built for Windows alone; a run ' +
            'started on Windows checks it.')
        }

        if ($skipped) {
            Add-XmipCheckPart -Run $Run -Part (
                New-XmipCheckPart -Name $name -State 'SKIPPED' -Reason $skipped)
            continue
        }

        $null = if ($name -eq 'Web') {
            Confirm-XmipCheckPart -Run $Run -Name 'Web' -Check { Test-XmipWebPart -Run $Run }
        }
        else {
            Confirm-XmipCheckPart -Run $Run -Name 'Desktop' -Check {
                Invoke-XmipAtIdle -Script { Test-XmipDesktopPart -Run $Run }
            }
        }
    }

    if ('Extension' -in $Check) {
        $null = Confirm-XmipCheckPart -Run $Run -Name 'Extension' -Check {
            Invoke-XmipAtIdle -Script { Test-XmipExtensionPart }
        }
    }
}


function New-XmipReferenceCheckState {
    <#
        .SYNOPSIS
            A run of the checks as its record holds it: what it was started
            with, what it launched, and its parts so far. The one shape the
            console's first write and every write of the run share.

        .DESCRIPTION
            Every scalar key is there from the start, so the record's order
            never changes: launched names what Stop-XmipTest ends — web the
            host's pid; desktop the app's pid, with desktop_started and
            desktop_program, so a pid the system gave another process since
            is never stopped; document the desktop app's deployed gui.toml
            and source the file the build deploys it from. The roll is never
            among them: it is the suite's, and Stop-XmipTest stops it.

        .PARAMETER Record
            The run's record.

        .PARAMETER Cluster
            The cluster the roll rolls.

        .PARAMETER Check
            The checks the run makes.

        .PARAMETER Since
            When the roll it follows was started.

        .PARAMETER Tester
            The tester, or empty.

        .PARAMETER Path
            Where the roll writes, or empty for the System Tests' own area.

        .PARAMETER Log
            The run's log.

        .PARAMETER Id
            The run's process id.

        .PARAMETER Started
            When the run's process started.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Builds a run in memory; its callers write its record.')]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)]
        [string] $Record,

        [Parameter(Mandatory)]
        [string] $Cluster,

        [Parameter(Mandatory)]
        [string[]] $Check,

        [Parameter(Mandatory)]
        [datetime] $Since,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Tester = '',

        [Parameter()]
        [AllowEmptyString()]
        [string] $Path = '',

        [Parameter(Mandatory)]
        [string] $Log,

        [Parameter(Mandatory)]
        [int] $Id,

        [Parameter(Mandatory)]
        [datetime] $Started
    )

    return [ordered]@{
        record   = $Record
        suite    = $script:XmipReferenceEnvironmentSuite
        pid      = $Id
        started  = $Started.ToUniversalTime().ToString('o')
        since    = $Since.ToUniversalTime().ToString('o')
        cluster  = $Cluster
        checks   = [string[]] @($Check)
        tester   = $Tester
        path     = $Path
        log      = $Log
        doing    = ''
        snapshot = ''
        state    = ''
        finished = ''
        launched = [ordered]@{
            web = 0; desktop = 0; desktop_started = ''; desktop_program = ''; document = ''
            source = ''
        }
        parts    = [List[object]]::new()
    }
}


function Write-XmipReferenceCheckRecord {
    <#
        .SYNOPSIS
            Writes a run's record whole, from what the run holds.

        .PARAMETER Run
            The run, from New-XmipReferenceCheckState.

        .PARAMETER NoClobber
            Write only where the run has not written its own yet: the
            console's one write, at the start.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Run,

        [Parameter()]
        [switch] $NoClobber
    )

    [System.Collections.Specialized.OrderedDictionary] $written = [ordered]@{}

    foreach ($key in @($Run.Keys | Where-Object { $_ -notin 'record', 'parts' })) {
        $written[$key] = $Run[$key]
    }

    $written['parts'] = @(
        $Run['parts'] | ForEach-Object {
            [ordered]@{ name = $_.Name; state = $_.State; reason = $_.Reason }
        }
    )

    Write-XmipToml -Path $Run['record'] -Value $written -NoClobber:$NoClobber
}


# A part is run and added to the run by New-XmipCheckPart.ps1's
# Confirm-XmipCheckPart and Add-XmipCheckPart (2026-11-10).


function Complete-XmipReferenceCheck {
    <#
        .SYNOPSIS
            Ends a run: says the part it broke off in FAILED where it broke
            off, stops what it launched, as the part Stop, and writes its
            verdict — OK where no part FAILED.

        .PARAMETER Run
            The run, from New-XmipReferenceCheckState.

        .PARAMETER Broke
            Why the run broke off before its last part; empty where it did not.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Run,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Broke = ''
    )

    if ($Broke -ne '') {
        [string] $where = ($Run['doing'] -ne '') ? $Run['doing'] : 'run'
        Add-XmipCheckPart -Run $Run -Part (
            New-XmipCheckPart -Name $where -State 'FAILED' -Reason "the run broke off: $Broke")
    }

    $Run['doing'] = 'Stop'
    Add-XmipCheckPart -Run $Run -Part (Stop-XmipCheckLaunched -Launched $Run['launched'])

    [object[]] $parts = @($Run['parts'])
    [int] $passed = @($parts | Where-Object { $_.State -eq 'OK' }).Count
    [int] $failed = @($parts | Where-Object { $_.State -eq 'FAILED' }).Count
    [int] $skipped = $parts.Count - $passed - $failed
    [string] $verdict = ($failed -eq 0) ? 'OK' : 'FAILED'

    $Run['doing'] = ''
    $Run['state'] = $verdict
    $Run['finished'] = [datetime]::UtcNow.ToString('o')
    Write-XmipReferenceCheckRecord -Run $Run

    [string] $tally = "$passed of $($parts.Count) parts OK" +
    (($skipped -gt 0) ? ", $skipped SKIPPED" : '')

    Write-Host -Object "$verdict. The checks over $($Run['cluster']): $tally."

    [hashtable] $audited = @{
        Action   = 'Test-XmipReferenceCheck'
        Phase    = 'Finished'
        Severity = ($verdict -eq 'OK') ? 'Information' : 'Error'
        Message  = "$verdict, $tally"
        Property = @{
            Cluster = $Run['cluster']
            State   = $verdict
        }
    }
    Write-XmipAudit @audited
}
