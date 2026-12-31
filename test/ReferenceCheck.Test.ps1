#requires -PSEdition Core

<#
    Xmip.Test.System's checks over its roll (ADR-0028, amendments
    2026-11-10 and 2026-12-08): Coverage, every node, Receive Location and
    Send Port the Reference Environment declares exercised; Web, the web
    operations tool over the roll; Desktop, the Desktop operations app over
    it; and Extension, the VS Code extension with its language server, each
    said OK, FAILED or SKIPPED in words, and everything they started stopped.
    These check what can be checked without starting the cluster: the split
    of -Test into the roll's scenarios and the checks, the refusals, the
    start, the words, the stop when a part fails and what a run left when it
    died, that only what the run started is stopped, the roll followed from
    the moment Start-XmipTest started it, the file read whole so no node or
    Location of it goes unexercised, the deployed gui.toml with the tester
    directory and the roll's own cluster file for Configure over a roll, the
    desktop app started as an operator starts it, the program dotnet names,
    the language server's framing and the runtime library it is told and
    loads, and the https probe where nothing answers, where a certificate
    reaches the anchor and where it does not. The cluster's name is the test
    cluster's (ADR-0056, amendment 2026-10-03).
#>
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingComputerNameHardcoded', '',
    Justification = 'test-computer names no computer; Start-XmipTest refuses before reaching one')]
param()

BeforeAll {
    $script:AuditBefore = $env:XMIP_AUDIT_DIRECTORY
    $env:XMIP_AUDIT_DIRECTORY = Join-Path -Path $TestDrive -ChildPath 'audit'

    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
    # Keep these automated runs independent of the caller's working directory.
    Mock -ModuleName Xmip Select-XmipEnvironmentFile -ParameterFilter {
        $Option -eq '-ClusterFile' -and (-not $Path -or $Path -eq '.')
    } -MockWith { & (Get-Module Xmip) { (Get-XmipSystemTestLayout).Configuration } }

    # The cluster the Reference Environment names, which the roll rolls
    # (ADR-0028, amendment 2026-11-28), and the file that names it.
    $script:Cluster = (Get-XmipTestCluster).Name
    $script:Reference = (Get-XmipTestCluster).Path

    # Two of the test cluster's nodes, by place (ADR-0056, amendment
    # 2026-10-03): the roll's record names them, and the second is the one
    # left out when a node does not run.
    [string[]] $script:Pair = @((Get-XmipTestCluster).Nodes | Select-Object -First 2)

    <#
        .SYNOPSIS
        A fresh folder under this run's drive.
    #>
    function New-XmipCheckArea {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'A fixture folder in this run''s drive; -WhatIf has no use here')]
        param([string] $Name)

        [string] $area = Join-Path -Path $TestDrive -ChildPath $Name
        $null = New-Item -ItemType Directory -Path $area -Force

        return $area
    }
}

AfterAll {
    $env:XMIP_AUDIT_DIRECTORY = $script:AuditBefore
}

Describe 'Xmip.Test.System rolls and checks the roll, and refuses the rest' {
    It 'is Xmip''s first suite, its tests the roll''s scenarios and the checks over it' {
        InModuleScope Xmip {
            $first = Get-XmipTestSuite | Select-Object -First 1

            $first.Name | Should-Be 'Xmip.Test.System'
            $first.Kind | Should-Be 'roll'
            $first.ByName | Should-BeFalse -Because '-Suite * runs it'

            [string[]] $tests = @(Get-XmipTestChoice -Suite 'Xmip.Test.System')
            foreach ($name in 'RoundTrip', 'Coverage', 'Web', 'Desktop', 'Extension') {
                $tests | Should-ContainCollection $name
            }
        }

        (Get-Command -Name Start-XmipTest).Parameters.Keys | Should-ContainCollection 'Tester'
    }

    It 'splits -Test into the roll''s scenarios and the checks, the whole suite every one' {
        InModuleScope Xmip {
            $whole = Split-XmipReferenceTest -Test @()
            $whole.Scenario |
                Should-BeCollection -Count 0 -Because 'an empty list is every scenario'
            $whole.Check | Should-BeCollection @('Coverage', 'Web', 'Desktop', 'Extension')
            $whole.Rolls | Should-BeTrue

            # Web reads the roll Coverage waits for, and rolls it whole.
            $web = Split-XmipReferenceTest -Test 'Web'
            $web.Check | Should-BeCollection @('Coverage', 'Web')
            $web.Scenario | Should-BeCollection -Count 0
            $web.Rolls | Should-BeTrue

            (Split-XmipReferenceTest -Test 'Extension').Rolls | Should-BeFalse
            $alone = @{ Split = Split-XmipReferenceTest -Test 'Extension' }
            Get-XmipReferenceTestRefusal @alone -Bound @{ ClusterFile = 'a.xmip' } |
                Should-Be ''
            Get-XmipReferenceTestRefusal @alone -Bound @{ Duration = '00:01:00' } |
                Should-BeLikeString 'REFUSED. -Duration belong*'
            $round = Split-XmipReferenceTest -Test 'Round*', 'Desk*'
            $round.Scenario | Should-BeCollection @('RoundTrip')
            $round.Check | Should-BeCollection @('Coverage', 'Desktop')

            { Split-XmipReferenceTest -Test 'Nope' } |
                Should-Throw -ExceptionMessage '*REFUSED. No test matches Nope*Coverage*'
        }
    }

    It 'refuses a switch the tests do not take, and its own on another suite, before anything' {
        [string] $area = New-XmipCheckArea -Name 'no'
        [hashtable] $given = @{ Reference = $script:Reference; Area = $area }

        InModuleScope Xmip -Parameters $given {
            param($Reference, $Area)

            $script:CheckArea = $Area
            $script:CheckFile = $Reference
            Mock Write-XmipAudit { }
            Mock Get-XmipSystemTestLayout {
                [pscustomobject]@{
                    Check         = $script:CheckArea
                    Area          = $script:CheckArea
                    Configuration = $script:CheckFile
                }
            }
            Mock Start-XmipDetachedShell {
                throw [System.InvalidOperationException]::new('started')
            }
            Mock Start-XmipSystemTestRoll {
                throw [System.InvalidOperationException]::new('rolled')
            }
            [string] $suite = 'Xmip.Test.System'

            { Start-XmipTest -Suite $suite -Test RoundTrip -Tester x -ErrorAction Stop } |
                Should-Throw -ExceptionMessage "*REFUSED. -Tester is the Web check's*RoundTrip*"
            { Start-XmipTest -Suite $suite -Test Extension -Rounds 3 -ErrorAction Stop } |
                Should-Throw -ExceptionMessage (
                    '*REFUSED. -Rounds belong to the roll, and -Test Extension rolls nothing.*')
            { Start-XmipTest -Suite Xmip.Test.Estate -Tester someone -ErrorAction Stop } |
                Should-Throw -ExceptionMessage (
                    '*REFUSED. -Tester belong to Xmip.Test.System, not Xmip.Test.Estate.*')
            { Start-XmipTest -Suite $suite -ComputerName test-computer -ErrorAction Stop } |
                Should-Throw -ExceptionMessage ('*-ComputerName belong to Xmip.Test.Estate and ' +
                    'Xmip.Test.Module, not Xmip.Test.System.*')

            Should-NotInvoke Start-XmipDetachedShell
            Should-NotInvoke Start-XmipSystemTestRoll
        }
    }

    It 'refuses the suites it replaced like any unknown suite' {
        InModuleScope Xmip {
            Mock Write-XmipAudit { }
            Mock Start-XmipDetachedShell {
                throw [System.InvalidOperationException]::new('started')
            }

            # The four the fold replaced, and the three names Xmip's own
            # suites had before their provider became Xmip.
            [string[]] $names = @(
                'System', 'Systems', 'Estate', 'Demo', 'ReferenceEnvironment', 'Core', 'Internal'
            )

            foreach ($retired in $names) {
                { Start-XmipTest -Suite "Core.$retired" -ErrorAction Stop } |
                    Should-Throw -ExceptionMessage "*No test suite is called Core.$retired.*"
            }

            # The names of 2026-12-08, gone since each suite is named by what it
            # tests (ADR-0059, amendment 2026-12-30).
            foreach ($retired in 'ReferenceEnvironment', 'Core', 'Internal') {
                { Start-XmipTest -Suite "Xmip.$retired" -ErrorAction Stop } |
                    Should-Throw -ExceptionMessage "*No test suite is called Xmip.$retired.*"
            }

            Should-NotInvoke Start-XmipDetachedShell
        }
    }

    It 'starts nothing under -WhatIf, and no check where the roll did not start' {
        [string] $area = New-XmipCheckArea -Name 'if'
        [hashtable] $given = @{ Reference = $script:Reference; Area = $area }

        InModuleScope Xmip -Parameters $given {
            param($Reference, $Area)

            $script:CheckArea = $Area
            $script:CheckFile = $Reference
            Mock Write-XmipAudit { }
            Mock Get-XmipSystemTestLayout {
                [pscustomobject]@{
                    Check         = $script:CheckArea
                    Area          = $script:CheckArea
                    Configuration = $script:CheckFile
                }
            }
            Mock Start-XmipDetachedShell {
                throw [System.InvalidOperationException]::new('started')
            }
            Mock Resolve-XmipSystemTestChoice {
                @{
                    Caller = $Choice.Caller; Bound = $Choice.Bound; Test = $Choice.Test
                    PassThru = $Choice.PassThru
                }
            }
            # Refused, or asked about under -WhatIf: the roll returns nothing.
            Mock Start-XmipSystemTestRoll { }

            Start-XmipTest -Suite Xmip.Test.System -Test Extension -WhatIf
            Start-XmipTest -Suite Xmip.Test.System

            Should-Invoke Start-XmipSystemTestRoll -Times 1
            Should-NotInvoke Start-XmipDetachedShell
        }
    }

    It 'starts the roll, then the checks detached, which follow that roll and no other' {
        [hashtable] $given = @{
            Cluster = $script:Cluster; Reference = $script:Reference
            Area = (New-XmipCheckArea -Name 'start')
        }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Reference, $Area)

            $script:CheckArea = $Area
            $script:CheckFile = $Reference
            Mock Write-XmipAudit { }
            Mock Write-Host { }
            Mock Get-XmipSystemTestLayout {
                [pscustomobject]@{
                    Check         = $script:CheckArea
                    Area          = $script:CheckArea
                    Configuration = $script:CheckFile
                }
            }
            Mock Resolve-XmipSystemTestChoice {
                @{
                    Caller = $Choice.Caller; Bound = $Choice.Bound; Test = $Choice.Test
                    PassThru = $Choice.PassThru
                }
            }
            Mock Start-XmipSystemTestRoll {
                $script:RolledAt = Get-Date
                [pscustomobject]@{ Id = 77; Kind = 'build' }
            }
            Mock Start-XmipDetachedShell {
                $script:CheckScript = $Script
                Get-Process -Id $PID
            }

            [hashtable] $door = @{
                Suite    = 'Xmip.Test.System'
                Test     = 'Web'
                Tester   = "o'brien@example.org"
                PassThru = $true
            }
            [object[]] $out = @(Start-XmipTest @door)

            $out.Count | Should-Be 1 -Because 'what -PassThru asks for is the roll'
            $out[0].Id | Should-Be 77
            Should-Invoke Start-XmipSystemTestRoll -Times 1 -ParameterFilter {
                @($Test).Count -eq 0 -and $PassThru
            }

            $script:CheckScript | Should-MatchString 'Test-XmipReferenceCheck @Run'
            $script:CheckScript |
                Should-MatchString ([regex]::Escape("Check = @('Coverage', 'Web')"))
            $script:CheckScript |
                Should-MatchString ([regex]::Escape("Tester = 'o''brien@example.org'"))
            $script:CheckScript -match "Since = \[datetime\]::Parse\('([^']+)'" | Should-BeTrue
            [datetime] $since = [datetime]::Parse($Matches[1], [cultureinfo]::InvariantCulture,
                'RoundtripKind')
            $since.ToUniversalTime() |
                Should-BeLessThanOrEqual $script:RolledAt.ToUniversalTime()

            $run = Get-XmipCheckRun -Path $Area
            $run.Kind | Should-Be 'check'
            $run.State | Should-Be 'running'
            $run.Cluster | Should-Be $Cluster
            $run.Tests | Should-BeCollection @('Coverage', 'Web')
            $run.Id | Should-Be $PID
            Get-Content -Raw -LiteralPath $run.Record | Should-MatchString 'tester = "o''brien'
        }
    }

    It 'starts the Extension check alone with no roll, and returns its run' {
        [string] $area = New-XmipCheckArea -Name 'x'
        [hashtable] $given = @{ Reference = $script:Reference; Area = $area }

        InModuleScope Xmip -Parameters $given {
            param($Reference, $Area)

            $script:CheckArea = $Area
            $script:CheckFile = $Reference
            Mock Write-XmipAudit { }
            Mock Write-Host { }
            Mock Get-XmipSystemTestLayout {
                [pscustomobject]@{
                    Check         = $script:CheckArea
                    Area          = $script:CheckArea
                    Configuration = $script:CheckFile
                }
            }
            Mock Start-XmipSystemTestRoll {
                throw [System.InvalidOperationException]::new('rolled')
            }
            Mock Start-XmipDetachedShell { Get-Process -Id $PID }

            $run = Start-XmipTest -Suite Xmip.Test.System -Test Extension

            $run.Kind | Should-Be 'check'
            $run.Tests | Should-BeCollection @('Extension')
            Should-NotInvoke Start-XmipSystemTestRoll
        }
    }

    It 'refuses a second run of the checks while one runs, before anything starts' {
        [hashtable] $given = @{
            Cluster = $script:Cluster; Reference = $script:Reference
            Area = (New-XmipCheckArea -Name 'two')
        }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Reference, $Area)

            [hashtable] $began = @{
                Record  = Join-Path -Path $Area -ChildPath 'check-20261110-120000-000.toml'
                Cluster = $Cluster
                Check   = @('Extension')
                Since   = Get-Date
                Log     = Join-Path -Path $Area -ChildPath 'check-20261110-120000-000.log'
                Id      = $PID
                Started = (Get-Process -Id $PID).StartTime
            }
            Write-XmipReferenceCheckRecord -Run (New-XmipReferenceCheckState @began)

            $script:CheckArea = $Area
            $script:CheckFile = $Reference
            Mock Write-XmipAudit { }
            Mock Get-XmipSystemTestLayout {
                [pscustomobject]@{
                    Check         = $script:CheckArea
                    Area          = $script:CheckArea
                    Configuration = $script:CheckFile
                }
            }
            Mock Start-XmipSystemTestRoll {
                throw [System.InvalidOperationException]::new('rolled')
            }
            Mock Start-XmipDetachedShell {
                throw [System.InvalidOperationException]::new('started')
            }

            { Start-XmipTest -Suite Xmip.Test.System -ErrorAction Stop } |
                Should-Throw -ExceptionMessage (
                    "*REFUSED. The checks over the Reference Environment run as pid $PID still*")
            Should-NotInvoke Start-XmipSystemTestRoll
            Should-NotInvoke Start-XmipDetachedShell
            Test-Path -LiteralPath $began.Record | Should-BeTrue
        }
    }

    It 'stops what a run that died left running before it clears that run' {
        [hashtable] $given = @{
            Cluster = $script:Cluster; Reference = $script:Reference
            Area = (New-XmipCheckArea -Name 'left')
        }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Reference, $Area)

            [hashtable] $began = @{
                Record  = Join-Path -Path $Area -ChildPath 'check-20261110-120000-000.toml'
                Cluster = $Cluster
                Check   = @('Web')
                Since   = [datetime] '2026-11-10T09:59:00Z'
                Log     = Join-Path -Path $Area -ChildPath 'check-20261110-120000-000.log'
                Id      = 2000000000
                Started = [datetime] '2026-11-10T10:00:00Z'
            }
            $dead = New-XmipReferenceCheckState @began
            $dead['launched']['web'] = 4141
            Write-XmipReferenceCheckRecord -Run $dead

            $script:CheckArea = $Area
            $script:CheckFile = $Reference
            Mock Write-XmipAudit { }
            Mock Write-Host { }
            Mock Get-XmipSystemTestLayout {
                [pscustomobject]@{
                    Check         = $script:CheckArea
                    Area          = $script:CheckArea
                    Configuration = $script:CheckFile
                }
            }
            Mock Stop-XmipCheckLaunched { New-XmipCheckPart -Name 'Stop' -State 'OK' -Reason 'ok' }
            Mock Start-XmipDetachedShell { Get-Process -Id $PID }

            $null = Start-XmipTest -Suite Xmip.Test.System -Test Extension

            Should-Invoke Stop-XmipCheckLaunched -Times 1 -ParameterFilter {
                $Launched['web'] -eq 4141
            }
            Test-Path -LiteralPath $began.Record | Should-BeFalse
        }
    }
}

Describe 'A run of the checks says each part in words, and stops what it started however it ends' {
    BeforeEach {
        [string] $area = New-XmipCheckArea -Name ([guid]::NewGuid().ToString('n'))
        $script:Given = @{
            Cluster = $script:Cluster
            Area    = $area
            Record  = Join-Path -Path $area -ChildPath 'check-1.toml'
        }
    }

    It 'is FAILED naming the part that failed, and tries every other part' {
        InModuleScope Xmip -Parameters $script:Given {
            param($Cluster, $Area, $Record)

            Mock Write-XmipAudit { }
            Mock Write-Host { }
            Mock Invoke-XmipAtIdle { & $Script }
            Mock Test-XmipCoveragePart { $Run['snapshot'] = 'here.xmip'; "$Cluster rolls" }
            Mock Test-XmipWebPart {
                throw [System.InvalidOperationException]::new(
                    'nothing answered https at https://127.0.0.1:5087')
            }
            Mock Test-XmipDesktopPart { 'up for a minute' }
            Mock Test-XmipExtensionPart { 'answered initialize in 3 ms' }
            Mock Stop-XmipCheckLaunched {
                New-XmipCheckPart -Name 'Stop' -State 'OK' -Reason 'it had started nothing'
            }
            [hashtable] $asked = @{
                Record  = $Record
                Cluster = $Cluster
                Check   = @('Coverage', 'Web', 'Desktop', 'Extension')
                Since   = Get-Date
                Log     = Join-Path -Path $Area -ChildPath 'check-1.log'
            }

            Test-XmipReferenceCheck @asked

            $run = Get-XmipCheckRun -Path $Area
            $run.State | Should-Be 'FAILED'

            [object[]] $parts = @(Get-XmipCheckResult -Path $Area)
            @($parts | ForEach-Object { $_.Name }) |
                Should-BeCollection @('Coverage', 'Web', 'Desktop', 'Extension', 'Stop')
            $parts[1].State | Should-Be 'FAILED'
            $parts[1].Evidence |
                Should-Be 'FAILED Web: nothing answered https at https://127.0.0.1:5087'

            # The Desktop is Windows' alone, and SKIPPED in words elsewhere.
            [string] $desktop = $IsWindows ? 'OK' : 'SKIPPED'
            $parts[2].State | Should-Be $desktop
            [string] $tally = $IsWindows ? '4 of 5 parts OK' : '3 of 5 parts OK'
            $run.Tally | Should-Be $tally
            Should-Invoke Stop-XmipCheckLaunched -Times 1
            Should-Invoke Test-XmipDesktopPart -Exactly -Times ([int] [bool] $IsWindows)
        }
    }

    It 'is OK where no part FAILED' {
        InModuleScope Xmip -Parameters $script:Given {
            param($Cluster, $Area, $Record)

            Mock Write-XmipAudit { }
            Mock Write-Host { }
            Mock Invoke-XmipAtIdle { & $Script }
            Mock Test-XmipCoveragePart { $Run['snapshot'] = 'here.xmip'; 'rolls' }
            Mock Test-XmipWebPart { 'answers' }
            Mock Test-XmipDesktopPart { 'up' }
            Mock Test-XmipExtensionPart { 'answers' }
            Mock Stop-XmipCheckLaunched { New-XmipCheckPart -Name 'Stop' -State 'OK' -Reason 'ok' }
            [hashtable] $asked = @{
                Record  = $Record
                Cluster = $Cluster
                Check   = @('Coverage', 'Web', 'Desktop', 'Extension')
                Since   = Get-Date
                Log     = Join-Path -Path $Area -ChildPath 'check-1.log'
            }

            Test-XmipReferenceCheck @asked

            (Get-XmipCheckRun -Path $Area).State | Should-Be 'OK'
            Should-Invoke Write-Host -ParameterFilter {
                "$Object" -like "OK. The checks over $Cluster*parts OK*"
            }
        }
    }

    It 'makes only the checks asked for, and the Desktop and the Extension at Idle' {
        InModuleScope Xmip -Parameters $script:Given {
            param($Cluster, $Area, $Record)

            Mock Write-XmipAudit { }
            Mock Write-Host { }
            Mock Invoke-XmipAtIdle { & $Script }
            Mock Test-XmipCoveragePart {
                throw [System.InvalidOperationException]::new('not asked')
            }
            Mock Test-XmipWebPart { throw [System.InvalidOperationException]::new('not asked') }
            Mock Test-XmipExtensionPart { 'answers' }
            Mock Stop-XmipCheckLaunched { New-XmipCheckPart -Name 'Stop' -State 'OK' -Reason 'ok' }
            [hashtable] $asked = @{
                Record  = $Record
                Cluster = $Cluster
                Check   = @('Extension')
                Since   = Get-Date
                Log     = Join-Path -Path $Area -ChildPath 'check-1.log'
            }

            Test-XmipReferenceCheck @asked

            @(Get-XmipCheckResult -Path $Area | ForEach-Object { $_.Name }) |
                Should-BeCollection @('Extension', 'Stop')
            Should-NotInvoke Test-XmipCoveragePart
            Should-Invoke Invoke-XmipAtIdle -Times 1
        }
    }

    It 'skips what reads the roll where the roll published nothing, and never stops the roll' {
        InModuleScope Xmip -Parameters $script:Given {
            param($Cluster, $Area, $Record)

            Mock Write-XmipAudit { }
            Mock Write-Host { }
            Mock Invoke-XmipAtIdle { & $Script }
            Mock Test-XmipCoveragePart {
                throw [System.InvalidOperationException]::new(
                    "the build of $($Run['cluster']) FAILED: error[E0425]")
            }
            Mock Test-XmipWebPart { 'answers' }
            Mock Test-XmipDesktopPart { 'up' }
            Mock Test-XmipExtensionPart { 'answers' }
            Mock Stop-XmipCheckLaunched { New-XmipCheckPart -Name 'Stop' -State 'OK' -Reason 'ok' }
            [hashtable] $asked = @{
                Record  = $Record
                Cluster = $Cluster
                Check   = @('Coverage', 'Web', 'Desktop', 'Extension')
                Since   = Get-Date
                Log     = Join-Path -Path $Area -ChildPath 'check-1.log'
            }

            Test-XmipReferenceCheck @asked

            [object[]] $parts = @(Get-XmipCheckResult -Path $Area)
            $parts[0].Message | Should-MatchString 'FAILED: error\[E0425\]'
            @($parts[1].State, $parts[2].State) | Should-BeCollection @('SKIPPED', 'SKIPPED')

            # The roll's own reason, never a guess at it: this roll built
            # nothing, and published nothing because of that.
            $parts[1].Message | Should-Be (
                "Not tried: the roll published no snapshot (the build of $Cluster FAILED: " +
                'error[E0425]).')
            Should-NotInvoke Test-XmipWebPart
            Should-NotInvoke Test-XmipDesktopPart
            Should-Invoke Test-XmipExtensionPart -Times 1
            Should-Invoke Stop-XmipCheckLaunched -Times 1 -ParameterFilter {
                -not $Launched.Contains('roll')
            }
            (Get-XmipCheckRun -Path $Area).State | Should-Be 'FAILED'
        }
    }

    It 'stops what it started and writes FAILED when the run itself breaks' {
        InModuleScope Xmip -Parameters $script:Given {
            param($Cluster, $Area, $Record)

            Mock Write-XmipAudit { }
            Mock Write-Host { }
            # Coverage passes and a web host is launched; the run breaks at
            # the Web part, outside any part's own check.
            Mock Confirm-XmipCheckPart {
                if ($Name -eq 'Web') {
                    throw [System.InvalidOperationException]::new('the run broke')
                }

                $Run['snapshot'] = 'here.xmip'
                $Run['launched']['web'] = 4242
                New-XmipCheckPart -Name $Name -State 'OK' -Reason 'rolls'
            }
            Mock Stop-XmipCheckLaunched { New-XmipCheckPart -Name 'Stop' -State 'OK' -Reason 'ok' }
            [hashtable] $asked = @{
                Record  = $Record
                Cluster = $Cluster
                Check   = @('Coverage', 'Web')
                Since   = Get-Date
                Log     = Join-Path -Path $Area -ChildPath 'x.log'
            }

            { Test-XmipReferenceCheck @asked } | Should-Throw -ExceptionMessage 'the run broke'

            Should-Invoke Stop-XmipCheckLaunched -Times 1 -ParameterFilter {
                $Launched['web'] -eq 4242
            }
            (Get-XmipCheckRun -Path $Area).State | Should-Be 'FAILED'
            @(Get-XmipCheckResult -Path $Area | ForEach-Object { $_.Message }) |
                Should-ContainCollection 'the run broke off: the run broke'
        }
    }

    It 'says a run that ended without a verdict FAILED, never running and never OK' {
        [string] $area = New-XmipCheckArea -Name 'died'
        Set-Content -LiteralPath (
            Join-Path -Path $area -ChildPath 'check-20261110-120000-000.toml') -Value @(
            'suite = "Xmip.Test.System"'
            'pid = 2000000000'
            'started = "2026-11-10T10:00:00.0000000Z"'
            "cluster = `"$script:Cluster`""
            'doing = "Desktop"'
            'state = ""'
        )

        InModuleScope Xmip -Parameters @{ Area = $area } {
            param($Area)

            $run = Get-XmipCheckRun -Path $Area
            $run.State | Should-Be 'FAILED'
            $run.Fault | Should-BeLikeString '*without a verdict*'
            (Get-XmipCheckResult -Path $Area).Evidence |
                Should-BeLikeString 'FAILED run: *without a verdict*'
        }
    }

    It 'gives the process its priority back however the step ends' {
        InModuleScope Xmip {
            # A Process object keeps the class it first read: each is new.
            [type] $process = [System.Diagnostics.Process]
            [string] $was = $process::GetCurrentProcess().PriorityClass
            $script:During = ''
            [scriptblock] $step = {
                $script:During = "$($process::GetCurrentProcess().PriorityClass)"
                throw [System.InvalidOperationException]::new('x')
            }

            { Invoke-XmipAtIdle -Script $step } | Should-Throw -ExceptionMessage 'x'

            "$($process::GetCurrentProcess().PriorityClass)" | Should-Be $was
            [string] $idle = $IsWindows ? 'Idle' : $was
            $script:During | Should-Be $idle
        }
    }
}

Describe 'The Coverage check follows the roll Start-XmipTest started, timed from its spawn' {
    BeforeEach {
        $script:Declared = [pscustomobject]@{
            Node            = $script:Pair
            ReceiveLocation = @('Sales orders from Party-A')
            SendPort        = @('Sales orders to ERP')
        }
    }

    It 'takes the roll spawned since, times it from the spawn, and finds every node running' {
        [hashtable] $given = @{
            Cluster  = $script:Cluster
            Area     = (New-XmipCheckArea -Name 'roll')
            Pair     = $script:Pair
            Declared = $script:Declared
        }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Area, $Pair, $Declared)

            [string] $recorded = Join-Path -Path $Area -ChildPath 'roll-31.toml'
            Set-Content -LiteralPath $recorded -Value "nodes = [`"$($Pair[0])`", `"$($Pair[1])`"]"
            [string] $snapshot = Join-Path -Path $Area -ChildPath "$Cluster-snapshot.xmip"
            Set-Content -LiteralPath $snapshot -Value ''

            # Spawned a minute and a half before the check first saw it.
            [hashtable] $row = @{
                Suite    = 'Xmip.Test.System'
                Kind     = 'roll'
                State    = 'running'
                Id       = 31
                Property = @{
                    Cluster   = $Cluster
                    Stress    = 'brutal'
                    StartTime = (Get-Date).AddSeconds(-90)
                    Nodes     = $Pair
                    Snapshot  = $snapshot
                    Record    = $recorded
                }
            }
            $script:Rolling = New-XmipTestStatus @row
            $script:Said = $Declared
            Mock Get-XmipTestStatus { $script:Rolling }
            Mock Wait-XmipSnapshot { }
            Mock Write-XmipReferenceCheckRecord { }
            Mock Get-XmipReferenceDeclared { $script:Said }
            Mock Get-XmipSystemTestLayout { [pscustomobject]@{ Configuration = 'reference.xmip' } }
            Mock Wait-XmipCoverageCarried { 4.5 }

            # Start-XmipTest started the roll before it spawned.
            [hashtable] $began = @{
                Record  = Join-Path -Path $Area -ChildPath 'check-1.toml'
                Cluster = $Cluster
                Check   = @('Coverage')
                Since   = (Get-Date).AddMinutes(-5)
                Log     = Join-Path -Path $Area -ChildPath 'check-1.log'
                Id      = 1
                Started = (Get-Date).AddMinutes(-4)
            }
            $run = New-XmipReferenceCheckState @began
            [string] $said = Test-XmipCoveragePart -Run $run

            Should-Invoke Wait-XmipSnapshot -Times 1 -ParameterFilter {
                $Since -eq $script:Rolling.StartTime
            }
            $run['snapshot'] | Should-Be $snapshot
            $said -match '(\d+)(\.\d)? s after its spawn' | Should-BeTrue
            [int] $Matches[1] | Should-BeGreaterThanOrEqual 89
            $said | Should-BeLikeString "*runs ($($Pair -join ', '))*"
            $said | Should-BeLikeString '*1 Receive Locations and 1 Send Ports carried streams*'
        }
    }

    It 'finds every node running on virtual machines once the roll reached it' {
        [hashtable] $given = @{
            Cluster  = $script:Cluster
            Area     = (New-XmipCheckArea -Name 'machines')
            Pair     = $script:Pair
            Declared = $script:Declared
        }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Area, $Pair, $Declared)

            [string] $recorded = Join-Path -Path $Area -ChildPath 'roll-31.toml'
            Set-Content -LiteralPath $recorded -Value "nodes = [`"$($Pair[0])`", `"$($Pair[1])`"]"
            # No node runs here: the roll reached each on its machine, [run] real.
            [hashtable] $row = @{
                Suite    = 'Xmip.Test.System'
                Kind     = 'roll'
                State    = 'running'
                Id       = 31
                Property = @{
                    RunsAs    = 'VirtualMachine'
                    Cluster   = $Cluster
                    StartTime = Get-Date
                    Nodes     = @()
                    RealNodes = $Pair
                    Snapshot  = Join-Path -Path $Area -ChildPath "$Cluster-snapshot.xmip"
                    Record    = $recorded
                }
            }
            $script:Rolling = New-XmipTestStatus @row
            $script:Said = $Declared
            Mock Get-XmipTestStatus { $script:Rolling }
            Mock Wait-XmipSnapshot { }
            Mock Write-XmipReferenceCheckRecord { }
            Mock Get-XmipReferenceDeclared { $script:Said }
            Mock Get-XmipSystemTestLayout { [pscustomobject]@{ Configuration = 'reference.xmip' } }
            Mock Wait-XmipCoverageCarried { 1 }

            [hashtable] $began = @{
                Record  = Join-Path -Path $Area -ChildPath 'check-1.toml'
                Cluster = $Cluster
                Check   = @('Coverage')
                Since   = (Get-Date).AddMinutes(-1)
                Log     = Join-Path -Path $Area -ChildPath 'check-1.log'
                Id      = 1
                Started = (Get-Date).AddMinutes(-1)
            }
            [string] $said = Test-XmipCoveragePart -Run (New-XmipReferenceCheckState @began)

            $said | Should-BeLikeString "*runs ($($Pair -join ', '))*"
        }
    }

    It 'passes over the record an earlier roll of the cluster left, and takes its own' {
        [hashtable] $given = @{
            Cluster  = $script:Cluster
            Area     = (New-XmipCheckArea -Name 'earlier')
            Pair     = $script:Pair
            Declared = $script:Declared
        }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Area, $Pair, $Declared)

            [string] $recorded = Join-Path -Path $Area -ChildPath 'roll-31.toml'
            Set-Content -LiteralPath $recorded -Value "nodes = [`"$($Pair[0])`", `"$($Pair[1])`"]"
            [string] $snapshot = Join-Path -Path $Area -ChildPath "$Cluster-snapshot.xmip"

            # Listed first, as on 2026-12-06: the roll of the day before, ended.
            [hashtable] $earlier = @{
                Suite    = 'Xmip.Test.System'
                Kind     = 'roll'
                State    = 'ended'
                Id       = 60700
                Property = @{
                    Cluster   = $Cluster
                    StartTime = (Get-Date).AddDays(-1)
                    Nodes     = @()
                    Snapshot  = $snapshot
                    Record    = Join-Path -Path $Area -ChildPath 'roll-60700.toml'
                }
            }
            [hashtable] $own = @{
                Suite    = 'Xmip.Test.System'
                Kind     = 'roll'
                State    = 'running'
                Id       = 31
                Property = @{
                    Cluster   = $Cluster
                    StartTime = Get-Date
                    Nodes     = $Pair
                    Snapshot  = $snapshot
                    Record    = $recorded
                }
            }
            $script:Earlier = New-XmipTestStatus @earlier
            $script:Rolling = New-XmipTestStatus @own
            $script:Said = $Declared
            Mock Get-XmipTestStatus { $script:Earlier; $script:Rolling }
            Mock Wait-XmipSnapshot { }
            Mock Write-XmipReferenceCheckRecord { }
            Mock Get-XmipReferenceDeclared { $script:Said }
            Mock Get-XmipSystemTestLayout { [pscustomobject]@{ Configuration = 'reference.xmip' } }
            Mock Wait-XmipCoverageCarried { 1 }

            [hashtable] $began = @{
                Record  = Join-Path -Path $Area -ChildPath 'check-1.toml'
                Cluster = $Cluster
                Check   = @('Coverage')
                Since   = (Get-Date).AddMinutes(-1)
                Log     = Join-Path -Path $Area -ChildPath 'check-1.log'
                Id      = 1
                Started = (Get-Date).AddMinutes(-1)
            }
            [string] $said = Test-XmipCoveragePart -Run (New-XmipReferenceCheckState @began)

            Should-Invoke Wait-XmipSnapshot -Times 1 -ParameterFilter {
                $Since -eq $script:Rolling.StartTime
            }
            $said | Should-BeLikeString '*as pid 31 and*'
        }
    }

    It 'says which declared nodes do not run once the roll published' {
        [hashtable] $given = @{
            Cluster = $script:Cluster
            Area    = (New-XmipCheckArea -Name 'nodes')
            Pair    = $script:Pair
        }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Area, $Pair)

            [string] $recorded = Join-Path -Path $Area -ChildPath 'roll-31.toml'
            Set-Content -LiteralPath $recorded -Value "nodes = [`"$($Pair[0])`", `"$($Pair[1])`"]"
            [hashtable] $row = @{
                Suite    = 'Xmip.Test.System'
                Kind     = 'roll'
                State    = 'running'
                Id       = 31
                Property = @{
                    Cluster   = $Cluster
                    StartTime = Get-Date
                    Nodes     = @($Pair[0])
                    Snapshot  = Join-Path -Path $Area -ChildPath "$Cluster-snapshot.xmip"
                    Record    = $recorded
                }
            }
            $script:Rolling = New-XmipTestStatus @row
            Mock Get-XmipTestStatus { $script:Rolling }
            Mock Wait-XmipSnapshot { }

            { Wait-XmipCoverageRoll -Roll $script:Rolling } |
                Should-Throw -ExceptionMessage "*its nodes $($Pair[1]) are not running*"
        }
    }
}

Describe 'Coverage leaves no node, Receive Location or Send Port of the file unexercised' {
    BeforeAll {
        # The Reference Environment read as TOML, by none of the code under
        # test: what it declares is what Coverage must demand, a node or a
        # Location added later included (the owner, 2026-12-08).
        $script:File = & (Get-Module -Name Xmip) {
            param($Path)

            $read = Read-XmipToml -Path $Path
            $nodes = Get-TomlValue -Node $read -Name 'nodes'
            [object[]] $apps = @(Get-TomlValue -Node $read -Name 'xmip_applications' -Default @())
            [hashtable] $of = @{}

            foreach ($kind in 'receive_locations', 'send_ports', 'work_processes') {
                $of[$kind] = @(
                    $apps | ForEach-Object { Get-TomlValue -Node $_ -Name $kind -Default @() }
                )
            }

            [object[]] $work = @($of.Values | ForEach-Object { $_ })
            [object[]] $own = @(
                Get-TomlKey -Node $nodes | ForEach-Object { Get-TomlValue -Node $nodes -Name $_ }
            )

            # Each value a list of the file holds under one key, sorted.
            $each = {
                param([object[]] $List, [string] $Key)
                @(
                    $List | ForEach-Object { Get-TomlValue -Node $_ -Name $Key -Default @() } |
                        Sort-Object -Unique
                )
            }

            [pscustomobject]@{
                Node       = @(Get-TomlKey -Node $nodes | Sort-Object)
                Receive    = & $each $of['receive_locations'] 'name'
                Send       = & $each $of['send_ports'] 'name'
                Requires   = & $each $work 'requires'
                Capability = & $each $own 'capabilities'
            }
        } $script:Reference
    }

    It 'demands every node, Receive Location and Send Port the Reference Environment declares' {
        $script:File.Node.Count | Should-BeGreaterThan 0
        $script:File.Receive.Count | Should-BeGreaterThan 0
        $script:File.Send.Count | Should-BeGreaterThan 0

        $declared = InModuleScope Xmip -Parameters @{ Path = $script:Reference } {
            param($Path)
            Get-XmipReferenceDeclared -Path $Path
        }

        @($declared.Node | Sort-Object) | Should-BeCollection $script:File.Node
        @($declared.ReceiveLocation | Sort-Object) | Should-BeCollection $script:File.Receive
        @($declared.SendPort | Sort-Object) | Should-BeCollection $script:File.Send
        @($declared.Requires | Sort-Object) | Should-BeCollection $script:File.Requires
    }

    It 'places every Receive Location, Send Port and Work Process: what each requires, a node has' {
        foreach ($word in $script:File.Requires) {
            $script:File.Capability | Should-ContainCollection $word -Because (
                "work that requires $word runs on no node unless one declares it")
        }
    }

    It 'fails naming each Receive Location and Send Port the snapshot shows not carried' {
        [hashtable] $given = @{
            Path    = $script:Reference
            Receive = $script:File.Receive
            Send    = $script:File.Send
            Pair    = $script:Pair
        }

        InModuleScope Xmip -Parameters $given {
            param($Path, $Receive, $Send, $Pair)

            $declared = Get-XmipReferenceDeclared -Path $Path
            [object[]] $carried = @(
                foreach ($name in $Receive) {
                    [pscustomobject]@{
                        Node = $Pair[0]; Stage = 'receive'; Name = $name
                        Counted = 'Streams'; Carried = [uint64] 3
                        Delivery = 'Fine'; Evidence = '3 streams delivered whole'
                    }
                }
                foreach ($name in $Send) {
                    [pscustomobject]@{
                        Node = $Pair[1]; Stage = 'send'; Name = $name
                        Counted = 'Messages'; Carried = [uint64] 3
                        Delivery = ''; Evidence = ''
                    }
                }
            )

            Get-XmipCoverageMissing -Declared $declared -Fact $carried | Should-BeNull

            # Each one left out, one at a time, is named: none is passed over.
            foreach ($left in $carried) {
                [object[]] $rest = @($carried | Where-Object { $_ -ne $left })
                [string] $word = ($left.Stage -eq 'receive') ? 'Receive Location' : 'Send Port'

                Get-XmipCoverageMissing -Declared $declared -Fact $rest |
                    Should-Be "the $word $($left.Name) runs on no node"
            }

            # Placed and counting nothing, or Done by the roll's own verdict.
            [object[]] $others = @($carried | Select-Object -Skip 1)
            $idle = $carried[0].PSObject.Copy()
            $idle.Carried = [uint64] 0
            [string] $at = "the Receive Location $($idle.Name), on $($Pair[0])"

            Get-XmipCoverageMissing -Declared $declared -Fact (@($idle) + $others) |
                Should-Be "$at, counts no Streams yet"

            $done = $carried[0].PSObject.Copy()
            $done.Delivery = 'Done'
            $done.Evidence = '1 lost'

            Get-XmipCoverageMissing -Declared $declared -Fact (@($done) + $others) |
                Should-Be "$at, is Done: 1 lost"

            $unjudged = $carried[0].PSObject.Copy()
            $unjudged.Delivery = ''

            Get-XmipCoverageMissing -Declared $declared -Fact (@($unjudged) + $others) |
                Should-Be "$at, has no delivery verdict of the roll's yet"
        }
    }

    It 'reads what each stage counts: Streams at a Receive Location, Messages at a Send Port' {
        # A node counts Streams at a Receive Location and Messages at a Send
        # Port (observe::Counted::at; ADR-0027 clause 5). The check read
        # Messages at both and failed a roll whose streams all arrived
        # whole, its Receive Locations publishing no Message count.
        [string] $scope = (Get-XmipTestCluster).Scope
        [string] $node = "$scope/node/$($script:Pair[0])"
        [string] $location = "$node/ReceivePort/Goods%20in/ReceiveLocation/Goods%20receipts"
        [string] $port = "$scope/node/$($script:Pair[1])/SendPort/Receipts%20out"
        [string] $area = New-XmipCheckArea -Name 'counted'
        [string] $snapshot = Join-Path -Path $area -ChildPath 'counted.xmip'
        @"
source = "System Tests"
node = "$scope"

[[records]]
scope = "$location/delivery"
state = "fine"
severity = 0
evidence = "189 delivered whole"
observed_unix_nanos = 1789208338038783900

[[counts]]
scope = "$location"
counted = "streams"
value = 189

[[counts]]
scope = "$port"
counted = "messages"
value = 189
"@ | Set-Content -LiteralPath $snapshot -Encoding utf8

        InModuleScope Xmip -Parameters @{ Snapshot = $snapshot } {
            param($Snapshot)

            [object[]] $fact = @(Get-XmipCoverageFact -Snapshot $Snapshot)
            $received = $fact | Where-Object { $_.Stage -eq 'receive' }
            $sent = $fact | Where-Object { $_.Stage -eq 'send' }

            $received.Name | Should-Be 'Goods receipts'
            $received.Counted | Should-Be 'Streams'
            $received.Carried | Should-Be 189
            $received.Delivery | Should-Be 'Fine'
            $sent.Counted | Should-Be 'Messages'
            $sent.Carried | Should-Be 189

            $declared = [pscustomobject]@{
                ReceiveLocation = @('Goods receipts')
                SendPort        = @('Receipts out')
            }

            Get-XmipCoverageMissing -Declared $declared -Fact $fact | Should-BeNull
        }
    }

    It 'fails naming each node of the file the run does not run' {
        [hashtable] $given = @{
            Cluster = $script:Cluster
            Area    = (New-XmipCheckArea -Name 'every')
            Path    = $script:Reference
            Node    = $script:File.Node
        }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Area, $Path, $Node)

            # A run narrowed by -Nodes runs some of them: the roll's record
            # names those, and every one of them runs.
            [string[]] $ran = @($Node | Select-Object -First 2)
            [string] $recorded = Join-Path -Path $Area -ChildPath 'roll-31.toml'
            Set-Content -LiteralPath $recorded -Value "nodes = [`"$($ran -join '", "')`"]"
            [hashtable] $row = @{
                Suite    = 'Xmip.Test.System'
                Kind     = 'roll'
                State    = 'running'
                Id       = 31
                Property = @{
                    Cluster   = $Cluster
                    StartTime = Get-Date
                    Nodes     = $ran
                    Snapshot  = Join-Path -Path $Area -ChildPath "$Cluster-snapshot.xmip"
                    Record    = $recorded
                }
            }
            $script:Rolling = New-XmipTestStatus @row
            $script:File = $Path
            Mock Get-XmipTestStatus { $script:Rolling }
            Mock Wait-XmipSnapshot { }
            Mock Write-XmipReferenceCheckRecord { }
            Mock Get-XmipSystemTestLayout { [pscustomobject]@{ Configuration = $script:File } }
            Mock Wait-XmipCoverageCarried {
                throw [System.InvalidOperationException]::new('not reached')
            }

            [hashtable] $began = @{
                Record  = Join-Path -Path $Area -ChildPath 'check-1.toml'
                Cluster = $Cluster
                Check   = @('Coverage')
                Since   = (Get-Date).AddMinutes(-1)
                Log     = Join-Path -Path $Area -ChildPath 'check-1.log'
                Id      = 1
                Started = (Get-Date).AddMinutes(-1)
            }
            [string] $idle = @($Node | Select-Object -Skip 2) -join ', '

            { Test-XmipCoveragePart -Run (New-XmipReferenceCheckState @began) } |
                Should-Throw -ExceptionMessage "*the nodes $idle that $Path declares do not run*"
            Should-NotInvoke Wait-XmipCoverageCarried
        }
    }

    It 'is in every whole run of the suite' {
        InModuleScope Xmip {
            (Split-XmipReferenceTest -Test @()).Check | Should-ContainCollection 'Coverage'
            (Split-XmipReferenceTest -Test '*').Check | Should-ContainCollection 'Coverage'
            (Split-XmipReferenceTest -Test 'Web').Check | Should-ContainCollection 'Coverage'
            (Split-XmipReferenceTest -Test 'Desktop').Check | Should-ContainCollection 'Coverage'
        }
    }
}


Describe 'Stop-XmipCheckLaunched ends what a run launched, and only that' {
    BeforeEach {
        [string] $area = New-XmipCheckArea -Name ([guid]::NewGuid().ToString('n'))
        [string] $source = Join-Path -Path $area -ChildPath 'source.toml'
        [string] $deployed = Join-Path -Path $area -ChildPath 'deployed.toml'
        Set-Content -LiteralPath $source -Value "[Xmip]`nSurface = `"local`""
        Set-Content -LiteralPath $deployed -Value "[Xmip]`nSurface = `"snapshot`""

        # The desktop app is this pwsh, named as the run names what it
        # started: its pid, when it started and its program.
        $self = Get-Process -Id $PID
        $script:Launched = [ordered]@{
            web             = 41
            desktop         = $PID
            desktop_started = $self.StartTime.ToUniversalTime().ToString('o')
            desktop_program = $self.Path
            document        = $deployed
            source          = $source
        }
    }

    It 'stops the web host and the desktop app, gives the document back, and never the roll' {
        InModuleScope Xmip -Parameters @{ Launched = $script:Launched } {
            param($Launched)

            Mock Stop-XmipTest { }
            Mock Get-XmipOperationWeb { [pscustomobject]@{ Id = 41 } }
            Mock Stop-XmipOperationWeb { }
            Mock Stop-XmipProcess { }

            $part = Stop-XmipCheckLaunched -Launched $Launched

            $part.Name | Should-Be 'Stop'
            $part.State | Should-Be 'OK'
            Should-NotInvoke Stop-XmipTest -Because 'the roll is the suite''s'
            Should-Invoke Stop-XmipOperationWeb -Times 1 -ParameterFilter { $Id -contains 41 }
            Should-Invoke Stop-XmipProcess -Times 1 -ParameterFilter { $Id -contains $PID }
            Get-Content -Raw -LiteralPath $Launched['document'] |
                Should-Be (Get-Content -Raw -LiteralPath $Launched['source'])
        }
    }

    It 'says what it could not stop, and still stops the rest' {
        InModuleScope Xmip -Parameters @{ Launched = $script:Launched } {
            param($Launched)

            Mock Get-XmipOperationWeb { [pscustomobject]@{ Id = 41 } }
            Mock Stop-XmipOperationWeb {
                throw [System.InvalidOperationException]::new(
                    'REFUSED: the web host 41 could not be stopped')
            }
            Mock Stop-XmipProcess { }

            $part = Stop-XmipCheckLaunched -Launched $Launched

            $part.State | Should-Be 'FAILED'
            $part.Reason | Should-BeLikeString 'the web host, pid 41, was not stopped: REFUSED*'
            Should-Invoke Stop-XmipProcess -Times 1
            Get-Content -Raw -LiteralPath $Launched['document'] | Should-MatchString 'local'
        }
    }

    It 'stops no host that ended and no pid the system gave another since' {
        InModuleScope Xmip -Parameters @{ Launched = $script:Launched } {
            param($Launched)

            # The web host is gone, and the desktop app's pid is this pwsh's,
            # which started at another time.
            $Launched['desktop_started'] = '2026-01-01T00:00:00.0000000Z'
            Mock Get-XmipOperationWeb { }
            Mock Stop-XmipOperationWeb { }
            Mock Stop-XmipProcess { }

            $part = Stop-XmipCheckLaunched -Launched $Launched

            $part.State | Should-Be 'OK'
            $part.Reason | Should-BeLikeString '*the web host, pid 41, had ended*'
            $part.Reason | Should-BeLikeString "*the desktop app, pid $PID, had ended*"
            Should-NotInvoke Stop-XmipOperationWeb -Because (
                'an empty pipeline would stop every host')
            Should-NotInvoke Stop-XmipProcess
        }
    }

    It 'stops nothing where the run started nothing' {
        InModuleScope Xmip {
            Mock Stop-XmipTest { }
            Mock Stop-XmipOperationWeb { }
            Mock Stop-XmipProcess { }

            [hashtable] $none = @{ web = 0; desktop = 0; document = '' }
            $part = Stop-XmipCheckLaunched -Launched $none

            $part.Reason | Should-Be 'it had started nothing'
            Should-NotInvoke Stop-XmipTest
            Should-NotInvoke Stop-XmipOperationWeb
            Should-NotInvoke Stop-XmipProcess
        }
    }

    It 'is what Stop-XmipTest runs before it ends a check run''s pwsh' {
        [hashtable] $given = @{
            Area    = (New-XmipCheckArea -Name 'stop')
            Cluster = $script:Cluster
        }

        InModuleScope Xmip -Parameters $given {
            param($Area, $Cluster)

            [hashtable] $sleeping = @{
                FilePath     =
                Join-Path -Path $PSHOME -ChildPath "pwsh$((Get-XmipSystemTestLayout).Suffix)"
                ArgumentList = @('-NoProfile', '-Command', 'Start-Sleep -Seconds 120')
                PassThru     = $true
            }

            $process = Start-XmipHiddenProcess -Launch $sleeping

            # Ended whatever fails below: a test never leaves a process behind.
            try {
                [hashtable] $began = @{
                    Record  = Join-Path -Path $Area -ChildPath 'check-7.toml'
                    Cluster = $Cluster
                    Check   = @('Web')
                    Since   = $process.StartTime
                    Log     = Join-Path -Path $Area -ChildPath 'check-7.log'
                    Id      = $process.Id
                    Started = $process.StartTime
                }
                $state = New-XmipReferenceCheckState @began
                $state['launched']['web'] = 41
                Write-XmipReferenceCheckRecord -Run $state

                $script:CheckArea = $Area
                Mock Get-XmipTestStatus { Get-XmipCheckRun -Path $script:CheckArea }
                Mock Stop-XmipCheckLaunched {
                    New-XmipCheckPart -Name 'Stop' -State 'OK' -Reason 'done'
                }
                Mock Write-Host { }
                Mock Write-XmipAudit { }

                Stop-XmipTest -Id $process.Id -Confirm:$false

                $process.WaitForExit(5000) | Should-BeTrue
                Should-Invoke Stop-XmipCheckLaunched -Times 1 -ParameterFilter {
                    $Launched['web'] -eq 41
                }
                Test-Path -LiteralPath $began.Record | Should-BeFalse
            }
            finally {
                if (-not $process.HasExited) {
                    $process.Kill($true)
                }
            }
        }
    }

    It 'stops what a run that died left, by -Id, where it would refuse any other ended run' {
        [hashtable] $given = @{
            Area    = (New-XmipCheckArea -Name 'died-stop')
            Cluster = $script:Cluster
        }

        InModuleScope Xmip -Parameters $given {
            param($Area, $Cluster)

            [hashtable] $began = @{
                Record  = Join-Path -Path $Area -ChildPath 'check-8.toml'
                Cluster = $Cluster
                Check   = @('Web')
                Since   = [datetime] '2026-11-10T09:59:00Z'
                Log     = Join-Path -Path $Area -ChildPath 'check-8.log'
                Id      = 2000000000
                Started = [datetime] '2026-11-10T10:00:00Z'
            }
            $dead = New-XmipReferenceCheckState @began
            $dead['launched']['web'] = 41
            Write-XmipReferenceCheckRecord -Run $dead

            $script:CheckArea = $Area
            Mock Get-XmipTestStatus { Get-XmipCheckRun -Path $script:CheckArea }
            Mock Stop-XmipCheckLaunched { New-XmipCheckPart -Name 'Stop' -State 'OK' -Reason 'ok' }
            Mock Stop-XmipDetachedRun {
                throw [System.InvalidOperationException]::new('its pwsh is gone')
            }
            Mock Write-Host { }
            Mock Write-XmipAudit { }

            # Stopped without a word of refusal: a throw here fails the test.
            Stop-XmipTest -Id 2000000000 -Confirm:$false -ErrorAction Stop

            Should-Invoke Stop-XmipCheckLaunched -Times 1 -ParameterFilter {
                $Launched['web'] -eq 41
            }
            Test-Path -LiteralPath $began.Record | Should-BeFalse
        }
    }

    It 'still refuses, in words, a roll named by -Id that ended on its own' {
        InModuleScope Xmip -Parameters @{ Cluster = $script:Cluster } {
            param($Cluster)

            # Listed running, and gone by the time it is stopped.
            [hashtable] $row = @{
                Suite    = 'Xmip.Test.System'
                Kind     = 'roll'
                State    = 'running'
                Id       = 2000000001
                Property = @{ Cluster = $Cluster; Stress = 'Normal' }
            }
            $script:Ended = New-XmipTestStatus @row
            Mock Get-XmipTestStatus { $script:Ended }
            Mock Get-XmipTestNode { }
            Mock Stop-XmipTestCluster { }
            Mock Stop-XmipProcess {
                throw [System.InvalidOperationException]::new('no process has that id')
            }
            Mock Write-XmipAudit { }

            { Stop-XmipTest -Id 2000000001 -Confirm:$false -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED: roll 2000000001 could not be stopped*'
        }
    }
}

Describe 'The desktop app reads its deployed gui.toml, never the source' {
    BeforeEach {
        [string] $area = New-XmipCheckArea -Name ([guid]::NewGuid().ToString('n'))
        [string] $source = Join-Path -Path $area -ChildPath 'gui.toml'
        Set-Content -LiteralPath $source -Value @(
            '# a comment the source keeps'
            '[Xmip]'
            'Surface = "local"'
            'ClusterConfiguration = "module/core/operation/gui/samples/cluster.xmip"'
            'Node = "edge-01"'
        )
        $script:Given = @{
            S = $source
            D = Join-Path -Path $area -ChildPath 'bin/gui.toml'
            N = Join-Path -Path $area -ChildPath "$script:Cluster-snapshot.xmip"
        }
        $null = New-Item -ItemType Directory -Path (Split-Path -Path $script:Given.D -Parent)
    }

    It 'names the clusters as the web host is told them, the tester directory over a roll' {
        # ADR-0028, amendment 2026-12-05: the Desktop over a roll shows Retry,
        # Dismiss, Replay and Pause (the amendment of 2026-11-11), so
        # over a roll it is told the directory the web host is told there.
        [string] $before = (Get-FileHash -LiteralPath $script:Given.S).Hash

        InModuleScope Xmip -Parameters $script:Given {
            param($S, $D, $N)

            [hashtable] $writing = @{
                Source   = $S
                Deployed = $D
                Local    = @('xmip-gathering')
                Snapshot = @($N)
                Roll     = $true
            }
            Set-XmipOperationDesktopDocument @writing
            $xmip = Get-TomlValue -Node (Read-XmipToml -Path $D) -Name 'Xmip'
            [object[]] $clusters = @(Get-TomlValue -Node $xmip -Name 'Clusters')

            $clusters.Count | Should-Be 2
            Get-TomlValue -Node $clusters[0] -Name 'Surface' | Should-Be 'local'
            Get-TomlValue -Node $clusters[0] -Name 'Local' | Should-Be 'xmip-gathering'
            Get-TomlValue -Node $clusters[1] -Name 'Surface' | Should-Be 'snapshot'
            Get-TomlValue -Node $clusters[1] -Name 'Snapshot' |
                Should-Be ([System.IO.Path]::GetFullPath($N))
            Get-XmipDesktopPartDirectory -Document $D | Should-Be 'tester'

            # No record names this roll's cluster file, so Configure opens
            # none of the source's sample and configures none of its nodes.
            Get-TomlValue -Node $xmip -Name 'ClusterConfiguration' | Should-BeNull
            Get-TomlValue -Node $xmip -Name 'Node' | Should-BeNull
        }

        (Get-FileHash -LiteralPath $script:Given.S).Hash | Should-Be $before
    }

    It 'configures the roll''s own cluster file and its operator''s node, slices off the tree' {
        # The owner, 2026-12-08: the Desktop over a roll of the Reference
        # Environment showed the sample cluster in Configure (ADR-0028,
        # amendment 2026-12-08). The node is the one the Reference
        # Environment declares [provision.operator] for, found by that table.
        InModuleScope Xmip -Parameters ($script:Given + @{ Cluster = $script:Cluster }) {
            param($S, $D, $N, $Cluster)

            [string] $declared = Get-XmipTestClusterPath
            [string] $operator = Get-XmipOperatorNode -File $declared
            [string] $other = (Read-XmipTestCluster -Path $declared).Nodes |
                Where-Object { $_ -cne $operator } | Select-Object -First 1
            [string] $file =
            Join-Path -Path (Split-Path -Path $S -Parent) -ChildPath "$Cluster.xmip"
            Set-Content -LiteralPath $file -Value @(
                '[service]', "short_name = `"$Cluster`"", ''
                "[nodes.$operator]", 'roles = "operational, monitoring"', ''
                "[nodes.$operator.provision.operator]", 'authority = "authority"', ''
                "[nodes.$other]", 'roles = "receiving"'
            )
            [hashtable] $writing = @{
                Source = $S; Deployed = $D; Snapshot = @($N); Roll = $true; Cluster = $file
            }
            Set-XmipOperationDesktopDocument @writing
            $xmip = Get-TomlValue -Node (Read-XmipToml -Path $D) -Name 'Xmip'

            Get-TomlValue -Node $xmip -Name 'ClusterConfiguration' |
                Should-Be ([System.IO.Path]::GetFullPath($file))
            Get-TomlValue -Node $xmip -Name 'Node' | Should-Be $operator
            [string] $slices = Get-TomlValue -Node $xmip -Name 'SliceDirectory'
            $slices | Should-Be ([System.IO.Path]::GetFullPath(
                    (Join-Path -Path (Get-XmipSystemTestLayout).Area -ChildPath "slice/$Cluster")))
            $slices | Should-BeLikeString "*$([System.IO.Path]::DirectorySeparatorChar).local-work*"

            # A roll without the operator's node configures none.
            Set-Content -LiteralPath $file -Value @(
                '[service]', "short_name = `"$Cluster`"", ''
                "[nodes.$other]", 'roles = "receiving"'
            )
            Set-XmipOperationDesktopDocument @writing
            $xmip = Get-TomlValue -Node (Read-XmipToml -Path $D) -Name 'Xmip'
            Get-TomlValue -Node $xmip -Name 'Node' | Should-BeNull
            Get-TomlValue -Node $xmip -Name 'ClusterConfiguration' |
                Should-Be ([System.IO.Path]::GetFullPath($file))
        }
    }

    It 'finds the roll''s cluster file by the record that publishes the snapshot' {
        InModuleScope Xmip -Parameters $script:Given {
            param($S, $N)

            [string] $area = Split-Path -Path $S -Parent
            [string] $file = Join-Path -Path $area -ChildPath 'rolled.xmip'
            Set-Content -LiteralPath (Join-Path -Path $area -ChildPath 'roll-4242.toml') -Value @(
                "snapshot = '$N'", "cluster_file = '$file'"
            )

            Get-XmipRollClusterFile -Snapshot @('elsewhere.xmip', $N) -Path $area |
                Should-Be $file
            Get-XmipRollClusterFile -Snapshot @('elsewhere.xmip') -Path $area | Should-Be ''
            Get-XmipRollClusterFile -Snapshot @() -Path $area | Should-Be ''
        }
    }

    It 'finds the roll''s monitoring node by the role it declares, at its local endpoint' {
        # ADR-0028, amendment 2026-12-09: the demo's Desktop and Web follow
        # the roll's monitoring node, since a snapshot is never acted on.
        InModuleScope Xmip -Parameters ($script:Given + @{ Cluster = $script:Cluster }) {
            param($S, $N, $Cluster)

            [string] $area = Join-Path -Path (Split-Path -Path $S -Parent) -ChildPath 'monitored'
            $null = New-Item -ItemType Directory -Path $area -Force
            # The test cluster's names, the monitoring role on the second.
            [string[]] $pair = @((Read-XmipTestCluster -Path (Get-XmipTestClusterPath)).Nodes |
                    Select-Object -First 2)
            [string] $file = Join-Path -Path $area -ChildPath "$Cluster.xmip"
            Set-Content -LiteralPath $file -Value @(
                '[service]', "short_name = `"$Cluster`"", ''
                "[nodes.$($pair[0])]", 'roles = "receiving"', ''
                "[nodes.$($pair[1])]", 'roles = "operational, monitoring"'
            )
            Set-Content -LiteralPath (Join-Path -Path $area -ChildPath 'roll-4243.toml') -Value @(
                "snapshot = '$N'", "cluster_file = '$file'"
            )

            [object[]] $nodes = @(Get-XmipRollNode -Path $area)
            @($nodes.Node | Sort-Object) | Should-BeCollection @($pair | Sort-Object)
            $second = $nodes | Where-Object -Property Node -CEQ -Value $pair[1]
            $second.Endpoint |
                Should-Be (Get-XmipSystemTestEndpoint -Cluster $Cluster -Node $pair[1])
            $second.Scope | Should-Be "xmip:///$Cluster/node/$($pair[1])"

            $monitoring = Get-XmipRollMonitoringNode -Snapshot $N -Path $area
            $monitoring.Node | Should-Be $pair[1]
            { Get-XmipRollMonitoringNode -Snapshot 'elsewhere.xmip' -Path $area } |
                Should-Throw -ExceptionMessage '*declares 0 nodes with the monitoring role*'
            Get-XmipRollClusterFile -Snapshot @() -Local @($monitoring.Endpoint) -Path $area |
                Should-Be $file
            Get-XmipRollClusterFile -Snapshot @() -Local @('xmip-elsewhere') -Path $area |
                Should-Be ''
        }
    }

    It 'takes a host over a roll''s node at its local endpoint for a roll''s' {
        InModuleScope Xmip -Parameters @{ Cluster = $script:Cluster; Node = $script:Pair[1] } {
            param($Cluster, $Node)

            Mock Get-XmipRollNode { [pscustomobject]@{ Endpoint = 'xmip-rolled-node' } }

            Test-XmipOperationRoll -Local @('xmip-rolled-node') | Should-BeTrue
            Test-XmipOperationRoll -Local @('xmip-elsewhere') | Should-BeFalse
            Test-XmipOperationRoll | Should-BeFalse
            Get-XmipSystemTestEndpoint -Cluster $Cluster -Node $Node |
                Should-Be "xmip-$Cluster-$Node"
        }
    }

    It 'names no directory over a snapshot that is no roll''s, and is the source''s over nothing' {
        InModuleScope Xmip -Parameters $script:Given {
            param($S, $D, $N)

            Set-XmipOperationDesktopDocument -Source $S -Deployed $D -Snapshot @($N)
            Get-XmipDesktopPartDirectory -Document $D | Should-Be ''

            Set-XmipOperationDesktopDocument -Source $S -Deployed $D
            $xmip = Get-TomlValue -Node (Read-XmipToml -Path $D) -Name 'Xmip'

            Get-TomlValue -Node $xmip -Name 'Clusters' | Should-BeNull
            Get-TomlValue -Node $xmip -Name 'Surface' | Should-Be 'local'
            Get-XmipDesktopPartDirectory -Document $D | Should-Be ''
        }
    }

    It 'refuses to write the source' {
        InModuleScope Xmip -Parameters $script:Given {
            # $S and $N are -Parameters, which Pester makes this block's variables.
            { Set-XmipOperationDesktopDocument -Source $S -Deployed $S -Snapshot @($N) -Roll } |
                Should-Throw -ExceptionMessage '*REFUSED*never the source*'
        }

        Get-Content -Raw -LiteralPath $script:Given.S | Should-NotMatchString 'tester'
    }

    It 'rewrites a document PSToml returned as an object as it rewrites a dictionary' {
        # Read-XmipToml's contract: one version of PSToml returns a
        # dictionary and the next a PSObject, so neither is indexed.
        InModuleScope Xmip -Parameters $script:Given {
            param($S, $D, $N)

            $script:Source = $S
            [scriptblock] $asObject = {
                [pscustomobject]@{
                    Xmip  = [pscustomobject]@{ Surface = 'local'; Node = 'edge-01' }
                    Other = [pscustomobject]@{ Kept = 'yes' }
                }
            }
            Mock Read-XmipToml -MockWith $asObject -ParameterFilter { $Path -eq $script:Source }

            Set-XmipOperationDesktopDocument -Source $S -Deployed $D -Snapshot @($N) -Roll

            # Read as text: the reader is the mock for the source alone.
            [string] $written = Get-Content -Raw -LiteralPath $D
            $written | Should-MatchString '(?m)^Directory = "tester"'
            $written | Should-MatchString '(?m)^Surface = "local"'
            $written | Should-NotMatchString '(?m)^Node = '
            $written | Should-MatchString '(?ms)^\[Other\]\s*Kept = "yes"'
        }
    }
}

Describe 'The desktop app is started as an operator starts it, and is said only to have stayed up' {
    BeforeEach {
        [string] $area = New-XmipCheckArea -Name ([guid]::NewGuid().ToString('n'))
        [string] $dll = Join-Path -Path $area -ChildPath 'Xmip.Operations.dll'
        [string] $exe = Join-Path -Path $area -ChildPath 'Xmip.Operations.exe'
        [string] $document = Join-Path -Path $area -ChildPath 'gui.toml'
        Set-Content -LiteralPath $dll -Value ''
        Set-Content -LiteralPath $exe -Value ''
        Set-Content -LiteralPath $document -Value "[Xmip]`nDirectory = `"tester`""
        $script:Given = @{
            Area = $area; Dll = $dll; Exe = $exe; Document = $document; Cluster = $script:Cluster
        }
    }

    It 'takes the program from the line dotnet says it is, whatever notice comes after it' {
        InModuleScope Xmip -Parameters $script:Given {
            param($Area, $Dll, $Exe)

            # Invoke-XmipTool keeps standard error in the same lines.
            $script:Said = @(
                "$Area\Xmip.Operations.csproj : warning MSB3277: conflicts in $Area\Some.dll"
                $Dll
                'Workload updates are available. Run dotnet workload list for more information.'
            )
            Mock Invoke-XmipTool { [pscustomobject]@{ Passed = $true; Said = $script:Said } }
            Mock Build-XmipRuntimeLibrary { '' }

            Build-XmipOperationDesktop -Project $Area -Root $Area | Should-Be $Exe
            Select-XmipBuiltTarget -Said @($script:Said[0], $script:Said[2]) | Should-Be ''

            # -getProperty without a target evaluates and builds nothing: a
            # fresh clone's check run had no app to start (2026-12-04).
            Should-Invoke Invoke-XmipTool -Times 1 -Exactly -ParameterFilter {
                $Argument -contains '-t:Build' -and $Argument -contains '-getProperty:TargetPath'
            }
        }
    }

    It 'starts it as an operator does, as the tester, and says what it declares it reads' {
        InModuleScope Xmip -Parameters $script:Given {
            param($Area, $Exe, $Document, $Cluster)

            $script:Opened = [pscustomobject]@{
                Id        = $PID
                Program   = $Exe
                Document  = $Document
                Source    = Join-Path -Path $Area -ChildPath 'source.toml'
                Directory = 'tester'
                StartTime = (Get-Process -Id $PID).StartTime
                Process   = Get-Process -Id $PID
            }
            [string] $node = (Read-XmipTestCluster -Path (Get-XmipTestClusterPath)).Nodes |
                Select-Object -First 1
            $script:Monitoring = [pscustomobject]@{
                Node     = $node
                Endpoint = Get-XmipSystemTestEndpoint -Cluster $Cluster -Node $node
                Scope    = "xmip:///$Cluster/node/$node"
            }
            Mock Get-XmipRollMonitoringNode { $script:Monitoring }
            $script:Reads = $script:Monitoring.Endpoint
            Mock Start-XmipOperationWeb { $script:Opened }
            Mock Test-XmipRollAct { 'a resume came back Taken: it was not paused' }
            Mock Write-XmipReferenceCheckRecord { }
            Mock Get-XmipProcess {
                [pscustomobject]@{ Id = $PID; Location = $script:Reads }
            }

            [timespan] $before = $script:XmipDesktopPartUp
            $script:XmipDesktopPartUp = [timespan]::FromMilliseconds(600)

            try {
                [hashtable] $began = @{
                    Record = 'r'; Cluster = $Cluster; Check = 'Desktop'; Since = Get-Date
                    Log = 'l'; Id = 1; Started = Get-Date
                }
                $run = New-XmipReferenceCheckState @began
                $run['snapshot'] = "$Cluster-snapshot.xmip"
                [string] $said = Test-XmipDesktopPart -Run $run
                $script:Reads = 'elsewhere.xmip'
                { Test-XmipDesktopPart -Run $run } | Should-Throw -ExceptionMessage (
                    "*declares it reads 'elsewhere.xmip', not the roll's monitoring node*")
            }
            finally {
                $script:XmipDesktopPartUp = $before
            }

            $said |
                Should-BeLikeString '*Start-XmipOperationWeb -Desktop*tester directory*every role*'
            $said |
                Should-BeLikeString '*stayed up for*declares it reads that node; a resume*Taken*'
            Should-Invoke Start-XmipOperationWeb -ParameterFilter {
                $Desktop -and $PassThru -and "$Local" -eq $script:Monitoring.Endpoint -and
                -not $Snapshot
            }
            Should-Invoke Test-XmipRollAct -Times 1 -Exactly
            $run['launched']['desktop'] | Should-Be $PID
            $run['launched']['desktop_program'] | Should-Be $Exe
            $run['launched']['desktop_started'] | Should-NotBeEmptyString
            $run['launched']['document'] | Should-Be $Document
            $run['launched']['source'] | Should-Be (Join-Path -Path $Area -ChildPath 'source.toml')
        }
    }

    It 'refuses an app whose document names no tester directory: it would open as an Observer' {
        Set-Content -LiteralPath $script:Given.Document -Value "[Xmip]`nSurface = `"snapshot`""

        InModuleScope Xmip -Parameters $script:Given {
            param($Area, $Exe, $Document, $Cluster)

            $script:Opened = [pscustomobject]@{
                Id        = $PID
                Program   = $Exe
                Document  = $Document
                Source    = Join-Path -Path $Area -ChildPath 'source.toml'
                Directory = ''
                StartTime = (Get-Process -Id $PID).StartTime
                Process   = Get-Process -Id $PID
            }
            Mock Start-XmipOperationWeb { $script:Opened }
            Mock Write-XmipReferenceCheckRecord { }
            Mock Get-XmipRollMonitoringNode { [pscustomobject]@{ Endpoint = 'xmip-rolled-node' } }
            Mock Test-XmipRollAct { throw [System.InvalidOperationException]::new('not asked') }
            Mock Wait-XmipDesktopPartUp { throw [System.InvalidOperationException]::new('waited') }

            [hashtable] $began = @{
                Record = 'r'; Cluster = $Cluster; Check = 'Desktop'; Since = Get-Date
                Log = 'l'; Id = 1; Started = Get-Date
            }
            $run = New-XmipReferenceCheckState @began
            $run['snapshot'] = "$Cluster-snapshot.xmip"

            { Test-XmipDesktopPart -Run $run } |
                Should-Throw -ExceptionMessage '*names no tester directory*as an Observer*'

            # Said before the minute is waited, and still the run's to stop.
            Should-NotInvoke Wait-XmipDesktopPartUp
            $run['launched']['desktop'] | Should-Be $PID
        }
    }

    It 'leaves the app out of what the run stops once it ends by itself' {
        InModuleScope Xmip -Parameters $script:Given {
            param($Area, $Exe, $Document, $Cluster)

            [hashtable] $ending = @{
                FilePath     = (Get-Process -Id $PID).Path
                ArgumentList = @('-NoProfile', '-Command', 'exit 3')
                PassThru     = $true
            }
            $ended = Start-XmipHiddenProcess -Launch $ending
            $ended.WaitForExit()

            # An ended process says no start time off Windows; the start's
            # object holds the one it read while it ran.
            $script:Opened = [pscustomobject]@{
                Id        = $ended.Id
                Program   = $Exe
                Document  = $Document
                Source    = Join-Path -Path $Area -ChildPath 'source.toml'
                Directory = 'tester'
                StartTime = Get-Date
                Process   = $ended
            }
            Mock Start-XmipOperationWeb { $script:Opened }
            Mock Write-XmipReferenceCheckRecord { }
            Mock Get-XmipRollMonitoringNode { [pscustomobject]@{ Endpoint = 'xmip-rolled-node' } }
            Mock Test-XmipRollAct { throw [System.InvalidOperationException]::new('not asked') }

            [hashtable] $began = @{
                Record = 'r'; Cluster = $Cluster; Check = 'Desktop'; Since = Get-Date
                Log = 'l'; Id = 1; Started = Get-Date
            }
            $run = New-XmipReferenceCheckState @began
            $run['snapshot'] = "$Cluster-snapshot.xmip"

            { Test-XmipDesktopPart -Run $run } |
                Should-Throw -ExceptionMessage '*it ended * s after it started, exit code 3*'
            $run['launched']['desktop'] | Should-Be 0
        }
    }
}

Describe 'The language server is asked as an editor asks' {
    It 'frames a message by its UTF-8 length and reads it back' {
        InModuleScope Xmip {
            $stream = [System.IO.MemoryStream]::new()
            [hashtable] $message = @{ jsonrpc = '2.0'; id = 1; method = 'initialize'; note = 'é' }

            Write-XmipLspFrame -Stream $stream -Message $message
            $stream.Position = 0
            [string] $head = [System.Text.Encoding]::ASCII.GetString($stream.ToArray(), 0, 20)
            [string] $body = Read-XmipLspFrame -Stream $stream -Wait ([timespan]::FromSeconds(1))

            $head | Should-BeLikeString 'Content-Length: *'
            ($body | ConvertFrom-Json).note | Should-Be 'é'
            [int] $said = [int] ($head -replace '\D', '')
            $said | Should-Be ([System.Text.Encoding]::UTF8.GetByteCount($body))
        }
    }

    It 'passes over what a server says before it answers the request' {
        InModuleScope Xmip {
            $stream = [System.IO.MemoryStream]::new()
            [hashtable] $logged = @{
                jsonrpc = '2.0'; method = 'window/logMessage'; params = @{ message = 'up' }
            }
            [hashtable] $asks = @{ jsonrpc = '2.0'; id = 1; method = 'client/registerCapability' }
            [hashtable] $answer = @{ jsonrpc = '2.0'; id = 1; result = @{ capabilities = @{} } }

            foreach ($message in $logged, $asks, $answer) {
                Write-XmipLspFrame -Stream $stream -Message $message
            }

            $stream.Position = 0
            $read = Read-XmipLspAnswer -Stream $stream -Id 1 -Wait ([timespan]::FromSeconds(1))

            $read.ContainsKey('result') | Should-BeTrue
            $read.ContainsKey('method') | Should-BeFalse
        }
    }

    It 'says a server that closed its output, or did not answer, did not answer' {
        InModuleScope Xmip {
            [byte[]] $cut = [System.Text.Encoding]::ASCII.GetBytes("Content-Length: 40`r`n`r`n{")
            $ended = [System.IO.MemoryStream]::new($cut)
            { Read-XmipLspFrame -Stream $ended -Wait ([timespan]::FromSeconds(1)) } |
                Should-Throw -ExceptionMessage '*closed its output*'

            $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
            $listener.Start()
            $client = [System.Net.Sockets.TcpClient]::new()

            try {
                $client.Connect([System.Net.IPAddress]::Loopback, $listener.LocalEndpoint.Port)
                $quiet = $listener.AcceptTcpClient()
                [timespan] $brief = [timespan]::FromMilliseconds(200)

                { Read-XmipLspFrame -Stream $client.GetStream() -Wait $brief } |
                    Should-Throw -ExceptionMessage '*did not answer within*'
                $quiet.Dispose()
            }
            finally {
                $client.Dispose()
                $listener.Stop()
            }
        }
    }

    It 'finds the server where cargo says it wrote it' {
        InModuleScope Xmip {
            [string[]] $said = @(
                '{"reason":"compiler-artifact","target":{"name":"xmip_core"},"executable":null}'
                '   Compiling xmip-core-gui-vscode v0.1.0'
                '{"reason":"compiler-artifact","target":{"name":"xmip-lsp"},' +
                '"executable":"D:/t/debug/xmip-lsp.exe"}'
                '{"reason":"build-finished","success":true}'
            )

            Get-XmipCargoExecutable -Said $said -Name 'xmip-lsp' |
                Should-Be 'D:/t/debug/xmip-lsp.exe'
            Get-XmipCargoExecutable -Said $said[0..1] -Name 'xmip-lsp' | Should-Be ''
            [string[]] $reordered = @(
                '{"target":{"name":"xmip-lsp"},"executable":"D:/t/debug/xmip-lsp.exe",' +
                '"reason":"compiler-artifact"}'
            )
            Get-XmipCargoExecutable -Said $reordered -Name 'xmip-lsp' |
                Should-Be 'D:/t/debug/xmip-lsp.exe'
        }
    }

    It 'builds the checked server apart from the server an editor may hold open' {
        InModuleScope Xmip -Parameters @{ Area = [string] $TestDrive } {
            param([string] $Area)
            $script:ServerTarget = Join-Path -Path $Area -ChildPath 'target'
            $script:ServerFile = Join-Path -Path $Area -ChildPath 'xmip-lsp'
            [IO.File]::WriteAllText($script:ServerFile, '')
            Mock Get-XmipSystemTestLayout {
                [pscustomobject]@{ Extension = $Area; Target = $script:ServerTarget }
            }
            Mock Invoke-XmipCargoBuild {
                [hashtable] $artifact = @{
                    reason     = 'compiler-artifact'
                    target     = @{ name = 'xmip-lsp' }
                    executable = $script:ServerFile
                }
                [pscustomobject]@{
                    Passed = $true
                    Said   = @($artifact | ConvertTo-Json -Depth 3 -Compress)
                }
            }

            Build-XmipLanguageServer | Should-Be $script:ServerFile
            Should-Invoke Invoke-XmipCargoBuild -Times 1 -Exactly -ParameterFilter {
                $Directory -eq $Area -and $Argument[0] -eq '--target-dir' -and
                $Argument[1] -eq $script:ServerTarget
            }
        }
    }

    It 'says the server loaded the runtime library it was told, and what that runtime said' {
        # ADR-0028, amendment 2026-12-05: the server loads the library
        # --runtime names when a document first needs it, so the check asks
        # it to validate the Reference Environment it opens.
        InModuleScope Xmip -Parameters @{ Area = $TestDrive; Reference = $script:Reference } {
            param($Area, $Reference)

            [string] $library = Join-Path -Path $Area -ChildPath 'xmip_core_operate.dll'
            [string] $file = [System.IO.Path]::GetFileName($Reference)
            [scriptblock] $heard = {
                param([hashtable] $Answer)

                $stream = [System.IO.MemoryStream]::new()
                [hashtable] $logged = @{
                    jsonrpc = '2.0'; method = 'window/logMessage'; params = @{ message = 'up' }
                }
                Write-XmipLspFrame -Stream $stream -Message $logged
                Write-XmipLspFrame -Stream $stream -Message $Answer
                $stream.Position = 0

                return $stream
            }
            [hashtable] $asking = @{
                Told     = [System.IO.MemoryStream]::new()
                Runtime  = $library
                Document = $Reference
                Wait     = [timespan]::FromSeconds(1)
            }
            [hashtable] $result = @{ status = 0; valid = $true; report = ''; runtime = $library }
            [hashtable] $answer = @{ jsonrpc = '2.0'; id = 2; result = $result }

            Test-XmipLanguageServerRuntime @asking -Heard (& $heard $answer) |
                Should-BeLikeString "loaded $library and validated $file with it in * ms: valid"

            $result.valid = $false
            $result.report = "line 3: one`nline 9: two`n"
            Test-XmipLanguageServerRuntime @asking -Heard (& $heard $answer) |
                Should-BeLikeString '*: 2 problem(s), the first: line 3: one'

            $result.runtime = Join-Path -Path $Area -ChildPath 'other.dll'
            [string] $other = "*with the runtime library '*other.dll', not $library"
            { Test-XmipLanguageServerRuntime @asking -Heard (& $heard $answer) } |
                Should-Throw -ExceptionMessage $other

            [hashtable] $refused = @{
                jsonrpc = '2.0'; id = 2
                error = @{ code = -32001; message = "no runtime library at $library" }
            }
            { Test-XmipLanguageServerRuntime @asking -Heard (& $heard $refused) } |
                Should-Throw -ExceptionMessage (
                    "*did not load the runtime library $library to validate $($file): no runtime*")
        }
    }

    It 'builds the runtime library from this tree and hands the server that library' {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param($Area)

            $script:Vsix = Join-Path -Path $Area -ChildPath 'xmip.vsix'
            $script:Library = Join-Path -Path $Area -ChildPath 'xmip_core_operate.dll'
            Set-Content -LiteralPath $script:Vsix -Value ''
            Set-Content -LiteralPath $script:Library -Value ''
            $script:CheckLayout = Get-XmipSystemTestLayout
            Mock Build-XmipService {
                [pscustomobject]@{ Extension = 'VsCode'; Path = $script:Vsix }
            }
            Mock Build-XmipLanguageServer { 'xmip-lsp' }
            Mock Build-XmipRuntimeLibrary { $script:Library }
            Mock Test-XmipLanguageServer { "answered initialize in 1 ms, loaded $Runtime" }

            [string] $said = Test-XmipExtensionPart

            $said | Should-Be (
                "the VSIX is $script:Vsix; xmip-lsp, xmip-lsp, answered initialize in 1 ms, " +
                "loaded $script:Library")
            Should-Invoke Build-XmipRuntimeLibrary -Times 1 -Exactly -ParameterFilter {
                $Fresh -and $Root -eq $script:CheckLayout.Root
            }
            Should-Invoke Test-XmipLanguageServer -Times 1 -Exactly -ParameterFilter {
                $Runtime -eq $script:Library -and $Document -eq $script:CheckLayout.Configuration
            }
        }
    }
}

Describe 'The web host is asked over https under the System Tests'' authority' {
    BeforeAll {
        <#
            .SYNOPSIS
            A certificate with its private key: an authority's, a leaf for
            127.0.0.1 under -Issuer, or a leaf signed by its own key.
        #>
        function New-XmipCheckCertificate {
            [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
                'PSUseShouldProcessForStateChangingFunctions', '',
                Justification = 'Makes a certificate in memory and changes no state')]
            param([string] $Name, $Issuer, [switch] $Authority)

            [string] $x509 = 'System.Security.Cryptography.X509Certificates'
            $key = [System.Security.Cryptography.ECDsa]::Create(
                [System.Security.Cryptography.ECCurve+NamedCurves]::nistP256)
            $request = ("$x509.CertificateRequest" -as [type])::new(
                "CN=$Name", $key, [System.Security.Cryptography.HashAlgorithmName]::SHA256)

            if ($Authority) {
                [type] $constraints = "$x509.X509BasicConstraintsExtension" -as [type]
                $request.CertificateExtensions.Add($constraints::new($true, $false, 0, $true))
            }
            else {
                $names = ("$x509.SubjectAlternativeNameBuilder" -as [type])::new()
                $names.AddIpAddress([System.Net.IPAddress]::Loopback)
                $request.CertificateExtensions.Add($names.Build())
            }

            [datetimeoffset] $from = [datetimeoffset]::UtcNow.AddDays(-1)
            [datetimeoffset] $to = [datetimeoffset]::UtcNow.AddDays(1 + [int] [bool] $Authority)
            $made = if ($null -eq $Issuer) {
                $request.CreateSelfSigned($from, $to)
            }
            else {
                [byte[]] $serial = [guid]::NewGuid().ToByteArray()
                $serial[0] = $serial[0] -band 0x7f
                $public = $request.Create($Issuer, $from, $to, $serial)

                # An extension method, called as the static it is.
                ("$x509.ECDsaCertificateExtensions" -as [type])::CopyWithPrivateKey($public, $key)
            }

            # SChannel serves a key it can find, one loaded from PKCS #12.
            [byte[]] $pfx = $made.Export(("$x509.X509ContentType" -as [type])::Pkcs12)

            return ("$x509.X509CertificateLoader" -as [type])::LoadPkcs12($pfx, $null)
        }

        <#
            .SYNOPSIS
            A one-request https host on loopback serving -Certificate: what a
            browser meets at the web host, answering 204 to one request.
        #>
        function Start-XmipCheckTlsHost {
            [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
                'PSUseShouldProcessForStateChangingFunctions', '',
                Justification = 'A fixture host on loopback for one request; -WhatIf has no use')]
            param($Certificate)

            $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
            $listener.Start()
            # The job gets its values by -ArgumentList into its param() block.
            # Splatted: Invoke-Formatter 1.24.0 flips the case of a -ScriptBlock
            # written here on every pass, so no spelling of it stays formatted.
            [scriptblock] $serve = {
                param($Listener, $Certificate)

                $client = $Listener.AcceptTcpClient()

                try {
                    $tls = [System.Net.Security.SslStream]::new($client.GetStream(), $false)
                    $tls.AuthenticateAsServer($Certificate, $false, $false)
                    $reader = [System.IO.StreamReader]::new($tls, [System.Text.Encoding]::ASCII)

                    while (-not [string]::IsNullOrEmpty($reader.ReadLine())) { }

                    [byte[]] $answer = [System.Text.Encoding]::ASCII.GetBytes(
                        "HTTP/1.1 204 No Content`r`nContent-Length: 0`r`nConnection: close`r`n`r`n")
                    $tls.Write($answer, 0, $answer.Length)
                    $tls.Flush()
                }
                catch {
                    $_.Exception.Message
                }
                finally {
                    $client.Dispose()
                }
            }
            [hashtable] $thread = @{ ArgumentList = $listener, $Certificate; ScriptBlock = $serve }
            $job = Start-ThreadJob @thread

            return [pscustomobject]@{
                Listener = $listener
                Job      = $job
                Url      = "https://127.0.0.1:$($listener.LocalEndpoint.Port)"
            }
        }

        <#
            .SYNOPSIS
            Ends a host from Start-XmipCheckTlsHost, whatever it got to.
        #>
        function Stop-XmipCheckTlsHost {
            [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
                'PSUseShouldProcessForStateChangingFunctions', '',
                Justification = 'Ends the fixture host this test started; -WhatIf has no use here')]
            param($TlsHost)

            $TlsHost.Listener.Stop()
            $null = $TlsHost.Job | Wait-Job -Timeout 10
            $TlsHost.Job | Remove-Job -Force
        }

        $script:Authority = New-XmipCheckCertificate -Name 'anchor' -Authority
        $script:AnchorFile =
        Join-Path -Path (New-XmipCheckArea -Name 'tls') -ChildPath 'authority.pem'
        Set-Content -LiteralPath $script:AnchorFile -Value $script:Authority.ExportCertificatePem()
    }

    It 'says the host answered where its certificate reaches the anchor' {
        $leaf = New-XmipCheckCertificate -Name '127.0.0.1' -Issuer $script:Authority
        $tlsHost = Start-XmipCheckTlsHost -Certificate $leaf

        try {
            InModuleScope Xmip -Parameters @{ Url = $tlsHost.Url; Anchor = $script:AnchorFile } {
                param($Url, $Anchor)

                [string] $said = Test-XmipWebPartHttps -Url $Url -TrustAnchor $Anchor -Wait (
                    [timespan]::FromSeconds(10))
                $said | Should-BeLikeString 'answered HTTP 204 after * s'
            }
        }
        finally {
            Stop-XmipCheckTlsHost -TlsHost $tlsHost
        }
    }

    It 'says a certificate under another key does not reach the anchor' {
        $other = New-XmipCheckCertificate -Name '127.0.0.1'
        $tlsHost = Start-XmipCheckTlsHost -Certificate $other

        try {
            InModuleScope Xmip -Parameters @{ Url = $tlsHost.Url; Anchor = $script:AnchorFile } {
                param($Url, $Anchor)

                [hashtable] $asked = @{
                    Url = $Url; TrustAnchor = $Anchor; Wait = [timespan]::FromSeconds(10)
                }
                [string] $refused = "$Url presented a certificate that does not reach*"
                { Test-XmipWebPartHttps @asked } | Should-Throw -ExceptionMessage $refused
            }
        }
        finally {
            Stop-XmipCheckTlsHost -TlsHost $tlsHost
        }
    }

    It 'says nothing answered, within its wait, where nothing listens' {
        [string] $anchor =
        Join-Path -Path (New-XmipCheckArea -Name 'anchor') -ChildPath 'authority.pem'
        $key = [System.Security.Cryptography.ECDsa]::Create()
        $request = [System.Security.Cryptography.X509Certificates.CertificateRequest]::new(
            'CN=anchor', $key, [System.Security.Cryptography.HashAlgorithmName]::SHA256)
        $made = $request.CreateSelfSigned([datetimeoffset]::Now.AddDays(-1), [datetimeoffset]::Now)
        Set-Content -LiteralPath $anchor -Value $made.ExportCertificatePem()

        $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
        $listener.Start()
        [int] $port = $listener.LocalEndpoint.Port
        $listener.Stop()

        InModuleScope Xmip -Parameters @{ Anchor = $anchor; Port = $port } {
            param($Anchor, $Port)

            [hashtable] $asked = @{
                Url         = "https://127.0.0.1:$Port"
                TrustAnchor = $Anchor
                Wait        = [timespan]::FromSeconds(1)
            }

            { Test-XmipWebPartHttps @asked } |
                Should-Throw -ExceptionMessage "*nothing answered https at https://127.0.0.1:$Port*"
        }
    }

    It 'takes the anchor the host was given only where it is the System Tests'' authority' {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param($Area)

            [string] $authority = (Get-XmipSystemTestLayout).Authority
            $script:Line =
            "xmip-gui-web --Xmip:TrustAnchor=$(Join-Path -Path $authority -ChildPath 'a.pem')"
            Mock Get-Process { [pscustomobject]@{ CommandLine = $script:Line } }

            Get-XmipWebPartAnchor -Id 5 | Should-Be (Join-Path -Path $authority -ChildPath 'a.pem')

            [string] $elsewhere = Join-Path -Path $Area -ChildPath 'ca.pem'
            $script:Line = "xmip-gui-web --Xmip:TrustAnchor=$elsewhere"
            { Get-XmipWebPartAnchor -Id 5 } |
                Should-Throw -ExceptionMessage "*not the System Tests' authority*"

            # A folder beside it whose name begins with the authority's.
            [string] $beside = [System.IO.Path]::TrimEndingDirectorySeparator($authority) + '-old'
            $script:Line =
            "xmip-gui-web --Xmip:TrustAnchor=$(Join-Path -Path $beside -ChildPath 'ca.pem')"
            { Get-XmipWebPartAnchor -Id 5 } |
                Should-Throw -ExceptionMessage "*not the System Tests' authority*"
        }
    }
}
