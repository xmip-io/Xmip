<#
.SYNOPSIS
    Starting a run of Xmip.ReferenceEnvironment: the Reference Environment
    rolled, and the checks over the roll.

.DESCRIPTION
    Xmip.ReferenceEnvironment is the Reference Environment run in full
    (ADR-0028, amendment 2026-12-08): the roll drives its scenarios through
    every node, Receive Location, Send Port and transport its file declares,
    as local processes or on machines as -Process, -VirtualMachine and
    -Container choose, and the checks over the roll prove that it did and
    that every surface reads it. The checks are tests of the suite beside
    the roll's scenarios: Coverage, every node the file declares running and
    every Receive Location and Send Port it declares carrying documents;
    Web, the web operations tool over the roll; Desktop, the Desktop
    operations app over it; and Extension, the VS Code extension with its
    language server. Start-XmipChosenRoll splits what -Test named into the
    two, starts the roll (Start-XmipSystemTestRoll) and then the checks
    (Start-XmipReferenceCheck), each detached.

    Style: doc/governance/powershell-style.md
#>


# The checks over a roll, in the order a run makes them: Coverage first,
# since it waits for the roll the others read.
[string[]] $script:XmipReferenceCheck = @('Coverage', 'Web', 'Desktop', 'Extension')

# The checks that read the roll: naming one rolls the Reference Environment
# and checks its coverage before the surfaces are tried over it.
[string[]] $script:XmipRollCheck = @('Coverage', 'Web', 'Desktop')

# The switches that act on the roll alone, refused where nothing rolls.
# -ClusterFile is not one: Extension's language server validates that file.
[string[]] $script:XmipRollOnly = @(
    'Stress', 'Rounds', 'Duration', 'TimeFactor', 'Nodes', 'NodeRole', 'NodeCapability'
    'LoadBytes', 'Path', 'PassThru', 'Process', 'VirtualMachine', 'Container'
)


function Split-XmipReferenceTest {
    <#
        .SYNOPSIS
            What -Test names for Xmip.ReferenceEnvironment, split: the roll's
            scenarios, the checks over it, and whether it rolls. Pure.

        .DESCRIPTION
            Nothing named, or *, is the whole suite: every scenario and every
            check. A name or pattern selects among both as one list
            (Expand-XmipTestName), and one matching neither is REFUSED,
            naming the tests there are. Web and Desktop read the roll
            Coverage waits for, so naming either brings Coverage. A check
            that reads the roll rolls it, every scenario where none was
            named: the Reference Environment run in full. Extension alone
            rolls nothing.

        .PARAMETER Test
            What -Test was given.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter()]
        [AllowNull()]
        [AllowEmptyCollection()]
        [SupportsWildcards()]
        [string[]] $Test = @()
    )

    [string[]] $scenarios = @($script:XmipScenarioOfTest.Keys)

    if (Test-XmipWholeSuite -Test $Test) {
        return [pscustomobject]@{
            Scenario = [string[]] @()
            Check    = [string[]] $script:XmipReferenceCheck
            Rolls    = $true
        }
    }

    if ($Test.Count -eq 1 -and $Test[0] -eq 'ConfiguredFlows') {
        return [pscustomobject]@{ Scenario = [string[]] @(); Check = @(); Rolls = $true }
    }
    [string[]] $known = @($scenarios) + @($script:XmipReferenceCheck)
    [string[]] $named = @(Expand-XmipTestName -Test $Test -Known $known)
    [string[]] $scenario = @($named | Where-Object { $_ -in $scenarios })
    [bool] $reads = @($named | Where-Object { $_ -in $script:XmipRollCheck }).Count -gt 0
    [string[]] $check = @(
        $script:XmipReferenceCheck |
            Where-Object { $_ -in $named -or ($_ -eq 'Coverage' -and $reads) }
    )

    return [pscustomobject]@{
        Scenario = $scenario
        Check    = $check
        Rolls    = $scenario.Count -gt 0 -or $reads
    }
}


function Get-XmipReferenceTestRefusal {
    <#
        .SYNOPSIS
            Why a run of Xmip.ReferenceEnvironment refuses a switch for the
            tests it runs, or the empty string where it takes them. Pure.

        .DESCRIPTION
            -Tester is the Web check's, and refused where no Web check runs;
            the roll's switches are refused where nothing rolls, -Test
            Extension alone. A switch that would do nothing is refused,
            never quietly dropped (ADR-0055).

        .PARAMETER Split
            The tests, from Split-XmipReferenceTest.

        .PARAMETER Bound
            What Start-XmipTest was called with.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [PSObject] $Split,

        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Bound
    )

    [string] $tests = @(@($Split.Scenario) + @($Split.Check)) -join ', '

    if ($Bound.ContainsKey('Tester') -and 'Web' -notin @($Split.Check)) {
        return ("REFUSED. -Tester is the Web check's, the person the web host lets act, " +
            "and -Test $tests runs no Web check.")
    }

    [string[]] $idle = @($script:XmipRollOnly | Where-Object { $Bound.ContainsKey($_) })

    if (-not $Split.Rolls -and $idle.Count -gt 0) {
        return ("REFUSED. -$($idle -join ', -') belong to the roll, and -Test $tests " +
            'rolls nothing.')
    }

    return ''
}


function Start-XmipChosenRoll {
    <#
        .SYNOPSIS
            Xmip.ReferenceEnvironment's own work for Start-XmipTest: the
            tests split, the roll checked, built, spawned and recorded, then
            the checks over it started; nothing after a refusal said in
            words. Part of Start-XmipTest's body until 2026-11-23, when
            -ComputerName took the room that file had left.

        .DESCRIPTION
            Every refusal of the roll and of the checks is said before
            either starts: a switch the tests do not take, a check run still
            running, and then what the roll refuses (Resolve-XmipSystemTestChoice,
            Start-XmipSystemTestRoll). The checks follow the roll started
            here and never another: Since is the moment before it, and the
            check takes the cluster's roll spawned after it.

        .PARAMETER Choice
            Caller, Bound and RunsAs, and the values of
            $script:XmipRollHanded as Start-XmipTest holds them.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'The roll and checks ask through Choice.Caller, Start-XmipTest''s own.')]
    [OutputType('Xmip.TestStatus')]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Choice
    )

    $split = Split-XmipReferenceTest -Test $Choice.Test
    $foreign = Get-XmipSuiteSwitchRefusal -Kind roll -Bound $Choice.Bound -Chosen $Choice.Suite
    if ($foreign) {
        Write-Error -Message $foreign
        return
    }
    [string] $refused = Get-XmipReferenceTestRefusal -Split $split -Bound $Choice.Bound

    if ($refused -eq '' -and $split.Check.Count -gt 0) {
        $refused = Get-XmipReferenceCheckTaken
    }

    if ($refused -ne '') {
        Write-Error -Message $refused
        return
    }

    # Resolve once so the roll, placement and every check use the same file.
    $bound = $Choice.Bound
    if ($bound.ContainsKey('ClusterFile')) {
        $source = Get-Item -LiteralPath $bound['ClusterFile'] -ErrorAction Stop
        if ($source.PSIsContainer) {
            $bound['ClusterFile'] = Select-XmipEnvironmentFile -Path $source.FullName -Option (
                '-ClusterFile')
        }
        else {
            $bound['ClusterFile'] = $source.FullName
        }
    }
    elseif (-not (Get-Variable XmipCheckConfiguration -Scope Script -ErrorAction Ignore)) {
        $bound['ClusterFile'] = Select-XmipEnvironmentFile -Option '-ClusterFile'
    }
    [datetime] $since = Get-Date
    [hashtable] $check = @{
        File   = Get-XmipTestClusterPath -Bound $Choice.Bound
        Caller = $Choice.Caller
        Check  = $split.Check
        Since  = $since
        Tester = [string] $Choice.Bound['Tester']
        Path   = [string] $Choice.Bound['Path']
    }

    if (-not $split.Rolls) {
        return Start-XmipReferenceCheck @check
    }

    # The build's pid is what tells the roll started: it is asked for
    # whether or not the caller asked for it, and returned only if he did.
    [bool] $passThru = [bool] $Choice.PassThru
    $Choice.Test = $split.Scenario
    $Choice.PassThru = [switch] $true
    $resolved = Resolve-XmipSystemTestChoice -Choice $Choice

    if ($null -eq $resolved) {
        return
    }

    $rolled = Start-XmipSystemTestRoll @resolved | Select-Object -Last 1

    # Refused, or -WhatIf: the roll said so, and nothing is checked.
    if ($null -eq $rolled) {
        return
    }

    if ($passThru) {
        $rolled
    }

    if ($split.Check.Count -gt 0) {
        $null = Start-XmipReferenceCheck @check
    }
}
