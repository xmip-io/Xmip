<#
.SYNOPSIS
    A run of the estate's Pester suite, as its run record says it, and what failed in it.

.DESCRIPTION
    The estate's Pester suite, Xmip.Test.Estate, runs as a roll does since 2026-09-25:
    in a process of its own, detached, recorded, observed and stopped from
    outside. It blocked the owner's console for ten minutes before that, and
    the rule is his: nothing starts itself; Start starts, Status observes, Stop
    stops (the owner, 2026-09-12). Start-XmipEstateSuite starts it,
    Complete-XmipEstateRun is
    what the run writes when it ends, Stop-XmipDetachedRun ends it early; what
    reads a run is here. A run of Xmip.Test.Module is recorded and read the same
    way (Start-XmipModuleSuite), its kind module.

    A run is one TOML record under .local-work/estate (Get-XmipSystemTestLayout's
    Estate), named for the time it started: estate-<yyyyMMdd-HHmmss-fff>.toml,
    beside the run's own log. Start writes what it started; the run itself
    writes the verdict over it when Pester returns — the counts, the duration
    and every failure's path and message. Read through Get-TomlValue, the one
    TOML reader the module keeps.

    Style: doc/governance/powershell-style.md
#>


function Get-XmipEstateRun {
    <#
        .SYNOPSIS
            Every recorded run of the estate's Pester suite, as the
            Xmip.TestStatus objects Get-XmipTestStatus lists beside rolls.

        .DESCRIPTION
            State is said in words: running while the run's own pwsh is alive
            and has not written a verdict, then OK or FAILED from the verdict
            it wrote. A run whose process is gone and which wrote nothing was
            stopped or died, and is FAILED with that said in Fault — never
            listed as running, and never as OK. A record of a suite there is no
            more is not listed: it was written under a name since retired
            (ADR-0059, amendment 2026-12-30).

        .PARAMETER Path
            Where the records are. Defaults to .local-work/estate.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.TestStatus')]
    param(
        [Parameter()]
        [string] $Path
    )

    if ([string]::IsNullOrWhiteSpace($Path)) {
        $Path = (Get-XmipSystemTestLayout).Estate
    }

    [string[]] $suites = $script:XmipEstateSuite, $script:XmipModuleSuite

    foreach ($read in @(Read-XmipRunRecord -Path $Path -Kind estate -Suite $suites)) {
        ConvertTo-XmipEstateRun -Record $read.Record -File $read.File -Area $Path
    }
}


function ConvertTo-XmipEstateRun {
    <#
        .SYNOPSIS
            One estate run record as a Xmip.TestStatus.

        .PARAMETER Record
            The record, as Read-XmipToml read it.

        .PARAMETER File
            The record's own path.

        .PARAMETER Area
            The directory it is in.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.TestStatus')]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        [object] $Record,

        [Parameter(Mandatory)]
        [string] $File,

        [Parameter(Mandatory)]
        [string] $Area
    )

    $run = Resolve-XmipDetachedRun -Record $Record
    [string] $state = $run.State
    [int] $passed = [int](Get-TomlValue -Node $Record -Name 'passed' -Default 0)
    [int] $failed = [int](Get-TomlValue -Node $Record -Name 'failed' -Default 0)
    [int] $skipped = [int](Get-TomlValue -Node $Record -Name 'skipped' -Default 0)
    [double] $seconds = [double](Get-TomlValue -Node $Record -Name 'duration_s' -Default 0)

    [string] $tally = $state -eq 'running' ? 'running' :
    "$passed passed, $failed failed, $skipped skipped in $([int] $seconds) s"

    # What the run declared itself: the estate's Pester suite, or the
    # internal tests of named modules (Start-XmipModuleSuite).
    [hashtable] $row = @{
        Suite    = [string](Get-TomlValue -Node $Record -Name 'suite' -Default '')
        Kind     = [string](Get-TomlValue -Node $Record -Name 'kind' -Default 'pester')
        State    = $state
        Id       = $run.Id
        Property = @{
            StartTime   = $run.Started.ToLocalTime()
            Tests       = @(Get-TomlValue -Node $Record -Name 'tests' -Default @())
            Tally       = $tally
            Passed      = $passed
            Failed      = $failed
            Skipped     = $skipped
            SkipReasons = @(Get-TomlValue -Node $Record -Name 'skip_reasons' -Default @())
            Fault       = $run.Fault
            Path        = $Area
            Record      = $File
            Log         = [string](Get-TomlValue -Node $Record -Name 'log' -Default '')
        }
    }

    return (New-XmipTestStatus @row)
}


function Resolve-XmipDetachedRun {
    <#
        .SYNOPSIS
            How a detached run stands, from its record: Id and Started, as
            it wrote them; State, the verdict it wrote, else -Running while
            its pwsh lives, else FAILED; and Fault, the record's, or -Ended
            where the run wrote no verdict and its pwsh is gone.

        .DESCRIPTION
            The one reading for every run that is a pwsh of its own: an
            estate run, a run of the checks over a roll and a roll's build. Each spelled it out
            until 2026-11-10, two of them word for word. A run whose pwsh is
            gone and which wrote nothing was stopped or died: never running,
            and never OK.

        .PARAMETER Record
            The record, as Read-XmipToml read it.

        .PARAMETER Running
            The state of a run whose pwsh lives and has no verdict yet.

        .PARAMETER Ended
            The fault of a run whose pwsh is gone without a verdict.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        [object] $Record,

        [Parameter()]
        [string] $Running = 'running',

        [Parameter()]
        [string] $Ended = 'The run ended without a verdict: it was stopped, or its pwsh died.'
    )

    [int] $id = [int](Get-TomlValue -Node $Record -Name 'pid' -Default 0)
    [datetime] $started = (Get-TomlTime -Node $Record -Name 'started') ?? [datetime]::MinValue
    [string] $state = [string](Get-TomlValue -Node $Record -Name 'state' -Default '')
    [string] $fault = [string](Get-TomlValue -Node $Record -Name 'fault' -Default '')

    if ($state -eq '' -and (Test-XmipDetachedAlive -Id $id -Started $started)) {
        $state = $Running
    }
    elseif ($state -eq '') {
        $state = 'FAILED'
        $fault = $Ended
    }

    return [pscustomobject]@{ Id = $id; Started = $started; State = $state; Fault = $fault }
}


function Test-XmipDetachedAlive {
    <#
        .SYNOPSIS
            Whether the process a record names is still the one it started,
            and not another process later given the same id: a run's pwsh —
            an estate run's, a check run's, a roll's detached build's — or,
            with -Program, the program a check run started.

        .PARAMETER Id
            The process id the record names.

        .PARAMETER Started
            When the record says the process started.

        .PARAMETER Program
            The executable the process must be; a pwsh where it is not given.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [int] $Id,

        [Parameter(Mandatory)]
        [datetime] $Started,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Program = ''
    )

    if ($Id -le 0) {
        return $false
    }

    # A process that is gone is an answer, not a failure.
    $process = Get-Process -Id $Id -ErrorAction Ignore
    [bool] $same = $null -ne $process -and ($Program -eq '' ?
        $process.ProcessName -like 'pwsh*' :
        (Test-XmipSamePath -Left "$($process.Path)" -Right $Program))

    if (-not $same) {
        return $false
    }

    [double] $apart = [math]::Abs(($process.StartTime.ToUniversalTime() -
            $Started.ToUniversalTime()).TotalSeconds)

    return $apart -lt 5
}


function Get-XmipEstateResult {
    <#
        .SYNOPSIS
            The failures of the latest run of a suite recorded in the
            estate's area, one Xmip.TestResult each, for Get-XmipTestResult
            -Suite Xmip.Test.Estate and -Suite Xmip.Test.Module.

        .DESCRIPTION
            The latest run is the one of -Suite started last. While it runs there is
            no verdict yet, and that is said rather than answered with an
            empty list that would read as nothing failing. A run that passed
            says so in words and returns nothing, since nothing failed. A run
            that ended with no failing test and still FAILED — Pester threw,
            or the run was stopped — returns one result saying why.

        .PARAMETER Path
            Where the records are. Defaults to .local-work/estate.

        .PARAMETER Test
            Only failures in these test files, by name without the suffix,
            wildcards allowed.

        .PARAMETER Worst
            Only the first failure.

        .PARAMETER Suite
            Whose run: Xmip.Test.Estate unless said.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.TestResult')]
    param(
        [Parameter()]
        [string] $Path,

        [Parameter()]
        [AllowNull()]
        [SupportsWildcards()]
        [string[]] $Test,

        [Parameter()]
        [switch] $Worst,

        [Parameter()]
        [string] $Suite = $script:XmipEstateSuite
    )

    $run = @(
        Get-XmipEstateRun -Path $Path | Where-Object Suite -EQ $Suite |
            Sort-Object -Property StartTime
        ) | Select-Object -Last 1

        if ($null -eq $run) {
            Write-Error -Message (
                "No run of $Suite is recorded. Start-XmipTest -Suite $Suite starts one.")
            return
        }

        if ($run.State -eq 'running') {
            Write-Warning -Message (
                "The $($run.Suite) run $($run.Id) is still running and has no verdict yet. " +
                'Get-XmipTestStatus says when it has.')
            return
        }

        $record = Read-XmipToml -Path $run.Record
        [object[]] $results = @(
            foreach ($failure in @(Get-TomlValue -Node $record -Name 'failures' -Default @())) {
                New-XmipEstateResult -Run $run -Failure $failure
            }
        )

        if ($results.Count -eq 0 -and $run.State -ne 'OK') {
            $results = @(New-XmipEstateResult -Run $run -Failure @{ message = $run.Fault })
        }

        if ($null -ne $Test) {
            $results = @(
                $results | Where-Object {
                    [string] $file = $_.Test
                    @($Test | Where-Object { $file -like $_ }).Count -gt 0
                }
            )
        }

        if ($results.Count -eq 0) {
            [string] $among = $null -ne $Test ? " among $($Test -join ', ')" : ''
            Write-Host -Object ("$($run.State). The $($run.Suite) run $($run.Id): $($run.Tally); " +
                "nothing failed$among.")
            return
        }

        if ($Worst) {
            return $results[0]
        }

        Write-Output -InputObject $results
    }


    function New-XmipEstateResult {
        <#
        .SYNOPSIS
            One failure of an estate run as a Xmip.TestResult.

        .PARAMETER Run
            The run, from Get-XmipEstateRun.

        .PARAMETER Failure
            One of the record's failures.
    #>
        [CmdletBinding()]
        [OutputType('Xmip.TestResult')]
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'Builds an object in memory; changes no state')]
        param(
            [Parameter(Mandatory)]
            [PSObject] $Run,

            [Parameter(Mandatory)]
            [object] $Failure
        )

        [string] $path = [string](Get-TomlValue -Node $Failure -Name 'path' -Default '')
        [string] $said = [string](Get-TomlValue -Node $Failure -Name 'message' -Default '')

        return [PSCustomObject]@{
            PSTypeName = 'Xmip.TestResult'
            Suite      = $Run.Suite
            Test       = [string](Get-TomlValue -Node $Failure -Name 'file' -Default '')
            Scenario   = ''
            Node       = ''
            Transport  = ''
            Contract   = ''
            State      = 'FAILED'
            Severity   = $null
            Evidence   = $path -ne '' ? "$path — $said" : $said
            Name       = $path
            Message    = $said
            Observed   = $Run.StartTime
            Scope      = $path
            Id         = $Run.Id
        }
    }


