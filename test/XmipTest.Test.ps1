#requires -PSEdition Core

<#
    The System Tests are started by a person and by nothing else. On 2026-09-12
    the owner found a roll, forty nodes and a web host restarting themselves
    every thirty seconds from a hidden shell an assistant had left behind, and
    ruled: clean instructions, and processes start when he says. These are the
    cheap checks on the cmdlets that replaced it — Start, Get and Stop for the
    roll, the emulated nodes and the web monitor — over pure helpers and
    fixtures, never over a running binary. The suite starts nothing.
#>

BeforeAll {
    # What these commands audit while they are tested goes to this run's own
    # drive, never to .local-work/audit or the operating system's log
    # (ADR-0062): stated over whatever the session had, and given back after.
    $script:AuditBefore = $env:XMIP_AUDIT_DIRECTORY
    $env:XMIP_AUDIT_DIRECTORY = Join-Path -Path $TestDrive -ChildPath 'audit'

    <#
        .SYNOPSIS
        Start-XmipTest's source, every file of it.

        .DESCRIPTION
        One file of 944 lines until 2026-09-22 and a family now: the cmdlet,
        the suite groups, the Pester suites, the checks over a roll and the
        roll it hands its work to. A test asking what the start does reads all
        of them, so it does not care which file a line moved to.
    #>
    function Get-XmipStartSource {
        [string] $module = Join-Path -Path (Get-XmipRepositoryRoot) -ChildPath 'Xmip'

        return ((Get-ChildItem -LiteralPath $module -Filter '*.ps1' |
                    ForEach-Object { [System.IO.File]::ReadAllText($_.FullName) }) -join "`n")
    }

    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
    # Keep these automated runs independent of the caller's working directory.
    Mock -ModuleName Xmip Select-XmipEnvironmentFile -ParameterFilter {
        $Option -eq '-ClusterFile' -and (-not $Path -or $Path -eq '.')
    } -MockWith { & (Get-Module Xmip) { (Get-XmipSystemTestLayout).Configuration } }

    # Every cluster and node name below is the test cluster's (ADR-0056,
    # amendment 2026-10-03): its own name, and for each stage of the message
    # path, by its stage word, the first node declaring the role serving it
    # and serving no stage that role does not, so never a node serving all
    # three (ADR-0056, amendment 2026-12-08), as configure's fixture finds
    # one. Which role serves which stage is the node crate's, asked through
    # the runtime. A name a case needs beyond those is built from them.
    $script:Cluster = Get-XmipTestCluster
    $script:Stage = & (Get-Module -Name Xmip) {
        param($Cluster)

        [hashtable] $picked = @{}

        foreach ($role in @(Get-XmipNodeRoleWord)) {
            [string[]] $serves = @([Xmip.Surface.NodeCapability]::Started("n=$role").Stages)

            if ($serves.Count -ne 1) {
                continue
            }

            $picked[$serves[0]] = @($Cluster.Nodes | Where-Object {
                    [string] $roles = ConvertTo-XmipNodeRole -Role $Cluster.Role[$_]
                    [string[]] $served = @()

                    if ($roles -ne '') {
                        $served = @([Xmip.Surface.NodeCapability]::Started("n=$roles").Stages)
                    }

                    @($roles -split ',') -contains $role -and
                    @($served | Where-Object { $_ -notin $serves }).Count -eq 0
                })[0]
        }

        $picked
    } $script:Cluster

    $script:Named = @{ Cluster = $script:Cluster; Stage = $script:Stage }

    # Snapshot fixtures have no check runs of their own (problem 483).
    # Keep the other layout values and read checks from this test's drive.
    InModuleScope Xmip -Parameters @{ Area = [string] $TestDrive } {
        param([string] $Area)
        $script:XmipFixtureLayout = Get-XmipSystemTestLayout
        $script:XmipFixtureLayout.Check = Join-Path -Path $Area -ChildPath 'check'
        Mock Get-XmipSystemTestLayout { $script:XmipFixtureLayout }
    }
}

Describe 'Selected system test environment' {
    It 'uses the selected file across placements and preserves the roster in the run copy' {
        InModuleScope Xmip -Parameters @{ Area = [string] $TestDrive } {
            param([string] $Area)
            $default = (Get-XmipSystemTestLayout).Configuration
            Get-XmipTestClusterPath | Should-Be $default
            $files = @(Get-ChildItem -LiteralPath (Split-Path $default) -Filter '*.xmip')
            $files.Count | Should-BeGreaterThan 0
            Mock Get-XmipContainerTool { 'podman' }
            Mock Get-XmipContainerBuild { @{} }
            Mock Get-XmipContainerImage { 'test-image' }
            Mock Get-XmipDeployHypervisor { 'hyperv' }
            Mock Read-XmipDeployedEnvironment {
                @{ Sha256 = $script:SelectedHash; Operator = 'test-operator' }
            }
            foreach ($file in $files) {
                $path = $file.FullName
                $cluster = Read-XmipTestCluster -Path $path
                $hash = Get-FileHash -LiteralPath $path -Algorithm SHA256
                $script:SelectedHash = $hash.Hash.ToLowerInvariant()
                foreach ($mode in 'Process', 'Container', 'VirtualMachine') {
                    $bound = @{ ClusterFile = $path; $mode = $true }
                    Get-XmipTestClusterPath -Bound $bound | Should-Be $path
                    $null = Resolve-XmipRunPlacement -Bound $bound -Cluster $cluster.Name
                }
                $inputFile = Read-XmipSystemTestCluster -Path $path
                $written = @{
                    Path           = $Area
                    Reference      = $path
                    Nodes          = $inputFile.Nodes
                    NodeRole       = $inputFile.Role
                    NodeCapability = $inputFile.Capability
                    Storage        = $inputFile.Storage
                }
                $copy = Read-XmipTestCluster -Path (Write-XmipTestCluster @written -Confirm:$false)
                $copy.Name | Should-Be $cluster.Name
                $original = Read-XmipConfiguration -Path $path
                $saved = Read-XmipConfiguration -Path $copy.Path
                foreach ($list in 'parties', 'modules', 'xmip_applications') {
                    ($saved[$list] -is [array]) | Should-BeTrue
                    $saved[$list].Count | Should-Be $original[$list].Count
                }
                @(Get-XmipOperatorNode -File $copy.Path).Count | Should-Be 1
                @($copy.Nodes | Sort-Object) | Should-BeCollection @($cluster.Nodes | Sort-Object)
            }
        }
    }
}

Describe 'Start, Get and Stop, and nothing else' {
    It 'has exactly those verbs for the nodes and the web host' {
        foreach ($noun in 'XmipTestNode', 'XmipOperationWeb') {
            [string[]] $verbs = @(Get-Command -Module Xmip -Noun $noun | ForEach-Object { $_.Verb })

            [string[]] $sorted = @($verbs | Sort-Object)

            $sorted | Should-BeCollection @('Get', 'Start', 'Stop') -Because "$noun is operated"
        }
    }

    It 'starts, reports and stops a test run under the names the owner chose' {
        # 2026-09-12: Start-XmipTest, Get-XmipTestStatus and Stop-XmipTest — the
        # System Tests are one suite Xmip provides, and a transport's or a
        # contract's suite may join it. He voted for Start, not Invoke: Invoke
        # is for crossing a boundary — a language, a process, a computer — and
        # a test run crosses none. The Pester door is -Suite Xmip.Test.Estate.
        foreach ($name in 'Start-XmipTest', 'Get-XmipTestStatus', 'Stop-XmipTest') {
            Get-Command -Module Xmip -Name $name | Should-NotBeNull
        }

        [string[]] $verbs = @(Get-Command -Module Xmip -Noun XmipTest | ForEach-Object { $_.Verb })

        @($verbs | Sort-Object) | Should-BeCollection @('Start', 'Stop')
        Get-Command -Module Xmip -Name 'Invoke-XmipTest*' | Should-BeNull
    }

    It 'reads "Start-XmipTest Xmip.Test.System HeavyPayload" as suite, then test' {
        # 2026-09-12: typed positionally, the second word landed on -Stress.
        $parameters = (Get-Command -Name Start-XmipTest).Parameters
        [hashtable] $position = @{}

        foreach ($name in $parameters.Keys) {
            $attribute = $parameters[$name].Attributes |
                Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] } |
                Select-Object -First 1

            if ($null -ne $attribute -and $attribute.Position -ge 0) {
                $position[$name] = $attribute.Position
            }
        }

        $position.Keys | Sort-Object | Should-BeCollection @('Suite', 'Test')
        $position.Suite | Should-Be 0
        $position.Test | Should-Be 1
    }

    It 'offers Xmip''s suites by name, the Reference Environment first' {
        # ADR-0059: a suite carries its provider, and which suites there are
        # cannot be a ValidateSet, since a provider declares its own. The shape
        # is the door; the completer is the offer (ADR-0055 clauses 1 and 4).
        $parameter = (Get-Command -Name Start-XmipTest).Parameters['Suite']

        $parameter.Attributes |
            Where-Object { $_ -is [System.Management.Automation.ValidateSetAttribute] } |
            Should-BeCollection -Count 0 -Because 'a third party''s suite is not knowable here'

        $completer = $parameter.Attributes |
            Where-Object { $_ -is [System.Management.Automation.ArgumentCompleterAttribute] } |
            Select-Object -First 1

        [string[]] $offered = @(
            $completer.ScriptBlock.Invoke('Start-XmipTest', 'Suite', '', $null, @{})
        )

        $offered | Should-BeCollection @('Xmip.Test.System', 'Xmip.Test.Estate', 'Xmip.Test.Module')
    }

    It 'canonicalizes every spelling of the full name, and refuses a bare one' {
        # The owner, 2026-09-20: a suite's name carries its provider, "to give
        # place for third parties." Since 2026-12-08 a suite is named in full:
        # a bare name is refused, saying the full name it could have meant
        # (ADR-0059, amendment 2026-12-08). The assertion is on what comes
        # back, not on what goes in: one spelling out of two spellings in.
        InModuleScope Xmip {
            [object[]] $known = @(Get-XmipTestSuite)

            foreach ($spelling in 'Xmip.Test.System', 'xmip.test.system') {
                (Get-XmipNamedTestSuite -Name $spelling -Known $known).Name |
                    Should-Be 'Xmip.Test.System'
                Get-XmipTestSuiteRefusal -Name $spelling -Known $known | Should-Be ''
            }

            foreach ($spelling in 'Xmip.Test.Estate', 'XMIP.TEST.ESTATE') {
                (Get-XmipNamedTestSuite -Name $spelling -Known $known).Name |
                    Should-Be 'Xmip.Test.Estate'
                Get-XmipTestSuiteRefusal -Name $spelling -Known $known | Should-Be ''
            }

            foreach ($bare in 'System', 'Estate', 'module') {
                @(Get-XmipNamedTestSuite -Name $bare -Known $known).Count | Should-Be 0
            }
            Get-XmipTestSuiteRefusal -Name 'Estate' -Known $known |
                Should-Be ('REFUSED. Estate is a bare name: a suite is named with its ' +
                    "provider, <Provider>.<Name>, Xmip's own as Xmip.Test.<Name>. " +
                    'Say Xmip.Test.Estate.')
            Get-XmipTestSuiteRefusal -Name 'system' -Known $known |
                Should-BeLikeString '*bare name*Say Xmip.Test.System.'

            # A provider's suite is named in full too: Research is no one's,
            # and Xmip.Research is not Example's Example.Xmip.Research.
            [hashtable] $declared = @{
                Provider = 'Example'
                Name     = 'Xmip.Research'
                Kind     = 'command'
                Command  = 'Start-ExampleXmipTest'
            }
            [object[]] $third = @($known; New-XmipTestSuite @declared)

            @(Get-XmipNamedTestSuite -Name 'Research' -Known $third).Count | Should-Be 0
            Get-XmipTestSuiteRefusal -Name 'Research' -Known $third |
                Should-BeLikeString '*Research is a bare name*Say Example.Xmip.Research.'
            @(Get-XmipNamedTestSuite -Name 'Xmip.Research' -Known $third).Count | Should-Be 0
            @(Get-XmipNamedTestSuite -Name 'example.xmip.research' -Known $third).Name |
                Should-Be 'Example.Xmip.Research'
        }
    }

    It 'refuses a name nobody provides, and says how a third party''s is spelled' {
        [string] $expected = '*REFUSED. No test suite is called Example.Nonsense*' +
        'Xmip.Test.System, Xmip.Test.Estate, Xmip.Test.Module*<Provider>.Xmip.<Purpose>*'

        { Start-XmipTest -Suite Example.Nonsense -ErrorAction Stop } |
            Should-Throw -ExceptionMessage $expected
        { Start-XmipTest -Suite Nonsense -ErrorAction Stop } |
            Should-Throw -ExceptionMessage ('*REFUSED. Nonsense is a bare name*' +
                'The suites are Xmip.Test.System, Xmip.Test.Estate, Xmip.Test.Module.')
        { Start-XmipTest -Suite 'Core.' -ErrorAction Stop } |
            Should-Throw -ExceptionMessage '*REFUSED. No test suite is called Core.*'
    }

    It 'filters -Suite as it filters -Test, and refuses a pattern matching nothing' {
        # The owner, 2026-09-19: "Filter the -Suite as the -Test parameter."
        # ADR-0059 clause 7 said -Suite stays exact; he struck it.
        InModuleScope Xmip {
            [object[]] $known = @(Get-XmipTestSuite)

            # Xmip.Test.Module is started by its name alone, never by a pattern:
            # it runs the module paths -Test names, and a pattern names none.
            @(Get-XmipNamedTestSuite -Name '*' -Known $known | ForEach-Object { $_.Name }) |
                Should-BeCollection @('Xmip.Test.System', 'Xmip.Test.Estate')
            @(Get-XmipNamedTestSuite -Name '*System' -Known $known).Name |
                Should-Be 'Xmip.Test.System'
            @(Get-XmipNamedTestSuite -Name 'Xmip.*' -Known $known).Count | Should-Be 2
            @(Get-XmipNamedTestSuite -Name '*Module*' -Known $known).Count | Should-Be 0
            @(Get-XmipNamedTestSuite -Name 'xmip.test.module' -Known $known).Name |
                Should-Be 'Xmip.Test.Module'
            [string] $alone = '*Xmip.Test.Module is started by its name alone, never by a pattern.*'
            Get-XmipTestSuiteRefusal -Name '*Module*' -Known $known | Should-BeLikeString $alone
            @(Get-XmipNamedTestSuite -Name 'Nope*' -Known $known).Count | Should-Be 0

            Get-XmipTestSuiteRefusal -Name '*' -Known $known | Should-Be ''
            Get-XmipTestSuiteRefusal -Name 'Nope*' -Known $known |
                Should-BeLikeString ('REFUSED. No test suite matches Nope*' +
                    'Xmip.Test.System, Xmip.Test.Estate, Xmip.Test.Module*')
        }

        { Start-XmipTest -Suite 'Nope*' -ErrorAction Stop } |
            Should-Throw -ExceptionMessage '*REFUSED. No test suite matches Nope**'
    }

    It 'runs every suite a pattern matched, in order, and says which are about to run' {
        # -Suite * is the Reference Environment and the Pester suite, each
        # started the way it starts. -Rounds belongs to the roll alone and is
        # dropped for the Pester suite rather than refused, because a pattern
        # chose the group; an operator who named one suite is still refused.
        [string[]] $said = @(
            Start-XmipTest -Suite * -Rounds 1 -WhatIf 6>&1 |
                ForEach-Object { "$_" }
        )

        # Never Xmip.Test.Module, which a pattern does not start.
        [string] $both = 'Xmip.Test.System, Xmip.Test.Estate'
        "$said" | Should-BeLikeString "*Running 2 suites in order: $both.*"
        "$said" | Should-BeLikeString "*OK 2 suites started: $both.*"
        "$said" | Should-NotBeLikeString '*Xmip.Test.Module*'
    }

    It 'refuses a qualified suite nobody provides, naming the suites there are' {
        # A third party's Estate or Module is no suite: an installation has
        # one of each, Xmip's (the owner, 2026-12-08).
        foreach ($nobody in 'Example.Xmip.Research', 'Example.Test.Estate', 'Example.Module') {
            [string] $expected = "*REFUSED. No test suite is called $nobody.*" +
            'Xmip.Test.System, Xmip.Test.Estate, Xmip.Test.Module*'

            { Start-XmipTest -Suite $nobody -ErrorAction Stop } |
                Should-Throw -ExceptionMessage $expected
        }
    }

    It 'runs Xmip.Test.Estate in a pwsh of its own, never in the module it tests' {
        # 2026-09-12: these files begin by removing Xmip and importing it
        # afresh. Run from inside the module, the suite tore down the module
        # that was running it. A thread job kept the runspace apart and held
        # the console until it ended: ten minutes, on 2026-09-25. A process
        # of its own keeps both apart, and nothing waits for it.
        [string] $door = InModuleScope Xmip { "${function:Start-XmipEstateSuite}" }
        [string] $shell = InModuleScope Xmip { "${function:Start-XmipDetachedShell}" }

        $door | Should-MatchString 'Start-XmipDetachedShell -Script'
        $shell |
            Should-MatchString '-EncodedCommand' -Because 'the suite removes the module it runs in'
        $door | Should-NotMatchString 'Start-ThreadJob|Receive-Job'
        $door | Should-NotMatchString '(?m)^\s*\$result = Invoke-Pester'
    }

    It 'refuses the roll''s switches on the Pester suite' {
        { Start-XmipTest -Suite Xmip.Test.Estate -Stress Brutal -ErrorAction Stop } |
            Should-Throw -ExceptionMessage (
                '*-Stress belong to Xmip.Test.System, not Xmip.Test.Estate*')
    }

    It 'rehearses every Start and Stop with -WhatIf' {
        [object[]] $commands = @(Get-Command -Module Xmip -Verb Start, Stop)
        [string[]] $doors = @($commands | ForEach-Object { $_.Name })

        foreach ($name in $doors) {
            (Get-Command -Name $name).Parameters.Keys |
                Should-ContainCollection 'WhatIf' -Because "$name changes what runs on the machine"
        }
    }

    It 'lets a test status object name the snapshot a web monitor reads' {
        # Start-XmipTest -PassThru | Start-XmipOperationWeb: the property and the
        # parameter share a name, and the parameter binds by it.
        $parameter = (Get-Command -Name Start-XmipOperationWeb).Parameters['Snapshot']
        $binding = $parameter.Attributes |
            Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] }

        $binding.ValueFromPipelineByPropertyName | Should-BeTrue
    }

    It 'finds the repository from any directory, through where the module lives' {
        # 2026-09-12: from his home directory every cmdlet threw "No
        # architecture.toml found at or above". The module is a junction into
        # the repository; its own location answers when the directory does not.
        $manifest =
        Get-Item -LiteralPath (Join-Path -Path $script:Root -ChildPath 'architecture.toml')
        [string] $expected = $manifest.Directory.FullName

        Get-XmipRepositoryRoot -StartAt $TestDrive | Should-Be $expected
    }

    It 'names no automatic start anywhere in the module' {
        # The keeper is gone and nothing may grow back in its place: no module
        # file starts a roll, a node or the web host outside its Start-* door.
        # .NET's own start counts as Start-Process does: the Extension check's
        # language server was started with it from a Test-* file (2026-11-10).
        [string[]] $files = @(
            Get-ChildItem -Path (Join-Path -Path $script:Root -ChildPath 'Xmip') -Filter '*.ps*1' |
                Where-Object { $_.Name -notlike 'Start-Xmip*' } |
                Select-Object -ExpandProperty FullName
        )
        [string] $starts = 'Start-Process|Process\]::Start\b|ProcessStartInfo'

        foreach ($file in $files) {
            Get-Content -LiteralPath $file -Raw | Should-NotMatchString $starts -Because $file
        }
    }
}

Describe 'One switch runs the rolls as local processes, on virtual machines or as containers' {
    It 'is three switches in sets of their own, -Process the default, with PowerShell''s aliases' {
        # The owner, 2026-11-25: *there has to be a switch to run the tests,
        # demo, as local processes or VMs*, *PowerShell as an Alias system, do
        # not overthink*, *We missed a switch -As Container* and *Aliased as
        # C* (ADR-0028, amendment 2026-11-25).
        $command = Get-Command -Name Start-XmipTest
        $parameters = $command.Parameters

        foreach ($pair in @(@('Process', 'Proc'), @('VirtualMachine', 'VM'), @('Container', 'C'))) {
            $parameters[$pair[0]].Aliases | Should-ContainCollection $pair[1]
            $parameters[$pair[0]].SwitchParameter | Should-BeTrue
            @($parameters[$pair[0]].ParameterSets.Keys) | Should-BeCollection @($pair[0])
        }
        $command.DefaultParameterSet | Should-Be 'Process'
        $parameters.Keys | Should-NotContainCollection 'Certificate'

        { Start-XmipTest -Process -VirtualMachine -WhatIf -ErrorAction Stop } |
            Should-Throw -FullyQualifiedErrorId 'AmbiguousParameterSet*'
        { Start-XmipTest -VM -Container -WhatIf -ErrorAction Stop } |
            Should-Throw -FullyQualifiedErrorId 'AmbiguousParameterSet*'
        { Start-XmipTest -Suite Xmip.Test.Estate -VM -ErrorAction Stop } |
            Should-Throw -ExceptionMessage (
                '*-VirtualMachine belong to Xmip.Test.System, not Xmip.Test.Estate*')

        # One suite rolls the Reference Environment, every node of it, as
        # local processes or on machines as the switch places it: the switch,
        # never the suite (the owner, 2026-12-08: "If we agree, let's go";
        # ADR-0028, amendment 2026-12-08).
        InModuleScope Xmip {
            [object[]] $known = @(Get-XmipTestSuite)
            [object[]] $rolls = @($known | Where-Object { $_.Kind -eq 'roll' })
            $rolls.Name | Should-Be 'Xmip.Test.System'
            $rolls[0].ByName | Should-BeFalse -Because '-Suite * runs it'
            $known[0].PSObject.Properties.Name | Should-NotContainCollection 'Machines'
        }
    }

    It 'refuses -Container, by -C too, before anything is built, in the order it is asked' {
        # -C is an alias of its own, which PowerShell binds before any prefix;
        # -ComputerName still binds by its name.
        [hashtable] $given = @{ Cluster = $script:Cluster.Name; Stage = $script:Stage }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Stage)

            Mock Start-XmipSystemTestBuild { throw 'built' }
            Mock Get-XmipDeployHypervisor { throw 'asked of a host' }

            # First the host's container tool, in its own words.
            Mock Get-XmipContainerTool { throw 'REFUSED: no container tool on this host' }
            [string] $suite = 'Xmip.Test.System'
            { Start-XmipTest -Suite $suite -Container -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED: no container tool on this host*'
            { Start-XmipTest -Suite $suite -C -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED: no container tool on this host*'

            # Then nodes chosen: the containers run the file's every node.
            Mock Get-XmipContainerTool { 'a container tool' }
            Mock Get-XmipContainerImage { throw 'REFUSED: no image named' }
            # One node serving all three stages, so the roles asked pass their own check.
            [hashtable] $named = @{
                Nodes    = @($Stage.receive)
                NodeRole = @{ $Stage.receive = 'receiving,work-processing,sending' }
            }
            { Start-XmipTest -C @named -ErrorAction Stop } |
                Should-Throw -ExceptionMessage (
                    '*REFUSED. -Nodes, -NodeRole belong to -Process, not -Container*')

            # Then the file's image, then the Linux build the containers run.
            { Start-XmipTest -C -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED: no image named*'
            Mock Get-XmipContainerImage { 'an image' }
            Mock Get-XmipContainerBuild { throw 'REFUSED: no Linux build' }
            { Start-XmipTest -C -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED: no Linux build*'

            { Start-XmipTest -Suite Xmip.Test.Estate -C -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*-Container belong to Xmip.Test.System*'
            Should-NotInvoke Start-XmipSystemTestBuild
            Should-NotInvoke Get-XmipDeployHypervisor

            # The names that begin with C bind as the estate calls them, and
            # no typed name names the cluster: its file does (ADR-0028,
            # amendment 2026-11-28), which Resolve-XmipSystemTestChoice reads.
            Mock Start-XmipChosenRoll { $script:Handed = $Choice }
            Mock Start-XmipTestOnComputer { $script:On = $Bound }
            Start-XmipTest -Suite Xmip.Test.System
            $script:Handed.Keys | Should-NotContainCollection 'Cluster'
            $script:Handed.Bound.Keys | Should-NotContainCollection 'Container'
            (Resolve-XmipSystemTestChoice -Choice $script:Handed).Cluster | Should-Be $Cluster
            [string] $absent = 'absent-computer'
            Start-XmipTest -Suite Xmip.Test.Estate -ComputerName $absent
            $script:On['ComputerName'] | Should-Be $absent
            $script:On.Keys | Should-NotContainCollection 'Container'
        }
    }

    It 'refuses -VirtualMachine before anything is built, in the order it is asked' {
        [hashtable] $given =
        $script:Named + @{ Area = (Join-Path -Path $TestDrive -ChildPath 'refused') }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Stage, $Area)

            [string] $name = $Cluster.Name
            [string] $file = (Get-XmipSystemTestLayout).Configuration
            [hashtable] $door = @{ VirtualMachine = $true; Path = $Area; ErrorAction = 'Stop' }
            Mock Start-XmipSystemTestBuild { throw 'built' }
            Mock Read-XmipDeployedEnvironment { }

            # First the host, in Get-XmipDeployHypervisor's own words.
            Mock Get-XmipDeployHypervisor { throw 'REFUSED: this host makes no virtual machine' }
            { Start-XmipTest @door } |
                Should-Throw -ExceptionMessage '*REFUSED: this host makes no virtual machine*'
            Should-NotInvoke Read-XmipDeployedEnvironment

            # Then nodes chosen: the machines run the file's every node.
            Mock Get-XmipDeployHypervisor { 'hyperv' }
            # One node serving all three stages, so the roles asked pass their own check.
            [hashtable] $named = @{
                Nodes    = @($Stage.receive)
                NodeRole = @{ $Stage.receive = 'receiving,work-processing,sending' }
            }
            { Start-XmipTest @door @named } | Should-Throw -ExceptionMessage (
                '*REFUSED. -Nodes, -NodeRole belong to -Process, not -VirtualMachine*')
            Should-NotInvoke Read-XmipDeployedEnvironment

            # Then nothing deployed here: the switch never makes a machine.
            [string] $deploy = "Deploy-XmipEnvironment -Path '$file' " +
            "-Mode Test -Operator '*' deploys it, " +
            'in an elevated Xmip PowerShell Console on Windows; -VirtualMachine never*'
            { Start-XmipTest @door -Suite Xmip.Test.System } |
                Should-Throw -ExceptionMessage (
                    "*REFUSED. No environment of cluster $name is deployed on this host. $deploy")

            # Then another cluster file deployed, by its SHA-256.
            Mock Read-XmipDeployedEnvironment { @{ Sha256 = 'f' * 64 } }
            { Start-XmipTest @door } | Should-Throw -ExceptionMessage (
                "*REFUSED. The environment of cluster $name was deployed from a cluster file " +
                "whose SHA-256 is $('f' * 64), and $file is *. $deploy")

            # A matching installed environment has no implicit test Operator.
            $script:InstalledHash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
            Mock Read-XmipDeployedEnvironment { @{ Sha256 = $script:InstalledHash; Operator = '' } }
            { Start-XmipTest @door } | Should-Throw -ExceptionMessage (
                "*REFUSED. No test Operator certificate was requested for $name. $deploy")

            Should-NotInvoke Start-XmipSystemTestBuild
        }
    }

    It 'hands the roll the deployed machines and operator, records it, and builds no service' {
        [hashtable] $given = @{
            Cluster = $script:Cluster; Area = (Join-Path -Path $TestDrive -ChildPath 'deployed')
        }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Area)

            [string] $file = (Get-XmipSystemTestLayout).Configuration
            [string[]] $node = @($Cluster.Nodes | Select-Object -First 2)
            [string] $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
            $script:Deployed = @{
                Sha256   = $hash.ToLowerInvariant()
                Operator = Join-Path -Path $Area -ChildPath 'operator'
                Nodes    = [ordered]@{ $node[0] = '192.0.2.1'; $node[1] = '192.0.2.2' }
                FarEnds  = [ordered]@{ far = '192.0.2.3' }
            }
            Mock Get-XmipDeployHypervisor { 'hyperv' }
            Mock Read-XmipDeployedEnvironment { $script:Deployed }
            Mock Start-XmipSystemTestBuild { $script:Started = $Start; 4242 }
            Mock Get-XmipSystemTestPublication { throw 'no binary in this test' }
            Mock Get-XmipTestStatus { }
            # A roll of the cluster elsewhere on this computer is not this test's.
            Mock Get-XmipClusterTaken { }
            Mock Write-Host { }

            Start-XmipTest -Suite Xmip.Test.System -VM -Rounds 1 -Path $Area
            $script:Started.Cluster | Should-Be $Cluster.Name -Because 'its file names it'

            $script:Started.Suite | Should-Be 'Xmip.Test.System'
            $script:Started.RunsAs | Should-Be 'VirtualMachine'
            [hashtable] $choice = $script:Started.Choice
            $environment = New-XmipSystemTestEnvironment @choice
            $environment.XMIP_SYSTEM_TEST_MACHINES |
                Should-Be "$($node[0])=192.0.2.1,$($node[1])=192.0.2.2,far=192.0.2.3"
            $environment.XMIP_SYSTEM_TEST_CERTIFICATE |
                Should-Be ([System.IO.Path]::GetFullPath($script:Deployed.Operator))
            (New-XmipSystemTestEnvironment -Stress Normal -Area 'a').Keys |
                Should-NotContainCollection 'XMIP_SYSTEM_TEST_MACHINES' -Because 'local processes'
            [hashtable] $began = @{ Start = $script:Started; Id = 1; Started = Get-Date }
            (New-XmipSystemTestBuildRecord @began).runs_as | Should-Be 'VirtualMachine'

            # The build builds the roll and no xmip-service on virtual machines.
            [hashtable] $handing = @{
                Cluster = $Cluster.Name; RunsAs = 'VirtualMachine'; Path = $Area
            }
            [string] $handed = Join-Path -Path $Area -ChildPath 'build-vm.clixml'
            Export-Clixml -LiteralPath $handed -InputObject $handing -Depth 5
            Mock Invoke-XmipSystemTestBuild { 'roll' }
            Mock Invoke-XmipSystemTestService { throw 'a service was built' }
            Mock Start-XmipSystemTestRollProcess { 7 }

            Complete-XmipSystemTestBuild -Record (
                Join-Path -Path $Area -ChildPath 'build-vm.toml') -Handed $handed

            Should-NotInvoke Invoke-XmipSystemTestService
            Should-Invoke Start-XmipSystemTestRollProcess -Times 1 -ParameterFilter {
                $Start.RunsAs -eq 'VirtualMachine'
            }
        }
    }

    It 'makes the containers once built and hands the roll their addresses, ports and operator' {
        [hashtable] $given = @{
            Cluster = $script:Cluster; Area = (Join-Path -Path $TestDrive -ChildPath 'contained')
        }

        InModuleScope Xmip -Parameters $given {
            param($Cluster, $Area)

            [string] $node = @($Cluster.Nodes)[0]
            Mock Get-XmipContainerTool { 'a container tool' }
            Mock Get-XmipContainerImage { 'an image' }
            Mock Get-XmipContainerBuild { @{} }
            Mock Start-XmipSystemTestBuild { $script:Started = $Start; 4242 }
            Mock Get-XmipSystemTestPublication { throw 'no binary in this test' }
            Mock Get-XmipTestStatus { }
            # A roll of the cluster elsewhere on this computer is not this test's.
            Mock Get-XmipClusterTaken { }
            Mock Write-Host { }

            Start-XmipTest -Suite Xmip.Test.System -C -Rounds 1 -Path $Area

            # Nothing is made before the build: the console returns at once.
            $script:Started.RunsAs | Should-Be 'Container'
            $script:Started.Choice.Keys | Should-NotContainCollection 'Deployed'
            [hashtable] $began = @{ Start = $script:Started; Id = 1; Started = Get-Date }
            (New-XmipSystemTestBuildRecord @began).runs_as | Should-Be 'Container'

            # The build builds the roll and this host's xmip-service, which
            # slices, makes the containers, and hands the roll no service.
            $script:Made = @{
                Operator  = Join-Path -Path $Area -ChildPath 'operator'
                Nodes     = [ordered]@{ $node = '192.0.2.20' }
                FarEnds   = [ordered]@{ far = '192.0.2.21' }
                Published = [ordered]@{
                    "${node}:7401" = '127.0.0.1:50001'; 'far:7423' = '127.0.0.1:50002'
                }
            }
            [hashtable] $handing = @{
                Cluster = $Cluster.Name; RunsAs = 'Container'; Path = $Area
                SourceFile = $script:Started.SourceFile
                Choice     = @{ Stress = 'Normal'; Area = $Area }
            }
            [string] $handed = Join-Path -Path $Area -ChildPath 'build-container.clixml'
            Export-Clixml -LiteralPath $handed -InputObject $handing -Depth 5
            Mock Invoke-XmipSystemTestBuild { 'roll' }
            Mock Invoke-XmipSystemTestService { 'this host''s xmip-service' }
            Mock Start-XmipSystemTestContainer {
                $script:Making = @{ Cluster = $Cluster; Slicer = $Slicer; File = $File }
                $script:Made
            }
            Mock Start-XmipSystemTestRollProcess { $script:Rolled = $Start; 7 }

            [string] $record = Join-Path -Path $Area -ChildPath 'build-container.toml'
            Complete-XmipSystemTestBuild -Record $record -Handed $handed

            $script:Making.Cluster | Should-Be $Cluster.Name
            $script:Making.File | Should-Be (Get-XmipSystemTestLayout).Configuration
            $script:Making.Slicer | Should-Be 'this host''s xmip-service'
            $script:Rolled.Keys | Should-NotContainCollection 'Service'
            [hashtable] $choice = $script:Rolled.Choice
            $environment = New-XmipSystemTestEnvironment @choice
            $environment.XMIP_SYSTEM_TEST_MACHINES |
                Should-Be "$node=192.0.2.20,far=192.0.2.21"
            $environment.XMIP_SYSTEM_TEST_PUBLISHED |
                Should-Be "${node}:7401=127.0.0.1:50001,far:7423=127.0.0.1:50002"
            $environment.XMIP_SYSTEM_TEST_CERTIFICATE |
                Should-Be ([System.IO.Path]::GetFullPath($script:Made.Operator))
        }
    }
}

Describe 'The environment a roll is started with' {
    It 'sets only what was chosen, with the names the roll reads' {
        InModuleScope Xmip {
            $least = @{ Stress = 'Brutal'; Area = 'a' }
            $environment = New-XmipSystemTestEnvironment @least

            $environment.XMIP_SYSTEM_TEST_STRESS | Should-Be 'brutal'
            $environment.XMIP_SYSTEM_TEST_AREA | Should-Be 'a'
            $environment.Keys | Should-NotContainCollection 'XMIP_ONLINE'
            $environment.Keys | Should-NotContainCollection 'XMIP_SYSTEM_TEST_CLUSTER_FILE'
            $environment.Keys | Should-NotContainCollection 'XMIP_SYSTEM_TEST_MAX_SECONDS'
            $environment.Keys | Should-NotContainCollection 'XMIP_SYSTEM_TEST_SCENARIOS'
            $environment.Keys | Should-NotContainCollection 'XMIP_SYSTEM_TEST_CLUSTER'
        }
    }

    It 'says the tests, the cluster file and the limits as the roll parses them' {
        InModuleScope Xmip -Parameters @{ Cluster = $script:Cluster } {
            param($Cluster)

            $chosen = @{
                Stress      = 'Brutal'
                Test        = @('roundtrip', 'HeavyPayload')
                ClusterFile = $Cluster.Path
                Cluster     = $Cluster.Name
                Duration    = [timespan]::FromMinutes(15)
                TimeFactor  = 9.5e-6
                LoadBytes   = '512mb'
                Image       = 'i'
                Area        = 'a'
            }
            $environment = New-XmipSystemTestEnvironment @chosen

            $environment.XMIP_SYSTEM_TEST_SCENARIOS | Should-Be 'round-trip,heavy-payload'
            $environment.XMIP_SYSTEM_TEST_CLUSTER_FILE | Should-Be $Cluster.Path
            $environment.Keys | Should-NotContainCollection 'XMIP_TEST_CLUSTER' -Because (
                'no test fixture reads a variable (ADR-0028, amendment 2026-11-28)')
            $environment.Keys |
                Should-NotContainCollection 'XMIP_SYSTEM_TEST_ONLINE_NODES' -Because (
                    'a node is online by the Node capability its cluster file declares')
            $environment.XMIP_SYSTEM_TEST_CLUSTER | Should-Be $Cluster.Name
            $environment.XMIP_SYSTEM_TEST_MAX_SECONDS | Should-Be '900'
            $environment.XMIP_SYSTEM_TEST_TIME_FACTOR | Should-Be '9.5E-06'
            $environment.XMIP_SYSTEM_TEST_LOAD_BYTES | Should-Be '512mb'
            $environment.XMIP_SYSTEM_TEST_IMAGES | Should-Be 'i'
        }
    }

    It 'writes the nodes named into the run''s cluster file, and an empty list is no nodes' {
        # The owner, 2026-10-03: parameters and configuration, xmip.toml. A
        # node is configuration and there is no count: what -Nodes names is
        # written with -NodeRole under the Reference Environment's [service],
        # which names the cluster, and read back as the roll reads it
        # (ADR-0056, amendment 2026-10-03; ADR-0028, amendment 2026-11-28).
        InModuleScope Xmip -Parameters $script:Named {
            param($Cluster, $Stage)

            [string] $r = $Stage.receive
            [string] $p = $Stage.process
            [string] $area = Join-Path -Path $TestDrive -ChildPath 'run'
            $typed = @{
                Nodes    = @($r, $p)
                NodeRole = @{ $r = 'receiving' }
                Path     = $area
            }
            [string] $file = Write-XmipTestCluster @typed
            $read = Read-XmipTestCluster -Path $file

            $file | Should-Be (Join-Path -Path $area -ChildPath (
                    [IO.Path]::GetFileName($Cluster.Path)))
            $read.Name | Should-Be $Cluster.Name
            [string[]] $ordinal = @($r, $p)
            [Array]::Sort($ordinal, [StringComparer]::Ordinal)
            $read.Nodes | Should-BeCollection $ordinal
            $read.Role[$r] | Should-Be 'receiving'
            $read.Role[$p] | Should-Be ''

            $none = Write-XmipTestCluster -Nodes @() -Path $area
            (Read-XmipTestCluster -Path $none).Nodes | Should-BeNull
            (Read-XmipTestCluster -Path $none).Name | Should-Be $Cluster.Name

            # Omitted, the test cluster's file as it is: the Reference Environment.
            Get-XmipTestClusterPath | Should-Be $Cluster.Path
            $Cluster.Path | Should-Be (Get-XmipSystemTestLayout).Configuration
            (Read-XmipTestCluster -Path $Cluster.Path).Nodes | Should-BeCollection $Cluster.Nodes
        }
    }

    It 'reads and writes a cluster''s file by the runtime''s one reader, never PSToml' {
        # ADR-0031, amendment 2026-11-17: what the runtime reads is what the
        # tooling reads, configure through the operator module; PSToml reads
        # the estate's own manifests alone (open problem 25, row u).
        InModuleScope Xmip -Parameters @{ Stage = $script:Stage } {
            param($Stage)

            Mock Read-XmipToml { throw 'a cluster''s file is the runtime''s to read' }
            Mock Write-XmipToml { throw 'a cluster''s file is the runtime''s to write' }
            [hashtable] $typed = @{
                Nodes    = @($Stage.receive)
                NodeRole = @{ $Stage.receive = 'receiving' }
                Path     = Join-Path -Path $TestDrive -ChildPath 'reader'
            }

            [string] $file = Write-XmipTestCluster @typed
            $read = Read-XmipTestCluster -Path $file

            $read.Nodes | Should-BeCollection @($Stage.receive)
            $read.Role[$Stage.receive] | Should-Be 'receiving'
            Should-NotInvoke Read-XmipToml
            Should-NotInvoke Write-XmipToml

            Set-Content -LiteralPath $file -Value '[service'
            { Read-XmipTestCluster -Path $file } |
                Should-Throw -ExceptionMessage '*REFUSED*configuration parse failed*'
        }
    }

    It 'refuses a node named twice, Node capabilities of a node not named, and a bad name' {
        InModuleScope Xmip -Parameters @{ Stage = $script:Stage } {
            param($Stage)

            [string] $r = $Stage.receive
            [string] $p = $Stage.process

            { Assert-XmipNodeName -Nodes $r, $r.ToLowerInvariant() } |
                Should-Throw -ExceptionMessage '*named once*'
            { Assert-XmipNodeName -Nodes $r -NodeCapability $p } |
                Should-Throw -ExceptionMessage '*-Nodes does not*'
            { Assert-XmipNodeName -Nodes '1st' } |
                Should-Throw -ExceptionMessage '*starting with a letter*'
            Assert-XmipNodeName -Nodes $r
            Assert-XmipNodeName -Nodes $r, "$p-2" -NodeCapability "$p-2"

            # A node's name is the last word of its process name and so a
            # file name (ADR-0053, amendment 2026-09-20) — and nothing more.
            # The owner, 2026-09-20: "A node is a node and can have one or
            # more roles, roll is something different." The marker in
            # xmip-system-test-<cluster>-node-<name> carries the kind, so no
            # word is reserved and no name is refused for the shape's sake.
            foreach ($free in 'roll', 'Cluster', "$r-roll", "$p-cluster", 'node') {
                Assert-XmipNodeName -Nodes $free
            }
        }
    }

    It 'names a test for every scenario the roll drives, and nothing the roll does not' {
        # The owner's names — HeavyPayload, LowLatency — over the roll's scenario
        # names. SCENARIOS in scenario.rs is the roll's list and the node's; the
        # map must cover it exactly, or a test is unreachable or names nothing.
        [string] $source =
        Join-Path -Path $script:Root -ChildPath 'test/core/system-test/src/scenario.rs'
        [string] $roll = [System.IO.File]::ReadAllText($source)
        [string] $pattern = '(?s)const SCENARIOS: \[&str; \d+\] = \[(.*?)\];'
        [string] $list = [regex]::Match($roll, $pattern).Groups[1].Value
        [string[]] $scenarios = @(
            [regex]::Matches($list, '"([a-z-]+)"') | ForEach-Object { $_.Groups[1].Value }
        )

        InModuleScope Xmip -Parameters @{ Scenarios = $scenarios } {
            [string[]] $mapped = @($script:XmipScenarioOfTest.Values | Sort-Object)

            $mapped | Should-BeCollection @($Scenarios | Sort-Object)
            ConvertTo-XmipSystemTestScenario -Test 'HeavyPayload', 'LowLatency' |
                Should-BeCollection @('heavy-payload', 'low-latency')
            ConvertTo-XmipTestName -Scenario 'low-latency' | Should-Be 'LowLatency'
            ConvertTo-XmipTestName -Scenario 'node' | Should-Be 'node'
            { ConvertTo-XmipSystemTestScenario -Test 'Typo' } |
                Should-Throw -ExceptionMessage 'REFUSED. No test matches Typo*'
        }
    }

    It 'names the cluster by its file and takes no typed name for it' {
        # The owner, 2026-11-28: CT should not exist. The Reference Environment
        # names the cluster, and no command a person types names it; a test
        # still spawns nodes, never a cluster (ADR-0028, amendment 2026-11-28).
        foreach ($name in 'Start-XmipTest', 'Stop-XmipTest', 'Get-XmipTestStatus',
            'Deploy-XmipEnvironment') {
            [string[]] $taken = @((Get-Command -Name $name).Parameters.Keys)
            $taken | Should-NotContainCollection 'Cluster' -Because $name
        }
        # PowerShell accepts -Cluster as a prefix of -ClusterFile. A bare
        # name is consequently a missing file, never a cluster selector.
        [hashtable] $named = @{
            Suite = 'Xmip.Test.System'; Cluster = $script:Cluster.Name
        }
        { Start-XmipTest @named -ErrorAction Stop } |
            Should-Throw -FullyQualifiedErrorId 'PathNotFound*'

        InModuleScope Xmip -Parameters $script:Named {
            param($Cluster, $Stage)

            Get-XmipClusterName -Path (Get-XmipSystemTestLayout).Configuration |
                Should-Be $Cluster.Name
            [string] $unnamed = Join-Path -Path $TestDrive -ChildPath 'unnamed.xmip'
            Set-Content -LiteralPath $unnamed -Value "[nodes.$($Stage.receive)]"
            { Get-XmipClusterName -Path $unnamed } |
                Should-Throw -ExceptionMessage '*REFUSED*names no cluster*'
        }
    }

    It 'reads no letter of a node''s name, at the door or anywhere else' {
        # The owner, 2026-09-20: "Rn, Pn and Sn are arbitrary node names."
        # Start-XmipTest kept the last shorthand in the estate for a day and
        # it is struck (ADR-0056, amendment). A node carries what
        # -NodeRole states for it and nothing otherwise. Pure.
        InModuleScope Xmip -Parameters $script:Named {
            param($Cluster, $Stage)

            # The words a role is said in, and the test cluster's own names,
            # whatever their letters suggest.
            foreach ($name in @('receiving', 'process') + $Cluster.Nodes) {
                Get-XmipNodeRole -Name $name | Should-Be ''
            }

            [string] $r = $Stage.receive
            [string] $p = $Stage.process
            [string] $s = $Stage.send
            $stated = @{ $r = 'receiving'; $s = 'work-processing,sending'; $p = @() }
            Get-XmipNodeRole -Name $r -NodeRole $stated | Should-Be 'receiving'
            Get-XmipNodeRole -Name $s -NodeRole $stated | Should-Be 'work-processing,sending'
            Get-XmipNodeRole -Name $p -NodeRole $stated | Should-Be ''

            Get-XmipNodeRoleText -Nodes $Cluster.Nodes | Should-Be ''
            Get-XmipNodeRoleText -Nodes $r, $p -NodeRole $stated |
                Should-Be "$r=receiving"
            Get-XmipNodeRoleText -Nodes $r, $p -NodeRole @{
                $r = 'receiving'; $p = 'work-processing+sending'
            } | Should-Be "$r=receiving,$p=work-processing+sending"

            { ConvertTo-XmipNodeRole -Role 'relay' } |
                Should-Throw -ExceptionMessage 'REFUSED: no role is called relay*'
            { Assert-XmipNodeRole -Nodes $r -NodeRole @{ $s = 'sending' } } |
                Should-Throw -ExceptionMessage '*-Nodes does not*'
        }
    }

    It 'reads a role by the node crate''s rule, and keeps no copy of it' {
        # node::NodeRole::declared is the one parse (open problem 25, row i;
        # ADR-0056, amendment 2026-10-01), and
        # since 2026-09-24 the one implementation: this module asks
        # Xmip.Surface, which calls it in the runtime (xmip_operate.h section
        # 7). No word list is written here, in the surface, or anywhere but
        # the node crate (the owner, 2026-09-24: code is placed once).
        [string] $root = Get-XmipRepositoryRoot
        [string] $list = '[''"]receive[''"],\s*[''"]process[''"],\s*[''"]send[''"]|' +
        '[''"]receiving[''"],\s*[''"]work-processing[''"],\s*[''"]sending[''"]'

        foreach ($copy in @(
                'Xmip/Get-XmipNodeRole.ps1'
                'Xmip/Write-XmipTestCluster.ps1'
                'module/core/operation/operate/dotnet/Xmip.Surface/ScopeTree.cs'
                'module/core/operation/operate/dotnet/Xmip.Surface/NodeCapability.cs')) {
            Get-Content -Raw -LiteralPath (Join-Path -Path $root -ChildPath $copy) |
                Should-NotMatchString $list -Because "$copy calls the node crate's words"
        }

        InModuleScope Xmip {
            ConvertTo-XmipNodeRole -Role 'sending + receiving' | Should-Be 'receiving,sending'
            ConvertTo-XmipNodeRole -Role @('work-processing', 'sending') |
                Should-Be 'work-processing,sending'
            ConvertTo-XmipNodeRole -Role 'sending,receiving,work-processing' |
                Should-Be 'receiving,work-processing,sending'
            Get-XmipNodeRoleWord | Should-BeCollection @(
                'operational', 'monitoring', 'receiving', 'work-processing', 'sending',
                'development', 'storage', 'witness')

            foreach ($said in 'Sending + RECEIVING', 'receiving,relay+hold', 'receive') {
                [string] $refusal = ''
                $null = [Xmip.Surface.NodeCapability]::Ordered($said, [ref] $refusal)

                $refusal | Should-BeLikeString 'REFUSED: no role is called *'
                { ConvertTo-XmipNodeRole -Role $said } |
                    Should-Throw -ExceptionMessage $refusal
            }
        }
    }

    It 'reads a publication, a stage and a capability record through the runtime' {
        # The owner, 2026-09-24: code is placed once. A publication's keys and
        # words are observe::Publication's, read for a surface by the runtime
        # (xmip_operate.h section 8); what a stage counts and whether it
        # pauses are observe::Counted's and node::Stage's; where a node's
        # capability record sits and how it reads are observe::capability's
        # and node::Capability's (section 7). None is written in .NET.
        [string] $root = Get-XmipRepositoryRoot
        [string] $words = '"(streams|journeys|retrying|virtual-machine|request-response|' +
        'publish-consume|fire-and-forget|configured|declares |receive location)"|' +
        'Tomlyn|is "receive" or "send"|\], "capability"'

        foreach ($copy in @(
                'module/core/operation/operate/dotnet/Xmip.Surface/SnapshotOperator.cs'
                'module/core/operation/operate/dotnet/Xmip.Surface/RunHeader.cs'
                'module/core/operation/operate/dotnet/Xmip.Surface/NodeCapability.cs'
                'module/core/operation/operate/dotnet/Xmip.Surface/ScopeIndex.cs'
                'module/core/operation/operate/dotnet/Xmip.Surface/ScopeTree.cs'
                'module/core/operation/cli/src/command/measure.rs'
                'module/core/operation/gui/src/Xmip.Gui/Pages/Cluster.razor'
                'module/core/operation/gui/src/Xmip.Gui/Pages/Configuration.razor')) {
            Get-Content -Raw -LiteralPath (Join-Path -Path $root -ChildPath $copy) |
                Should-NotMatchString $words -Because "$copy calls the runtime for them"
        }
    }

    It 'says what nodes with no role will do, and does not refuse it' {
        # ADR-0055 clause 5: running whole tests is a real answer, and it is
        # not what someone naming three nodes is likely to have meant. Said
        # before anything spawns, naming both ways to split the path.
        InModuleScope Xmip -Parameters @{ Stage = $script:Stage } {
            param($Stage)

            [string[]] $three = @($Stage.receive, $Stage.process, $Stage.send)
            [string] $said = Get-XmipNodeRoleWarning -Nodes $three

            $said | Should-BeLikeString "*None of $($three -join ', ') declares a role*"
            $said | Should-BeLikeString '*-NodeRole*'
            $said | Should-BeLikeString '*omit -Nodes*'

            # Nothing to say: a role declared, a run without RoundTrip, or
            # no nodes named at all.
            [string] $r = $Stage.receive
            Get-XmipNodeRoleWarning -Nodes $r -NodeRole @{ $r = 'receiving' } |
                Should-Be ''
            Get-XmipNodeRoleWarning -Nodes $three[0, 1] -Test 'HeavyPayload' | Should-Be ''
            Get-XmipNodeRoleWarning | Should-Be ''
        }

        # A node the Reference Environment declares takes the roles it
        # declares there (ADR-0028, amendment 2026-10-21), so nothing is said;
        # nodes it does not declare declare none, and that is said.
        [string[]] $declared = @($script:Stage.receive, $script:Stage.process,
            $script:Stage.send)
        [hashtable] $door = @{ Nodes = $declared }
        $null = Start-XmipTest @door -WhatIf -WarningVariable quiet
        "$quiet" | Should-NotBeLikeString '*declares a role*'

        $door.Nodes = @($declared | ForEach-Object { "$_-undeclared" })
        $null = Start-XmipTest @door -WhatIf -WarningVariable said
        "$said" | Should-BeLikeString '*declares a role*'
    }

    It 'refuses RoundTrip whose nodes leave a role undeclared, before anything starts' {
        # The path is receive to process to send between the node processes,
        # and the refusal names the role nobody declared, never a letter.
        InModuleScope Xmip -Parameters $script:Named {
            param($Cluster, $Stage)

            # The stages' nodes, and a second node for each built from its name.
            [string] $r = $Stage.receive
            [string] $p = $Stage.process
            [string] $s = $Stage.send
            [string] $r2 = "${r}2"
            $whole = @{ $r = 'receiving'; $p = 'work-processing'; $s = 'sending' }
            $half = @{ $r = 'receiving'; $r2 = 'receiving'; $s = 'sending' }

            $six = @{
                Nodes    = @($r, $r2, $p, "${p}2", $s, "${s}2")
                Test     = 'RoundTrip'
                NodeRole = $whole + @{
                    $r2 = 'receiving'; "${p}2" = 'work-processing'; "${s}2" = 'sending'
                }
            }
            Get-XmipNodeRoleRefusal @six | Should-Be ''

            # The signpost an operator meets most often now that a name says
            # nothing: it names the role nobody declared and both ways
            # to declare one.
            $short = @{
                Nodes = @($r, $r2, $s); Test = 'RoundTrip'; NodeRole = $half
            }
            [string] $said = Get-XmipNodeRoleRefusal @short

            $said | Should-BeLikeString (
                'REFUSED. RoundTrip across nodes*no node declares work-processing.*')
            $said | Should-BeLikeString '*-NodeRole*'
            $said | Should-BeLikeString '*omit -Nodes*'

            $one = @{ Nodes = @($r); NodeRole = @{ $r = 'receiving' } }
            Get-XmipNodeRoleRefusal @one |
                Should-BeLikeString '*declares work-processing or sending.*'
            Get-XmipNodeRoleRefusal @one -Test 'roundtrip', 'Filing' |
                Should-BeLikeString 'REFUSED.*'

            # Named for nothing, but declaring the whole path: no refusal.
            $named = @{ Nodes = @($r, $p, $s); NodeRole = $whole }
            Get-XmipNodeRoleRefusal @named | Should-Be ''

            # One node declaring the three stage roles is the whole path in one
            # process: no refusal.
            $three = @{
                Nodes = @($r, $p); NodeRole = @{ $r = 'receiving,work-processing,sending' }
            }
            Get-XmipNodeRoleRefusal @three | Should-Be ''

            # Not RoundTrip, nothing declared, or no nodes: nothing to refuse.
            # A node with no role stated declares nothing, so it is the third case.
            Get-XmipNodeRoleRefusal -Nodes $r -Test 'HeavyPayload' | Should-Be ''
            Get-XmipNodeRoleRefusal -Nodes $r | Should-Be ''
            Get-XmipNodeRoleRefusal -Nodes $Cluster.Nodes | Should-Be ''
            Get-XmipNodeRoleRefusal -Nodes @() | Should-Be ''
            Get-XmipNodeRoleRefusal | Should-Be ''

            $chosen = @{
                Nodes = @($r, $s); NodeRole = @{ $r = 'receiving'; $s = 'sending' }; Named = $true
            }
            Get-XmipNodeSelectionRefusal @chosen |
                Should-BeLikeString '*no node declares work-processing.*'
        }

        [string] $r = $script:Stage.receive
        [string] $s = $script:Stage.send
        [hashtable] $door = @{
            Test        = 'RoundTrip'
            Nodes       = @($r, $s)
            NodeRole    = @{ $r = 'receiving'; $s = 'sending' }
            ErrorAction = 'Stop'
        }

        { Start-XmipTest @door } |
            Should-Throw -ExceptionMessage (
                'REFUSED. RoundTrip across nodes*declares work-processing.*')
    }

    It 'defaults to Chaos while Panic and other named levels require selection' {
        # The owner, 2026-09-19: "Omitted -Stress, Omitted -Nodes means bring
        # it all", and asked which, he chose the hardest level over every
        # level in turn (ADR-0059, amendment). An omitted selector is the most
        # the rig can give, not a cautious default.
        $ast = (Get-Command -Name Start-XmipTest).ScriptBlock.Ast
        $stress = $ast.Body.ParamBlock.Parameters |
            Where-Object { $_.Name.VariablePath.UserPath -eq 'Stress' }

        $stress.DefaultValue.Value | Should-Be 'Chaos'

        $offered = $stress.Attributes |
            Where-Object { $_.TypeName.Name -eq 'ValidateSet' } |
            Select-Object -First 1

        [string[]] $levels = 'Normal', 'Brutal', 'Chaos', 'Panic'
        @($offered.PositionalArguments | ForEach-Object { $_.Value }) |
            Should-BeCollection $levels -Because (
                'a level still pins')
    }

    It 'takes the test cluster''s nodes as configured when -Nodes is omitted' {
        # The owner, 2026-10-03: parameters and configuration, xmip.toml. An
        # omitted -Nodes is the test cluster's file as it is, every node
        # declaring the roles its roles key says, and asked as named nodes
        # are: the estate's test cluster covers the path and refuses nothing.
        InModuleScope Xmip -Parameters $script:Named {
            param($Cluster, $Stage)

            $read = Read-XmipTestCluster -Path (Get-XmipTestClusterPath)
            $declared = @{}
            $read.Role.Keys | ForEach-Object { $declared[$_] = $read.Role[$_] }

            $read.Nodes | Should-BeCollection $Cluster.Nodes
            $declared[$Stage.receive] | Should-Be 'receiving'
            Get-XmipNodeRoleRefusal -Nodes $read.Nodes -Test 'RoundTrip' -NodeRole $declared |
                Should-Be ''
        }

        # The record says the nodes and the file they came from, never an
        # empty list: an operator who typed no -Nodes can read what they got.
        [string] $door = Get-XmipStartSource

        $door | Should-MatchString '(?m)^\s*nodes\s+= @\(\$Nodes\)\s*$'
        $door | Should-MatchString "node_names\s+= .+\? 'named' : 'configured'"
        $door | Should-MatchString '(?m)^\s*cluster_file\s+= \$clusterFile\s*$'
    }

    It 'refuses Node capabilities for a node that was not named a node' {
        [string] $r = $script:Stage.receive
        [string] $p = $script:Stage.process

        { Start-XmipTest -Nodes $r -NodeCapability @{ $p = 'online' } -ErrorAction Stop } |
            Should-Throw -ExceptionMessage '*-Nodes does not*'
        { Start-XmipTest -NodeCapability @{ $r = 'online' } -ErrorAction Stop } |
            Should-Throw -ExceptionMessage '*name them all*'
        { Start-XmipTestNode -Nodes $r -NodeCapability @{ $p = 'online' } -ErrorAction Stop } |
            Should-Throw -ExceptionMessage '*-Nodes does not*'
    }

    It 'writes each node''s Node capabilities into the run''s cluster file, online among them' {
        InModuleScope Xmip -Parameters @{ Stage = $script:Stage } {
            param($Stage)

            [string] $r = $Stage.receive
            [string] $s = $Stage.send
            [string] $area = Join-Path -Path $TestDrive -ChildPath 'capable'
            [hashtable] $stated = @{ $r = 'online, firewall-party-x' }
            [hashtable] $capable =
            Join-XmipNodeCapability -Nodes $r, $s -Declared @{} -NodeCapability $stated
            [hashtable] $typed = @{ Nodes = @($r, $s); NodeCapability = $capable; Path = $area }
            [string] $file = Write-XmipTestCluster @typed
            $read = Read-XmipTestCluster -Path $file

            @($read.Capability[$r]) | Should-BeCollection @('online', 'firewall-party-x')
            $read.Capability[$s] | Should-BeNull
            Get-XmipNodeCapabilityEntry -Capability $read.Capability |
                Should-Be "$r=online+firewall-party-x"
        }
    }

    It 'carries the Storage nodes listed into the run''s cluster file, in their order' {
        # The owner, 2026-11-25: "Also the DS2 standby node is not shown". The
        # run's file lists the Storage nodes of the run in the order the System
        # Tests' file lists them, so the roll's drawing says each one's place
        # and stands the configured primary first, never the first by its name
        # (ADR-0052, amendment 2026-11-25); a node not of the run is left out,
        # and a run with none lists none.
        InModuleScope Xmip -Parameters $script:Named {
            param($Cluster, $Stage)

            [string[]] $storing = @($Cluster.Nodes | Where-Object {
                    @($Cluster.Role[$_] -split '[,+ ]+') -contains 'storage'
                })
            $storing.Count | Should-BeGreaterThanOrEqual 2
            [string] $first = $storing[0]
            [string] $second = $storing[1]
            [string] $r = $Stage.receive
            [string] $area = Join-Path -Path $TestDrive -ChildPath 'storing'
            [hashtable] $typed = @{
                Nodes   = @($r, $first, $second)
                Storage = @("${second}:7443", "${first}:7443", 'not-of-the-run:7443')
                Path    = $area
            }

            [string] $file = Write-XmipTestCluster @typed
            (Read-XmipTestCluster -Path $file).Storage |
                Should-BeCollection @("${second}:7443", "${first}:7443")

            $typed.Nodes = @($r)
            $file = Write-XmipTestCluster @typed
            (Read-XmipTestCluster -Path $file).Storage | Should-BeNull

            # What the roll reads is what the System Tests' file lists.
            (Read-XmipSystemTestCluster).Storage | Should-NotBeNull
        }
    }

    It 'reads every variable the roll documents' {
        # roll.rs, environment.rs and switch.rs are the source of the names; a
        # variable the roll reads that no parameter can set is a switch an
        # operator cannot reach from PowerShell.
        [string] $roll = @(
            'test/core/system-test/src/bin/roll.rs'
            'test/core/system-test/src/environment.rs'
        ) | ForEach-Object { Get-Content -Raw (Join-Path -Path $script:Root -ChildPath $_) }
        [string[]] $documented = @(
            [regex]::Matches($roll, 'XMIP_SYSTEM_TEST_[A-Z_]+') |
                ForEach-Object { $_.Value } |
                Sort-Object -Unique |
                Where-Object { $_ -ne 'XMIP_SYSTEM_TEST_NODE' }
        )
        [string] $file =
        Join-Path -Path $script:Root -ChildPath 'Xmip/New-XmipSystemTestEnvironment.ps1'
        [string] $builder = Get-Content -Raw -LiteralPath $file

        foreach ($variable in $documented) {
            $builder | Should-MatchString $variable -Because "the roll reads $variable"
        }
    }
}

Describe 'A suite carries its provider' {
    It 'reads a third party''s signed declaration and makes room for its suite' {
        # ADR-0059, and the point of the whole change: a third party adds a
        # suite by dropping a file, with no edit to Xmip's own source, named
        # <Provider>.Xmip.<Purpose> and signed (the owner, 2026-12-08).
        # Example is a stand-in token and not a company: the estate names
        # no placeholder company (ADR-0059, amendment 2026-09-20).
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param($Area)

            [string] $area = Join-Path -Path $Area -ChildPath 'suite'
            $null = New-Item -ItemType Directory -Path $area
            Set-Content -LiteralPath (
                Join-Path -Path $area -ChildPath 'example.toml') -Encoding utf8 -Value @(
                'provider = "Example"'
                'purpose = "Research"'
                'command = "Start-ExampleXmipTest"'
            )
            Mock Test-XmipTestSuiteSigned { '' }

            [object[]] $known = @(Get-XmipTestSuite -Path $area)

            @($known | ForEach-Object { $_.Name }) |
                Should-BeCollection @('Xmip.Test.System', 'Xmip.Test.Estate', 'Xmip.Test.Module',
                    'Example.Xmip.Research')
            $known[3].Kind | Should-Be 'command'
            $known[3].Command | Should-Be 'Start-ExampleXmipTest'
            $known[3].Provider | Should-Be 'Example'
            Get-XmipTestSuiteRefusal -Name 'example.xmip.research' -Known $known |
                Should-Be ''
        }
    }

    It 'holds a declaration to its detached signature, by a certificate this computer trusts' {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param($Area)

            [string] $area = Join-Path -Path $Area -ChildPath 'signed'
            $null = New-Item -ItemType Directory -Path $area
            [string] $file = Join-Path -Path $area -ChildPath 'example.toml'
            Set-Content -LiteralPath $file -Encoding utf8 -Value @(
                'provider = "Example"', 'purpose = "Research"', 'command = "Start-ExampleXmipTest"'
            )

            # A signer of the test's own, as a third party signs with its own.
            [type] $request = [System.Security.Cryptography.X509Certificates.CertificateRequest]
            $asked = $request::new('CN=Example', [System.Security.Cryptography.ECDsa]::Create(),
                [System.Security.Cryptography.HashAlgorithmName]::SHA256)
            [DateTimeOffset] $now = [DateTimeOffset]::UtcNow
            $signer = $asked.CreateSelfSigned($now.AddDays(-1), $now.AddDays(1))
            $content = [System.Security.Cryptography.Pkcs.ContentInfo]::new(
                [System.IO.File]::ReadAllBytes($file))
            $cms = [System.Security.Cryptography.Pkcs.SignedCms]::new($content, $true)
            $cms.ComputeSignature([System.Security.Cryptography.Pkcs.CmsSigner]::new($signer))
            [System.IO.File]::WriteAllBytes("$file.p7s", $cms.Encode())

            Test-XmipTestSuiteSigned -Path $file -Anchor $signer | Should-Be ''
            Test-XmipTestSuiteSigned -Path $file |
                Should-BeLikeString '*its signer, CN=Example, is not trusted here*'

            # Unsigned, its suite is not there, and asking for it is refused
            # as for a suite nobody declared.
            [object[]] $known = @(
                Get-XmipTestSuite -Path $area -WarningVariable said -WarningAction SilentlyContinue
            )
            "$said" | Should-BeLikeString "*REFUSED. $file is not signed: its signer*"
            @($known | Where-Object -Property Provider -EQ -Value 'Example') |
                Should-BeCollection -Count 0

            Add-Content -LiteralPath $file -Value 'command = "Start-Another"'
            Test-XmipTestSuiteSigned -Path $file -Anchor $signer |
                Should-BeLikeString '*its signature does not hold over the file*'

            Remove-Item -LiteralPath "$file.p7s"
            Test-XmipTestSuiteSigned -Path $file -Anchor $signer |
                Should-Be "no signature, $file.p7s"
        }
    }

    It 'warns a half-written declaration, or one claiming Xmip''s, by name and keeps the rest' {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param($Area)

            [string] $area = Join-Path -Path $Area -ChildPath 'bad'
            $null = New-Item -ItemType Directory -Path $area
            [string] $file = Join-Path -Path $area -ChildPath 'half.toml'
            Mock Test-XmipTestSuiteSigned { '' }

            # Each declaration, and the words it is refused in: an
            # installation's one Estate and one Module suite are Xmip's.
            [object[]] $cases = @(
                , @('*declares no command*', 'provider = "Example"', 'purpose = "Research"')
                , @('*declares no purpose*', 'provider = "Example"', 'name = "System"',
                    'command = "Start-ExampleXmipTest"')
                , @('*the provider xmip, which is reserved for Xmip itself*',
                    'provider = "xmip"', 'purpose = "Research"', 'command = "Start-X"')
                , @('*the provider Core, which is reserved for Xmip itself*',
                    'provider = "Core"', 'purpose = "Research"', 'command = "Start-X"')
                , @('*declares Example.Xmip.Module, whose purpose is one of Xmip''s own*',
                    'provider = "Example"', 'purpose = "Module"', 'command = "Start-X"')
                , @('*declares Example.Xmip.Estate, whose purpose is one of Xmip''s own*',
                    'provider = "Example"', 'purpose = "Estate"', 'command = "Start-X"')
                , @('*which is not a name*',
                    'provider = "Example Ltd"', 'purpose = "Research"', 'command = "Start-X"')
            )

            foreach ($case in $cases) {
                [string[]] $lines = @($case | Select-Object -Skip 1)
                Set-Content -LiteralPath $file -Encoding utf8 -Value $lines

                [hashtable] $quiet = @{
                    WarningVariable = 'said'
                    WarningAction   = 'SilentlyContinue'
                }
                [object[]] $read = @(Get-XmipTestSuite -Path $area @quiet)
                "$said" | Should-BeLikeString "*REFUSED*$($case[0])"
                @($read | ForEach-Object { $_.Name }) |
                    Should-BeCollection @('Xmip.Test.System', 'Xmip.Test.Estate',
                        'Xmip.Test.Module')
            }
        }
    }

    It 'starts a provider''s suite through the command it declared, and refuses one it has not' {
        InModuleScope Xmip {
            [string] $c = 'Normal'
            [hashtable] $made = @{
                Provider = 'Example'
                Name     = 'Xmip.Research'
                Kind     = 'command'
                Command  = 'Start-ExampleXmipTest'
                Source   = 'example.toml'
            }
            $theirs = New-XmipTestSuite @made

            { Start-XmipProviderSuite -Suite $theirs -Bound @{} -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED. Example.Xmip.Research starts with*'

            # The provider's own command, once this session has it. -Test is
            # handed on only when tests were named: nothing named is the whole
            # suite, and the provider's command is called as it would be by
            # hand for a full run.
            function global:Start-ExampleXmipTest {
                param($Stress, $Test)

                return "example:$Stress`:$($Test -join ',')"
            }

            try {
                [hashtable] $whole = @{ Stress = $c; Test = @() }
                Start-XmipProviderSuite -Suite $theirs -Bound $whole |
                    Should-Be "example:${c}:"

                [hashtable] $named = @{ Stress = $c; Test = @('Smoke') }
                Start-XmipProviderSuite -Suite $theirs -Bound $named |
                    Should-Be "example:${c}:Smoke"
            }
            finally {
                Remove-Item -LiteralPath 'function:global:Start-ExampleXmipTest' -Force
            }
        }
    }

    It 'runs the whole suite when no test is named, for every suite and every provider' {
        # The owner, 2026-09-19: -Suite with -Test excluded means run all
        # tests in the suite. One rule, one place, not two behaviors that
        # happen to agree.
        [string] $source = Get-XmipStartSource

        InModuleScope Xmip -Parameters @{ Source = $source } {
            param([string] $Source)

            Test-XmipWholeSuite | Should-BeTrue
            Test-XmipWholeSuite -Test @() | Should-BeTrue
            Test-XmipWholeSuite -Test @('') | Should-BeTrue
            Test-XmipWholeSuite -Test 'HeavyPayload' | Should-BeFalse

            # System Tests: no scenarios named is every scenario, which the
            # roll reads from the variable being unset.
            $whole = @{ Stress = 'Normal'; Area = 'a' }
            $environment = New-XmipSystemTestEnvironment @whole

            $environment.ContainsKey('XMIP_SYSTEM_TEST_SCENARIOS') | Should-BeFalse
            (New-XmipSystemTestEnvironment @whole -Test HeavyPayload).XMIP_SYSTEM_TEST_SCENARIOS |
                Should-Be 'heavy-payload'

            # Estate: no file named is every *.Test.ps1 under test/, and
            # the same predicate is what decides it there.
            $Source | Should-MatchString 'if \(-not \(Test-XmipWholeSuite -Test \$Test\)\) \{'
        }
    }

    It 'selects tests with wildcards, and -Test * says what omitting it says' {
        # The owner, 2026-09-19: use wild characters for parameters, for
        # instance -Test *. Wildcards and not regular expressions (ADR-0059):
        # Rust.Style is a test name and the dot in it is a dot.
        InModuleScope Xmip {
            [string[]] $seven = @($script:XmipScenarioOfTest.Keys)

            Expand-XmipTestName -Test 'Round*' -Known $seven | Should-BeCollection @('RoundTrip')
            @(Expand-XmipTestName -Test '*' -Known $seven).Count | Should-Be $seven.Count
            Expand-XmipTestName -Test 'Heavy*', 'Heavy*' -Known $seven |
                Should-BeCollection @('HeavyPayload') -Because 'a test named twice runs once'

            # The dot is a dot. Under a regular expression Rust.Style would
            # take RustXStyle with it; under a wildcard it takes only itself.
            [string[]] $files = @('Rust.Style', 'RustXStyle', 'XmipTest')
            Expand-XmipTestName -Test 'Rust.Style' -Known $files |
                Should-BeCollection @('Rust.Style')

            { Expand-XmipTestName -Test 'Nope*' -Known $seven } |
                Should-Throw -ExceptionMessage 'REFUSED. No test matches Nope**RoundTrip*'

            ConvertTo-XmipSystemTestScenario -Test 'Round*' | Should-BeCollection @('round-trip')

            # -Test * is the whole suite, exactly as omitting it is: neither
            # sets XMIP_SYSTEM_TEST_SCENARIOS, which is how the roll is told.
            $whole = @{ Stress = 'Normal'; Area = 'a' }
            $star = New-XmipSystemTestEnvironment @whole -Test '*'
            $none = New-XmipSystemTestEnvironment @whole

            $star.ContainsKey('XMIP_SYSTEM_TEST_SCENARIOS') | Should-BeFalse
            @($star.Keys | Sort-Object) | Should-BeCollection @($none.Keys | Sort-Object)
            Test-XmipWholeSuite -Test '*' | Should-BeTrue
        }
    }

    It 'takes wildcards where a parameter filters, and not where one names' {
        # The owner's rule, 2026-09-19: a filter takes wild characters; a
        # parameter that names what to spawn does not. [SupportsWildcards()]
        # is how a parameter announces it, and Get-Help shows it.
        [hashtable] $filters = @{
            'Start-XmipTest'     = @('Suite', 'Test')
            'Get-XmipTestResult' = @('Test', 'Node', 'Suite')
            'Stop-XmipTest'      = @('Test', 'Suite')
            'Get-XmipTestNode'   = @('Name')
            'Get-XmipProcess'    = @('Name')
        }

        [type] $wild = [System.Management.Automation.SupportsWildcardsAttribute]

        foreach ($command in $filters.Keys) {
            foreach ($parameter in $filters[$command]) {
                $said = (Get-Command -Name $command).Parameters[$parameter].Attributes |
                    Where-Object { $_ -is $wild }

                $said | Should-NotBeNull -Because "$command -$parameter filters"
            }
        }

        # Named, not matched: -Nodes on Start-XmipTest names what to spawn;
        # the cluster is named by its file (ADR-0028, amendment 2026-11-28).
        # -Suite was here until 2026-09-19, on the argument that a
        # wildcard would leave "which provider did I run" unanswerable; the
        # owner struck it — "Filter the -Suite as the -Test parameter" — and
        # a run records its own resolved suite, so the question is answered
        # per run rather than per command (ADR-0059, amendment).
        foreach ($named in @('Nodes')) {
            $said = (Get-Command -Name Start-XmipTest).Parameters[$named].Attributes |
                Where-Object { $_ -is $wild }

            $said | Should-BeNull -Because "-$named names, it does not filter"
        }
    }
}

Describe 'What a node was started with' {
    It 'is what it declared, and no command line is read' {
        # The node binary declares its flags where it starts (ADR-0053), read
        # back by the node through the runtime's library. Until 2026-09-27 this
        # module parsed the node's command line with a copy of its defaults
        # and of the words its flags take.
        InModuleScope Xmip -Parameters $script:Named {
            param($Cluster, $Stage)

            Get-Command -Name 'Read-XmipTestNodeCommandLine' -ErrorAction Ignore |
                Should-BeNull

            [string] $p = $Stage.process
            [string] $location = "$($Cluster.Scope)/node/$p"
            $self = Get-Process -Id $PID
            [hashtable] $declared = @{
                $PID = [ordered]@{
                    name         = "xmip-system-test-$($Cluster.Name)-node-$p"
                    location     = $location
                    purpose      = 'test'
                    node         = $p
                    shared       = 'D:\a b\shared'
                    stress       = 'brutal'
                    rounds       = '0'
                    snapshot     = "D:\a b\$p.xmip"
                    interval_ms  = '500'
                    role         = 'work-processing,sending'
                    capabilities = 'online+erp-direct'
                }
            }

            $node = ConvertTo-XmipTestNode -Process $self -Declared $declared

            $node.Name | Should-Be $p
            $node.Shared | Should-Be 'D:\a b\shared'
            $node.Stress | Should-Be 'brutal'
            $node.Rounds | Should-Be 0
            $node.Snapshot | Should-Be "D:\a b\$p.xmip"
            $node.Interval | Should-Be ([timespan]::FromMilliseconds(500))
            $node.Role | Should-Be 'work-processing,sending'
            $node.Capability | Should-BeCollection @('online', 'erp-direct')
            $node.Location | Should-Be $location
        }
    }

    It 'says nothing for a node that declared nothing, rather than a guess' {
        InModuleScope Xmip {
            $node = ConvertTo-XmipTestNode -Process (Get-Process -Id $PID) -Declared @{}

            $node.Name | Should-BeNull
            $node.Interval | Should-BeNull
            $node.Capability | Should-BeCollection -Count 0
            $node.Role | Should-Be ''
        }
    }
}

Describe 'What a run says' {
    BeforeAll {
        # The claim is the work-processing node's, the receive stage the
        # receiving node's.
        [string] $scope = $script:Cluster.Scope
        [string] $claimed = $script:Stage.process
        [string] $receiver = $script:Stage.receive
        $script:Snapshot =
        Join-Path -Path $TestDrive -ChildPath "$($script:Cluster.Name)-snapshot.xmip"
        @"
source = "System Tests"
node = "$scope"

[[records]]
scope = "$scope/round-trip/ReceiveLocation/tcp/json"
state = "fine"
severity = 0
evidence = "12 rounds, all whole"
observed_unix_nanos = 1789208338038783900

[[records]]
scope = "$scope/node/$claimed/exclusive-claim/file/parallel"
state = "done"
severity = 90
evidence = "claimed twice"
observed_unix_nanos = 1789208338038783900

[[records]]
scope = "$scope/node/$receiver/ReceiveLocation/tcp/json"
state = "fine"
severity = 0
evidence = "12/12 rounds passed"
observed_unix_nanos = 1789208338038783900

[[records]]
scope = "$scope/node"
state = "stressed"
severity = 40
evidence = "$claimed restarted once"
observed_unix_nanos = 1789208338038783900
"@ | Set-Content -LiteralPath $script:Snapshot -Encoding utf8
    }

    It 'splits a scope into scenario, node, transport and contract' {
        [object[]] $results = @(Get-XmipTestResult -Path $script:Snapshot)

        $results.Count | Should-Be 4

        $roundTrip = $results | Where-Object { $_.Scenario -eq 'round-trip' -and $_.Node -eq '' }
        $roundTrip.Test | Should-Be 'RoundTrip'
        $roundTrip.Transport | Should-Be 'tcp'
        $roundTrip.Contract | Should-Be 'json'
        $roundTrip.Node | Should-Be ''

        $claim = $results | Where-Object -Property Scenario -EQ -Value 'exclusive-claim'
        $claim.Node | Should-Be $script:Stage.process
        $claim.Transport | Should-Be 'file'
        $claim.Contract | Should-Be 'parallel'

        # A role node's stage is RoundTrip's, published under the node at the
        # kind its stage configures, the stage read from that kind.
        $received = $results | Where-Object -Property Node -EQ -Value $script:Stage.receive
        $received.Test | Should-Be 'RoundTrip'
        $received.Stage | Should-Be 'receive'
        $received.Transport | Should-Be 'tcp'
        $received.Contract | Should-Be 'json'

        # The cluster's rollup of its nodes is no node's record.
        $rollup = $results | Where-Object -Property Scenario -EQ -Value 'node'
        $rollup.Node | Should-Be ''
        $rollup.Transport | Should-Be ''
    }

    It 'reads a served run: one row, the verdict of the run''s test, never a node''s own' {
        # ADR-0028, amendment 2026-11-11: a run that reads every node carries
        # the configured flows, and Carried's verdict sits beneath the Receive
        # Location on the node it is placed on, itself beneath its Receive
        # Port, each by kind and its name percent-encoded (ADR-0027, amendment
        # 2026-12-09).
        [string] $scope = $script:Cluster.Scope
        [string] $node = $script:Stage.receive
        [string] $area = Join-Path -Path $TestDrive -ChildPath 'served'
        $null = New-Item -ItemType Directory -Force -Path $area
        [string] $served = Join-Path -Path $area -ChildPath "$($script:Cluster.Name)-snapshot.xmip"
        [string] $location = "$scope/node/$node/ReceivePort/Sales%20orders/" +
        'ReceiveLocation/Sales%20orders%20from%20Party-A'
        @"
source = "System Tests"
node = "$scope"

[run]
cluster = "$($script:Cluster.Name)"
tests = ["Carried"]
real = ["$node"]

[[records]]
scope = "$location/delivery"
state = "stressed"
severity = 60
evidence = "a document no Subscription takes was dropped this turn"
observed_unix_nanos = 1789208338038783900

[[records]]
scope = "$location"
state = "fine"
severity = 0
evidence = "started at C:/drop"
observed_unix_nanos = 1789208338038783900
"@ | Set-Content -LiteralPath $served -Encoding utf8

        [object[]] $results = @(Get-XmipTestResult -Path $served)

        # Exactly one row: the run's test's verdict. The node's own record of
        # its Receive Location is the product's, no test result at all.
        $results.Count | Should-Be 1 -Because 'a read node''s own record is no test result'
        $carried = $results[0]
        $carried.Test | Should-Be 'Carried'
        $carried.Node | Should-Be $node
        $carried.Stage | Should-Be 'receive'
        $carried.Location | Should-Be 'Sales orders from Party-A'
        $carried.Scenario | Should-Be 'delivery' -Because 'the leaf the record carries'
        $carried.Transport | Should-Be ''
        $carried.State | Should-Be 'stressed'

        # Nothing is read by name: another test and another leaf read the
        # same way, from the run and the record alone.
        (Get-Content -LiteralPath $served -Raw).
        Replace('tests = ["Carried"]', 'tests = ["Renamed"]').
        Replace('/delivery"', '/verdict"') | Set-Content -LiteralPath $served -Encoding utf8
        [object[]] $renamed = @(Get-XmipTestResult -Path $served)
        $renamed.Count | Should-Be 1
        $renamed[0].Test | Should-Be 'Renamed'
        $renamed[0].Scenario | Should-Be 'verdict'
    }

    It 'says a served run''s tests from its snapshot, never what the start record asked' {
        # ADR-0028, amendment 2026-11-11: an unnamed run asked for nothing,
        # and a run that reads its nodes runs Carried alone.
        [string] $node = $script:Stage.receive
        [string] $area = Join-Path -Path $TestDrive -ChildPath 'status'
        $null = New-Item -ItemType Directory -Force -Path $area
        [string] $served = Join-Path -Path $area -ChildPath "$($script:Cluster.Name)-snapshot.xmip"
        @"
source = "System Tests"
node = "$($script:Cluster.Scope)"

[run]
cluster = "$($script:Cluster.Name)"
tests = ["Carried"]
real = ["$node"]
"@ | Set-Content -LiteralPath $served -Encoding utf8

        InModuleScope Xmip -Parameters @{ Served = $served; Node = $node } {
            Import-XmipOperatorModule
            $run = Get-XmipTestRun -Snapshot $Served
            @($run.Tests) | Should-BeCollection @('Carried')
            @($run.RealNodes) | Should-BeCollection @($Node)
            Get-XmipTestRun -Snapshot (Join-Path -Path $Served -ChildPath 'none') |
                Should-BeNull
        }
    }

    It 'filters by test and by node, and names the worst' {
        @(Get-XmipTestResult -Path $script:Snapshot -Test RoundTrip).Count | Should-Be 2
        # A wildcard over each node's first letter picks that node alone.
        [string] $claimed = "$($script:Stage.process[0])*"
        [string] $receiver = "$($script:Stage.receive[0])*"

        @(Get-XmipTestResult -Path $script:Snapshot -Node $claimed).Count | Should-Be 1
        @(Get-XmipTestResult -Path $script:Snapshot -Node $receiver).Count | Should-Be 1
        (Get-XmipTestResult -Path $script:Snapshot -Worst).State | Should-Be 'done'
    }

    It 'names the worst by mood before severity, as every surface does' {
        # It sorted by severity alone, so a stressed leaf at 95 outranked a
        # done one at 90 here and nowhere else (found 2026-09-24).
        [string] $louder = Join-Path -Path $TestDrive -ChildPath 'louder'
        $null = New-Item -ItemType Directory -Path $louder
        [string] $copy = Join-Path -Path $louder -ChildPath (Split-Path -Leaf $script:Snapshot)
        (Get-Content -LiteralPath $script:Snapshot -Raw) -replace 'severity = 40', 'severity = 95' |
            Set-Content -LiteralPath $copy -Encoding utf8

        (Get-XmipTestResult -Path $louder -Worst).State | Should-Be 'done'
    }

    It 'reads the snapshot and ranks the worst through the surface, keeping no copy' {
        # The owner, 2026-09-24: code is placed once. The snapshot reader is
        # SnapshotOperator's and the worst-first order the runtime's
        # (observe::Standing, called through ScopeTree.Worst); this module
        # parses no snapshot and ranks no mood of its own.
        [string] $script = Get-Content -Raw -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath (
                '../Xmip/Get-XmipTestResult.ps1'))

        $script | Should-NotMatchString 'ConvertFrom-Toml|\$moods|''holding'''
        $script | Should-MatchString 'SnapshotOperator'
        $script | Should-MatchString 'ScopeTree\]::Worst'

        InModuleScope Xmip -Parameters @{ Snapshot = $script:Snapshot } {
            param($Snapshot)

            $surface = [Xmip.Surface.SnapshotOperator]::new($Snapshot)
            $all = $surface.Health([Xmip.Surface.ScopeTree]::Root)

            (Get-XmipTestResult -Path $Snapshot -Worst).Scope |
                Should-Be ([Xmip.Surface.ScopeTree]::Worst($all).Scope)
        }
    }

    It 'takes a wildcard where it takes a test name' {
        # The owner, 2026-09-19: wild characters on a filter parameter.
        @(Get-XmipTestResult -Path $script:Snapshot -Test 'Round*').Count | Should-Be 2
        @(Get-XmipTestResult -Path $script:Snapshot -Test '*').Count | Should-Be 4
        @(Get-XmipTestResult -Path $script:Snapshot -Test 'Exclusive*', 'node').Count |
            Should-Be 2
        @(Get-XmipTestResult -Path $script:Snapshot -Test 'Nope*').Count | Should-Be 0
    }

    It 'takes the directory the snapshot is in' {
        @(Get-XmipTestResult -Path $TestDrive).Count | Should-Be 4
    }

    It 'refuses to guess between two clusters in one directory' {
        [string] $two = Join-Path -Path $TestDrive -ChildPath 'two'
        $null = New-Item -ItemType Directory -Path $two
        [string[]] $files = @($script:Cluster.Name, "$($script:Cluster.Name)2") |
            ForEach-Object { "$_-snapshot.xmip" }

        foreach ($file in $files) {
            Copy-Item -Path $script:Snapshot -Destination (Join-Path -Path $two -ChildPath $file)
        }

        # The refusal's words are what is tested, whatever its type.
        [string] $said = try {
            Get-XmipTestResult -Path $two -ErrorAction Stop
        }
        catch {
            "$_"
        }

        foreach ($file in $files) {
            $said | Should-BeLikeString "*$file*"
        }
    }

    It 'says where a snapshot should be when there is none' {
        { Get-XmipTestResult -Path (
                Join-Path -Path $TestDrive -ChildPath 'nowhere') -ErrorAction Stop } |
            Should-Throw -ExceptionMessage '*No snapshot*'
    }
}

Describe 'A cluster rolls once' {
    It 'finds the roll already running as a cluster, and none for another name' {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive; Name = $script:Cluster.Name } {
            param($Area, $Name)

            # 2026-09-18: three rolls of one cluster overwrote one another's
            # snapshot. One record spells the suite as this morning wrote it
            # and one as the estate writes it now: a run is found by its
            # cluster, and an older record still reads (ADR-0059, 2026-09-20).
            # The names hold one another: the test cluster's is the end of
            # the first, which begins the second.
            [string] $one = "$($Name[0])$Name"
            [string] $ten = "${one}0"
            Set-Content -LiteralPath (
                Join-Path -Path $Area -ChildPath 'roll-4242.toml') -Encoding utf8 -Value @(
                'suite = "ReferenceEnvironment"'
                "cluster = `"$one`""
                'pid = 4242'
            )
            Set-Content -LiteralPath (
                Join-Path -Path $Area -ChildPath 'roll-4343.toml') -Encoding utf8 -Value @(
                'suite = "Xmip.Test.System"'
                "cluster = `"$ten`""
                'pid = 4343'
            )

            # Both rolls run; a record whose roll ended rolls nothing.
            Mock -CommandName Test-XmipRollAlive -MockWith { $true }
            @(Get-XmipSystemTestRolling -Path $Area -Cluster $one) | Should-BeCollection @(4242)
            @(Get-XmipSystemTestRolling -Path $Area -Cluster $ten) | Should-BeCollection @(4343)
            @(Get-XmipSystemTestRolling -Path $Area -Cluster $Name).Count | Should-Be 0

            Mock -CommandName Test-XmipRollAlive -MockWith { $false }
            @(Get-XmipSystemTestRolling -Path $Area -Cluster $one).Count | Should-Be 0
            Remove-Item -LiteralPath (Join-Path -Path $Area -ChildPath 'roll-4242.toml'), (
                Join-Path -Path $Area -ChildPath 'roll-4343.toml')
        }
    }

    It 'refuses a second roll of the cluster on this computer, whatever area started the first' {
        # The file names the cluster, so two rolls of one file are one cluster
        # twice and its nodes' local endpoints would collide (ADR-0028,
        # amendment 2026-11-28): found by the process names, never by a record.
        [hashtable] $given = @{
            Area = (Join-Path -Path $TestDrive -ChildPath 'once'); Cluster = $script:Cluster.Name
        }

        InModuleScope Xmip -Parameters $given {
            param($Area, $Cluster)

            Mock -CommandName Get-Process -MockWith {
                $script:Asked = @($Name)
                [pscustomobject]@{ Id = 5151 }
            }
            @(Get-XmipClusterRollingHere -Cluster $Cluster) | Should-BeCollection @(5151)
            $script:Asked | Should-BeCollection @(
                "xmip-system-test-$Cluster-roll", "xmip-system-test-$Cluster-cluster")
            Mock -CommandName Get-Process -MockWith { }
            @(Get-XmipClusterRollingHere -Cluster $Cluster).Count | Should-Be 0

            Mock -CommandName Start-XmipSystemTestBuild -MockWith { throw 'built' }
            Mock -CommandName Get-XmipClusterRollingHere -MockWith { 5151 }
            [hashtable] $second = @{
                Suite = 'Xmip.Test.System'; Path = $Area; ErrorAction = 'Stop'
            }
            { Start-XmipTest @second } |
                Should-Throw -ExceptionMessage (
                    "*REFUSED: cluster $Cluster already rolls or builds on this computer as pid " +
                    "5151*xmip-$Cluster-<node>, would collide*")
            Should-NotInvoke Start-XmipSystemTestBuild
        }
    }
}

Describe 'A roll that ended is listed from its record' {
    # Open problem 175: a roll left Get-XmipTestStatus with its process, and
    # its verdict was in its log and its snapshot alone.
    It 'says it ended and its worst in words, until its cluster starts again' {
        [hashtable] $given = @{
            Name  = $script:Cluster.Name
            Scope = $script:Cluster.Scope
            Node  = $script:Stage.receive
        }

        InModuleScope Xmip -Parameters $given {
            param($Name, $Scope, $Node)

            [string] $area = Join-Path -Path $TestDrive -ChildPath 'ended'
            $null = New-Item -ItemType Directory -Force -Path $area
            [string] $ended = "${Name}E"
            [string] $other = "${Name}F"
            [string] $published = Join-Path -Path $area -ChildPath "$ended-snapshot.xmip"
            [string] $snapshot = @"
source = "System Tests"
node = "$Scope"

[run]
cluster = "$ended"
tests = ["Carried"]
real = ["$Node"]

[[records]]
scope = "$Scope/node/$Node/ReceiveLocation/Sales%20orders%20from%20Party-A/delivery"
state = "stressed"
severity = 60
evidence = "a document no Subscription takes was dropped this turn"
observed_unix_nanos = 1789208338038783900
"@
            Set-Content -LiteralPath $published -Encoding utf8 -Value $snapshot
            [string] $copy = Join-Path -Path $area -ChildPath "$other-snapshot.xmip"
            Set-Content -LiteralPath $copy -Encoding utf8 -Value $snapshot
            [datetime] $began = (Get-Item -LiteralPath $published).LastWriteTime.AddMinutes(-5)

            [hashtable[]] $rolls = @(
                @{ Id = 4646; Cluster = $ended }
                @{ Id = 4747; Cluster = $other }
            )

            foreach ($roll in $rolls) {
                [string] $record = Join-Path -Path $area -ChildPath "roll-$($roll.Id).toml"
                [string] $snapshot =
                Join-Path -Path $area -ChildPath "$($roll.Cluster)-snapshot.xmip"
                Set-Content -LiteralPath $record -Encoding utf8 -Value @(
                    'suite = "Xmip.Test.System"'
                    "cluster = `"$($roll.Cluster)`""
                    "pid = $($roll.Id)"
                    "started = `"$($began.AddSeconds($roll.Id - 4646).ToString('o'))`""
                    "nodes = [`"$Node`"]"
                    "snapshot = '$snapshot'"
                )
            }

            # No roll runs: both records are rolls that ended.
            Mock -CommandName Get-XmipSystemTestProcess -MockWith { }
            Mock -CommandName Get-XmipTestNode -MockWith { }

            $row = Get-XmipTestStatus -Path $area | Where-Object -Property Cluster -EQ -Value $ended
            $row.Kind | Should-Be 'roll'
            $row.State | Should-Be 'ended'
            $row.Id | Should-Be 4646
            $row.Worst | Should-Be 'stressed' -Because 'the worst of the snapshot it published'
            @($row.Nodes) | Should-BeCollection @($Node)
            $row.Fault | Should-BeNull

            # A snapshot older than the roll is an earlier roll's.
            (Get-Item -LiteralPath $published).LastWriteTime = $began.AddMinutes(-1)
            $early = Get-XmipTestStatus -Path $area |
                Where-Object -Property Cluster -EQ -Value $ended
            $early.Worst | Should-BeNull
            $early.Fault | Should-BeLikeString '*ended before it published*'

            # Two clusters' snapshots in one area: the roll started last says which.
            Get-XmipLatestRollSnapshot -Path $area |
                Should-Be (Join-Path -Path $area -ChildPath "$other-snapshot.xmip")
            (Get-XmipTestResult -Path $area -Worst).State | Should-Be 'stressed'
            Mock -CommandName Get-XmipLatestRollSnapshot -MockWith { '' }
            { Get-XmipTestResult -Path $area -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*2 clusters*'

            # Nothing of it is stopped: its pid may be another process's now.
            Mock -CommandName Get-XmipTestStatus -MockWith {
                [PSCustomObject]@{
                    Id = 4646; Kind = 'roll'; State = 'ended'; Suite = 'Xmip.Test.System'
                }
            }
            { Stop-XmipTest -Id 4646 -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED*run 4646 has ended; there is nothing*'

            # Starting its cluster again clears its record, and no other's.
            Remove-XmipSystemTestStaleRecord -Path $area -Cluster $ended
            Test-Path -LiteralPath (Join-Path -Path $area -ChildPath 'roll-4646.toml') |
                Should-BeFalse
            Test-Path -LiteralPath (Join-Path -Path $area -ChildPath 'roll-4747.toml') |
                Should-BeTrue
        }
    }
}

Describe 'What a web host reads' {
    It 'is read back from its command line' {
        InModuleScope Xmip {
            [string] $line = 'xmip-gui-web.exe ' +
            '--Kestrel:Endpoints:Http:Url=http://127.0.0.1:5087 ' +
            '--Xmip:Surface=snapshot "--Xmip:Snapshot=D:\a b\snapshot.xmip"'

            Read-XmipOperationWebArgument -CommandLine $line -Name 'Kestrel:Endpoints:Http:Url' |
                Should-Be 'http://127.0.0.1:5087'
            Read-XmipOperationWebArgument -CommandLine $line -Name 'Xmip:Surface' |
                Should-Be 'snapshot'
            Read-XmipOperationWebArgument -CommandLine $line -Name 'Xmip:Role' | Should-Be ''
        }
    }

    It 'is told one surface per cluster, each of its own kind, and read back so' {
        # The design approved 2026-11-12, section 3.4: a cluster local at the
        # node that gathers its view beside a cluster a snapshot.
        InModuleScope Xmip {
            $named = @{ Local = 'xmip-gathering'; Snapshot = 'D:\a b\other.xmip' }
            [string[]] $told = @(Get-XmipOperationWebClusterArgument @named)

            $told | Should-BeCollection @(
                '--Xmip:Clusters:0:Surface=local'
                '--Xmip:Clusters:0:Local=xmip-gathering'
                '--Xmip:Clusters:1:Surface=snapshot'
                '--Xmip:Clusters:1:Snapshot=D:\a b\other.xmip'
            )

            [string] $line = 'xmip-gui-web.exe ' + (($told | ForEach-Object { "`"$_`"" }) -join ' ')
            $read = @{ CommandLine = $line; Every = $true }

            @(Read-XmipOperationWebArgument @read -Name 'Xmip:Clusters:*:Surface') |
                Should-BeCollection @('local', 'snapshot')
            @(Read-XmipOperationWebArgument @read -Name 'Xmip:Clusters:*:Local') |
                Should-BeCollection @('xmip-gathering')
            @(Read-XmipOperationWebArgument @read -Name 'Xmip:Clusters:*:Snapshot') |
                Should-BeCollection @('D:\a b\other.xmip')
            @(Get-XmipOperationWebClusterArgument).Count | Should-Be 0
        }
    }

    It 'lets a test status object name the node a web monitor follows' {
        $parameter = (Get-Command -Name Start-XmipOperationWeb).Parameters['Local']
        $binding = $parameter.Attributes |
            Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] }

        $binding.ValueFromPipelineByPropertyName | Should-BeTrue
    }

    It 'warns that it will not show a roll it was not pointed at, and says how to' {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive; Name = $script:Cluster.Name } {
            param($Area, $Name)

            # A roll and the checks over it, each listed; the roll is said once.
            [string] $ours = 'Xmip.Test.System'
            $rolling = @(
                [PSCustomObject]@{ Suite = $ours; Kind = 'roll'; Cluster = $Name }
                [PSCustomObject]@{ Suite = $ours; Kind = 'check'; Cluster = $Name }
            )
            Mock -CommandName Start-XmipHiddenProcess -MockWith { [PSCustomObject]@{ Id = 1 } }
            Mock -CommandName Test-XmipOperationWebAnswering -MockWith { $false }
            Mock -CommandName Get-XmipTestStatus -MockWith { $rolling }
            Mock -CommandName Build-XmipRuntimeLibrary -MockWith { '' }
            Mock -CommandName Build-XmipOperationWeb -MockWith { }

            Start-XmipOperationWeb -WarningVariable said -WarningAction SilentlyContinue
            "$said" | Should-BeLikeString "*will not show the roll $Name*Get-XmipTestStatus |*"
            "$said" | Should-NotBeLikeString "*$Name, $Name*"

            # A snapshot that is there: ADR-0055 refuses one that is not.
            [string] $real = Join-Path -Path $Area -ChildPath 'warn.xmip'
            Set-Content -LiteralPath $real -Value '' -NoNewline

            Start-XmipOperationWeb -Snapshot $real -WarningVariable quiet
            $quiet | Should-BeCollection -Count 0 -Because 'it was pointed at a snapshot'
        }
    }

    It 'refuses a snapshot that is not there and an address that is not one' {
        # ADR-0055: the door is the parameter. A host over a path that is
        # not there answers and shows nothing, which is what the owner met
        # three times on 2026-09-19.
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param($Area)

            Mock -CommandName Start-XmipHiddenProcess -MockWith { [PSCustomObject]@{ Id = 1 } }

            [string] $gone = Join-Path -Path $Area -ChildPath 'no-such.xmip'

            { Start-XmipOperationWeb -Snapshot $gone } |
                Should-Throw -ExceptionMessage '*REFUSED*No snapshot*'
            { Start-XmipOperationWeb -Url 'localhost:5087' } |
                Should-Throw -ExceptionMessage '*REFUSED*not an address*'
            Should-NotInvoke -CommandName Start-XmipHiddenProcess
        }
    }

    It 'waits for a snapshot a rolling cluster has not published yet' {
        # The owner, 2026-09-23, piping two fresh rolls into the monitor: a
        # roll publishes when its first round ends, so the file a run names
        # is not there yet, and being refused for it is the tool arguing with
        # what it was just told. It waits instead, and only while the run is
        # there.
        InModuleScope Xmip -Parameters @{ Area = $TestDrive; Name = $script:Cluster.Name } {
            param($Area, $Name)

            [string] $coming = Join-Path -Path $Area -ChildPath "xmip-$Name-snapshot.xmip"
            $rolling = [PSCustomObject]@{ Cluster = $Name; Snapshot = $coming }

            Mock -CommandName Get-XmipTestStatus -MockWith { $rolling }
            Mock -CommandName Get-XmipClusterRunning -MockWith { 4242 }
            Mock -CommandName Start-Sleep -MockWith {
                # The round ends while the wait sleeps.
                Set-Content -LiteralPath $coming -Value 'published'
            }

            $null = Wait-XmipSnapshot -Path $coming
            Should-Invoke -CommandName Start-Sleep -Times 1
        }
    }

    It 'refuses at once a snapshot whose roll stopped, whatever rows outlive it' {
        # 2026-11-10: the verdict of a run of the checks and a build that
        # FAILED stay listed by Get-XmipTestStatus with the cluster's name,
        # and counting them as
        # rolling waited out the whole bound for a roll that had died.
        InModuleScope Xmip -Parameters @{ Area = $TestDrive; Name = $script:Cluster.Name } {
            param($Area, $Name)

            [string] $never = Join-Path -Path $Area -ChildPath "xmip-$Name-never-snapshot.xmip"
            $script:Rows = @(
                [PSCustomObject]@{ Cluster = $Name; Snapshot = $never; Kind = 'roll' }
                [PSCustomObject]@{ Cluster = $Name; Snapshot = $null; Kind = 'check' }
            )

            Mock -CommandName Start-Sleep -MockWith { }
            Mock -CommandName Get-XmipTestStatus -MockWith { $script:Rows }
            Mock -CommandName Get-XmipClusterRunning -MockWith { }

            [timespan] $bound = $script:XmipSnapshotWait
            $script:XmipSnapshotWait = [timespan]::FromMilliseconds(300)

            try {
                { Wait-XmipSnapshot -Path $never } |
                    Should-Throw -ExceptionMessage "*REFUSED*$Name stopped without publishing*"
            }
            finally {
                $script:XmipSnapshotWait = $bound
            }
        }
    }

    It 'counts its bound from the moment it is given, the roll''s spawn' {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive; Name = $script:Cluster.Name } {
            param($Area, $Name)

            [string] $late = Join-Path -Path $Area -ChildPath "xmip-$Name-late-snapshot.xmip"
            $script:Rows = @([PSCustomObject]@{ Cluster = $Name; Snapshot = $late })

            Mock -CommandName Start-Sleep -MockWith { }
            Mock -CommandName Get-XmipTestStatus -MockWith { $script:Rows }
            Mock -CommandName Get-XmipClusterRunning -MockWith { 4242 }

            # Spawned longer ago than the bound: nothing is waited for.
            [datetime] $spawned = (Get-Date) - $script:XmipSnapshotWait - [timespan]::FromSeconds(1)

            { Wait-XmipSnapshot -Path $late -Since $spawned } |
                Should-Throw -ExceptionMessage "*REFUSED. $Name published no snapshot within*"
            Should-NotInvoke -CommandName Get-XmipClusterRunning
        }
    }

    It 'waits past a snapshot an earlier roll of the cluster left, where the spawn is named' {
        # 2026-12-04: the checks run twice took the first run's snapshot for
        # the second's, 2.3 s after its spawn, and found none of its nodes.
        InModuleScope Xmip -Parameters @{ Area = $TestDrive; Name = $script:Cluster.Name } {
            param($Area, $Name)

            [string] $left = Join-Path -Path $Area -ChildPath "xmip-$Name-left-snapshot.xmip"
            Set-Content -LiteralPath $left -Value 'the earlier roll''s'
            (Get-Item -LiteralPath $left).LastWriteTime = (Get-Date).AddMinutes(-5)
            [datetime] $spawned = (Get-Date).AddMinutes(-1)
            $script:Rows = @([PSCustomObject]@{ Cluster = $Name; Snapshot = $left })

            Mock -CommandName Get-XmipTestStatus -MockWith { $script:Rows }
            Mock -CommandName Get-XmipClusterRunning -MockWith { 4242 }
            Mock -CommandName Start-Sleep -MockWith {
                # This roll's first round ends while the wait sleeps.
                Set-Content -LiteralPath $left -Value 'this roll''s'
            }

            Test-XmipSnapshotPublished -Path $left -Since $spawned | Should-BeFalse
            Test-XmipSnapshotPublished -Path $left -Since $null | Should-BeTrue
            $null = Wait-XmipSnapshot -Path $left -Since $spawned
            Should-Invoke -CommandName Start-Sleep -Times 1 -Exactly
            Test-XmipSnapshotPublished -Path $left -Since $spawned | Should-BeTrue
        }
    }

    It 'refuses an empty pipeline: nothing is rolling, so there is nothing to follow' {
        InModuleScope Xmip {
            Mock -CommandName Start-XmipHiddenProcess -MockWith { [PSCustomObject]@{ Id = 1 } }

            { @() | Start-XmipOperationWeb } |
                Should-Throw -ExceptionMessage 'REFUSED*nothing is rolling*'
            Should-NotInvoke -CommandName Start-XmipHiddenProcess
        }
    }

    It 'refuses an address that already answers, and starts nothing there' {
        # The owner's console, 2026-09-19: a second host on a held port died
        # silently and the first kept answering over the wrong surface.
        InModuleScope Xmip {
            $listener = [System.Net.Sockets.TcpListener]::new(
                [System.Net.IPAddress]::Loopback, 0)
            $listener.Start()

            try {
                [string] $url = "http://127.0.0.1:$($listener.LocalEndpoint.Port)"
                Mock -CommandName Start-XmipHiddenProcess -MockWith { }

                Test-XmipOperationWebAnswering -Url $url | Should-BeTrue
                { Start-XmipOperationWeb -Url $url } | Should-Throw -ExceptionMessage 'REFUSED*'
                Should-NotInvoke -CommandName Start-XmipHiddenProcess
            }
            finally {
                $listener.Stop()
            }

            Test-XmipOperationWebAnswering -Url $url | Should-BeFalse
        }
    }
}

Describe 'A run whose binaries changed underneath it' {
    <#
        2026-09-19: the owner's roll, its cluster and its nodes were alive
        while Get-XmipTestStatus and Get-XmipTestNode said nothing, because the
        System Tests binaries had been rebuilt under the running processes. A
        process Xmip started and cannot find is a process Xmip cannot stop, so
        the file on disk no longer decides, and a disagreement is said.
    #>
    BeforeAll {
        $script:Built = 'D:/system-test/target/debug/xmip-system-test-roll.exe'
        $script:Moved = 'D:/system-test/target/debug/xmip-system-test-roll.exe.old'
    }

    It 'is still the System Tests'' run, and the image is said not to be the file' {
        InModuleScope Xmip -Parameters @{ Built = $script:Built; Moved = $script:Moved } {
            param($Built, $Moved)

            [hashtable] $rebuilt = @{
                Id       = 4242
                Name     = 'xmip-system-test-roll'
                Image    = $Moved
                Declared = ''
                Expected = $Built
            }

            Test-XmipSystemTestImage @rebuilt -WarningVariable said -WarningAction Continue |
                Should-BeTrue -Because 'it is the run, whatever happened to the file'
            "$said" | Should-BeLikeString '*rebuilt, renamed or moved*'
        }
    }

    It 'takes the binary a process declared it started from as proof' {
        InModuleScope Xmip -Parameters @{ Built = $script:Built } {
            param($Built)

            # ADR-0053: it said where it started, and that does not change.
            [hashtable] $elevated = @{
                Id       = 4242
                Name     = 'xmip-system-test-roll'
                Image    = ''
                Declared = $Built
                Expected = $Built
            }

            Test-XmipSystemTestImage @elevated -WarningVariable quiet | Should-BeTrue
            $quiet | Should-BeCollection -Count 0 -Because 'nothing disagreed'
        }
    }

    It 'is not a process that is no Xmip process' {
        InModuleScope Xmip -Parameters @{ Built = $script:Built } {
            param($Built)

            [hashtable] $stranger = @{
                Id       = 4242
                Name     = 'notepad'
                Image    = 'C:/Windows/notepad.exe'
                Declared = ''
                Expected = $Built
            }

            Test-XmipSystemTestImage @stranger | Should-BeFalse
        }
    }

    It 'names a parent by its pid, never by the file its image came from' {
        # The half that cost three orphaned nodes: this machine calls a parent
        # by the image file's current name, so a rebuild renamed every parent
        # and no node had a roll to be stopped with.
        InModuleScope Xmip {
            [hashtable] $said = @{ 4242 = @{ name = 'xmip-system-test-cluster' } }

            Resolve-XmipProcessName -Id 4242 -Declared $said |
                Should-Be 'xmip-system-test-cluster'
            Resolve-XmipProcessName -Id 0 -Declared $said | Should-Be ''
            Resolve-XmipProcessName -Id 2000000000 -Declared @{ } | Should-Be ''
        }
    }
}

Describe 'A stopped roll leaves no node of its cluster running' {
    <#
        2026-09-25: a brutal roll's cluster restarted its nodes faster than
        they could be listed. Get-XmipTestStatus said Nodes: none, the nodes'
        parents could not be read at the moment they were asked, and
        Stop-XmipTest left seventeen of them running after their cluster
        ended. A node's cluster is what it declared (ADR-0053), which does not
        depend on the moment; the stop ends every process declared in the
        cluster, whatever the process tree said.
    #>
    It 'reads a declared location as the cluster''s, and a longer name as another''s' {
        InModuleScope Xmip -Parameters @{ Cluster = $script:Cluster } {
            param($Cluster)

            # A longer name the test cluster's begins.
            [string] $c = $Cluster.Name
            [string] $node = $Cluster.Nodes[0]
            Test-XmipClusterLocation -Location $Cluster.Scope -Cluster $c | Should-BeTrue
            Test-XmipClusterLocation -Location "$($Cluster.Scope)/node/$node" -Cluster $c |
                Should-BeTrue
            Test-XmipClusterLocation -Location "$($Cluster.Scope)0/node/$node" -Cluster $c |
                Should-BeFalse
            Test-XmipClusterLocation -Location '' -Cluster $c | Should-BeFalse
            Test-XmipClusterLocation -Location $Cluster.Scope -Cluster '' | Should-BeFalse
        }
    }

    It 'counts a node whose parent could not be read as its cluster''s roll''s' {
        InModuleScope Xmip -Parameters @{ Cluster = $script:Cluster } {
            param($Cluster)

            [string] $node = $Cluster.Nodes[0]
            $roll = [PSCustomObject]@{ Id = 4242; Cluster = $Cluster.Name }
            $orphan = [PSCustomObject]@{
                Parent = $null; Location = "$($Cluster.Scope)/node/$node"
            }
            $child = [PSCustomObject]@{ Parent = 4242; Location = '' }
            $other = [PSCustomObject]@{
                Parent = $null; Location = "$($Cluster.Scope)2/node/$node"
            }

            Test-XmipTestNodeOfRoll -Node $orphan -Roll $roll | Should-BeTrue
            Test-XmipTestNodeOfRoll -Node $child -Roll $roll | Should-BeTrue
            Test-XmipTestNodeOfRoll -Node $other -Roll $roll | Should-BeFalse
        }
    }

    It 'ends every process declared in the cluster, and nothing declared elsewhere' {
        InModuleScope Xmip -Parameters @{ Cluster = $script:Cluster } {
            param($Cluster)

            # The test cluster, and another whose name begins with its name.
            [string] $c = $Cluster.Name
            [string] $longer = "${c}0"
            [string] $node = $Cluster.Nodes[0]
            [hashtable] $declared = @{
                4242 = @{ name = "xmip-system-test-$c-roll"; location = $Cluster.Scope }
                4243 = @{ name = "xmip-system-test-$c-cluster"; location = $Cluster.Scope }
                4244 = @{
                    name     = "xmip-system-test-$c-node-$node"
                    location = "$($Cluster.Scope)/node/$node"
                }
                4245 = @{
                    name     = "xmip-system-test-$longer-node-$node"
                    location = "xmip:///$longer/node/$node"
                }
            }
            Mock Get-XmipSystemTestProcess { }
            Mock Stop-XmipProcess { }
            Mock Read-XmipProcessDeclaration { $declared }

            Stop-XmipTestCluster -Parent 4242 -Cluster $c

            Should-Invoke Stop-XmipProcess -Times 1 -Exactly -ParameterFilter { $Id -eq 4243 }
            Should-Invoke Stop-XmipProcess -Times 1 -Exactly -ParameterFilter { $Id -eq 4244 }
            Should-NotInvoke Stop-XmipProcess -ParameterFilter { $Id -eq 4245 }
            Should-NotInvoke Stop-XmipProcess -ParameterFilter { $Id -eq 4242 }
        }
    }

    It 'asks the nodes of a roll to leave by what they declared, not by the tree alone' {
        [string] $source = Get-Content -Raw -LiteralPath (
            Join-Path -Path $script:Root -ChildPath 'Xmip/Stop-XmipTest.ps1')

        $source | Should-MatchString 'Test-XmipTestNodeOfRoll -Node \$_ -Roll \$roll'
        $source | Should-MatchString 'Stop-XmipTestCluster -Parent \$number -Cluster'
    }
}

Describe 'What a history file holds' {
    <#
        ADR-0029: a history point is a counted measurement over time. Every
        history the System Tests published between 2026-09-05 and 2026-09-19
        held none, and no surface said so.
    #>
    It 'is read back point by point, oldest first' {
        [hashtable] $given = @{ Area = $TestDrive; Scope = $script:Cluster.Scope }

        InModuleScope Xmip -Parameters $given {
            param($Area, $Scope)

            [string] $path = Join-Path -Path $Area -ChildPath 'history.toml'
            Set-Content -LiteralPath $path -Encoding utf8 -Value @(
                "node = `"$Scope`""
                '[[points]]'
                'counted = "bytes"'
                'observed_unix_nanos = 1757000000000000000'
                'value = 1024'
                '[[points]]'
                'counted = "messages"'
                'observed_unix_nanos = 1757000001000000000'
                'value = 7'
            )

            [object[]] $read = @(Get-XmipHistory -Path $path)

            $read.Count | Should-Be 2
            $read[0].Node | Should-Be $Scope
            $read[0].Counted | Should-Be 'bytes'
            $read[0].Value | Should-Be 1024
            @(Get-XmipHistory -Path $path -Counted messages).Value | Should-Be 7
            { Get-XmipHistory -Path $path -Counted Messages -ErrorAction Stop } |
                Should-Throw -ExceptionMessage 'REFUSED: no counted kind is called Messages*'
        }
    }

    It 'reads the file through the runtime''s reader, walking no TOML and naming no kind' {
        # The owner, 2026-09-24: code is placed once. The history's shape is
        # observe::Curve's, read through xmip_operate.h section 8.
        [string] $script = Get-Content -Raw -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath (
                '../Xmip/Get-XmipHistory.ps1'))

        $script | Should-NotMatchString 'ConvertFrom-Toml|Get-TomlValue|''(streams|bytes)'''
        $script | Should-MatchString 'Publications\.TryCurve\('
    }

    It 'says in words that a producer wrote no points, rather than nothing' {
        [hashtable] $given = @{ Area = $TestDrive; Scope = $script:Cluster.Scope }

        InModuleScope Xmip -Parameters $given {
            param($Area, $Scope)

            [string] $path = Join-Path -Path $Area -ChildPath 'empty-history.toml'
            Set-Content -LiteralPath $path -Encoding utf8 -Value @(
                "node = `"$Scope`""
                'points = []'
            )

            [object[]] $read = @(
                Get-XmipHistory -Path $path -WarningVariable said -WarningAction Continue
            )

            $read.Count | Should-Be 0
            "$said" | Should-BeLikeString '*holds no points*'
        }
    }
}

Describe 'The final snapshot after Stop-XmipTest' {
    It 'marks only this run once and keeps the last fault for reports' {
        $file = Join-Path -Path $TestDrive -ChildPath 'stopped.xmip'
        $text = @"
source = "test"
node = "$($script:Cluster.Scope)"
[[records]]
scope = "$($script:Cluster.Scope)/link"
state = "done"
[run]
cluster = "$($script:Cluster.Name)"
"@
        [IO.File]::WriteAllText($file, $text)
        InModuleScope Xmip -Parameters @{ File = $file; Original = $text } {
            param($File, $Original)
            $saved = [IO.File]::GetLastWriteTimeUtc($File)
            Complete-XmipTestSnapshot -Path $File -Since $saved.AddSeconds(1) -Confirm:$false
            [IO.File]::ReadAllText($File) | Should-Be $Original
            Complete-XmipTestSnapshot -Path $File -Since $saved -Confirm:$false
            Complete-XmipTestSnapshot -Path $File -Since $saved -Confirm:$false
            $written = [IO.File]::ReadAllText($File)
            $written.StartsWith($Original, [StringComparison]::Ordinal) | Should-BeTrue
            [regex]::Matches($written, '/test/ended').Count | Should-Be 1
        }
    }
}

Describe 'Stop-XmipTest picks runs by suite and test, and refuses what it cannot do' {
    # The owner, 2026-09-21: Stop-XmipTest -Test <Test> was missing, and -Test
    # was bound to the pipeline's status object, so the word meant a test on
    # Start-XmipTest and a run on Stop-XmipTest. A cluster is named by its
    # file and rolls once on a computer, so no typed cluster name picks a run
    # (ADR-0028, amendment 2026-11-28).
    BeforeAll {
        # A run as Get-XmipTestStatus describes it, and nothing more: the
        # choosing is tested without a process started or stopped.
        function New-FakeRoll {
            [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
                'PSUseShouldProcessForStateChangingFunctions', '',
                Justification = 'Builds a run object in memory; changes no state')]
            param([int] $Id, [string] $Suite = 'Xmip.Test.System', [string[]] $Tests = @())

            [PSCustomObject]@{
                Id      = $Id
                Cluster = $script:Cluster.Name
                Suite   = $Suite
                Tests   = $Tests
            }
        }

        $script:One = $script:Cluster.Name
    }

    It 'takes a test by name, and the pipeline object as -InputObject' {
        $parameters = (Get-Command -Name Stop-XmipTest).Parameters

        $parameters['Test'].ParameterType | Should-Be ([string[]])
        $parameters['InputObject'].Attributes |
            Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] } |
            ForEach-Object { $_.ValueFromPipeline } |
            Should-ContainCollection $true

        $parameters.Keys | Should-NotContainCollection 'Cluster'
        @($parameters['Suite'].ParameterSets.Keys) | Should-ContainCollection 'Filter'
        @($parameters['Test'].ParameterSets.Keys) | Should-ContainCollection 'Filter'
    }

    It 'stops the runs a suite and a test name pick, as they were started' {
        [object[]] $running = @(
            New-FakeRoll -Id 11 -Tests RoundTrip
            New-FakeRoll -Id 12 -Tests Retention
            New-FakeRoll -Id 13
            [PSCustomObject]@{
                Id = 14; Cluster = $null; Suite = 'Xmip.Test.Estate'; Tests = @('Toml')
            }
        )

        InModuleScope Xmip -Parameters @{ Running = $running } {
            param($Running)

            [hashtable] $roll = @{ Suite = 'Xmip.Test.System' }
            @(Select-XmipTestRoll -Running $Running[0, 1, 3] @roll -Test RoundTrip).Id |
                Should-Be 11
            @(Select-XmipTestRoll -Running $Running[0, 1] -Test RoundTrip, Retention).Id |
                Should-BeCollection @(11, 12)
            @(Select-XmipTestRoll -Running $Running @roll -Test '*').Id |
                Should-BeCollection @(11, 12, 13) -Because (
                    'a run of the whole suite is every test in it')
            @(Select-XmipTestRoll -Running $Running -Suite Xmip.Test.Estate).Id | Should-Be 14
            @(Select-XmipTestRoll -Running $Running).Count |
                Should-Be 4 -Because 'nothing named is every run'
        }
    }

    It 'refuses a run that also drives a test not named, and picks nothing' {
        [object[]] $running = @(
            New-FakeRoll -Id 11 -Tests RoundTrip
            New-FakeRoll -Id 12 -Tests RoundTrip, Retention
        )

        InModuleScope Xmip -Parameters @{ Running = $running } {
            param($Running)

            { Select-XmipTestRoll -Running $Running -Test RoundTrip -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED*also runs Retention*Nothing was stopped*'

            # The first alone would qualify and is not picked: a refused command has
            # done nothing (ADR-0055 clause 2).
            [object[]] $picked = @(
                Select-XmipTestRoll -Running $Running -Test RoundTrip -ErrorAction SilentlyContinue
            )
            $picked.Count | Should-Be 0
        }
    }

    It 'refuses a test that nothing running matches, naming what is' {
        [object[]] $running = @(New-FakeRoll -Id 11 -Tests RoundTrip)
        [hashtable] $given = @{ Running = $running; One = $script:One }

        InModuleScope Xmip -Parameters $given {
            param($Running, $One)

            [string] $none = '*REFUSED. No roll runs a test matching Storm. Rolling now: ' +
            "$One running RoundTrip.*"
            [hashtable] $storm = @{ Running = $Running; Test = 'Storm'; ErrorAction = 'Stop' }
            { Select-XmipTestRoll @storm } |
                Should-Throw -ExceptionMessage $none
            { Select-XmipTestRoll -Running @() -Test RoundTrip -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*Nothing is rolling.*'
        }
    }

    It 'picks by suite as Start-XmipTest names it, and names a run with no cluster' {
        # The estate's Pester run has no cluster; -Suite is how it is named
        # among the runs, and it is spelled as Start-XmipTest spells it.
        [object[]] $running = @(
            New-FakeRoll -Id 11 -Tests RoundTrip
            [PSCustomObject]@{ Id = 77; Cluster = $null; Suite = 'Xmip.Test.Estate'; Tests = @() }
        )

        InModuleScope Xmip -Parameters @{ Running = $running; One = $script:One } {
            param($Running, $One)

            @(Select-XmipTestRoll -Running $Running -Suite xmip.test.estate).Id | Should-Be 77
            @(Select-XmipTestRoll -Running $Running -Suite 'Xmip.*').Count | Should-Be 2

            # A name that names no suite is refused as Start-XmipTest refuses
            # it, a bare one saying the full name; a suite not running says so.
            { Select-XmipTestRoll -Running $Running -Suite Estate -ErrorAction Stop } |
                Should-Throw -ExceptionMessage (
                    '*REFUSED. Estate is a bare name*Say Xmip.Test.Estate.')
            { Select-XmipTestRoll -Running $Running -Suite 'Nope*' -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED. No test suite matches Nope**'

            [string] $nothing = '*REFUSED. No run of a suite matching ' +
            "Xmip.Test.Estate is running.*$One running RoundTrip.*"
            [hashtable] $asked = @{ Suite = 'Xmip.Test.Estate'; ErrorAction = 'Stop' }
            { Select-XmipTestRoll -Running @($Running[0]) @asked } |
                Should-Throw -ExceptionMessage $nothing
        }
    }
}

Describe 'A run of a Pester suite is started, observed and stopped like a roll' {
    <#
        The owner, 2026-09-25: Start-XmipTest held his console for ten
        minutes running the Pester suite. It runs in a pwsh of its own now
        and writes a record; these check the start without running the
        suite, over a directory of two tiny test files, and the
        record without a process at all.
    #>
    BeforeAll {
        $script:Tiny = Join-Path -Path $TestDrive -ChildPath 'tiny'
        $script:Area = Join-Path -Path $TestDrive -ChildPath 'estate'
        $null = New-Item -ItemType Directory -Path $script:Tiny, $script:Area

        Set-Content -LiteralPath (
            Join-Path -Path $script:Tiny -ChildPath 'Kept.Test.ps1') -Encoding utf8 -Value @(
            "Describe 'kept' { It 'holds' { 1 | Should-Be 1 } }"
        )
        Set-Content -LiteralPath (
            Join-Path -Path $script:Tiny -ChildPath 'Broken.Test.ps1') -Encoding utf8 -Value @(
            "Describe 'broken' { It 'breaks' { 1 | Should-Be 2 } }"
        )
    }

    It 'starts in its own pwsh, returns at once running, and writes the verdict itself' {
        [hashtable] $given = @{ Tiny = $script:Tiny; Area = $script:Area }

        InModuleScope Xmip -Parameters $given {
            param($Tiny, $Area)

            $real = Get-XmipSystemTestLayout
            Mock -CommandName Get-XmipSystemTestLayout -MockWith {
                [PSCustomObject]@{ Root = $real.Root; Estate = $Area; Suffix = $real.Suffix }
            }

            [datetime] $asked = Get-Date
            $run = Start-XmipEstateSuite -Path $Tiny -Test 'Kept', 'Brok*' 6>$null

            ((Get-Date) - $asked).TotalSeconds | Should-BeLessThan 15 -Because 'nothing waits'
            $run.Suite | Should-Be 'Xmip.Test.Estate'
            $run.Kind | Should-Be 'pester'
            $run.State | Should-Be 'running'
            @($run.Tests) | Should-BeCollection @('Kept', 'Broken')
            Test-Path -LiteralPath $run.Record | Should-BeTrue

            # A run is running while its own pwsh lives (Get-XmipEstateRun):
            # its end is that process's exit, waited on, never polled.
            Wait-Process -Id $run.Id -Timeout 180 -ErrorAction Ignore

            $ended = Get-XmipEstateRun -Path $Area | Where-Object -Property Id -EQ -Value $run.Id
            $ended.State | Should-Be 'FAILED' -Because (Get-Content -Raw -LiteralPath $ended.Log)
            $ended.Passed | Should-Be 1
            $ended.Failed | Should-Be 1

            [object[]] $failed = @(Get-XmipTestResult -Suite Xmip.Test.Estate -Path $Area)
            $failed.Count | Should-Be 1
            $failed[0].Test | Should-Be 'Broken'
            $failed[0].Name | Should-Be 'broken.breaks'
            $failed[0].Message | Should-BeLikeString '*Expected*2*but got*1*'
            @(Get-XmipTestResult -Suite Xmip.Test.Estate -Path $Area -Test 'Kept').Count |
                Should-Be 0
        }
    }

    It 'lists no run of a suite there is no more, and does not fail on its record' {
        # A record written before 2026-12-31 has the kind internal and a name
        # since retired; Get-XmipTestStatus failed on the first one it read.
        [hashtable] $given = @{ Area = Join-Path -Path $TestDrive -ChildPath 'retired' }
        $null = New-Item -ItemType Directory -Path $given.Area
        Set-Content -LiteralPath (
            Join-Path -Path $given.Area -ChildPath 'estate-20261230-010203-004.toml') -Value @(
            'suite = "Xmip.Retired"', 'kind = "internal"', 'pid = 1', 'state = "OK"')
        Set-Content -LiteralPath (
            Join-Path -Path $given.Area -ChildPath 'estate-20261231-010203-004.toml') -Value @(
            'suite = "Xmip.Test.Module"', 'kind = "module"', 'pid = 1', 'state = "OK"')

        InModuleScope Xmip -Parameters $given {
            param($Area)

            [object[]] $listed = @(Get-XmipEstateRun -Path $Area)
            $listed.Count | Should-Be 1
            $listed[0].Suite | Should-Be 'Xmip.Test.Module'

            Set-Content -LiteralPath (
                Join-Path -Path $Area -ChildPath 'check-20261230-010203-004.toml') -Value @(
                'suite = "Xmip.Retired"', 'pid = 1', 'state = "OK"')
            @(Get-XmipCheckRun -Path $Area).Count | Should-Be 0

            [hashtable] $ended = @{
                Path = $Area; Nodes = @(); Suites = @(Get-XmipTestSuite); Id = 1
                StartTime = [datetime]::Now; Ended = $true
                Recorded = [pscustomobject] @{ Record = @{ suite = 'Xmip.Retired' } }
            }
            @(ConvertTo-XmipRollStatus @ended).Count | Should-Be 0
        }
    }

    It 'refuses a file pattern that matches nothing, before anything starts' {
        InModuleScope Xmip -Parameters @{ Tiny = $script:Tiny } {
            param($Tiny)

            Mock -CommandName Start-XmipHiddenProcess -MockWith { }

            [hashtable] $nothing = @{ Path = $Tiny; Test = 'Nope*' }
            { Start-XmipEstateSuite @nothing } |
                Should-Throw -ExceptionMessage 'REFUSED. No test matches Nope*Broken, Kept*'
            Should-NotInvoke -CommandName Start-XmipHiddenProcess
        }
    }

    It 'reads a record, says a run that died without a verdict FAILED, and never OK' {
        InModuleScope Xmip -Parameters @{ Area = (Join-Path -Path $TestDrive -ChildPath 'died') } {
            param($Area)

            $null = New-Item -ItemType Directory -Path $Area
            Set-Content -LiteralPath (
                Join-Path -Path $Area -ChildPath 'estate-20260925-120000-000.toml') -Value @(
                'suite = "Xmip.Test.Estate"'
                'pid = 2000000000'
                'started = "2026-09-25T10:00:00.0000000Z"'
                'tests = []'
                'log = "x.log"'
            )

            $run = Get-XmipEstateRun -Path $Area
            $run.State | Should-Be 'FAILED'
            $run.Fault | Should-BeLikeString '*without a verdict*'

            (Get-XmipEstateResult -Path $Area).Message | Should-BeLikeString '*without a verdict*'

            Remove-XmipRunFinished -Run @(Get-XmipEstateRun -Path $Area)
            @(Get-XmipEstateRun -Path $Area).Count | Should-Be 0
        }
    }

    It 'stops a running one, its pwsh and its record, and refuses one that ended' {
        InModuleScope Xmip -Parameters @{ Area = (Join-Path -Path $TestDrive -ChildPath 'stop') } {
            param($Area)

            $null = New-Item -ItemType Directory -Path $Area
            [hashtable] $sleeping = @{
                FilePath     =
                Join-Path -Path $PSHOME -ChildPath "pwsh$((Get-XmipSystemTestLayout).Suffix)"
                ArgumentList = @('-NoProfile', '-Command', 'Start-Sleep -Seconds 120')
                PassThru     = $true
            }

            $process = Start-XmipHiddenProcess -Launch $sleeping
            [hashtable] $start = @{
                Record  = Join-Path -Path $Area -ChildPath 'estate-20260925-120000-001.toml'
                Suite   = 'Xmip.Test.Estate'
                Path    = $Area
                Log     = Join-Path -Path $Area -ChildPath 'estate-20260925-120000-001.log'
                Id      = $process.Id
                Started = $process.StartTime
            }
            Write-XmipEstateStart @start

            $run = Get-XmipEstateRun -Path $Area
            $run.State | Should-Be 'running'

            Stop-XmipDetachedRun -Run $run
            $process.HasExited | Should-BeTrue
            Test-Path -LiteralPath $start.Record | Should-BeFalse

            Mock -CommandName Get-XmipTestStatus -MockWith {
                [PSCustomObject]@{
                    Id = 5; Kind = 'pester'; State = 'OK'; Suite = 'Xmip.Test.Estate'
                }
            }
            { Stop-XmipTest -Id 5 -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED*run 5 has ended (OK)*'
        }
    }
}

AfterAll {
    $env:XMIP_AUDIT_DIRECTORY = $script:AuditBefore
}
