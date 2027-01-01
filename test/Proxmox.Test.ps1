#requires -PSEdition Core

# Resolve the site bindings without a hypervisor, a guest or a login.
BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    function Read-TestPlan {
        param($Site, $Machines)

        & (Get-Module -Name Xmip) {
            param($Site, $Machines)

            Read-XmipProxmoxPlan -Environment @{ proxmox = $Site } -Machines $Machines
        } $Site $Machines
    }
}

Describe 'Proxmox template selection' {
    BeforeEach {
        $script:site = @{
            host      = 'pve-site'
            templates = @{ linux = 900 }
            vmids     = @{ inbound = 401; outbound = 402 }
        }
        $script:machines = @(
            @{ name = 'inbound'; family = 'Linux'; os = 'linux'; dynamic_memory = $null }
            @{ name = 'outbound'; family = 'Linux'; os = 'linux'; dynamic_memory = $null }
        )
    }

    It 'keeps the assigned VM ID when machines change order' {
        [array]::Reverse($script:machines)
        $plan = Read-TestPlan -Site $script:site -Machines $script:machines
        $plan.guests.inbound.vmid | Should-Be 401
        $plan.guests.outbound.vmid | Should-Be 402
        $plan.guests.outbound.template | Should-Be 900
    }

    It 'refuses a duplicate ID before provisioning' {
        $script:site.vmids.outbound = 401
        { Read-TestPlan -Site $script:site -Machines $script:machines } |
            Should-Throw -ExceptionMessage '*distinct VM ID*'
    }

    It 'reserves the source template ID' {
        $script:site.vmids.inbound = 900
        { Read-TestPlan -Site $script:site -Machines $script:machines } |
            Should-Throw -ExceptionMessage '*distinct VM ID*'
    }

    It 'requires approval for each image' {
        $script:machines[1].os = 'unlisted'
        { Read-TestPlan -Site $script:site -Machines $script:machines } |
            Should-Throw -ExceptionMessage '*templates.unlisted*'
    }

    It 'names the storage a host key lies in, local where the site names none' {
        (Read-TestPlan -Site $script:site -Machines $script:machines).snippets |
            Should-Be 'local'
        $script:site.snippets = 'keys'
        (Read-TestPlan -Site $script:site -Machines $script:machines).snippets | Should-Be 'keys'
        $script:site.snippets = 'keys:iso/x'
        { Read-TestPlan -Site $script:site -Machines $script:machines } |
            Should-Throw -ExceptionMessage '*proxmox.snippets*'
    }

    It 'refuses a guest family the provider cannot configure' {
        $script:machines[0].family = 'Other'
        { Read-TestPlan -Site $script:site -Machines $script:machines } |
            Should-Throw -ExceptionMessage '*Linux or Windows template*'
    }

    It 'keeps one cluster and the same workloads on Hyper-V and Proxmox' {
        $lab = New-XmipTestEnvironment -Folder "$TestDrive/lab" -Technology msdsc
        $lab.Hypervisor = 'hyperv'
        $reference = Read-XmipTestEnvironment -Environment $lab -Run $TestDrive
        $script:site.templates = @{}
        $script:site.vmids = @{}
        foreach ($guest in $reference.Listed) {
            if (-not $script:site.templates.Contains($guest.os)) {
                $script:site.templates[$guest.os] = 9000 + $script:site.templates.Count
            }
            $script:site.vmids[$guest.name] = 100 + $script:site.vmids.Count
        }
        $lab.Facts.Proxmox = Read-TestPlan -Site $script:site -Machines $reference.Listed
        $lab.Hypervisor = 'proxmox'
        $lab.Technology = 'ansible'
        $actual = Read-XmipTestEnvironment -Environment $lab -Run $TestDrive
        $path = Write-XmipTestInventory -Environment $lab -Run $lab.Folder
        $groups = (Read-XmipTestYaml -Path $path).all.children
        $groups.windows.vars.ansible_connection | Should-Be 'ssh'
        $groups.windows.vars.ansible_shell_type | Should-Be 'powershell'
        foreach ($family in 'linux', 'windows') {
            $groups[$family].vars.ansible_ssh_common_args |
                Should-Be '-o UserKnownHostsFile=known_hosts -o StrictHostKeyChecking=yes'
        }
        $groups.xmip_hypervisor_host.vars.xmip_snippets | Should-Be 'local'
        $groups.xmip_far_ends.hosts.Count | Should-Be $reference.FarEnds.Count
        foreach ($endpoint in $groups.xmip_far_ends.hosts.Values) {
            $endpoint.xmip_dsc.document | Should-Be 'far-end-program.dsc.yaml'
        }
        foreach ($node in $reference.Nodes) {
            $guest = $groups.xmip_nodes.hosts[$node.machine.name].xmip_dsc
            $guest.document | Should-Be 'node.dsc.yaml'
            $guest.parameters.node | Should-Be $node.node
            $guest.parameters.family | Should-Be $node.machine.family
            $guest.files['node.key'] | Should-MatchString 'node\.key$'
        }
        $actual.Sha256 | Should-Be $reference.Sha256
        $actual.Placed | Should-Be $reference.Placed
        $actual.Bind | Should-Be $reference.Bind
        $actual.Common.secretPath | Should-Be ''
        $actual.Machines.Count | Should-Be $reference.Machines.Count
        for ($i = 0; $i -lt $actual.Machines.Count; $i++) {
            $expected = $reference.Machines[$i]
            $guest = $actual.Machines[$i]
            $guest.name | Should-Be $expected.name
            $guest.address | Should-Be $expected.address
            $guest.network.gateway | Should-Be $expected.network.gateway
            $guest.network.uplink | Should-Be $expected.network.uplink
            $guest.dynamicMemory['minimumMB'] | Should-Be $expected.dynamicMemory['minimumMB']
            $guest.dynamicMemory['maximumMB'] | Should-Be $expected.dynamicMemory['maximumMB']
        }
    }
}
