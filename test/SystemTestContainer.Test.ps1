#requires -PSEdition Core
using namespace System.Collections.Generic

<#
    The Reference Environment rolled and checked in containers,
    Start-XmipTest -Container (ADR-0015 and ADR-0028, amendments 2026-11-25):
    the container tool each host has, what a container is made from, and the
    containers a run makes and takes away, over a container tool held in
    memory. Nothing here makes a container; a roll in containers does.
#>

BeforeAll {
    # What these commands audit while they are tested goes to this run's own
    # drive (ADR-0062), and the session's own is given back after.
    [string] $script:AuditBefore = $env:XMIP_AUDIT_DIRECTORY
    $env:XMIP_AUDIT_DIRECTORY = Join-Path -Path $TestDrive -ChildPath 'audit'
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
    [string] $script:ClusterName = (Get-XmipTestCluster).Name
}

AfterAll {
    $env:XMIP_AUDIT_DIRECTORY = $script:AuditBefore
}

Describe 'The container tool and what a container is made from' {
    It 'is wslc on Windows and podman on Linux, refused in words where absent' {
        if ( -not ($IsWindows -or $IsLinux)) {
            Set-ItResult -Skipped -Because 'Requires Windows or Linux container tools'
            return
        }
        InModuleScope Xmip {
            [string] $tool = ($IsWindows) ? 'wslc' : 'podman'
            Mock -CommandName Get-Command -MockWith { } -ParameterFilter {
                $Name -in 'wslc', 'podman'
            }
            { Get-XmipContainerTool } | Should-Throw -ExceptionMessage (
                "REFUSED: running as containers on * takes $tool, which this host has not: *")

            Mock -CommandName Get-Command -MockWith {
                [pscustomobject]@{ Source = "found/$Name" }
            } -ParameterFilter {
                $Name -in 'wslc', 'podman'
            }
            Get-XmipContainerTool | Should-Be "found/$tool"
        }
    }

    It 'runs the image the System Tests'' file names, and refuses a file naming none' {
        InModuleScope Xmip {
            [string] $file = (Get-XmipSystemTestLayout).Configuration
            Get-XmipContainerImage -Content (Read-XmipToml -Path $file) -File $file |
                Should-NotBeEmptyString
            { Get-XmipContainerImage -Content $null -File 'none.xmip' } |
                Should-Throw -ExceptionMessage '*REFUSED: none.xmip names no image a container*'
        }
    }

    It 'gives a container the Linux build, refused naming what builds what is not there' {
        InModuleScope Xmip -Parameters @{ Drive = $TestDrive } {
            param($Drive)

            [hashtable] $script:Built = @{
                Service = Join-Path -Path $Drive -ChildPath 'xmip-service'
                FarEnd  = Join-Path -Path $Drive -ChildPath 'xmip-system-test-external'
                Modules = Join-Path -Path $Drive -ChildPath 'modules'
                Build   = 'Build-XmipService -Site of-the-test'
            }
            Mock -CommandName Get-XmipBuiltProgram -MockWith { $script:Built } -ParameterFilter {
                $Family -eq 'Linux'
            }
            $content = Read-XmipToml -Path (Get-XmipSystemTestLayout).Configuration
            [hashtable] $asked = @{ Estate = $Drive; Content = $content }

            { Get-XmipContainerBuild @asked } | Should-Throw -ExceptionMessage (
                "*REFUSED: a container runs $($script:Built.Service), which is not there: " +
                'Build-XmipService -Site of-the-test*')
            $null = New-Item -ItemType File -Path $script:Built.Service
            { Get-XmipContainerBuild @asked } | Should-Throw -ExceptionMessage (
                "*REFUSED: a far end's container runs $($script:Built.FarEnd)*")
            $null = New-Item -ItemType File -Path $script:Built.FarEnd
            { Get-XmipContainerBuild @asked } | Should-Throw -ExceptionMessage (
                '*name module libraries, which a container is given from*')
            $null = New-Item -ItemType Directory -Path $script:Built.Modules
            (Get-XmipContainerBuild @asked).Service | Should-Be $script:Built.Service
        }
    }
}

Describe 'The containers a run makes and takes away' {
    It 'makes one for each node and far end, every port published, each node waited for' {
        [hashtable] $given = @{
            Area    = (Join-Path -Path $TestDrive -ChildPath 'made')
            Cluster = $script:ClusterName
        }

        InModuleScope Xmip -Parameters $given {
            param($Area, $Cluster)

            $layout = Get-XmipSystemTestLayout
            [hashtable[]] $listed = @(
                Resolve-XmipDeployMachine -Cluster (Read-XmipToml -Path $layout.Configuration))
            [string[]] $far = @(
                $listed | Where-Object { $_.kind -eq 'far end' } | ForEach-Object { $_.name })
            [hashtable[]] $declared = @($listed | Where-Object { $_.kind -eq 'node' })
            [hashtable[]] $witness = @($declared | Where-Object { 'witness' -in $_.roles })
            [hashtable[]] $storage = @($declared | Where-Object { $_.storage })
            [hashtable[]] $other = @($declared | Where-Object {
                    -not $_.storage -and 'witness' -notin $_.roles
                })
            [string[]] $nodes = @($witness + $storage + $other | ForEach-Object { $_.name })
            [string] $network = "Xmip-$Cluster"

            # The slice's own writer is the deployment's, dot-sourced where it
            # is called; here it is named so it can be held.
            [string] $definition = 'deploy/dsc/msdsc/environment/EnvironmentSlice.ps1'
            . (Join-Path -Path $layout.Root -ChildPath $definition)
            [List[hashtable]] $script:Sliced = [List[hashtable]]::new()
            [List[string]] $script:Told = [List[string]]::new()
            [string] $script:Network = $network
            Mock -CommandName Get-XmipContainerTool -MockWith { 'tool' }
            Mock -CommandName Get-XmipContainerImage -MockWith { 'an image' }
            Mock -CommandName Get-XmipContainerBuild -MockWith {
                @{ Service = 'built/xmip-service'; FarEnd = 'built/far-end'; Modules = '' }
            }
            Mock -CommandName Initialize-XmipSystemTestAuthority
            Mock -CommandName Initialize-XmipDeployIdentity
            Mock -CommandName Write-XmipDeployMembership
            Mock -CommandName New-XmipContainerMembership -MockWith { 'the-directory' }
            Mock -CommandName Copy-XmipSystemTestImage
            Mock -CommandName New-XmipContainerFolder -MockWith {
                Join-Path -Path $State -ChildPath "$Name/config"
            }
            Mock -CommandName Set-EnvironmentSlice -MockWith { $script:Sliced.Add($Instance) }
            Mock -CommandName Get-XmipListeningPort -MockWith {
                ($Program -eq 'listener') ? @('7422/tcp', '7423/tcp') : @('7401/tcp', '7401/udp')
            }
            Mock -CommandName Invoke-XmipContainerTool -MockWith {
                $script:Told.Add($Argument -join ' ')
                if ($Argument[0] -eq 'inspect') {
                    '[{"NetworkSettings":{"Networks":{"' + $script:Network +
                    '":{"IPAddress":"192.0.2.30"}}}}]'
                }
            }

            [hashtable] $asked = @{
                Cluster  = $Cluster
                Area     = $Area
                Slicer   = 'slicer'
                Listener = 'listener'
            }
            $made = Start-XmipSystemTestContainer @asked

            $script:Told[0] | Should-Be "network create $network"
            [string[]] $created = @($script:Told | Where-Object { $_ -like 'create *' })
            $created.Count | Should-Be ($far.Count + $nodes.Count)
            foreach ($name in $far) {
                [string] $one = $created | Where-Object {
                    $_ -like "create --name xmip-system-test-$Cluster-external-$name *"
                }
                $one | Should-BeLikeString "* --network $network --network-alias $name *"
                $one | Should-MatchString (
                    '-p 127\.0\.0\.1:\d+:7422 -p 127\.0\.0\.1:\d+:7423 an image ')
                $one | Should-BeLikeString "*/xmip/bin/far-end --name $name --serve *"
            }
            foreach ($name in $nodes) {
                [string] $one = $created | Where-Object {
                    $_ -like "create --name xmip-system-test-$Cluster-node-$name *"
                }
                # A UDP Receive Location's port is published as UDP, beside a
                # TCP listener on the same port (open problem 173).
                $one | Should-MatchString (
                    '-p 127\.0\.0\.1:\d+:7401 -p 127\.0\.0\.1:\d+:7401/udp ' +
                    'an image /xmip/bin/xmip-service ')
                [string] $into = "xmip-system-test-$Cluster-node-${name}:/xmip"
                foreach ($leaf in 'config', 'membership', 'checkpoint') {
                    @($script:Told | Where-Object { $_ -like "cp *${name}?$leaf $into" }).Count |
                        Should-Be 1
                }
                $one | Should-BeLikeString '* XMIP_DIRECTORY_ID=the-directory *'
            }

            # Each node waited for in dependency order.
            [string[]] $waited = @(
                $script:Told |
                    Where-Object { $_ -like 'exec *' } |
                    ForEach-Object { ($_ -split ' ')[1] }
            )
            [string[]] $expected = @(
                foreach ($node in $nodes) {
                    "xmip-system-test-$Cluster-node-$node"
                }
            )
            $waited | Should-BeCollection $expected

            # Sliced as a deployment slices: bound to the receivers, listening.
            $script:Sliced.Count | Should-Be $nodes.Count
            $script:Sliced[0].nodes | Should-Be ($nodes -join ',')
            $script:Sliced[0].listen | Should-BeTrue
            $script:Sliced[0].program | Should-Be 'slicer'

            @($made.Nodes.Keys) | Should-BeCollection $nodes
            @($made.FarEnds.Keys) | Should-BeCollection $far
            # The roll reaches the TCP listeners; the UDP one is published, not answered.
            $made.Published.Count | Should-Be ($nodes.Count + 2 * $far.Count)
            @($made.Published.Values | Sort-Object -Unique).Count | Should-Be $made.Published.Count
            $made.Published["$($nodes[0]):7401"] | Should-MatchString '^127\.0\.0\.1:\d+$'

            $record = Read-XmipToml -Path (
                Join-Path -Path $Area -ChildPath "container/$Cluster/containers.toml")
            @(Get-TomlValue -Node $record -Name 'containers').Count | Should-Be $created.Count
        }
    }

    It 'publishes each port a program says it listens on, over TCP or UDP, each once' {
        InModuleScope Xmip -Parameters @{ Drive = $TestDrive } {
            param($Drive)

            # The program as it says its listeners, in the order its
            # configuration says them, a TCP and a UDP listener on one port.
            [string] $program = Join-Path -Path $Drive -ChildPath 'listening.ps1'
            Set-Content -LiteralPath $program -Value @(
                "'7443/tcp storage'"
                "'5140/udp receive location readings'"
                "'7401/tcp operate'"
                "'5140/tcp receive location orders'"
                "'5140/udp receive location again'"
                'exit 0'
            )
            Get-XmipListeningPort -Program $program -Configuration 'node.xmip' |
                Should-BeCollection @('5140/tcp', '5140/udp', '7401/tcp', '7443/tcp')
        }
    }

    It 'takes away what a run recorded and is there, and nothing where none is recorded' {
        [hashtable] $given = @{
            Area    = (Join-Path -Path $TestDrive -ChildPath 'taken')
            Cluster = $script:ClusterName
        }

        InModuleScope Xmip -Parameters $given {
            param($Area, $Cluster)

            [List[string]] $script:Told = [List[string]]::new()
            Mock -CommandName Invoke-XmipContainerTool -MockWith {
                $script:Told.Add($Argument -join ' ')
            }
            Mock -CommandName Test-XmipContainerThere -MockWith { $Argument[-1] -ne 'gone' }

            Remove-XmipSystemTestContainer -Cluster $Cluster -Area $Area
            $script:Told.Count | Should-Be 0

            [string] $path = Join-Path -Path $Area -ChildPath "container/$Cluster/containers.toml"
            $null = New-Item -ItemType Directory -Path (Split-Path -Path $path -Parent) -Force
            [System.Collections.Specialized.OrderedDictionary] $recorded = [ordered]@{
                tool       = 'tool'
                network    = "Xmip-$Cluster"
                containers = @('one', 'gone', 'two')
            }
            Write-XmipToml -Path $path -Value $recorded
            Remove-XmipSystemTestContainer -Cluster $Cluster -Area $Area -Confirm:$false

            @($script:Told) | Should-BeCollection @('rm -f one two', "network rm Xmip-$Cluster")
            Test-Path -LiteralPath $path | Should-BeFalse
        }
    }

    It 'knows a container or network is there by what the tool answers, not by its exit alone' {
        InModuleScope Xmip {
            # wslc 5.0.1 answers a network that is not there with 0, its
            # words and an empty array; podman answers otherwise than 0.
            Mock -CommandName Invoke-XmipContainerTool -MockWith {
                "Network not found: 'Xmip-gone'", '[]'
            }
            Test-XmipContainerThere -Tool 'tool' -Argument 'network', 'inspect', 'Xmip-gone' |
                Should-BeFalse

            Mock -CommandName Invoke-XmipContainerTool -MockWith {
                '[', '  { "Name": "Xmip-there" }', ']'
            }
            Test-XmipContainerThere -Tool 'tool' -Argument 'network', 'inspect', 'Xmip-there' |
                Should-BeTrue

            # podman's exit 125 is a no, asked with -Test, which answers it
            # with nothing rather than an error caught (powershell-style.md 5a).
            Mock -CommandName Invoke-XmipContainerTool -MockWith { } -ParameterFilter { $Test }
            Mock -CommandName Invoke-XmipContainerTool -MockWith {
                throw [System.InvalidOperationException]::new('asked without -Test')
            }
            Test-XmipContainerThere -Tool 'tool' -Argument 'inspect', 'gone' | Should-BeFalse
        }
    }

    It 'takes them away where a build fails once it made them, the fault kept' {
        [hashtable] $given = @{
            Area    = (Join-Path -Path $TestDrive -ChildPath 'failed')
            Cluster = $script:ClusterName
        }

        InModuleScope Xmip -Parameters $given {
            param($Area, $Cluster)

            $null = New-Item -ItemType Directory -Path $Area -Force
            [string] $handed = Join-Path -Path $Area -ChildPath 'build.clixml'
            [string] $record = Join-Path -Path $Area -ChildPath 'build.toml'
            [hashtable] $start = @{
                Cluster    = $Cluster
                RunsAs     = 'Container'
                SourceFile = (Get-XmipSystemTestLayout).Configuration
                Path       = $Area
                Choice     = @{}
            }
            [hashtable] $script:Expected = $start
            Mock -CommandName Invoke-XmipSystemTestBuild -MockWith { 'roll' }
            Mock -CommandName Invoke-XmipSystemTestService -MockWith { 'xmip-service' }
            Mock -CommandName Start-XmipSystemTestContainer -MockWith {
                throw [System.InvalidOperationException]::new('FAILED: DS1 was not ready')
            }
            Mock -CommandName Start-XmipSystemTestRollProcess -MockWith { 7 }
            Mock -CommandName Remove-XmipSystemTestContainer

            Export-Clixml -LiteralPath $handed -InputObject $start
            Complete-XmipSystemTestBuild -Record $record -Handed $handed
            Should-Invoke -CommandName Remove-XmipSystemTestContainer -ParameterFilter {
                $Cluster -eq $script:Expected.Cluster -and $Area -eq $script:Expected.Path
            } -Times 1 -Exactly
            Should-Invoke -CommandName Start-XmipSystemTestRollProcess -Times 0 -Exactly
            $written = Read-XmipToml -Path $record
            Get-TomlValue -Node $written -Name 'state' | Should-Be 'FAILED'
            Get-TomlValue -Node $written -Name 'fault' | Should-Be 'FAILED: DS1 was not ready'

            Mock -CommandName Remove-XmipSystemTestContainer -MockWith {
                throw [System.InvalidOperationException]::new('FAILED: tool rm exited 1: busy')
            }
            Export-Clixml -LiteralPath $handed -InputObject $start
            Complete-XmipSystemTestBuild -Record $record -Handed $handed
            Get-TomlValue -Node (Read-XmipToml -Path $record) -Name 'fault' | Should-Be (
                'FAILED: DS1 was not ready The containers were not taken away: ' +
                'FAILED: tool rm exited 1: busy')
        }
    }

    It 'goes with a roll or a build Stop-XmipTest stops, and with no run of another kind' {
        [hashtable] $given = @{
            Area    = (Join-Path -Path $TestDrive -ChildPath 'stopped')
            Cluster = $script:ClusterName
        }

        InModuleScope Xmip -Parameters $given {
            param($Area, $Cluster)

            [hashtable] $script:Expected = @{ Cluster = $Cluster; Path = $Area }
            [scriptblock] $listed = {
                param([int] $Id, [string] $Kind, [string] $State, [string] $RunsAs)
                [hashtable] $row = @{
                    Suite = 'Xmip.ReferenceEnvironment'
                    Kind  = $Kind
                    State = $State
                    Id    = $Id
                }
                New-XmipTestStatus @row -Property @{
                    RunsAs  = $RunsAs
                    Cluster = $script:Expected.Cluster
                    Path    = $script:Expected.Path
                    Record  = ''
                    Stress  = 'Normal'
                }
            }
            [object[]] $script:Listed = @(
                & $listed -Id 31 -Kind 'build' -State 'building' -RunsAs 'Container'
                & $listed -Id 32 -Kind 'roll' -State 'running' -RunsAs 'Container'
                & $listed -Id 33 -Kind 'roll' -State 'running' -RunsAs 'Process'
            )
            Mock -CommandName Get-XmipTestStatus -MockWith { $script:Listed }
            Mock -CommandName Stop-XmipDetachedRun
            Mock -CommandName Get-XmipTestNode
            Mock -CommandName Stop-XmipTestCluster
            Mock -CommandName Stop-XmipProcess
            Mock -CommandName Remove-XmipSystemTestImage
            Mock -CommandName Remove-XmipSystemTestContainer
            Mock -CommandName Restore-XmipSystemTestFolder
            Mock -CommandName Write-XmipAudit
            Mock -CommandName Update-XmipPromptFollowing

            Stop-XmipTest -Id 31, 32, 33 -Confirm:$false
            Should-Invoke -CommandName Remove-XmipSystemTestContainer -ParameterFilter {
                $Cluster -eq $script:Expected.Cluster -and $Area -eq $script:Expected.Path
            } -Times 2 -Exactly
            Should-Invoke -CommandName Remove-XmipSystemTestContainer -Times 2 -Exactly
            # The Send Port's folder a strike left unwritable is given back for
            # the roll of local processes alone (ADR-0028, amendment 2026-12-08).
            Should-Invoke -CommandName Restore-XmipSystemTestFolder -ParameterFilter {
                $Cluster -eq $script:Expected.Cluster
            } -Times 1 -Exactly
        }
    }
}
