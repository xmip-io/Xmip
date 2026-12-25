#requires -PSEdition Core

<#
    What a cluster file's [environment] makes, and what this host gives it
    (ADR-0015, amendment 2026-11-25; the owner, 2026-11-25: *I still don't
    get why there is a need for two files?*), without a hypervisor:

    - Resolve-XmipDeployMachine: one virtual machine for each node, each far
      end, each proxy and each machine of its own, named XMIP-<name>, in the
      order their addresses are given; sized by its own table, else the
      default, else the built-in; given the way out where its node declares
      online, and a proxy's always (ADR-0079); and
      described in one line by its role, from what the file declares, and its
      operating system, in its image's own words (the owner, 2026-11-25:
      "I want it to state Role and OS type"). Refused: a machine with no
      os, an os no image names, a far end named as a node, a Windows name
      longer than NetBIOS takes.
    - Get-XmipDeployHypervisor: the kind the host makes, Hyper-V on
      Windows and libvirt on Linux; -Hypervisor hyperv for Ansible from WSL
      alone.
    - Get-XmipDeployFreeNetwork: the first private /24 no host prefix
      overlaps.
    - Get-XmipDeployHost: a fact given is taken over one kept, one kept over
      Xmip's own; what is given or chosen is kept, and read back; an image
      and a tool are found by their SHA-256, each read once; the build of
      this tree is named where it is not there.
    - Read-XmipDeployedEnvironment: nothing where no environment of the
      cluster is deployed.

    Style: doc/governance/powershell-style.md
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    [string] $script:Cluster = (Get-XmipTestCluster).Name

    # The Reference Environment, as Read-XmipToml reads it.
    function Read-Cluster {
        & (Get-Module -Name Xmip) {
            Read-XmipToml -Path (Get-XmipSystemTestLayout).Configuration
        }
    }

    # The machines a cluster file's [environment] makes.
    function Resolve-Machine {
        param($Content)

        & (Get-Module -Name Xmip) { param($Content) Resolve-XmipDeployMachine -Cluster $Content } (
            $Content)
    }

    # An estate of the test's own under -Folder: Cargo.toml's version, the
    # build of it under .local-work/package, and prerequisite.toml's
    # archives, each a file whose SHA-256 is its text's.
    function New-Estate {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'Makes an estate under the test folder alone')]
        param([string] $Folder, [switch] $Built)

        $null = New-Item -Path $Folder -ItemType Directory -Force
        Set-Content -LiteralPath (Join-Path -Path $Folder -ChildPath 'Cargo.toml') -Value (
            "[package]`nname = `"xmip`"`nversion = `"9.9.9`"")
        [string] $package = Join-Path -Path $Folder -ChildPath '.local-work/package/9.9.9'
        if ($Built) {
            foreach ($file in 'xmip-9.9.9-personal-computer-windows-x64.zip',
                'xmip-9.9.9-personal-computer-linux-x64.rpm',
                'modules/windows/order_approval.dll', 'modules/linux/liborder_approval.so',
                'far-end/windows/xmip-system-test-external.exe',
                'far-end/linux/xmip-system-test-external',
                'personal-computer-windows-x64/xmip/bin/xmip-service.exe',
                'personal-computer-linux-x64/xmip/bin/xmip-service') {
                [string] $path = Join-Path -Path $package -ChildPath $file
                $null = New-Item -Path (Split-Path $path) -ItemType Directory -Force
                Set-Content -LiteralPath $path -Value $file
            }
        }
        [string] $images = Join-Path -Path $Folder -ChildPath 'images'
        $null = New-Item -Path $images -ItemType Directory -Force
        [string[]] $lines = foreach ($tool in 'powershell', 'dsc') {
            "[prerequisite.$tool.archive]"
            foreach ($family in 'linux', 'windows') {
                [string] $name = "$tool-$family.archive"
                [string] $path = Join-Path -Path $images -ChildPath $name
                Set-Content -LiteralPath $path -Value $name -NoNewline
                [string] $sha = (Get-FileHash -LiteralPath $path).Hash.ToLowerInvariant()
                "$family = { file = `"$name`", sha256 = `"$sha`" }"
            }
        }
        Set-Content -LiteralPath (
            Join-Path -Path $Folder -ChildPath 'prerequisite.toml') -Value $lines
        return $images
    }
}

Describe 'The machines a cluster file''s environment makes' {
    BeforeAll {
        $script:Content = Read-Cluster
        [hashtable[]] $script:Machines = @(Resolve-Machine -Content $script:Content)
        $script:Environment = $script:Content['environment']
        [string[]] $script:Nodes = @($script:Content['nodes'].Keys)
        [string[]] $script:FarEnds = @($script:Environment['far_ends']['senders']) +
        @($script:Environment['far_ends']['receivers'])
        # The proxies, far ends of their own after the receivers (ADR-0079).
        [string[]] $script:Proxies = @($script:Environment['far_ends']['proxies'] |
                Where-Object { $_ })
    }

    It 'makes one for each node, each far end and each machine of its own, in address order' {
        [string[]] $own = @($script:Environment['machines'].Keys | Where-Object {
                $_ -notin $script:Nodes -and $_ -notin $script:FarEnds -and
                $_ -notin $script:Proxies })
        @($script:Machines | ForEach-Object { $_.name }) |
            Should-BeCollection @($own + $script:FarEnds + $script:Proxies + $script:Nodes)
        @($script:Machines | ForEach-Object { $_.machine }) |
            Should-BeCollection @($script:Machines | ForEach-Object { "XMIP-$($_.name)" })
        @($script:Machines | Where-Object { $_.kind -eq 'far end' }).Count |
            Should-Be $script:FarEnds.Count
        @($script:Machines | Where-Object { $_.kind -eq 'proxy' }).Count |
            Should-Be $script:Proxies.Count
    }

    It 'sizes each by its own table, else the default, key by key' {
        $default = $script:Environment['machine']
        foreach ($machine in $script:Machines) {
            $own = $script:Environment['machines'][$machine.name]
            foreach ($key in 'os', 'cpu', 'memory_gb', 'disk_gb') {
                [object] $expected = ($null -ne $own -and $own.Contains($key)) ? $own[$key] :
                $default[$key]
                $machine[$key] | Should-Be $expected -Because "$($machine.name)'s $key"
            }
        }
    }

    It 'gives the way out only to the machine of a node that declares online, and a proxy''s' {
        [string[]] $online = @($script:Nodes | Where-Object {
                @($script:Content['nodes'][$_]['capabilities']) -contains 'online' })
        $online | Should-NotBeNull
        # A proxy installs its software from the distribution's repositories,
        # and is the way its nodes reach beyond it.
        @($script:Machines | Where-Object { $_.online } | ForEach-Object { $_.name }) |
            Should-BeCollection @($script:Proxies + $online)
    }

    It 'describes each by its role and operating system, in one line' {
        [char] $dot = [char] 0x00B7
        foreach ($machine in $script:Machines) {
            $machine.description |
                Should-MatchString "^\S.* $([regex]::Escape($machine.name)) $dot \S"
            $machine.description | Should-NotMatchString "`n"
            [string] $os = $script:Environment['images'][$machine.os]['name']
            $machine.description | Should-BeLikeString "* $dot $os"
        }
        [hashtable] $storage = @($script:Machines | Where-Object { $_.storage })[0]
        $storage.description | Should-BeLikeString "Storage node $($storage.name) $dot *"
        [string] $controller = $script:Environment['domain_controller']
        @($script:Machines | Where-Object { $_.name -eq $controller })[0].description |
            Should-BeLikeString "Domain controller and gateway $controller $dot *"
        [string] $sender = $script:Environment['far_ends']['senders'][0]
        @($script:Machines | Where-Object { $_.name -eq $sender })[0].description |
            Should-BeLikeString "Sender far end $sender $dot *"
    }

    It 'refuses a machine with no os, and an os no image names' {
        $content = Read-Cluster
        $content['environment']['machine'].Remove('os')
        { Resolve-Machine -Content $content } | Should-Throw -ExceptionMessage '*names no os*'
        $content = Read-Cluster
        $content['environment']['machine']['os'] = 'Nothing'
        { Resolve-Machine -Content $content } |
            Should-Throw -ExceptionMessage '*runs Nothing, which no*'
    }

    It 'refuses a far end named as a node' {
        $content = Read-Cluster
        $content['environment']['far_ends']['senders'] = @($script:Nodes[0])
        { Resolve-Machine -Content $content } |
            Should-Throw -ExceptionMessage "*names $($script:Nodes[0]) twice*"
    }

    It 'refuses a Windows machine whose name is longer than a Windows computer''s may be' {
        $content = Read-Cluster
        $content['environment']['machines']['ABCDEFGHIJK'] = [ordered] @{
            os = 'WindowsServer2025'
        }
        { Resolve-Machine -Content $content } |
            Should-Throw -ExceptionMessage '*longer than the 15 characters*'
    }
}

Describe 'What this host gives' {
    It 'takes the host''s own kind of virtual machine, and hyperv from WSL for Ansible alone' {
        [string] $own = $IsWindows ? 'hyperv' : ($IsLinux ? 'libvirt' : '')
        if (-not $own) {
            { & (Get-Module -Name Xmip) { Get-XmipDeployHypervisor } } |
                Should-Throw -ExceptionMessage '*macOS has neither*'
            return
        }
        & (Get-Module -Name Xmip) { Get-XmipDeployHypervisor } | Should-Be $own
        [string] $other = ($own -eq 'hyperv') ? 'libvirt' : 'hyperv'
        { & (Get-Module -Name Xmip) { param($Other) Get-XmipDeployHypervisor -Hypervisor $Other } (
                $other) } | Should-Throw -ExceptionMessage '*taken only by Ansible from WSL*'
    }

    It 'picks the first private /24 no prefix of the host overlaps' {
        & (Get-Module -Name Xmip) {
            Get-XmipDeployFreeNetwork -Taken @('10.77.0.1/24', '192.168.1.5/24')
        } | Should-Be '10.77.1.0/24'
        & (Get-Module -Name Xmip) {
            Get-XmipDeployFreeNetwork -Taken @('10.77.0.1/23', '10.77.2.9/32')
        } | Should-Be '10.77.3.0/24' -Because 'a /23 holds two, and one address one'
        { & (Get-Module -Name Xmip) { Get-XmipDeployFreeNetwork -Taken @('10.0.0.0/8') } } |
            Should-Throw -ExceptionMessage '*every network of 10.77.0.0/16 overlaps*'
    }

    It 'takes a fact given over one kept, one kept over its own, and keeps what it took' {
        [string] $images = New-Estate -Folder (Join-Path -Path $TestDrive -ChildPath 'kept') -Built
        [string] $estate = Split-Path $images
        $content = Read-Cluster
        [hashtable] $made = @{ Content = $content; Estate = $estate; Images = $images }
        [hashtable] $taken = InModuleScope Xmip -Parameters $made {
            param($Content, $Estate, $Images)
            Mock Get-XmipDeployHostPrefix { @('10.77.0.1/24') }
            Mock Get-XmipDeployDiskRoot { 'disks' }
            Mock Get-XmipDeployHostSwitch { @('one', 'two') }
            Mock Add-XmipDeployImage { $Facts['Images'] = @{}; $Facts['Tools'] = @{} }
            [hashtable[]] $machines = @(Resolve-XmipDeployMachine -Cluster $Content)
            [hashtable] $asked = @{ Cluster = 'X'; Content = $Content; Machines = $machines
                Hypervisor = 'hyperv'; Technology = 'msdsc'; Estate = $Estate
                State = (Join-Path -Path $Estate -ChildPath 'state')
            }
            [hashtable] $first = Get-XmipDeployHost @asked -Given @{
                Uplink = 'two'; ImageFolder = $Images; Operator = @('CN=another')
            }
            Write-XmipDeployHost -Folder $Estate -Facts $first
            [hashtable] $kept = Read-XmipDeployHost -Folder $Estate
            [hashtable] $second = Get-XmipDeployHost @asked -Kept $kept -Given @{
                DiskFolder = 'elsewhere'
            }
            [hashtable] $modes = @{}
            foreach ($mode in 'Development', 'Test', 'Installed') {
                $modes[$mode] = Get-XmipDeployHost @asked -Kept $kept -Given @{
                    Mode = $mode; Operator = @('*')
                }
            }
            [hashtable] $again = Get-XmipDeployHost @asked -Kept $modes.Test.Given
            @{ First = $first; Second = $second; Modes = $modes; Again = $again }
        }
        $taken.First.Network | Should-Be '10.77.1.0/24'
        $taken.First.Uplink | Should-Be 'two'
        $taken.First.Root | Should-Be (Join-Path -Path 'disks' -ChildPath 'Xmip-X')
        $taken.First.Operators | Should-BeCollection @('CN=another')
        $taken.First.Operator.Length | Should-Be 0
        foreach ($mode in 'Test', 'Development') {
            $taken.Modes[$mode].Operators | Should-BeCollection @("CN=$([Environment]::UserName)")
            $taken.Modes[$mode].Operator | Should-Be (Join-Path $estate 'state/operator')
        }
        $taken.Modes.Installed.Operators.Count | Should-Be 0
        $taken.Modes.Installed.Operator.Length | Should-Be 0
        $taken.Again.Operators.Count | Should-Be 0
        $taken.Again.Operator.Length | Should-Be 0
        # Kept, and taken by the next run that gives none; given over kept.
        $taken.Second.Network | Should-Be '10.77.1.0/24'
        $taken.Second.Uplink | Should-Be 'two'
        $taken.Second.ImageFolder | Should-Be $images
        $taken.Second.Operators | Should-ContainCollection 'CN=another'
        $taken.Second.Root | Should-Be (Join-Path -Path 'elsewhere' -ChildPath 'Xmip-X')
    }

    It 'refuses an uplink where the host has several and none is given or kept' {
        [string] $estate =
        Split-Path (New-Estate -Folder (Join-Path -Path $TestDrive -ChildPath 'uplink') -Built)
        { InModuleScope Xmip -Parameters @{ Content = (Read-Cluster); Estate = $estate } {
                param($Content, $Estate)
                Mock Get-XmipDeployHostPrefix { @() }
                Mock Get-XmipDeployDiskRoot { 'disks' }
                Mock Get-XmipDeployHostSwitch { @('one', 'two') }
                [hashtable[]] $machines = @(Resolve-XmipDeployMachine -Cluster $Content)
                Get-XmipDeployHost -Cluster 'X' -Content $Content -Machines $machines -Hypervisor (
                    'hyperv') -Technology 'msdsc' -Estate $Estate -State $Estate
            } } | Should-Throw -ExceptionMessage '*it has one, two: name one with -Uplink*'
    }

    It 'finds an image and a tool by its SHA-256, reading each file once' {
        [string] $images = New-Estate -Folder (Join-Path -Path $TestDrive -ChildPath 'found') -Built
        [string] $estate = Split-Path $images
        $content = Read-Cluster
        [string] $iso = Join-Path -Path $images -ChildPath 'nested/any-name.iso'
        $null = New-Item -Path (Split-Path $iso) -ItemType Directory -Force
        Set-Content -LiteralPath $iso -Value 'an image' -NoNewline
        [string] $sha = (Get-FileHash -LiteralPath $iso).Hash.ToLowerInvariant()
        foreach ($os in @($content['environment']['images'].Keys)) {
            $content['environment']['images'][$os]['sha256'] = $sha.ToUpperInvariant()
        }
        [hashtable] $made = @{ Content = $content; Estate = $estate; Images = $images }
        [hashtable] $found = InModuleScope Xmip -Parameters $made {
            param($Content, $Estate, $Images)
            [hashtable[]] $machines = @(Resolve-XmipDeployMachine -Cluster $Content)
            [hashtable] $facts = @{ ImageFolder = $Images; Hashes = @{} }
            [hashtable] $asked = @{ Facts = $facts; Content = $Content['environment']
                Machines = $machines; Technology = 'msdsc'; Estate = $Estate
            }
            Add-XmipDeployImage @asked
            Mock Get-FileHash { throw 'read again' }
            Add-XmipDeployImage @asked
            $facts
        }
        @($found.Images.Values | Sort-Object -Unique) | Should-BeCollection @($iso)
        $found.Tools.Linux.pwsh.path |
            Should-Be (Join-Path -Path $images -ChildPath 'powershell-linux.archive')
        $found.Tools.Windows.dsc.path |
            Should-Be (Join-Path -Path $images -ChildPath 'dsc-windows.archive')
        $found.Hashes[$iso].sha256 | Should-Be $sha
    }

    It 'refuses an image no file under the folder has the SHA-256 of' {
        [string] $images =
        New-Estate -Folder (Join-Path -Path $TestDrive -ChildPath 'missing') -Built
        [string] $refused = "*no image under $images has the SHA-256*-ImageFolder*"
        { InModuleScope Xmip -Parameters @{ Content = (Read-Cluster); Images = $images } {
                param($Content, $Images)
                [hashtable[]] $machines = @(Resolve-XmipDeployMachine -Cluster $Content)
                Add-XmipDeployImage -Facts @{ ImageFolder = $Images; Hashes = @{} } -Content (
                    $Content['environment']) -Machines $machines -Technology 'msdsc' -Estate (
                    Split-Path $Images)
            } } | Should-Throw -ExceptionMessage $refused
    }

    It 'names the build that makes what a machine is given where it is not there' {
        [string] $estate =
        Split-Path (New-Estate -Folder (Join-Path -Path $TestDrive -ChildPath 'unbuilt'))
        [string] $absent = '*which is not there: Build-XmipService -Site personal-computer*'
        { InModuleScope Xmip -Parameters @{ Content = (Read-Cluster); Estate = $estate } {
                param($Content, $Estate)
                [hashtable[]] $machines = @(Resolve-XmipDeployMachine -Cluster $Content)
                Add-XmipDeployBuild -Facts @{} -Content $Content -Machines $machines -Estate (
                    $Estate)
            } } | Should-Throw -ExceptionMessage $absent
        [string] $built =
        Split-Path (New-Estate -Folder (Join-Path -Path $TestDrive -ChildPath 'built') -Built)
        [hashtable] $facts = InModuleScope Xmip -Parameters @{
            Content = (Read-Cluster)
            Estate  = $built
        } {
            param($Content, $Estate)
            [hashtable[]] $machines = @(Resolve-XmipDeployMachine -Cluster $Content)
            [hashtable] $facts = @{}
            Add-XmipDeployBuild -Facts $facts -Content $Content -Machines $machines -Estate $Estate
            $facts
        }
        $facts.Packages.Windows.path |
            Should-BeLikeString '*xmip-9.9.9-personal-computer-windows-x64.zip'
        $facts.Packages.Linux.modules | Should-BeLikeString '*modules*linux'
        $facts.Programs.Windows.file | Should-Be 'xmip-system-test-external.exe'
        $facts.Slicer | Should-BeLikeString '*personal-computer-*-x64*xmip-service*'
    }

    It 'answers nothing where no environment of the cluster is deployed here' {
        InModuleScope Xmip -Parameters @{ Cluster = $script:Cluster } {
            param($Cluster)
            Mock Get-XmipDeployStateFolder { Join-Path -Path $TestDrive -ChildPath 'none' }
            Read-XmipDeployedEnvironment -Cluster $Cluster | Should-BeNull
        }
    }
}

Describe 'Directory provisioning plan' {
    It 'distinguishes directory rights from rights in the selected cluster' {
        InModuleScope Xmip {
            Mock Get-XmipClusterName { 'Warehouse' }
            $map = @(Get-XmipDirectoryMap -Path 'Any file.xmip')
            Should -Invoke Get-XmipClusterName -Exactly -Times 1 -ParameterFilter {
                $RequireCluster -and $Path -eq 'Any file.xmip'
            }
            $directory = @($map | Where-Object Scope -EQ 'Directory')
            $directory.ProposedGroup | Should -Be @(
                'xmip-observers'
                'xmip-operators'
                'xmip-developer'
                'xmip-admins'
            )
            $local = @($map | Where-Object Scope -EQ 'Cluster')
            $local.ProposedGroup | Should -Be @(
                'xmip-Warehouse-observers'
                'xmip-Warehouse-operators'
                'xmip-Warehouse-developers'
                'xmip-Warehouse-admins'
            )
            $local.Role | Should -Be @('Observer', 'Operator', 'Developer', 'Administrator')
            $directory.Role | Should -Be $local.Role
            $local.IntendedRights | Should -Be @(
                'Observe only'
                'Observe and take operational actions'
                'Operate and change configuration and binaries'
                'All rights in scope, including access management'
            )
            $directory.IntendedRights | Should -Be $local.IntendedRights
        }
    }

    It 'keeps service identities separate from human directory grants' {
        InModuleScope Xmip {
            Mock Get-XmipClusterName { 'Warehouse' }
            $rows = @(Get-XmipDirectoryMap -Path 'Selected.xmip' -Runtime)
            $rows.Unqualified | Should -Be @(
                'xmip-runtime', 'xmip-runtime-receive', 'xmip-runtime-process', 'xmip-runtime-send'
            )
            $rows.ClusterAccount | Should -Be @(
                'xmip-Warehouse-runtime'
                'xmip-Warehouse-runtime-receive'
                'xmip-Warehouse-runtime-process'
                'xmip-Warehouse-runtime-send'
            )
            $rows[0].PSObject.Properties.Name | Should -Not -Contain 'Role'
        }
    }

    It 'refuses a node file without proposing groups' {
        InModuleScope Xmip {
            Mock Get-XmipClusterName { throw 'not a cluster file' }
            { Get-XmipDirectoryMap -Path 'Node.xmip' } | Should -Throw '*not a cluster file*'
        }
    }
}
