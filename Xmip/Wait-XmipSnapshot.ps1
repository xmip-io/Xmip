<#
.SYNOPSIS
    Waiting for what a roll writes: its first snapshot, or any file a check
    waits on.

    Style: doc/governance/powershell-style.md
#>


# How long a fresh roll is given to publish its first round before the wait
# below gives up and says so. A System Tests round is minutes, not hours.
[timespan] $script:XmipSnapshotWait = [timespan]::FromMinutes(10)


<#
    .SYNOPSIS
    Waits for a snapshot a rolling cluster has not published yet.

    .DESCRIPTION
    A roll publishes when a round ends, so the file a run names does not
    exist between `Start-XmipTest` and the end of its first round. The owner,
    2026-09-23, piping two fresh rolls into the monitor and being refused:
    *Fix it.*

    A path no run names is refused as it always was. A path a run names is
    waited for while that run is still there, and the wait is bounded: a
    round that takes longer than [`SNAPSHOT_WAIT`] is a round the operator
    should hear about rather than a console that hangs (ADR-0055).

    Whether the run is still there is asked of the run records
    (Get-XmipClusterRunning): a roll of the cluster, or its build. A row
    Get-XmipTestStatus keeps after its run ended — a check run's verdict, a
    build that FAILED — is no roll to wait for (2026-11-10).

    .PARAMETER Path
    The snapshot to wait for, full path.

    .PARAMETER Since
    When the bound starts: now, or the roll's spawn where a caller knows it,
    so the bound is the one a fresh roll has for its first round. Named, it
    also says which snapshot is the roll's: one written before it is an
    earlier roll's of the cluster and is waited past (Test-XmipSnapshotPublished;
    2026-12-04, a check run twice took the first run's snapshot for the
    second's and found none of its nodes running).
#>
function Wait-XmipSnapshot {
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter()]
        [datetime] $Since = (Get-Date)
    )

    [Nullable[datetime]] $spawned = ($PSBoundParameters.ContainsKey('Since')) ? $Since : $null

    if (Test-XmipSnapshotPublished -Path $Path -Since $spawned) {
        return
    }

    [object] $rolling = Get-XmipTestStatus |
        Where-Object { Test-XmipSamePath -Left ([string] $_.Snapshot) -Right $Path } |
        Select-Object -First 1

    if ($null -eq $rolling) {
        throw [System.IO.FileNotFoundException]::new(
            "REFUSED. No snapshot at '$Path'. Get-XmipTestStatus names the one a roll publishes.",
            $Path)
    }

    [string] $cluster = [string] $rolling.Cluster
    Write-Host -ForegroundColor DarkGray -Object (
        "   waiting for $cluster to publish its first round...")

    [datetime] $until = $Since.Add($script:XmipSnapshotWait)
    [string] $area = (Get-XmipSystemTestLayout).Area

    while ((Get-Date) -lt $until) {
        if (Test-XmipSnapshotPublished -Path $Path -Since $spawned) {
            return
        }

        # The run may end before it ever publishes — a roll refused at its
        # first round, a cluster stopped by hand. Then there is nothing to
        # wait for and saying so beats waiting out the bound.
        [int[]] $alive = @(Get-XmipClusterRunning -Path $area -Cluster $cluster)

        if ($alive.Count -eq 0) {
            throw [System.InvalidOperationException]::new(
                "REFUSED. $cluster stopped without publishing '$Path'.")
        }

        # Slept, not watched (Wait-XmipFileChange): the estate's tests end the
        # round inside this sleep, and move to that wait with it.
        Start-Sleep -Seconds 2
    }

    [string] $waited = "$cluster published no snapshot within $($script:XmipSnapshotWait)."

    throw [System.TimeoutException]::new("REFUSED. $waited Is its round longer than that?")
}

function Wait-XmipFileChange {
    <#
        .SYNOPSIS
            Waits until a file in a folder is written, or the timeout passes,
            whichever comes first: the event a poll would otherwise sleep out.

        .DESCRIPTION
            What a check waits on is a file another process writes: a
            snapshot, a run record. The watcher wakes the wait as the file is
            written, not up to a poll's interval later (the millisecond rule);
            the timeout bounds it where no event comes, a write between the
            caller's look and the watch among them, so the caller looks again
            at least that often. A folder not there yet has nothing to watch,
            and the timeout is slept.

        .PARAMETER Path
            The folder watched.

        .PARAMETER Filter
            The names of the files watched, wildcards allowed; all by default.

        .PARAMETER Timeout
            The most it waits.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter()]
        [string] $Filter = '*',

        [Parameter()]
        [timespan] $Timeout = [timespan]::FromSeconds(2)
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        Start-Sleep -Duration $Timeout
        return
    }

    [System.IO.FileSystemWatcher] $watcher = [System.IO.FileSystemWatcher]::new($Path, $Filter)

    try {
        $null = $watcher.WaitForChanged(
            [System.IO.WatcherChangeTypes]::All, [int] $Timeout.TotalMilliseconds)
    }
    finally {
        $watcher.Dispose()
    }
}


function Test-XmipSnapshotPublished {
    <#
        .SYNOPSIS
            Whether a roll's snapshot is there and the roll's own: written at
            or after its spawn, where Since names it. A snapshot older than
            the roll is an earlier roll's of its cluster and says nothing of
            this one. The one rule Wait-XmipSnapshot and Get-XmipTestStatus
            both ask.

        .PARAMETER Path
            The snapshot; empty where a run names none.

        .PARAMETER Since
            The roll's spawn; null where any snapshot there will do.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Path,

        [Parameter()]
        [Nullable[datetime]] $Since
    )

    if ($Path -eq '' -or -not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return $false
    }

    if ($null -eq $Since) {
        return $true
    }

    # PowerShell hands a nullable date in as the date itself.
    return [System.IO.File]::GetLastWriteTimeUtc($Path) -ge ([datetime] $Since).ToUniversalTime()
}

function Complete-XmipTestSnapshot {
    <#
        .SYNOPSIS
            Mark the last publication of a stopped roll without losing its observations.
        .DESCRIPTION
            A terminated roll cannot publish its own end. Only mark a snapshot from
            this run. Preserve the original TOML and replace the file atomically.
        .PARAMETER Path
            The snapshot named by the roll record.
        .PARAMETER Since
            The start of this roll.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [datetime] $Since
    )

    if (-not (Test-XmipSnapshotPublished -Path $Path -Since $Since)) { return }
    if (-not $PSCmdlet.ShouldProcess($Path, 'Mark the test ended')) { return }

    $temporary = "$Path.$([guid]::NewGuid()).tmp"
    try {
        $saved = [IO.File]::GetLastWriteTimeUtc($Path)
        Import-XmipOperatorModule
        $surface = [Xmip.Surface.SnapshotOperator]::new($Path)
        try {
            $scope = "$($surface.Root())/test/ended"
            if (-not $surface.Run().Cluster -or $surface.Index().Own($scope)) { return }
        }
        finally {
            $surface.Dispose()
        }
        $text = [IO.File]::ReadAllText($Path)
        $stamp = ($saved.Ticks - [datetime]::UnixEpoch.Ticks) * 100L
        $name = $scope.Replace('\', '\\').Replace('"', '\"')
        $end = @"

[[records]]
scope = "$name"
state = "paused"
severity = 0
evidence = "Test ended"
observed_unix_nanos = $stamp
"@
        [IO.File]::WriteAllText($temporary, "$text`n$end`n")
        if ([IO.File]::GetLastWriteTimeUtc($Path) -eq $saved) {
            [IO.File]::Move($temporary, $Path, $true)
        }
    }
    catch {
        Write-Warning "Could not mark the test ended in $Path. $_"
    }
    finally {
        [IO.File]::Delete($temporary)
    }
}
