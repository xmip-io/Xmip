#requires -PSEdition Core
#requires -Version 7.7.0

<#
.SYNOPSIS
    A System Tests roll's run record: where it is and what it says.

.DESCRIPTION
    Start-XmipSystemTestRoll writes one record per roll, roll-<pid>.toml, in
    the roll area; Get-XmipTestStatus reads it, and lists the roll from it
    after the roll ended, Start-XmipSystemTestRoll asks which rolls a cluster
    already has and clears that cluster's ended ones as it starts it again,
    and Stop-XmipTest deletes it. The name is decided here and nowhere else.
    Get-XmipTestResult reads the snapshot the latest shown one names.

    Style: doc/governance/powershell-style.md
#>


function Get-XmipRollRecordPath {
    <#
        .SYNOPSIS
            Where the run record of the roll with this pid is, whether or
            not it exists.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Path,

        [Parameter(Mandatory = $true)]
        [int] $Id
    )

    return (Join-Path -Path $Path -ChildPath "roll-$Id.toml")
}


function Get-XmipRollRecord {
    <#
        .SYNOPSIS
            The run records in a roll area, each with the pid it is named for
            and what it says.

        .DESCRIPTION
            One object per record: Id, the roll's pid; File, the record's
            path; Record, the document as Read-XmipToml read it. With -Id,
            that roll's alone, and nothing when it has no record.

        .PARAMETER Path
            The roll area.

        .PARAMETER Id
            One roll's pid.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Path,

        [Parameter(Mandatory = $false)]
        [int] $Id = 0
    )

    [string] $one = if ($Id -gt 0) { "$Id" } else { '*' }

    foreach ($read in @(Read-XmipRunRecord -Path $Path -Kind roll -Name $one)) {
        if ($read.Name -notmatch '^\d+$') {
            continue
        }

        [pscustomobject] @{
            Id     = [int] $read.Name
            File   = $read.File
            Record = $read.Record
        }
    }
}


function Get-XmipLatestRollSnapshot {
    <#
        .SYNOPSIS
            The snapshot of the roll started last in a roll area, running or
            ended. Empty where no record names one.

        .PARAMETER Path
            The roll area.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Path
    )

    $latest = @(
        Get-XmipRollRecord -Path $Path |
            Sort-Object -Property {
                [string] $started = Get-TomlValue -Node $_.Record -Name 'started' -Default (
                    '0001-01-01T00:00:00Z')
                [datetimeoffset]::Parse($started, [cultureinfo]::InvariantCulture).UtcDateTime
            }
        ) | Select-Object -Last 1

        if ($null -eq $latest) {
            return ''
        }

        return [string](Get-TomlValue -Node $latest.Record -Name 'snapshot' -Default '')
    }


    function Get-XmipRollClusterFile {
        <#
        .SYNOPSIS
            The cluster file the roll publishing the first of these snapshots
            was started with, as its run record names it (cluster_file): the
            run's own, written under the roll area from the Reference
            Environment (Write-XmipTestCluster). Else the one the roll whose
            node is at the first of these local endpoints was started with.
            Empty where no record in the area names one of them, as for a
            roll started by hand.

        .PARAMETER Snapshot
            The snapshots, in the order the operator named them.

        .PARAMETER Local
            The local endpoints, in the order the operator named them.

        .PARAMETER Path
            The roll area; the System Tests' unless given.
    #>
        [CmdletBinding()]
        [OutputType([string])]
        param(
            [Parameter(Mandatory = $true)]
            [AllowEmptyCollection()]
            [string[]] $Snapshot,

            [Parameter(Mandatory = $false)]
            [AllowEmptyCollection()]
            [string[]] $Local = @(),

            [Parameter(Mandatory = $false)]
            [string] $Path = (Get-XmipSystemTestLayout).Area
        )

        [object[]] $records = @(Get-XmipRollRecord -Path $Path)

        foreach ($named in $Snapshot) {
            foreach ($read in $records) {
                [string] $published = Get-TomlValue -Node $read.Record -Name 'snapshot' -Default ''
                [string] $file = Get-TomlValue -Node $read.Record -Name 'cluster_file' -Default ''

                if ($file -ne '' -and (Test-XmipSamePath -Left $published -Right $named)) {
                    return $file
                }
            }
        }

        if ($Local.Count -eq 0) {
            return ''
        }

        [object[]] $nodes = @(Get-XmipRollNode -Path $Path)

        foreach ($endpoint in $Local) {
            foreach ($node in $nodes) {
                if ($node.Endpoint -eq $endpoint) {
                    return $node.ClusterFile
                }
            }
        }

        return ''
    }


    function Get-XmipRollNode {
        <#
        .SYNOPSIS
            Each node of every roll whose run record is in a roll area, as
            its run started it: Cluster, the name its cluster file declares;
            Node; Scope, xmip:///<cluster>/node/<node>; Endpoint, the local
            endpoint the run gives it (Get-XmipSystemTestEndpoint); Roles,
            the roles it declares, by the runtime's own parse
            (ConvertTo-XmipNodeRole); Snapshot, what its roll publishes; and
            ClusterFile, the roll's own cluster file. Nothing of a record
            that names no cluster file there.

        .PARAMETER Path
            The roll area; the System Tests' unless given.
    #>
        [CmdletBinding()]
        [OutputType([pscustomobject])]
        param(
            [Parameter(Mandatory = $false)]
            [string] $Path = (Get-XmipSystemTestLayout).Area
        )

        foreach ($read in @(Get-XmipRollRecord -Path $Path)) {
            [string] $file = Get-TomlValue -Node $read.Record -Name 'cluster_file' -Default ''

            if ($file -eq '' -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
                continue
            }

            [string] $published = Get-TomlValue -Node $read.Record -Name 'snapshot' -Default ''
            $rolled = Read-XmipTestCluster -Path $file

            foreach ($node in $rolled.Nodes) {
                [string] $declares = ConvertTo-XmipNodeRole -Role $rolled.Role[$node]

                [pscustomobject] @{
                    Cluster     = $rolled.Name
                    Node        = $node
                    Scope       = "$($rolled.Scope)/node/$node"
                    Endpoint    = Get-XmipSystemTestEndpoint -Cluster $rolled.Name -Node $node
                    Roles       = [string[]] @($declares -split ',' | Where-Object { $_ -ne '' })
                    Snapshot    = $published
                    ClusterFile = $file
                }
            }
        }
    }


    function Get-XmipRollMonitoringNode {
        <#
        .SYNOPSIS
            The node of the roll publishing a snapshot that declares the
            monitoring role, which gathers its cluster's view (ADR-0027
            decision 8): found by the role it declares, never by its name.
            Throws where the roll's file declares none, or more than one.

        .PARAMETER Snapshot
            The roll's snapshot.

        .PARAMETER Path
            The roll area; the System Tests' unless given.
    #>
        [CmdletBinding()]
        [OutputType([pscustomobject])]
        param(
            [Parameter(Mandatory = $true)]
            [string] $Snapshot,

            [Parameter(Mandatory = $false)]
            [string] $Path = (Get-XmipSystemTestLayout).Area
        )

        [object[]] $monitoring = @(
            Get-XmipRollNode -Path $Path | Where-Object {
                (Test-XmipSamePath -Left $_.Snapshot -Right $Snapshot) -and
                $_.Roles -ccontains 'monitoring'
            }
        )

        if ($monitoring.Count -ne 1) {
            throw ("the roll publishing $Snapshot declares $($monitoring.Count) nodes with the " +
                'monitoring role in its cluster file; its Desktop and Web follow the one that does')
        }

        return $monitoring[0]
    }
