#requires -PSEdition Core

<#
    A roll builds detached. The owner, 2026-10-13, of Start-XmipTest holding his
    console during the first build: the build runs detached too — Start-XmipTest
    returns at once, Get-XmipTestStatus says building, with progress, until the
    nodes start, a build that fails is the run's state with its reason, and
    Stop-XmipTest stops a build. These check it over fixtures and one sleeping
    pwsh standing in for a build; nothing here runs cargo or a roll. The names
    are the test cluster's (ADR-0056, amendment 2026-10-03).
#>

BeforeAll {
    [string] $script:AuditBefore = $env:XMIP_AUDIT_DIRECTORY
    $env:XMIP_AUDIT_DIRECTORY = Join-Path -Path $TestDrive -ChildPath 'audit'

    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
    # Keep these automated runs independent of the caller's working directory.
    Mock -ModuleName Xmip Select-XmipEnvironmentFile -ParameterFilter {
        $Option -eq '-ClusterFile' -and (-not $Path -or $Path -eq '.')
    } -MockWith { & (Get-Module Xmip) { (Get-XmipSystemTestLayout).Configuration } }

    $script:Cluster = Get-XmipTestCluster
    [string] $first = $script:Cluster.Nodes[0]
    [hashtable] $script:Named = @{ Cluster = $script:Cluster.Name; Node = $first }

    <#
        .SYNOPSIS
        A fresh roll area under this run's drive.

        .PARAMETER Name
        The area's folder under the test drive.
    #>
    function New-XmipBuildArea {
        [CmdletBinding()]
        [OutputType([string])]
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'Test fixture: writes only into the test drive')]
        param(
            [Parameter(Mandatory)]
            [string] $Name
        )

        [string] $area = Join-Path -Path $TestDrive -ChildPath $Name
        $null = New-Item -ItemType Directory -Path $area -Force

        return $area
    }
}

AfterAll {
    $env:XMIP_AUDIT_DIRECTORY = $script:AuditBefore
}

Describe 'Start-XmipTest returns before the build' {
    It 'hands the build to a detached pwsh and never builds in the console' {
        [hashtable] $given = $script:Named + @{ Area = (New-XmipBuildArea -Name 'start') }

        InModuleScope Xmip -Parameters $given {
            param($Node, $Area)

            Mock -CommandName Start-XmipSystemTestBuild -MockWith { 4242 }
            Mock -CommandName Invoke-XmipSystemTestBuild -MockWith {
                throw [System.InvalidOperationException]::new('the console built')
            }
            Mock -CommandName Get-XmipSystemTestPublication -MockWith {
                throw [System.InvalidOperationException]::new('no binary in this test')
            }
            Mock -CommandName Get-XmipTestStatus
            Mock -CommandName Get-XmipClusterRollingHere
            Mock -CommandName Write-Host

            # The cluster is the one the Reference Environment names, never
            # typed (ADR-0028, amendment 2026-11-28).
            [hashtable] $door = @{
                Suite    = 'Xmip.ReferenceEnvironment'
                Nodes    = @($Node)
                NodeRole = @{ $Node = 'receiving,work-processing,sending' }
                Rounds   = 1
                Path     = $Area
            }
            Start-XmipTest @door

            Should-Invoke -CommandName Invoke-XmipSystemTestBuild -Times 0 -Exactly
            Should-Invoke -CommandName Start-XmipSystemTestBuild -Times 1 -ParameterFilter {
                $Start.Cluster -eq $Cluster -and $Start.Rounds -eq 1 -and
                $Start.Path -eq $Area -and $Start.Snapshot -eq ''
            }
            Should-Invoke -CommandName Write-Host -ParameterFilter {
                "$Object" -like '*pid 4242, detached*'
            }
        }
    }

    It 'refuses a cluster that is still building, before anything starts' {
        [hashtable] $given = $script:Named + @{ Area = (New-XmipBuildArea -Name 'twice') }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Node, $Area)

            $script:Building = [pscustomobject]@{
                Id      = 99
                Kind    = 'build'
                State   = 'building'
                Cluster = $Cluster
            }
            Mock -CommandName Get-XmipSystemTestBuild -MockWith { $script:Building }
            Mock -CommandName Get-XmipClusterRollingHere
            Mock -CommandName Start-XmipSystemTestBuild -MockWith { 1 }

            [hashtable] $door = @{
                Nodes    = @($Node)
                NodeRole = @{ $Node = 'receiving,work-processing,sending' }
                Path     = $Area
            }

            [string] $refused = '*REFUSED*rolls or builds on this computer as pid 99*'
            { Start-XmipTest @door -ErrorAction Stop } | Should-Throw -ExceptionMessage $refused
            Should-Invoke -CommandName Start-XmipSystemTestBuild -Times 0 -Exactly
        }
    }

    It 'builds only in the detached half, which the console starts encoded' {
        [string] $module = Join-Path -Path $script:Root -ChildPath 'Xmip'
        [string] $console = [System.IO.File]::ReadAllText(
            (Join-Path -Path $module -ChildPath 'Start-XmipSystemTestRoll.ps1'))
        [string] $detached = [System.IO.File]::ReadAllText(
            (Join-Path -Path $module -ChildPath 'Start-XmipSystemTestBuild.ps1'))
        [string] $shell = [System.IO.File]::ReadAllText(
            (Join-Path -Path $module -ChildPath 'Start-XmipDetachedShell.ps1'))

        $console | Should-NotMatchString 'Invoke-XmipSystemTestBuild'
        $detached | Should-MatchString 'Invoke-XmipSystemTestBuild -Binary roll'
        $detached | Should-MatchString 'Start-XmipDetachedShell -Script'
        $shell | Should-MatchString '-EncodedCommand'
    }
}

Describe 'A build says how it stands' {
    It 'counts the crates cargo compiled, and says when it starts the roll' {
        [string] $area = New-XmipBuildArea -Name 'progress'
        [string] $log = Join-Path -Path $area -ChildPath 'build-1.log'

        InModuleScope Xmip -Parameters @{ Log = $log } {
            param($Log)

            Get-XmipSystemTestBuildProgress -Log $Log | Should-Be 'building'

            Set-Content -LiteralPath $Log -Value @(
                '   Compiling first-crate v0.1.0 (path)'
                '   Compiling second-crate v0.1.0'
            )
            Get-XmipSystemTestBuildProgress -Log $Log |
                Should-Be 'building: 2 crates compiled, last second-crate'

            Add-Content -LiteralPath $Log -Value '    Finished `dev` profile in 9.0s'
            Get-XmipSystemTestBuildProgress -Log $Log |
                Should-Be 'built 2 crates; starting the roll'
        }
    }

    It 'writes FAILED with cargo''s reason, and leaves nothing handed over' {
        [hashtable] $given = $script:Named + @{ Area = (New-XmipBuildArea -Name 'failed') }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Node, $Area)

            [hashtable] $start = @{
                Suite      = 'Xmip.ReferenceEnvironment'
                Cluster    = $Cluster
                Stress     = 'Normal'
                Test       = @()
                Rounds     = 1
                Nodes      = @($Node)
                Capability = @{}
                Snapshot   = ''
                Path       = $Area
                Log        = Join-Path -Path $Area -ChildPath 'build-1.log'
            }
            [string] $handed = Join-Path -Path $Area -ChildPath 'build-1.clixml'
            [string] $record = Join-Path -Path $Area -ChildPath 'build-1.toml'
            Export-Clixml -LiteralPath $handed -InputObject $start -Depth 5

            Mock -CommandName Invoke-XmipSystemTestBuild -MockWith {
                throw [System.InvalidOperationException]::new(
                    'cargo build --bin roll exited 101 in here: error: could not compile')
            }
            Mock -CommandName Start-XmipSystemTestRollProcess -MockWith { 7 }

            Complete-XmipSystemTestBuild -Record $record -Handed $handed

            Test-Path -LiteralPath $handed | Should-BeFalse
            Should-Invoke -CommandName Start-XmipSystemTestRollProcess -Times 0 -Exactly

            $build = Get-XmipSystemTestBuild -Path $Area
            $build.Kind | Should-Be 'build'
            $build.State | Should-Be 'FAILED'
            $build.Cluster | Should-Be $Cluster
            $build.Fault | Should-BeLikeString '*error: could not compile*'
            $build.Tally | Should-Be $build.Fault
        }
    }

    It 'leaves the record to the roll once the roll is spawned' {
        [hashtable] $given = $script:Named + @{ Area = (New-XmipBuildArea -Name 'built') }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Node, $Area)

            [hashtable] $start = @{ Cluster = $Cluster; Nodes = @($Node); Path = $Area }
            [string] $handed = Join-Path -Path $Area -ChildPath 'build-2.clixml'
            [string] $record = Join-Path -Path $Area -ChildPath 'build-2.toml'
            Export-Clixml -LiteralPath $handed -InputObject $start -Depth 5
            Set-Content -LiteralPath $record -Value 'pid = 1'

            Mock -CommandName Invoke-XmipSystemTestBuild -MockWith { 'roll' }
            Mock -CommandName Invoke-XmipSystemTestService -MockWith { 'service' }
            Mock -CommandName Start-XmipSystemTestRollProcess -MockWith { 7 }

            Complete-XmipSystemTestBuild -Record $record -Handed $handed

            Should-Invoke -CommandName Start-XmipSystemTestRollProcess -Times 1 -ParameterFilter {
                $Start.Cluster -eq $Cluster
            }
            Test-Path -LiteralPath $record | Should-BeFalse
        }
    }

    It 'says a build whose pwsh died FAILED, and a new start of its cluster clears it' {
        [hashtable] $given = $script:Named + @{ Area = (New-XmipBuildArea -Name 'died') }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Area)

            [datetime] $started = '2026-10-13T10:00:00Z'
            foreach ($pair in @(@('3', $Cluster), @('4', "${Cluster}2"))) {
                [hashtable] $start = @{ Cluster = $pair[1]; Log = "$Area/build-$($pair[0]).log" }
                $written =
                New-XmipSystemTestBuildRecord -Start $start -Id 2000000000 -Started $started
                [string] $path = Join-Path -Path $Area -ChildPath "build-$($pair[0]).toml"
                Write-XmipToml -Path $path -Value $written
            }

            [object[]] $builds = @(Get-XmipSystemTestBuild -Path $Area)
            $builds.Count | Should-Be 2
            foreach ($build in $builds) {
                $build.State | Should-Be 'FAILED'
            }
            $builds[0].Fault | Should-BeLikeString '*ended without starting its roll*'

            Remove-XmipSystemTestBuildEnded -Path $Area -Cluster $Cluster -Confirm:$false
            @(Get-XmipSystemTestBuild -Path $Area | ForEach-Object -MemberName Cluster) |
                Should-BeCollection @("${Cluster}2")
        }
    }
}

Describe 'Stop-XmipTest stops a build' {
    It 'ends a building pwsh and what it started, and takes its record' {
        [hashtable] $given = $script:Named + @{ Area = (New-XmipBuildArea -Name 'stop') }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Area)

            [string] $pwsh =
            Join-Path -Path $PSHOME -ChildPath "pwsh$((Get-XmipSystemTestLayout).Suffix)"
            [hashtable] $sleeping = @{
                FilePath     = $pwsh
                ArgumentList = @('-NoProfile', '-Command', 'Start-Sleep -Seconds 120')
                PassThru     = $true
            }

            [System.Diagnostics.Process] $process = Start-XmipHiddenProcess -Launch $sleeping
            [string] $log = Join-Path -Path $Area -ChildPath 'build-5.log'
            Set-Content -LiteralPath $log -Value '   Compiling only-crate v0.1.0'
            [hashtable] $start = @{
                Suite   = 'Xmip.ReferenceEnvironment'
                Cluster = $Cluster
                Log     = $log
            }
            [hashtable] $began = @{
                Start   = $start
                Id      = $process.Id
                Started = $process.StartTime
            }
            [string] $record = Join-Path -Path $Area -ChildPath 'build-5.toml'
            Write-XmipToml -Path $record -Value (New-XmipSystemTestBuildRecord @began)

            $build = Get-XmipSystemTestBuild -Path $Area
            $build.State | Should-Be 'building'
            $build.Tally | Should-Be 'building: 1 crate compiled, last only-crate'

            [string] $script:BuildArea = $Area
            Mock -CommandName Get-XmipTestStatus -MockWith {
                Get-XmipSystemTestBuild -Path $script:BuildArea
            }

            Stop-XmipTest -Id $process.Id -Confirm:$false

            $process.HasExited | Should-BeTrue
            Test-Path -LiteralPath $record | Should-BeFalse
        }
    }

    It 'refuses a build that has ended, naming its state' {
        InModuleScope Xmip {
            Mock -CommandName Get-XmipTestStatus -MockWith {
                [pscustomobject]@{
                    Id    = 6
                    Kind  = 'build'
                    State = 'FAILED'
                    Suite = 'Xmip.ReferenceEnvironment'
                }
            }

            { Stop-XmipTest -Id 6 -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED*run 6 has ended (FAILED)*'
        }
    }
}

Describe 'What the tooling starts in the background writes its own files' {
    It 'goes on writing its log once the pwsh that started it has ended' {
        # Open problem 225: off Windows, Start-Process handed a redirected
        # process pipes its starter copied into the files, so a roll that
        # outlived its build's pwsh failed its first line after it and died
        # of it, its log empty (macOS 2026-11-27, Linux 2026-12-06). The
        # starter here starts a pwsh that waits for the starter to end,
        # then says one line.
        [string] $log = Join-Path -Path $TestDrive -ChildPath 'outliving.log'
        [string] $shell = [Environment]::ProcessPath
        [hashtable] $given = @{
            Text = @(
                (Join-Path -Path $script:Root -ChildPath 'Xmip/Xmip.psd1'), $shell, $log,
                [IO.Path]::ChangeExtension($log, '.err')
            )
        }
        [string[]] $literal = InModuleScope Xmip -Parameters $given {
            param([string[]] $Text)

            $Text | ForEach-Object -Process { ConvertTo-XmipLiteral -Text $_ }
        }
        [string] $template = @'
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Import-Module -Name {0}
[hashtable] $launch = @{{
    FilePath               = {1}
    ArgumentList           = @('-NoProfile', '-NonInteractive', '-Command',
        "Wait-Process -Id $PID -ErrorAction Ignore; 'after its starter'")
    RedirectStandardOutput = {2}
    RedirectStandardError  = {3}
    PassThru               = $true
}}
$started = & (Get-Module -Name Xmip) {{
    param([hashtable] $Launch) Start-XmipHiddenProcess -Launch $Launch
}} $launch
$started.Id
'@
        [string] $starter = $template -f $literal
        [string] $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($starter))
        [string[]] $said = @(& $shell -NoProfile -NonInteractive -EncodedCommand $encoded)
        $LASTEXITCODE | Should-Be 0 -Because ($said -join [Environment]::NewLine)
        [int] $id = $said[-1]

        try {
            Wait-Process -Id $id -Timeout 30 -ErrorAction Ignore
            Get-Content -LiteralPath $log | Should-Be 'after its starter'
        }
        finally {
            Get-Process -Id $id -ErrorAction Ignore | ForEach-Object -Process { $_.Kill() }
        }
    }

    It 'reads a launch as Start-Process does, every argument whole' {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param([string] $Area)

            $env:XMIP_TEST_LAUNCH_TAKEN = 'set'
            Push-Location -LiteralPath $Area

            try {
                [hashtable] $environment = @{
                    XMIP_TEST_LAUNCH_GIVEN = 'given'
                    XMIP_TEST_LAUNCH_TAKEN = $null
                }
                [hashtable] $launch = @{
                    FilePath     = 'program'
                    ArgumentList = @('-Command', 'two words')
                    Environment  = $environment
                }
                [Diagnostics.ProcessStartInfo] $start = New-XmipProcessStart -Launch $launch

                $start.FileName | Should-Be (Join-Path -Path $Area -ChildPath 'program')
                $start.WorkingDirectory | Should-Be (Get-Location).ProviderPath
                @($start.ArgumentList) | Should-BeCollection @('-Command', 'two words')
                $start.Environment['XMIP_TEST_LAUNCH_GIVEN'] | Should-Be 'given'
                $start.Environment.ContainsKey('XMIP_TEST_LAUNCH_TAKEN') | Should-BeFalse
            }
            finally {
                Pop-Location
                # Assigning nothing removes the variable, set or not.
                $env:XMIP_TEST_LAUNCH_TAKEN = $null
            }
        }
    }

    It 'refuses a launch naming what it cannot give a process on every system' {
        InModuleScope Xmip {
            { Start-XmipHiddenProcess -Launch @{ FilePath = 'program'; Wait = $true } } |
                Should-Throw -ExceptionMessage '*REFUSED*never Wait*'
        }
    }
}
