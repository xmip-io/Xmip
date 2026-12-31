<#
.SYNOPSIS
    Starting a run of Xmip.Test.Module, the internal tests of the modules -Test
    names: detached, in a pwsh of its own, recorded as an estate run is.

.DESCRIPTION
    The internal tests are the code's own, cargo's, Pester's and .NET's,
    which every landing runs (ADR-0028, amendment 2026-11-23). Xmip.Test.Estate is
    the root's Pester files; Xmip.Test.Module is the landing's own verification
    of the modules named (Test-XmipChangeTree -Alone): what their tests load,
    built first; the crates' lints with every feature, their tests and
    lints with their default features and their tests with every feature,
    one cargo command for each over every crate named, then each crate
    built alone (Test-XmipRustChange); each module's .NET projects,
    extension shell and Event bindings; every file of each module as its
    formatter formats it (Format-XmipSource). Every step runs to its end, so a
    failure names every crate or project and test that failed, with the
    words that say why, in the run's record. Not the root crate, the
    workspace's lints or the timing programs, which a landing adds for the
    change as a whole. It runs as Xmip.Test.Estate runs, detached,
    its record and log under .local-work/estate, so Get-XmipTestStatus,
    Get-XmipTestResult and Stop-XmipTest read and stop it the same way, here
    or on a test computer (-ComputerName). Its whole suite is every module,
    so it is started by its name alone (the owner, 2026-11-23: "Do what you
    recommend").

    Style: doc/governance/powershell-style.md
#>


function Start-XmipModuleSuite {
    <#
        .SYNOPSIS
            Starts Xmip.Test.Module for Start-XmipTest and returns the run at
            once, running.

        .PARAMETER Caller
            Start-XmipTest itself, for ShouldProcess.

        .PARAMETER Bound
            What Start-XmipTest was called with.

        .PARAMETER Test
            The modules, by their folder from the estate's root as a landing
            names them, wildcards allowed; none for every module.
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

        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Bound,

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Test = @()
    )

    [string] $suite = $script:XmipModuleSuite
    [string] $refused = Get-XmipSuiteSwitchRefusal -Kind module -Bound $Bound

    if ($refused -ne '') {
        Write-Error -Message $refused
        return
    }

    $layout = Get-XmipSystemTestLayout
    [string[]] $known = @(Get-XmipModuleTest -RepositoryRoot $layout.Root)
    [string[]] $named = (Test-XmipWholeSuite -Test $Test) ? $known :
    @(Expand-XmipTestName -Test $Test -Known $known)

    if (-not $Caller.ShouldProcess("$suite, $($named.Count) module(s)", 'Start')) {
        return
    }

    [string] $area = $layout.Estate
    $null = New-Item -ItemType Directory -Path $area -Force
    Remove-XmipRunFinished -Run @(Get-XmipEstateRun -Path $area | Where-Object Suite -EQ $suite)

    [string] $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    [hashtable] $run = @{
        Record = Join-Path -Path $area -ChildPath "estate-$stamp.toml"
        Suite  = $suite
        Path   = $layout.Root
        Test   = $named
        Log    = Join-Path -Path $area -ChildPath "estate-$stamp.log"
    }

    $process = Start-XmipDetachedShell -Script (New-XmipModuleCommand @run) -Log $run.Log
    Write-XmipEstateStart @run -Kind module -Id $process.Id -Started $process.StartTime

    Write-Host -Object ("Started $suite ($($named -join ', ')) as pid $($process.Id), in its own " +
        "pwsh, detached. Log: $($run.Log). Get-XmipTestStatus says how it stands, " +
        "Get-XmipTestResult -Suite $suite what failed, and Stop-XmipTest -Id " +
        "$($process.Id) stops it.")

    return Get-XmipEstateRun -Path $area | Where-Object { $_.Id -eq $process.Id }
}


function Get-XmipModuleTest {
    <#
        .SYNOPSIS
            The modules Xmip.Test.Module knows, as a landing names them: the
            root crate, `.`; every member of the estate's one workspace, as
            the root's Cargo.toml lists it; and every module holding .NET
            projects and no crate of its own.

        .PARAMETER RepositoryRoot
            The estate's root.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot
    )

    $manifest = Read-XmipToml -Path (Join-Path -Path $RepositoryRoot -ChildPath 'Cargo.toml')
    $workspace = Get-TomlValue -Node $manifest -Name 'workspace'
    [string[]] $member = @(Get-TomlValue -Node $workspace -Name 'members' -Default @())

    [string[]] $dotnet = @(
        foreach ($mounted in @(Get-XmipSubmodule -Root $RepositoryRoot)) {
            [string] $folder = Join-Path -Path $RepositoryRoot -ChildPath $mounted.Path

            if (-not (Test-Path -LiteralPath (Join-Path -Path $folder -ChildPath 'Cargo.toml')) -and
                $null -ne (Find-XmipModuleProject -Path $folder | Select-Object -First 1)) {
                $mounted.Path
            }
        }
    )

    return [string[]] @(@('.') + $member + $dotnet | Sort-Object -Unique)
}


function New-XmipModuleCommand {
    <#
        .SYNOPSIS
            The script a detached run of Xmip.Test.Module executes in its own
            pwsh: the landing's verification of the modules named, then its
            verdict written (Complete-XmipModuleRun).

        .DESCRIPTION
            Every value is written into it as a single-quoted literal, as an
            estate run's is (New-XmipEstateCommand).

        .PARAMETER Path
            The estate's root.

        .PARAMETER Test
            The modules named.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Builds the text of a script in memory; it runs nothing.')]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Record,

        [Parameter(Mandatory)]
        [string] $Suite,

        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [string[]] $Test,

        [Parameter(Mandatory)]
        [string] $Log
    )

    [string] $manifest =
    ConvertTo-XmipLiteral -Text (Join-Path -Path $PSScriptRoot -ChildPath 'Xmip.psd1')
    [string] $modules = $Test | ForEach-Object { ConvertTo-XmipLiteral -Text $_ } |
        Join-String -Separator ', ' -OutputPrefix '@(' -OutputSuffix ')'

    return @(
        '$ErrorActionPreference = ''Stop'''
        "`$xmip = Import-Module -Name $manifest -PassThru"
        "`$run = @{ Record = $(ConvertTo-XmipLiteral -Text $Record)"
        "    Suite = $(ConvertTo-XmipLiteral -Text $Suite)"
        "    Path = $(ConvertTo-XmipLiteral -Text $Path)"
        "    Test = $modules; Log = $(ConvertTo-XmipLiteral -Text $Log) }"
        '$started = Get-Date'
        '$verdict = $null'
        '$fault = '''''
        'try {'
        '    $verdict = & $xmip {'
        '        param($Run)'
        '        Test-XmipChangeTree -RepositoryRoot $Run.Path -Ordered $Run.Test -Alone'
        '    } $run'
        '}'
        'catch { $fault = "$_" }'
        '& $xmip {'
        '    param($Run, $Verdict, $Fault, $Started)'
        '    Complete-XmipModuleRun @Run -Verdict $Verdict -Fault $Fault -Started $Started'
        '} $run $verdict $fault $started'
    ) -join [Environment]::NewLine
}


function Complete-XmipModuleRun {
    <#
        .SYNOPSIS
            Writes a finished run of Xmip.Test.Module's verdict into its record:
            OK where every module named verified; FAILED with one failure for
            each crate or project and test that failed, its module as `file`,
            the test as `path` and the words that say why as `message`, so
            Get-XmipTestResult reads them here and, with -ComputerName, from
            a test computer, where the part's log stays; the modules no
            failure names counted as passed.

        .PARAMETER Verdict
            What Test-XmipChangeTree returned: Verified, Skipped, Failed and
            Failure; $null where it threw.

        .PARAMETER Fault
            What it threw, or empty.

        .PARAMETER Started
            When the verification began.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Record,

        [Parameter(Mandatory)]
        [string] $Suite,

        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [string[]] $Test,

        [Parameter(Mandatory)]
        [string] $Log,

        [Parameter()]
        [AllowNull()]
        [object] $Verdict,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Fault = '',

        [Parameter(Mandatory)]
        [datetime] $Started
    )

    [string] $stopped = ${Verdict}?.Failed
    [string] $parts = (Get-XmipEstateLayout -Root $Path).Landing
    [object[]] $named = @(
        if ($null -ne $Verdict -and $Verdict.PSObject.Properties['Failure']) { $Verdict.Failure }
    )
    [object[]] $failure = @(
        foreach ($one in $named) {
            [ordered]@{
                file    = ($one.Module) ? $one.Module : $one.Part
                path    = ($one.Test) ? $one.Test : $one.Part
                message = "$($one.Message) ($($one.Part); its log: $($one.Log))"
            }
        }

        # Stopped before any part named what failed: what it stopped at.
        if ($named.Count -eq 0 -and $stopped -ne '') {
            [ordered]@{
                file    = $stopped
                path    = $stopped
                message = ("$stopped did not verify; the log says why: $Log, and a part " +
                    "that failed, its own log under $parts.")
            }
        }
        elseif ($named.Count -eq 0 -and $null -eq $Verdict) {
            if ($Fault -eq '') {
                $Fault = 'Test-XmipChangeTree returned nothing.'
            }

            [ordered]@{ file = ''; path = ''; message = $Fault }
        }
    )

    [hashtable] $counted = @{
        State       = ($failure.Count -eq 0) ? 'OK' : 'FAILED'
        Passed      = ($null -ne $Verdict) ? @($Verdict.Verified).Count : 0
        Failed      = @($failure | ForEach-Object { $_.file } | Sort-Object -Unique).Count
        Skipped     = ($null -ne $Verdict) ? @($Verdict.Skipped).Count : 0
        SkipReasons = @(
            if ($null -ne $Verdict -and $Verdict.PSObject.Properties['SkipReasons']) {
                $Verdict.SkipReasons
            }
        )
        Seconds     = ((Get-Date) - $Started).TotalSeconds
        Fault       = $Fault
        Failure     = $failure
    }
    [hashtable] $run = @{ Record = $Record; Suite = $Suite; Path = $Path; Test = $Test; Log = $Log }

    Write-XmipRunVerdict @run @counted -Kind module
}
