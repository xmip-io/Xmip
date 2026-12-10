#requires -PSEdition Core
#requires -Version 7.7.0

<#
.SYNOPSIS
    What the Coverage check demands and what it finds: every node, Receive
    Location and Send Port the Reference Environment declares, and what a
    roll's snapshot publishes of each.

.DESCRIPTION
    Apart from Test-XmipCoveragePart.ps1, which waits for a roll, so that
    what is demanded and what counts as carried are pure and asserted
    without one (test/ReferenceCheck.Test.ps1 reads the file and fails where
    the check would leave a node or a Location of it unexercised; ADR-0028,
    amendment 2026-12-08).

    Style: doc/governance/powershell-style.md
#>


function Get-XmipReferenceDeclared {
    <#
        .SYNOPSIS
            Every node a cluster file declares, every Receive Location and
            Send Port of its Xmip Applications, and every Node capability
            one of them requires: what the Coverage check demands.

        .PARAMETER Path
            The cluster file: the Reference Environment where a run checks it.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    $document = Read-XmipConfiguration -Path $Path
    $nodes = Get-XmipClusterNodeRole -Document $document
    [System.Collections.Generic.List[string]] $receive = @()
    [System.Collections.Generic.List[string]] $send = @()
    [System.Collections.Generic.List[string]] $requires = @()
    [hashtable] $listed = @{
        receive_locations = $receive
        send_ports        = $send
        work_processes    = $null
    }

    [object[]] $applications = @(
        Get-TomlValue -Node $document -Name 'xmip_applications' -Default @()
    )

    foreach ($application in $applications) {
        foreach ($kind in @($listed.Keys)) {
            foreach ($one in @(Get-TomlValue -Node $application -Name $kind -Default @())) {
                if ($null -ne $listed[$kind]) {
                    $listed[$kind].Add([string] (Get-TomlValue -Node $one -Name 'name'))
                }

                foreach ($word in @(Get-TomlValue -Node $one -Name 'requires' -Default @())) {
                    if (-not $requires.Contains([string] $word)) {
                        $requires.Add([string] $word)
                    }
                }
            }
        }
    }

    return [pscustomobject]@{
        Node            = [string[]] @($nodes.Nodes)
        Capability      = $nodes.Capability
        ReceiveLocation = [string[]] $receive.ToArray()
        SendPort        = [string[]] $send.ToArray()
        Requires        = [string[]] $requires.ToArray()
    }
}


function Get-XmipCoverageFact {
    <#
        .SYNOPSIS
            What a roll's snapshot publishes of each Receive Location and
            Send Port its nodes run: the node, the stage, the name, what the
            stage counts and the node's count of it there, and beneath a
            Receive Location the roll's own delivery verdict and its
            evidence.

        .DESCRIPTION
            Read by the surfaces' own snapshot reader, as Get-XmipTestResult
            reads it: this module keeps no reader of its own and counts
            nothing (ADR-0027 clause 6). Each stage is read by the kind it
            counts, as the runtime counts it (observe::Counted::at, asked
            through ScopeTree.CountedAt): Streams at a Receive Location,
            Messages at a Send Port (ADR-0027 clause 5).

        .PARAMETER Snapshot
            The snapshot, a full path.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Snapshot
    )

    Import-XmipOperatorModule
    $surface = [Xmip.Surface.SnapshotOperator]::new($Snapshot)

    try {
        $index = $surface.Index()

        # Each scope of the kind its stage configures, a Receive Location
        # beneath its Receive Port or alone, a Send Port, on every node, read
        # by its name as configured (ADR-0027, amendment 2026-12-09).
        foreach ($stage in 'receive', 'send') {
            $kind = [Xmip.Surface.ScopeTree]::CountedAt($stage)

            foreach ($at in @($index.Configured($stage))) {
                [string] $node = [Xmip.Surface.ScopeTree]::Node($at)

                if ($node -eq '') {
                    continue
                }

                $verdict = @($surface.Health("$at/delivery")) | Select-Object -First 1
                $counted = $surface.Figures($at).Of($kind)
                [bool] $judged = $null -ne $verdict

                [pscustomobject]@{
                    Node     = $node
                    Stage    = $stage
                    Name     = [string] $index.Label($at)
                    Counted  = "$kind"
                    Carried  = if ($null -eq $counted) { [uint64] 0 } else { [uint64] $counted }
                    Delivery = if ($judged) { "$($verdict.State)" } else { '' }
                    Evidence = if ($judged) { [string] $verdict.Evidence } else { '' }
                }
            }
        }
    }
    finally {
        $surface.Dispose()
    }
}


function Get-XmipCoverageMissing {
    <#
        .SYNOPSIS
            Each node-placed Receive Location and Send Port a cluster file
            declares that a snapshot does not show carrying documents, in
            words; nothing where every one does. Pure.

        .DESCRIPTION
            A Receive Location is carried where a node counts Streams
            received there and the roll judged what it dropped there, its
            delivery verdict published and not Done; a Send Port where a
            node counts Messages sent there: each what its stage counts.
            One placed on no node, or counting none yet, is named with what
            is known of it.

        .PARAMETER Declared
            What the file declares (Get-XmipReferenceDeclared).

        .PARAMETER Fact
            What the snapshot publishes (Get-XmipCoverageFact).
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [PSObject] $Declared,

        [Parameter()]
        [AllowEmptyCollection()]
        [object[]] $Fact = @()
    )

    [hashtable] $asked = @{ receive = $Declared.ReceiveLocation; send = $Declared.SendPort }
    [hashtable] $word = @{ receive = 'Receive Location'; send = 'Send Port' }

    foreach ($stage in 'receive', 'send') {
        foreach ($name in @($asked[$stage])) {
            [object[]] $at = @($Fact | Where-Object { $_.Stage -eq $stage -and $_.Name -eq $name })
            [string] $what = "the $($word[$stage]) $name"

            if ($at.Count -eq 0) {
                "$what runs on no node"
                continue
            }

            [string] $nodes = @($at | ForEach-Object { $_.Node }) -join ', '

            if (@($at | Where-Object { $_.Carried -gt 0 }).Count -eq 0) {
                "$what, on $nodes, counts no $($at[0].Counted) yet"
                continue
            }

            if ($stage -ne 'receive') {
                continue
            }

            [object[]] $judged = @($at | Where-Object { $_.Delivery -ne '' })

            if ($judged.Count -eq 0) {
                "$what, on $nodes, has no delivery verdict of the roll's yet"
            }
            elseif (@($judged | Where-Object { $_.Delivery -ne 'Done' }).Count -eq 0) {
                "$what, on $nodes, is Done: $($judged[0].Evidence)"
            }
        }
    }
}
