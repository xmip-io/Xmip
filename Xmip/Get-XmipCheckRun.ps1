<#
.SYNOPSIS
    A run of the checks over a Reference Environment roll, as its record
    says it, and each of its parts in words.

.DESCRIPTION
    A run is one TOML record under .local-work/check (Get-XmipEstateLayout's
    Check), check-<yyyyMMdd-HHmmss-fff>.toml, beside the run's own log. The
    console writes it once when it starts the run; the run writes it whole
    after every launch and every part (Test-XmipReferenceCheck.ps1). Read by
    the one reading of every detached run (Resolve-XmipDetachedRun): running
    while the run's pwsh is alive and has written no verdict, then OK or
    FAILED.

    Style: doc/governance/powershell-style.md
#>


function Get-XmipCheckRun {
    <#
        .SYNOPSIS
            Every recorded run of the checks over a roll, as the
            Xmip.TestStatus objects Get-XmipTestStatus lists beside rolls.

        .PARAMETER Path
            Where the records are. Defaults to .local-work/check.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.TestStatus')]
    param(
        [Parameter()]
        [string] $Path
    )

    if ([string]::IsNullOrWhiteSpace($Path)) {
        $Path = (Get-XmipSystemTestLayout).Check
    }

    [string] $suite = $script:XmipSystemSuite

    foreach ($read in @(Read-XmipRunRecord -Path $Path -Kind check -Suite $suite)) {
        ConvertTo-XmipCheckRun -Record $read.Record -File $read.File -Area $Path
    }
}


function ConvertTo-XmipCheckRun {
    <#
        .SYNOPSIS
            One record of the checks as a Xmip.TestStatus: State running, OK or
            FAILED, and Tally the part it is on or how many were OK.

        .DESCRIPTION
            A run whose pwsh is gone and which wrote no verdict was stopped or
            died, and is FAILED with that said in Fault — never running, and
            never OK.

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
    [string[]] $said = @(
        Get-TomlValue -Node $Record -Name 'parts' -Default @() |
            ForEach-Object { [string](Get-TomlValue -Node $_ -Name 'state' -Default '') }
    )
    [int] $passed = @($said | Where-Object { $_ -eq 'OK' }).Count
    [string] $fault = $run.Fault
    [string] $tally = if ($run.State -eq 'running') {
        "running: $([string](Get-TomlValue -Node $Record -Name 'doing' -Default ''))"
    }
    elseif ($fault -ne '') {
        $fault
    }
    else {
        "$passed of $($said.Count) parts OK"
    }

    [hashtable] $row = @{
        Suite    = [string](Get-TomlValue -Node $Record -Name 'suite' -Default '')
        Kind     = 'check'
        State    = $run.State
        Id       = $run.Id
        Property = @{
            RunsAs    = $null
            Cluster   = [string](Get-TomlValue -Node $Record -Name 'cluster' -Default '')
            StartTime = $run.Started.ToLocalTime()
            Stress    = $null
            Tests     = @(Get-TomlValue -Node $Record -Name 'checks' -Default @())
            Tally     = $tally
            Passed    = $passed
            Failed    = @($said | Where-Object { $_ -eq 'FAILED' }).Count
            Skipped   = @($said | Where-Object { $_ -eq 'SKIPPED' }).Count
            Fault     = $fault
            Path      = $Area
            Record    = $File
            Log       = [string](Get-TomlValue -Node $Record -Name 'log' -Default '')
        }
    }

    return (New-XmipTestStatus @row)
}


function Get-XmipCheckResult {
    <#
        .SYNOPSIS
            Every part of the latest run of the checks, one Xmip.TestResult
            each, OK, FAILED or SKIPPED, the reason in Message, for
            Get-XmipTestResult -Suite Xmip.Test.System beside the
            roll's own results.

        .DESCRIPTION
            The latest run is the one started last. While it runs, the parts
            written so far are returned and the part it is on is said. A run
            that ended without a verdict returns one result more saying so.
            No run recorded returns nothing: a roll asked for no check is a
            run of the suite too, and its results are the roll's alone.

        .PARAMETER Path
            Where the records are. Defaults to .local-work/check.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.TestResult')]
    param(
        [Parameter()]
        [string] $Path
    )

    $latest = @(Get-XmipCheckRun -Path $Path | Sort-Object -Property StartTime) |
        Select-Object -Last 1

    if ($null -eq $latest) {
        Write-Verbose -Message 'No run of the checks over a roll is recorded.'
        return
    }

    if ($latest.State -eq 'running') {
        Write-Host -Object "The $($latest.Suite) run $($latest.Id) is $($latest.Tally)."
    }

    $record = Read-XmipToml -Path $latest.Record

    foreach ($part in @(Get-TomlValue -Node $record -Name 'parts' -Default @())) {
        [hashtable] $made = @{
            Run    = $latest
            Name   = [string](Get-TomlValue -Node $part -Name 'name' -Default '')
            State  = [string](Get-TomlValue -Node $part -Name 'state' -Default '')
            Reason = [string](Get-TomlValue -Node $part -Name 'reason' -Default '')
        }
        New-XmipCheckResult @made
    }

    if ($latest.Fault -ne '') {
        New-XmipCheckResult -Run $latest -Name 'run' -State 'FAILED' -Reason $latest.Fault
    }
}


function New-XmipCheckResult {
    <#
        .SYNOPSIS
            One part of a run of the checks as a Xmip.TestResult, the shape
            Get-XmipTestResult returns for every suite.

        .PARAMETER Run
            The run, from Get-XmipCheckRun.

        .PARAMETER Name
            The part.

        .PARAMETER State
            OK, FAILED or SKIPPED.

        .PARAMETER Reason
            What the part found.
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
        [string] $Name,

        [Parameter(Mandatory)]
        [string] $State,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Reason
    )

    $part = New-XmipCheckPart -Name $Name -State $State -Reason $Reason
    [string] $words = Format-XmipCheckPart -Part $part

    return [PSCustomObject]@{
        PSTypeName = 'Xmip.TestResult'
        Suite      = $Run.Suite
        Test       = $Name
        Scenario   = ''
        Node       = ''
        Transport  = ''
        Contract   = ''
        State      = $State
        Severity   = $null
        Evidence   = $words
        Name       = $Name
        Message    = $Reason
        Observed   = $Run.StartTime
        Scope      = $Name
        Id         = $Run.Id
    }
}
