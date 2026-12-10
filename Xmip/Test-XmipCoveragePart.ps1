<#
.SYNOPSIS
    The Coverage check over a Reference Environment roll: the roll this run
    follows built and published, every node the Reference Environment
    declares running, and every Receive Location and Send Port it declares
    carrying documents.

.DESCRIPTION
    Xmip.ReferenceEnvironment is the Reference Environment run in full
    (ADR-0028, amendment 2026-12-08), and this is what proves it was: a node,
    a Location or a Send Port added to the file and left unexercised fails
    the check by name, rather than being silently skipped. The roll is the
    one Start-XmipTest started just before the check: of the cluster's
    rolls, the one spawned after Since. Its build is load: it is waited for
    until it ends by itself, its roll spawned or its build FAILED. From the
    roll's spawn its first snapshot is given the bound a fresh roll is given
    for its first round (Wait-XmipSnapshot), and its nodes must then run,
    every node its file declares. Then every Receive Location and Send Port
    the file declares must carry documents within $script:XmipCoverageWait,
    as the snapshot publishes it (Get-XmipCoverageFact): the node's own
    count at each of what its stage counts, Streams at a Receive Location
    and Messages at a Send Port, and the roll's own delivery verdict beneath
    each Receive Location not Done (ADR-0027 clause 6: the published figures
    and verdicts are read, never counted here). The transports are the
    bindings the run gives them: a folder as local processes, HTTP and SFTP
    on machines.

    Style: doc/governance/powershell-style.md
#>


# How long every Receive Location and Send Port has, from the roll's first
# snapshot, to carry a document: a bound on the test, never on Xmip.
[timespan] $script:XmipCoverageWait = [timespan]::FromMinutes(2)


function Test-XmipCoveragePart {
    <#
        .SYNOPSIS
            Waits for the roll this run follows and finds every node,
            Receive Location and Send Port the Reference Environment declares
            exercised; returns what it found in words, or throws, naming
            what was not.

        .PARAMETER Run
            The run, from New-XmipReferenceCheckState: its cluster, when the
            roll was started, where it writes, and where the snapshot is kept.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Run
    )

    [string] $cluster = $Run['cluster']
    [datetime] $since = Get-TomlTime -Node $Run -Name 'since'
    [hashtable] $where = @{ Path = [string] $Run['path'] }
    [PSObject] $spawned = Wait-XmipCoverageBuild @where -Cluster $cluster -Since $since
    [PSObject] $rolled = Wait-XmipCoverageRoll @where -Roll $spawned
    $Run['snapshot'] = [string] $rolled.Roll.Snapshot
    Write-XmipReferenceCheckRecord -Run $Run

    [string] $file = (Get-XmipSystemTestLayout).Configuration
    $declared = Get-XmipReferenceDeclared -Path $file
    [string[]] $running = @(@($rolled.Roll.Nodes) + @($rolled.Roll.RealNodes))
    [string[]] $idle = @($declared.Node | Where-Object { $_ -notin $running })

    if ($idle.Count -gt 0) {
        throw [System.InvalidOperationException]::new(
            "$cluster published $($Run['snapshot']) $($rolled.Seconds) s after its " +
            "spawn, and the nodes $($idle -join ', ') that $file declares do not run: " +
            "$script:XmipReferenceEnvironmentSuite rolls every node its file declares.")
    }

    [hashtable] $carrying = @{ Snapshot = $Run['snapshot']; Declared = $declared }
    [double] $seconds = Wait-XmipCoverageCarried @carrying

    return ("$cluster rolls at $($rolled.Roll.Stress) as pid $($rolled.Roll.Id) and " +
        "published $($Run['snapshot']) $($rolled.Seconds) s after its spawn; every node " +
        "$file declares runs ($($declared.Node -join ', ')), and its " +
        "$($declared.ReceiveLocation.Count) Receive Locations and " +
        "$($declared.SendPort.Count) Send Ports carried documents within $seconds s")
}


function Wait-XmipCoverageBuild {
    <#
        .SYNOPSIS
            Waits while a cluster's build runs and returns its roll once
            spawned; throws, with the build's own reason, where it FAILED or
            the cluster stopped.

        .DESCRIPTION
            A roll started before the check's roll is not the check's roll:
            the record an ended roll of the cluster leaves is listed too, and
            on 2026-12-06 a check took one from the day before for its own,
            found it stopped, and failed while its own roll still built.

        .PARAMETER Cluster
            The cluster, by its name.

        .PARAMETER Since
            When Start-XmipTest started the roll; a roll spawned before it is
            passed over.

        .PARAMETER Path
            Where the roll writes, or empty for the System Tests' own area.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.TestStatus')]
    param(
        [Parameter(Mandatory)]
        [string] $Cluster,

        [Parameter(Mandatory)]
        [datetime] $Since,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Path = ''
    )

    [datetime] $from = $Since.ToUniversalTime()

    while ($true) {
        [object[]] $rows = @(
            Get-XmipTestStatus -Path $Path |
                Where-Object { "$($_.Cluster)" -eq $Cluster -and $_.Kind -in 'roll', 'build' }
        )
        $roll = $rows |
            Where-Object { $_.Kind -eq 'roll' -and $_.StartTime.ToUniversalTime() -ge $from } |
            Select-Object -First 1
        $build = $rows | Where-Object { $_.Kind -eq 'build' } | Select-Object -First 1

        if ($null -ne $roll) {
            return $roll
        }

        if ($null -eq $build) {
            throw [System.InvalidOperationException]::new(
                "$Cluster stopped before its roll was spawned.")
        }

        if ($build.State -ne 'building') {
            throw [System.InvalidOperationException]::new(
                "the build of $Cluster $($build.State): $($build.Fault)")
        }

        # The build's record and the roll's are written in the area: woken as
        # one is, never a poll's interval later.
        [string] $area = ($Path -ne '') ? $Path : (Get-XmipSystemTestLayout).Area
        Wait-XmipFileChange -Path $area -Filter '*.toml'
    }
}


function Wait-XmipCoverageRoll {
    <#
        .SYNOPSIS
            Waits for a roll's first snapshot within the bound a fresh roll
            has from its spawn, and then finds every node its run record
            declares running.

        .DESCRIPTION
            Returns Roll, the roll as Get-XmipTestStatus lists it once it has
            published; Nodes, the nodes its record declares; and Seconds,
            from the roll's spawn to its snapshot. A node runs where it is a
            process of the roll here, or the roll reached it, its snapshot's
            [run] real saying so: as local processes the one, on virtual
            machines the other. Throws, naming what is missing: no snapshot
            within the bound (Wait-XmipSnapshot says which way), or nodes not
            running once it published.

        .PARAMETER Roll
            The roll just spawned, from Wait-XmipCoverageBuild.

        .PARAMETER Path
            Where the roll writes, or empty for the System Tests' own area.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [PSObject] $Roll,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Path = ''
    )

    [string] $cluster = [string] $Roll.Cluster
    [datetime] $spawned = $Roll.StartTime
    [string] $snapshot = [string] $Roll.Snapshot

    if ($snapshot -eq '') {
        throw [System.IO.InvalidDataException]::new(
            "$cluster rolls as pid $($Roll.Id), and its run record names no snapshot.")
    }

    Wait-XmipSnapshot -Path ([System.IO.Path]::GetFullPath($snapshot)) -Since $spawned
    [double] $seconds = [math]::Round(((Get-Date) - $spawned).TotalSeconds, 1)

    $published = Get-XmipTestStatus -Path $Path |
        Where-Object { $_.Kind -eq 'roll' -and $_.State -eq 'running' -and $_.Id -eq $Roll.Id } |
        Select-Object -First 1

    if ($null -eq $published) {
        throw [System.InvalidOperationException]::new(
            "$cluster published $snapshot and then stopped.")
    }

    [string[]] $declared = @()

    if (-not [string]::IsNullOrWhiteSpace($published.Record)) {
        $recorded = Read-XmipToml -Path $published.Record
        $declared = @(Get-TomlValue -Node $recorded -Name 'nodes' -Default @())
    }

    [string[]] $running = @(@($published.Nodes) + @($published.RealNodes))
    [string[]] $missing = @($declared | Where-Object { $_ -notin $running })

    if ($missing.Count -gt 0) {
        throw [System.InvalidOperationException]::new(
            "$cluster published $snapshot $seconds s after its spawn, and its nodes " +
            "$($missing -join ', ') are not running.")
    }

    return [pscustomobject]@{ Roll = $published; Nodes = $declared; Seconds = $seconds }
}


function Wait-XmipCoverageCarried {
    <#
        .SYNOPSIS
            Waits until every Receive Location and Send Port the Reference
            Environment declares has carried a document, as the snapshot
            publishes it, and returns how long it waited in seconds; throws,
            naming each that did not, once the bound has passed.

        .PARAMETER Snapshot
            The roll's snapshot.

        .PARAMETER Declared
            What the Reference Environment declares (Get-XmipReferenceDeclared).

        .PARAMETER For
            The bound.
    #>
    [CmdletBinding()]
    [OutputType([double])]
    param(
        [Parameter(Mandatory)]
        [string] $Snapshot,

        [Parameter(Mandatory)]
        [PSObject] $Declared,

        [Parameter()]
        [timespan] $For = $script:XmipCoverageWait
    )

    [System.Diagnostics.Stopwatch] $clock = [System.Diagnostics.Stopwatch]::StartNew()
    [string] $full = [System.IO.Path]::GetFullPath($Snapshot)
    [string] $folder = Split-Path -Path $full -Parent
    [string] $name = Split-Path -Path $full -Leaf

    while ($true) {
        [object[]] $fact = @(Get-XmipCoverageFact -Snapshot $full)
        [string[]] $missing = @(Get-XmipCoverageMissing -Declared $Declared -Fact $fact)

        if ($missing.Count -eq 0) {
            return [math]::Round($clock.Elapsed.TotalSeconds, 1)
        }

        if ($clock.Elapsed -ge $For) {
            throw [System.TimeoutException]::new(
                "within $For of its first snapshot, $Snapshot says that " +
                "$($missing -join '; ').")
        }

        # The roll rewrites its snapshot each round: woken as it does.
        Wait-XmipFileChange -Path $folder -Filter $name
    }
}
