#requires -Version 7.7.0

Set-StrictMode -Version Latest

function ConvertTo-XmipTestResult {
    <#
        .SYNOPSIS
            One published record as a Xmip.TestResult, its scope split
            into scenario, node, transport and contract.

        .PARAMETER Record
            A Xmip.Operate.HealthRecord, as SnapshotOperator reads it.

        .PARAMETER Root
            The scope the publisher publishes at; what is beneath it is split.

        .PARAMETER Real
            The nodes the run reads rather than simulates, `[run] real`: what
            one publishes is the product's own record, no test's, and comes
            back as nothing, but for the verdict of the run's test beneath
            each of its Receive Locations.

        .PARAMETER Tests
            The tests the run runs, `[run] tests`: a run that reads its nodes
            runs one, Carried, whose name its verdicts are given.

        .PARAMETER Located
            Every Receive Location's scope the snapshot holds, with its name as
            configured (ScopeIndex.Configured and Label): a read node's verdict
            is the leaf directly beneath one.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.TestResult')]
    param(
        [Parameter(Mandatory)]
        [PSObject] $Record,

        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Real = @(),

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Tests = @(),

        [Parameter()]
        [AllowNull()]
        [System.Collections.Generic.IDictionary[string, string]] $Located = $null
    )

    [string[]] $segments = @([Xmip.Surface.ScopeTree]::Parts($Record.Scope))

    if ([Xmip.Surface.ScopeTree]::Beneath($Record.Scope, $Root)) {
        [int] $above = [Xmip.Surface.ScopeTree]::Parts($Root).Count
        $segments = @($segments | Select-Object -Skip $above)
    }

    [string] $node = ''

    if ($segments.Count -ge 2 -and $segments[0] -eq 'node') {
        $node = $segments[1]
        $segments = @($segments | Select-Object -Skip 2)
    }

    # The stage is its first kind's, by the node crate's own rule
    # (node::Scope::stage; ADR-0027, amendment 2026-12-09), never a word read
    # here.
    [string] $stage = ''

    if ($node -ne '') {
        $stage = [Xmip.Surface.ScopeTree]::Stage($Record.Scope)
    }

    [bool] $staged = $stage -ne ''
    [string] $location = ''
    [string] $test = ''

    if ($node -ne '' -and $Real -contains $node) {
        # A node the run reads publishes the product's own records, no
        # test's, and is no result: only a verdict the run's one test, as
        # its [run] tests says it, published beneath one of the node's
        # Receive Locations is, named by the leaf the record carries
        # (ADR-0028, amendment 2026-11-11), the Location by its name as
        # configured, beneath its Receive Port or alone. Neither the test's
        # name nor its leaf is written here, so a rename on either side
        # moves nothing.
        [string] $at = [Xmip.Surface.ScopeTree]::Parent($Record.Scope)

        if ($Tests.Count -ne 1 -or $null -eq $Located -or -not $Located.ContainsKey($at)) {
            return
        }

        $test = $Tests[0]
        $location = $Located[$at]
        $segments = @($segments | Select-Object -Last 1)
    }
    elseif ($staged) {
        # A simulated node that declared a stage publishes it straight under
        # its own name, whatever that name is, at the kind the stage
        # configures: node/<node>/ReceiveLocation/tcp/json is RoundTrip's, as
        # round-trip/ReceiveLocation/tcp/json is when the roll runs the test
        # whole. The stage is read from the path, never from the node's name.
        $segments = @('round-trip') + $segments
    }

    # The kind a verdict stands at is no transport: round-trip/ReceiveLocation/
    # tcp/json reads tcp over json, the kind read by the node crate's rule
    # (node::Scope::stage; ADR-0027, amendment 2026-12-09).
    [bool] $kinded = [Xmip.Surface.ScopeTree]::Stage($Record.Scope) -ne ''

    if ($test -eq '' -and $kinded -and $segments.Count -ge 2) {
        $segments = @($segments[0]) + @($segments | Select-Object -Skip 2)
    }

    [string] $scenario = if ($segments.Count -ge 1) { $segments[0] } else { '' }
    [bool] $paired = $test -eq '' -and $scenario -ne ''

    return [PSCustomObject]@{
        PSTypeName = 'Xmip.TestResult'
        Suite      = $script:XmipReferenceEnvironmentSuite
        Test       = if ($test -ne '') { $test } else { ConvertTo-XmipTestName -Scenario $scenario }
        Scenario   = $scenario
        Node       = $node
        Stage      = $stage
        Location   = $location
        Transport  = if ($paired -and $segments.Count -ge 2) { $segments[1] } else { '' }
        Contract   = if ($paired) { @($segments | Select-Object -Skip 2) -join '/' } else { '' }
        State      = [Xmip.Surface.English]::Mood($Record.State)
        Severity   = [int] $Record.Severity
        Evidence   = $Record.Evidence
        Observed   = $Record.Observed.LocalDateTime
        Scope      = $Record.Scope
    }
}
