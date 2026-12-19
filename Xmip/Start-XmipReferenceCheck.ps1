<#
.SYNOPSIS
    Starting the checks over a Reference Environment roll: detached, in a
    pwsh of their own, recorded, as the estate's Pester suite starts.

.DESCRIPTION
    Xmip.ReferenceEnvironment's checks — Coverage, Web, Desktop and
    Extension — are tests of the suite beside the roll's scenarios
    (ADR-0028, amendments 2026-11-10 and 2026-12-08). Start-XmipChosenRoll
    starts the roll and then these, which follow that roll and say each
    check OK, FAILED or SKIPPED in words, with the reason.
    Get-XmipTestStatus lists the run, Get-XmipTestResult -Suite
    Xmip.ReferenceEnvironment says each check, and Stop-XmipTest stops it and
    everything it started. What the run does is Test-XmipReferenceCheck.ps1;
    what reads its record is Get-XmipCheckRun.ps1.

    Style: doc/governance/powershell-style.md
#>


function Get-XmipReferenceCheckTaken {
    <#
        .SYNOPSIS
            Why a run of the checks cannot start now, or the empty string
            where it can: another still running, since two would share one
            web address and one desktop app's folder and gui.toml.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param()

    [object[]] $runs = @(Get-XmipCheckRun -Path (Get-XmipSystemTestLayout).Check)
    [int[]] $running = @(
        $runs | Where-Object { $_.State -eq 'running' } | ForEach-Object -Process { $_.Id })

    if ($running.Count -eq 0) {
        return ''
    }

    return ('REFUSED. The checks over the Reference Environment run as pid ' +
        "$($running -join ', ') still, and two would share one web address and one " +
        "desktop app's folder and gui.toml. Stop-XmipTest -Id $($running -join ', ') " +
        'stops it; Get-XmipTestStatus says when it ends.')
}


function Start-XmipReferenceCheck {
    <#
        .SYNOPSIS
            Starts the checks over a roll in a pwsh of their own, detached,
            and returns the run at once.

        .DESCRIPTION
            The checks take minutes — they build the web host, the desktop
            app and the VS Code extension, and watch the desktop app for a
            minute — so they run as the estate's Pester suite does
            (Start-XmipDetachedShell): the output in check-<start time>.log
            under .local-work/check and the record beside it.

            The run follows the cluster the Reference Environment names
            (Get-XmipClusterName; ADR-0028, amendment 2026-11-28), and of it
            the roll spawned after Since, the one Start-XmipTest started.
            A new run clears the records and logs of the runs that ended,
            and first stops what a run that ended without a verdict — its
            pwsh killed, its Stop part never run — left running, as its
            record names it (Stop-XmipCheckRun).

        .PARAMETER Caller
            Start-XmipTest itself, for ShouldProcess.

        .PARAMETER Check
            The checks to make, from Split-XmipReferenceTest.

        .PARAMETER Since
            The moment before Start-XmipTest started the roll.

        .PARAMETER Tester
            The person the web host lets act, or empty.

        .PARAMETER Path
            Where the roll writes, as -Path named it, or empty.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Asks through -Caller, Start-XmipTest''s own, so -WhatIf speaks once.')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSShouldProcess', '',
        Justification = 'Asks through -Caller, Start-XmipTest''s own, so -WhatIf speaks once.')]
    [OutputType('Xmip.TestStatus')]
    param(
        [Parameter(Mandatory)]
        [System.Management.Automation.PSCmdlet] $Caller,

        [Parameter()]
        [string] $File = (Get-XmipTestClusterPath),

        [Parameter(Mandatory)]
        [string[]] $Check,

        [Parameter(Mandatory)]
        [datetime] $Since,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Tester = '',

        [Parameter()]
        [AllowEmptyString()]
        [string] $Path = ''
    )

    $layout = Get-XmipSystemTestLayout
    [string] $cluster = Get-XmipClusterName -Path $File
    [string] $what = "the checks $($Check -join ', ') over $cluster"

    if (-not $Caller.ShouldProcess($what, 'Start')) {
        return
    }

    [string] $area = $layout.Check
    [object[]] $runs = @(Get-XmipCheckRun -Path $area)

    foreach ($left in @($runs | Where-Object { $_.Fault -ne '' })) {
        Stop-XmipCheckRun -Run $left
    }

    Remove-XmipRunFinished -Run $runs
    $null = New-Item -ItemType Directory -Path $area -Force
    [string] $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    [hashtable] $run = @{
        Record  = Join-Path -Path $area -ChildPath "check-$stamp.toml"
        File    = $File
        Cluster = $cluster
        Check   = $Check
        Since   = $Since
        Tester  = $Tester
        Path    = $Path
        Log     = Join-Path -Path $area -ChildPath "check-$stamp.log"
    }

    $process = Start-XmipDetachedShell -Script (New-XmipReferenceCheckCommand @run) -Log $run.Log
    Write-XmipReferenceCheckStart -Run $run -Process $process

    Write-Host -Object ("Started $what as pid $($process.Id), in its own pwsh, detached. Log: " +
        "$($run.Log). Get-XmipTestStatus says which check it is on, Get-XmipTestResult " +
        "-Suite $script:XmipReferenceEnvironmentSuite what each said, and Stop-XmipTest " +
        "-Id $($process.Id) stops it and what it started.")

    return Get-XmipCheckRun -Path $area | Where-Object { $_.Id -eq $process.Id }
}


function New-XmipReferenceCheckCommand {
    <#
        .SYNOPSIS
            The script a detached run of the checks executes in its own pwsh:
            import Xmip and run Test-XmipReferenceCheck, every stream into
            its log.

        .DESCRIPTION
            Every value is written into it as a single-quoted literal
            (ConvertTo-XmipLiteral), so no path or name is parsed as code;
            Since in round-trip form, read back as the same moment.

        .PARAMETER Record
            The run record's path.

        .PARAMETER Cluster
            The cluster the roll rolls.

        .PARAMETER Check
            The checks to make.

        .PARAMETER Since
            The moment before the roll was started.

        .PARAMETER Tester
            The tester, or empty.

        .PARAMETER Path
            Where the roll writes, or empty.

        .PARAMETER Log
            The run's log.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Builds the text of a script in memory; it runs nothing.')]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Record,

        [Parameter()]
        [string] $File = (Get-XmipTestClusterPath),

        [Parameter(Mandatory)]
        [string] $Cluster,

        [Parameter(Mandatory)]
        [string[]] $Check,

        [Parameter(Mandatory)]
        [datetime] $Since,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Tester = '',

        [Parameter()]
        [AllowEmptyString()]
        [string] $Path = '',

        [Parameter(Mandatory)]
        [string] $Log
    )

    [string] $module = Join-Path -Path $PSScriptRoot -ChildPath 'Xmip.psd1'
    [string] $checks = $Check | ForEach-Object { ConvertTo-XmipLiteral -Text $_ } |
        Join-String -Separator ', '
    [string] $moment = ConvertTo-XmipLiteral -Text $Since.ToUniversalTime().ToString('o')

    return @(
        '$ErrorActionPreference = ''Stop'''
        "Import-Module -Name $(ConvertTo-XmipLiteral -Text $module)"
        "`$run = @{ Record = $(ConvertTo-XmipLiteral -Text $Record)"
        "    Cluster = $(ConvertTo-XmipLiteral -Text $Cluster)"
        "    Check = @($checks)"
        "    Since = [datetime]::Parse($moment, [cultureinfo]::InvariantCulture, " +
        "'RoundtripKind')"
        "    Tester = $(ConvertTo-XmipLiteral -Text $Tester)"
        "    Path = $(ConvertTo-XmipLiteral -Text $Path)"
        "    Log = $(ConvertTo-XmipLiteral -Text $Log) }"
        '& (Get-Module -Name Xmip | Select-Object -First 1) {'
        '    param([hashtable] $Run)'
        "    `$script:XmipCheckConfiguration = $(ConvertTo-XmipLiteral -Text $File)"
        '    Test-XmipReferenceCheck @Run'
        '} $run *>&1 | ForEach-Object { "$_" }'
    ) -join [Environment]::NewLine
}


function Write-XmipReferenceCheckStart {
    <#
        .SYNOPSIS
            Writes the record of a run of the checks just started — what,
            over which cluster, and the pid Stop-XmipTest ends — where the
            run has not written its own yet.

        .PARAMETER Run
            What the run was started with, as New-XmipReferenceCheckCommand
            takes it.

        .PARAMETER Process
            The run's pwsh.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Run,

        [Parameter(Mandatory)]
        [System.Diagnostics.Process] $Process
    )

    [hashtable] $began = @{
        Record  = $Run.Record
        Cluster = $Run.Cluster
        Check   = $Run.Check
        Since   = $Run.Since
        Tester  = $Run.Tester
        Path    = $Run.Path
        Log     = $Run.Log
        Id      = $Process.Id
        Started = $Process.StartTime
    }
    $state = New-XmipReferenceCheckState @began

    # The run's own record, written first, is the one refusal NoClobber gives,
    # an IOException; any other is the write's failure and goes on up.
    try {
        Write-XmipReferenceCheckRecord -Run $state -NoClobber
    }
    catch [System.IO.IOException] {
        if (-not (Test-Path -LiteralPath $Run.Record)) {
            throw
        }

        Write-Verbose -Message (
            "the run wrote $($Run.Record) before its start was recorded; its own stands")
    }
}
