#requires -PSEdition Core

BeforeAll {
    . (Join-Path $PSScriptRoot 'Initialize-XmipTest.ps1')
    $script:designs = Join-Path $PSScriptRoot 'core/system-test/configuration'
    $script:file = (Get-ChildItem $script:designs -Filter '*.xmip' |
            Select-Object -First 1).FullName
}

Describe 'Deployment readiness before provisioning' {
    It 'rejects malformed configuration without repeating confidential input' {
        $path = Join-Path $TestDrive 'broken.xmip'
        Set-Content -LiteralPath $path -Value 'secret = "private-test-value'
        $rows = @(Get-XmipDeploymentReadiness -Path $path)
        $rows.Count | Should-Be 1
        $rows[0].State | Should-Be 'Blocked'
        $rows[0].Detail.Contains('private-test-value') | Should-BeFalse
    }

    It 'requires an explicit saved design' {
        (Get-XmipDeploymentReadiness -Path $TestDrive).State | Should-Be 'Blocked'
    }

    It 'does not build or plan VMs during a process check' {
        Mock -ModuleName Xmip Build-XmipOperatorModule { throw 'Unexpected build' }
        Mock -ModuleName Xmip Get-XmipDeployHost { throw 'Unexpected VM plan' }
        $rows = @(Get-XmipDeploymentReadiness -Path $script:file -Model Processes)
        @($rows | Where-Object Model -NE Shared | Where-Object Model -NE Processes).Count |
            Should-Be 0
        ($rows.Check -contains 'Roll') | Should-BeTrue
        ($rows.Check -contains 'Service') | Should-BeTrue
        Should-Invoke -ModuleName Xmip -CommandName Build-XmipOperatorModule -Times 0 -Exactly
        Should-Invoke -ModuleName Xmip -CommandName Get-XmipDeployHost -Times 0 -Exactly
    }

    It 'keeps workload checks independent of local installation media for every design' {
        Mock -ModuleName Xmip Get-XmipContainerTool { throw 'Missing engine' }
        Mock -ModuleName Xmip Initialize-XmipDeployIdentity { throw 'Unexpected issuance' }
        foreach ($design in Get-ChildItem $script:designs -Filter '*.xmip') {
            $rows = @(Get-XmipDeploymentReadiness -Path $design.FullName -Mode Test -ImageFolder (
                    $TestDrive))
            ($rows | Where-Object Check -EQ Workloads).State | Should-Be 'Passed'
            ($rows | Where-Object Check -EQ Engine).State | Should-Be 'Blocked'
            $media = @($rows | Where-Object Check -EQ Media)
            ($media.Count -gt 1) | Should-BeTrue
            @($media | Where-Object State -NE Blocked).Count | Should-Be 0
            @($rows | Where-Object Check -EQ Connectivity).Count | Should-Be 4
            @($rows | Where-Object File -NE $design.FullName).Count | Should-Be 0
            ($rows | Where-Object Check -EQ 'Target inventory').State | Should-Be 'Unverified'
        }
        Should-Invoke -ModuleName Xmip -CommandName Initialize-XmipDeployIdentity -Times 0 -Exactly
    }

    It 'reports a missing local image without a pull' {
        Mock -ModuleName Xmip Get-XmipContainerTool { 'engine' }
        Mock -ModuleName Xmip Invoke-XmipContainerTool { throw 'Image missing' }
        $rows = Get-XmipDeploymentReadiness $script:file -Model Containers
        ($rows | Where-Object Check -EQ 'Local image').State | Should-Be 'Blocked'
        Should-Invoke -ModuleName Xmip -CommandName Invoke-XmipContainerTool -Exactly -Times (
            1) -ParameterFilter {
            $Argument[0] -eq 'image' -and $Argument[1] -eq 'inspect'
        }
    }

    It 'does not attribute controller memory to a remote hypervisor' {
        $rows = & (Get-Module Xmip) {
            $guest = @{ name = 'x'; family = 'Linux'; memory_gb = 2; disk_gb = 30
                dynamic_memory = @{ minimum_gb = 1; maximum_gb = 4 }
            }
            $context = @{ Model = 'VirtualMachines'; Cluster = 'sample'; File = 'example.xmip' }
            Get-XmipCapacityReadiness -Context $context -Machines @($guest) -Kind proxmox -Remote (
                $true)
        }
        $ram = $rows | Where-Object Check -EQ Memory
        $ram.State | Should-Be 'Unverified'
        $ram.Detail | Should-MatchString 'startup 4'
    }

    It 'refuses a subnet without enough usable addresses' {
        $failed = & (Get-Module Xmip) {
            try {
                $null = Get-XmipGuestRange -Facts @{ Network = '192.0.2.0/30' } -Listed @(@{}, @{})
                return $false
            }
            catch { return $_.Exception.Message -like '*too few addresses*' }
        }
        $failed | Should-BeTrue
    }

    It 'flags an unreadable certificate and leaves the private state alone' {
        $here = Join-Path $TestDrive 'identity/foo'
        $null = New-Item -ItemType Directory -Path $here -Force
        Set-Content -LiteralPath (Join-Path $here 'node.pem') -Value 'broken'
        $rows = & (Get-Module Xmip) {
            param($Root)
            $plan = @{ Nodes = @(@{ name = 'foo' }, @{ name = 'bar' }); FarEnds = @() }
            $context = @{ Model = 'VirtualMachines'; Cluster = 'sample'; File = 'example.xmip' }
            Get-XmipIdentityReadiness -Context $context -Plan $plan -Folder $Root
        } $TestDrive
        ($rows | Where-Object Check -EQ 'Identity foo').State | Should-Be 'Blocked'
        ($rows | Where-Object Check -EQ Identity).State | Should-Be 'Unverified'
        Test-Path (Join-Path $TestDrive 'identity/bar') | Should-BeFalse
    }
}
