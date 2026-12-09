#requires -Version 7.7.0

Set-StrictMode -Version Latest

function Get-XmipTestResult {
    <#
        .SYNOPSIS
            What an Xmip test run says now: one object per scope from the
            snapshot it publishes — suite, scenario, transport, contract, state
            and the evidence.

        .DESCRIPTION
            A snapshot is published by a roll, so what this reads is the
            Reference Environment's roll and says so.
            Reads the snapshot TOML a roll writes after every round (ADR-0028
            clause 4: a verdict is health, per scope) through the surfaces' own
            reader, Xmip.Surface's SnapshotOperator in the operator module, and
            emits one object per record, worst first, with the scope split into
            what an operator filters on.
            A record under `node/<name>` is that node's, and `node` alone
            is the cluster's rollup of its nodes. A role node publishes its
            stage of RoundTrip under its name, at the kind its stage
            configures, as node/<name>/ReceiveLocation/<transport>/<contract>
            — R receives, P processes at a Subscription, S sends at a Send
            Port — and those are RoundTrip's. It reads a file
            and computes nothing but the split — the judgment is the roll's
            (ADR-0027 clause 6).

            Beside the roll's records, -Suite Xmip.ReferenceEnvironment
            returns the latest run of the checks over a roll: one object per
            part, Coverage, Web, Desktop, Extension and Stop, OK, FAILED or
            SKIPPED, the reason in Message and Evidence — the parts written so
            far while it runs (ADR-0028, amendment 2026-12-08).

            -Suite Xmip.Core reads the estate's Pester suite instead: the
            latest run Start-XmipTest -Suite Xmip.Core started, one object
            per test that failed, with the path Pester names it by in Name
            and its message in Message. A run that passed says OK in words
            and returns nothing; one still running says so and returns
            nothing, since it has no verdict yet. -Suite Xmip.Internal reads
            its latest run the same way: one object per crate or .NET project
            and test that failed, its module's folder in Test, the test in
            Name and the words that say why in Message, which a run on a test
            computer brings back with -ComputerName.

        .PARAMETER Path
            The snapshot file, or a directory: the snapshot of the roll
            started last there, running or ended, as Get-XmipTestStatus lists
            it, else its one `<cluster>-snapshot.xmip`; with more than one
            cluster there and no roll listed, name the file. Defaults to
            `.local-work/system-test` under the
            repository. For -Suite Xmip.Core alone, the directory of its
            run records, `.local-work/estate` unless said.

        .PARAMETER Test
            Only these tests, by the names Start-XmipTest takes: RoundTrip,
            LowLatency, HeavyLoad, Retention, Filing, ExclusiveClaim,
            DailyBacklog and the checks Coverage, Web, Desktop and Extension;
            or node, for the cluster's rollup of its nodes. For Xmip.Core,
            the Pester files by name: Toml, XmipTest. Wildcards allowed, as
            -Node takes them.

        .PARAMETER Node
            Only records published by these nodes, wildcards allowed.

        .PARAMETER Worst
            Only the single worst record, by the order every surface ranks by
            (ScopeTree.Worst): the worse mood, then the higher severity, then
            the scope. For Xmip.Core, the first failure.

        .PARAMETER Suite
            Which suite's results: Xmip.ReferenceEnvironment, the default,
            Xmip.Core or Xmip.Internal, as Start-XmipTest -Suite names them,
            wildcards allowed. A provider's suite reports through its own
            command and is REFUSED here, naming it.

        .PARAMETER ComputerName
            The results on that test computer instead, as its own
            Get-XmipTestResult reads them in the copy of the estate
            Start-XmipTest -ComputerName sent there; -Path is that copy's.

        .EXAMPLE
            Get-XmipTestResult -Suite Xmip.Core

        .EXAMPLE
            Get-XmipTestResult -Suite Xmip.Internal -ComputerName build1

        .EXAMPLE
            Get-XmipTestResult | Where-Object -Property State -NE -Value fine

        .EXAMPLE
            Get-XmipTestResult -Test RoundTrip -Worst

        .EXAMPLE
            # A cluster whose file names it CL1 publishes CL1-snapshot.xmip.
            Get-XmipTestResult -Path .local-work/system-test/CL1-snapshot.xmip -Node RX1
    #>
    [CmdletBinding()]
    [OutputType('Xmip.TestResult')]
    param(
        [Parameter()]
        [string] $Path,

        [Parameter()]
        [SupportsWildcards()]
        [string[]] $Test,

        [Parameter()]
        [SupportsWildcards()]
        [string[]] $Node,

        [Parameter()]
        [switch] $Worst,

        [Parameter()]
        [SupportsWildcards()]
        [string] $Suite = $script:XmipReferenceEnvironmentSuite,

        [Parameter()]
        [ArgumentCompleter({
            & (Get-Module -Name Xmip | Select-Object -First 1) {
                Get-XmipTestComputerChoice -Word $args[0] } $args[2]
        })]
        [ValidateNotNullOrWhiteSpace()]
        [string] $ComputerName
    )

    $ErrorActionPreference = 'Stop'

    # There, that computer's own Get-XmipTestResult answers, as Xmip.TestResult.
    if ($PSBoundParameters.ContainsKey('ComputerName')) {
        [hashtable] $asked = @{ Suite = $Suite; Worst = [bool] $Worst }

        foreach ($name in 'Path', 'Test', 'Node') {
            if ($PSBoundParameters.ContainsKey($name)) {
                $asked[$name] = $PSBoundParameters[$name]
            }
        }

        $computer = Read-XmipTestComputer -Name $ComputerName
        Invoke-XmipTestComputer -Computer $computer -Command Get-XmipTestResult -Parameter $asked |
            ForEach-Object { $_.PSObject.TypeNames.Insert(0, 'Xmip.TestResult'); $_ }

        return
    }

    # Which suite is read as Start-XmipTest reads it, a bare Core refused
    # saying Xmip.Core; a snapshot is the roll's, a record of
    # failures the estate's, and a provider's suite reports through its own
    # command.
    [object[]] $known = @(Get-XmipTestSuite)
    [string] $refused = Get-XmipTestSuiteRefusal -Name $Suite -Known $known

    if ($refused -ne '') {
        Write-Error $refused
        return
    }

    [object[]] $matched = @(Get-XmipNamedTestSuite -Name $Suite -Known $known)

    foreach ($one in @($matched | Where-Object { $_.Kind -eq 'command' })) {
        Write-Error ("REFUSED. $($one.Name) reports through its provider's own command, " +
            "$($one.Command); Xmip keeps no record of it.")
    }

    [bool] $rolls = @($matched | Where-Object { $_.Kind -eq 'roll' }).Count -gt 0

    # The checks over the roll, every part in words, before the roll's own
    # records; a FAILED one is worse than any record, so -Worst names it.
    [object[]] $checked = @(
        if ($rolls) {
            Get-XmipCheckResult | Where-Object {
                Test-XmipTestResultWanted -Result $_ -Test $Test -Node $Node
            }
        }
    )
    [object[]] $failing = @($checked | Where-Object { $_.State -eq 'FAILED' })

    if ($Worst -and $failing.Count -gt 0) {
        return $failing[0]
    }

    if (-not $Worst) {
        $checked
    }

    # -Path is the estate's record directory only when the estate alone was
    # asked for; beside the roll it is the snapshot's. Xmip.Internal
    # records its runs there too.
    foreach ($one in @($matched | Where-Object { $_.Kind -in 'pester', 'internal' })) {
        [string] $area = if ($rolls) { '' } else { $Path }
        Get-XmipEstateResult -Path $area -Test $Test -Worst:$Worst -Suite $one.Name
    }

    if (-not $rolls) {
        return
    }

    if ([string]::IsNullOrWhiteSpace($Path)) {
        $Path = (Get-XmipSystemTestLayout).Area
    }

    # A directory is read for the latest shown roll's snapshot, running or
    # ended, and for its one cluster's where no record names one.
    if (Test-Path -LiteralPath $Path -PathType Container) {
        [string] $latest = Get-XmipLatestRollSnapshot -Path $Path
        $Path = if ($latest -ne '') {
            $latest
        } else {
            Resolve-XmipClusterFile -Directory $Path -Kind 'snapshot'
        }
    }

    # A run of the Extension check alone rolls nothing and publishes none.
    if (-not (Test-Path -LiteralPath $Path)) {
        if ($checked.Count -eq 0) {
            Write-Error "No snapshot at $Path. A roll publishes one after its first round."
        }

        return
    }

    # Read by the surfaces' own snapshot reader and ranked by the runtime's
    # worst-first order: this module keeps no reader, no mood words and no
    # ranking of its own (the owner, 2026-09-24: code is placed once).
    Import-XmipOperatorModule
    # A full path: .NET does not share this session's location.
    $surface = [Xmip.Surface.SnapshotOperator]::new((Resolve-Path -LiteralPath $Path).ProviderPath)
    [string] $root = $surface.Root()
    $run = $surface.Run()
    [string[]] $real = @($run.RealNodes)
    [string[]] $tests = @($run.Tests)
    # Every Receive Location the snapshot holds, by its scope, read as it is
    # configured: a read node's verdict stands beneath one (ADR-0027,
    # amendment 2026-12-09), wherever its Receive Port puts it.
    $index = $surface.Index()
    $located = [System.Collections.Generic.Dictionary[string, string]]::new(
        [StringComparer]::Ordinal)

    foreach ($at in @($index.Configured([Xmip.Surface.ScopeTree]::Stages[0]))) {
        $located[$at] = $index.Label($at)
    }

    [object[]] $kept = @(
        foreach ($record in @($surface.Health([Xmip.Surface.ScopeTree]::Root))) {
            [hashtable] $read = @{
                Record = $record; Root = $root; Real = $real; Tests = $tests; Located = $located
            }
            $result = ConvertTo-XmipTestResult @read

            # A record a read node published of itself is no test's result.
            if ($null -eq $result) {
                continue
            }

            if (-not (Test-XmipTestResultWanted -Result $result -Test $Test -Node $Node)) {
                continue
            }

            [PSCustomObject]@{ Record = $record; Result = $result }
        }
    )

    if ($Worst) {
        $worstRecord = [Xmip.Surface.ScopeTree]::Worst(
            [Xmip.Operate.HealthRecord[]] @($kept | ForEach-Object { $_.Record }))

        return $kept |
            Where-Object { [object]::ReferenceEquals($_.Record, $worstRecord) } |
            Select-Object -First 1 -ExpandProperty Result
    }

    return $kept | ForEach-Object { $_.Result }
}

function Test-XmipTestResultWanted {
    <#
        .SYNOPSIS
            Whether one result is among the tests and the nodes asked for:
            each list a set of wildcards, and an absent list wants all.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [PSObject] $Result,

        [Parameter()]
        [AllowNull()]
        [string[]] $Test,

        [Parameter()]
        [AllowNull()]
        [string[]] $Node
    )

    if ($null -ne $Test -and @($Test | Where-Object { $Result.Test -like $_ }).Count -eq 0) {
        return $false
    }

    return ($null -eq $Node -or @($Node | Where-Object { $Result.Node -like $_ }).Count -gt 0)
}

function ConvertTo-XmipTestResult {
    <#
        .SYNOPSIS
            One published record as an Xmip.TestResult, its scope split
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
