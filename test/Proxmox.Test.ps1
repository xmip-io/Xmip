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
        $site = @{
            host = 'pve-site'
            templates = @{ linux = 900 }
            vmids = @{ inbound = 401; outbound = 402 }
        }
        $machines = @(
            @{ name = 'inbound'; family = 'Linux'; os = 'linux'; dynamic_memory = $null }
            @{ name = 'outbound'; family = 'Linux'; os = 'linux'; dynamic_memory = $null }
        )
    }

    It 'keeps the assigned VM ID when machines change order' {
        [array]::Reverse($machines)
        $plan = Read-TestPlan -Site $site -Machines $machines
        $plan.guests.inbound.vmid | Should-Be 401
        $plan.guests.outbound.vmid | Should-Be 402
        $plan.guests.outbound.template | Should-Be 900
    }

    It 'refuses a duplicate ID before provisioning' {
        $site.vmids.outbound = 401
        { Read-TestPlan -Site $site -Machines $machines } |
            Should-Throw -ExceptionMessage '*distinct VM ID*'
    }

    It 'reserves the source template ID' {
        $site.vmids.inbound = 900
        { Read-TestPlan -Site $site -Machines $machines } |
            Should-Throw -ExceptionMessage '*distinct VM ID*'
    }

    It 'requires approval for each image' {
        $machines[1].os = 'unlisted'
        { Read-TestPlan -Site $site -Machines $machines } |
            Should-Throw -ExceptionMessage '*templates.unlisted*'
    }

    It 'refuses a guest family the provider cannot configure' {
        $machines[0].family = 'Windows'
        { Read-TestPlan -Site $site -Machines $machines } |
            Should-Throw -ExceptionMessage '*Linux template*'
    }
}
