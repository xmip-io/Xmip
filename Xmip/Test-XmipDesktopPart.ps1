<#
.SYNOPSIS
    The Desktop check over a Reference Environment roll: the Desktop operations app
    started over the roll's monitoring node at its local endpoint as an
    operator starts it, told the System Tests' tester directory, up for a
    minute, and an act pressed over that node taken.

.DESCRIPTION
    The app is started by Start-XmipOperationWeb -Desktop, the one start an
    operator and the demo's run sheet use too: it builds the app, writes the
    gui.toml deployed beside its executable from the source the build
    deploys it from — the roll's node that declares the monitoring role, at
    its local endpoint, its one cluster, since a snapshot is never acted on,
    and Directory = "tester", so the user the app runs as acts with every
    role, as the demo shows Retry, Dismiss, Replay and Pause from it — and
    starts it, audited (ADR-0028, amendments 2026-11-10, 2026-11-11,
    2026-12-05 and 2026-12-09). The stop
    part gives the deployed copy back as the build deploys it. The app is
    the Windows build alone, as every build is for now (ADR-0014, amendment
    2026-11-02).

    What is proved is that the app starts over that document, which names
    the tester directory, stays up, and declares it reads that snapshot:
    its process declaration's location is what it reads, by the one rule
    both hosts declare by (SurfaceChoice.Declared; ADR-0028, amendment
    2026-11-21). With a path it cannot read it says so on its page and stays
    up (gui.toml), so the declaration says what it opened, not that every
    read of it succeeded. An act is then pressed over the node it follows,
    through Xmip.Surface, the library it acts through, and must be Taken or
    Asked (Test-XmipRollAct).

    Style: doc/governance/powershell-style.md
#>


# How long the app must stay up over the roll to be said OK.
[timespan] $script:XmipDesktopPartUp = [timespan]::FromMinutes(1)


function Test-XmipDesktopPart {
    <#
        .SYNOPSIS
            Starts the Desktop operations app over the run's monitoring node
            with Start-XmipOperationWeb -Desktop, watches it stay up and
            presses an act over that node; returns what it found in words, or
            throws why not.

        .PARAMETER Run
            The run, from New-XmipReferenceCheckState: its snapshot, and where the app
            and the document it launched are kept.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Run
    )

    $monitoring = Get-XmipRollMonitoringNode -Snapshot $Run['snapshot']
    [hashtable] $asked = @{
        Desktop     = $true
        Local       = @($monitoring.Endpoint)
        PassThru    = $true
        ErrorAction = 'Stop'
    }
    $app = Start-XmipOperationWeb @asked

    if ($null -eq $app) {
        throw [System.InvalidOperationException]::new(
            'Start-XmipOperationWeb -Desktop started no app.')
    }

    $Run['launched']['document'] = $app.Document
    $Run['launched']['source'] = $app.Source
    $Run['launched']['desktop'] = [int] $app.Id
    $Run['launched']['desktop_started'] = $app.StartTime.ToUniversalTime().ToString('o')
    $Run['launched']['desktop_program'] = $app.Program
    Write-XmipReferenceCheckRecord -Run $Run

    # What it read as it started; the Stop part ends it either way.
    [string] $told = Get-XmipDesktopPartDirectory -Document $app.Document

    if ($told -ne 'tester') {
        throw [System.InvalidOperationException]::new(
            "the app, pid $($app.Id), reads $($app.Document), which names no tester " +
            "directory but '$told', so it opens as an Observer, with no Configure and no acts")
    }

    try {
        Wait-XmipDesktopPartUp -Process $app.Process -For $script:XmipDesktopPartUp
    }
    catch [System.InvalidOperationException] {
        # Ended by itself: its pid is the system's to give again, and the
        # Stop part must never end what was given it.
        $Run['launched']['desktop'] = 0
        Write-XmipReferenceCheckRecord -Run $Run
        throw
    }

    [string] $read = Get-XmipDesktopPartRead -Process $app.Process

    if ($read -ne $monitoring.Endpoint) {
        throw [System.InvalidOperationException]::new(
            "the app, pid $($app.Id), declares it reads '$read', not the roll's " +
            "monitoring node at $($monitoring.Endpoint) that $($app.Document) names")
    }

    [string] $acted = Test-XmipRollAct -Node $monitoring

    return ("built and started by Start-XmipOperationWeb -Desktop as pid $($app.Id), " +
        "$($app.Document) naming $($monitoring.Endpoint) and the System Tests' tester " +
        'directory, so the user it runs as acts with every role; it stayed up for ' +
        "$($script:XmipDesktopPartUp) and declares it reads that node; $acted")
}


function Get-XmipDesktopPartDirectory {
    <#
        .SYNOPSIS
            The directory the app's deployed gui.toml names in its [Xmip]
            table, which grants the role where none is stated (ADR-0009,
            amendment 2026-10-06); empty where it names none.

        .PARAMETER Document
            The deployed gui.toml.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Document
    )

    # Read key by key, whichever shape PSToml returned (Read-XmipToml).
    $xmip = Get-TomlValue -Node (Read-XmipToml -Path $Document) -Name 'Xmip'

    return [string] (Get-TomlValue -Node $xmip -Name 'Directory' -Default '')
}


function Get-XmipDesktopPartRead {
    <#
        .SYNOPSIS
            What the started app declares it reads: the location of its own
            process declaration (ADR-0053), which the app writes by the one
            rule both hosts declare by (SurfaceChoice.Declared); empty where
            it declared none.

        .PARAMETER Process
            The app's process, as Start-XmipOperationWeb -Desktop returned it.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [System.Diagnostics.Process] $Process
    )

    [object[]] $declared = @(Get-XmipProcess | Where-Object -Property Id -EQ $Process.Id)

    return [string] ($declared | Select-Object -First 1 -ExpandProperty Location)
}


function Wait-XmipDesktopPartUp {
    <#
        .SYNOPSIS
            Watches a process stay up for a while; throws, saying when and
            with what exit code, where it ends before.

        .PARAMETER Process
            The process, as Start-XmipOperationWeb -Desktop returned it.

        .PARAMETER For
            How long it must stay up.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [System.Diagnostics.Process] $Process,

        [Parameter(Mandatory)]
        [timespan] $For
    )

    [System.Diagnostics.Stopwatch] $clock = [System.Diagnostics.Stopwatch]::StartNew()

    # Waited on the process itself, so an end is seen as it happens.
    if (-not $Process.WaitForExit([int] $For.TotalMilliseconds)) {
        return
    }

    [int] $seconds = [int] $clock.Elapsed.TotalSeconds

    throw [System.InvalidOperationException]::new(
        "it ended $seconds s after it started, exit code $($Process.ExitCode); " +
        'its audit and the operating system''s log say why.')
}
