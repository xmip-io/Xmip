#requires -PSEdition Core

BeforeAll {
    . (Join-Path $PSScriptRoot 'Initialize-XmipTest.ps1')
}

Describe 'Deployment Node rollout' {
    BeforeEach {
        Mock -ModuleName Xmip Import-XmipOperatorModule {}
        Mock -ModuleName Xmip Get-XmipClusterName { 'site' }
        Mock -ModuleName Xmip Assert-XmipDeploymentAccess {}
        Mock -ModuleName Xmip Write-XmipAudit {}
        $root = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $null = [IO.Directory]::CreateDirectory($root)
        $design = Join-Path $root 'site.xmip'
        [IO.File]::WriteAllText($design, '[nodes.a]' + "`n[nodes.b]`n[nodes.c]")
        $script:roll = @{
            Path             = $design
            Node             = @('b', 'a', 'c')
            HostMap          = @{ a = 'one'; b = 'two'; c = 'three' }
            ControlDirectory = $root
            ApprovedSha256   = 'a' * 64
            Confirm          = $false
        }
        $script:steps = [Collections.Generic.List[string]]::new()
        $script:failure = ''
        Mock -ModuleName Xmip Invoke-XmipRolloutSession {
            $step = "$($Request.phase) $($Request.node)"
            $script:steps.Add($step)
            if ($step -eq $script:failure) { throw 'not ready' }
            [pscustomobject]@{
                Node     = $Request.node
                State    = 'Ready'
                Policy   = 'b' * 64
                Manifest = $Request.manifest
            }
        }
    }

    It 'preflights all targets before activating in maintenance order' {
        $result = Invoke-XmipSoftwareRollout @roll
        ($result.Node -join ',') | Should-Be 'b,a,c'
        ($script:steps -join ',') |
            Should-Be 'Check b,Check a,Check c,Activate b,Activate a,Activate c'
    }

    It 'leaves every service alone on a failed preflight' {
        $script:failure = 'Check c'
        { Invoke-XmipSoftwareRollout @roll } | Should-Throw -ExceptionMessage '*c during Check*'
        $script:steps.Count | Should-Be 3
    }

    It 'reports the failed node and does not advance without readiness' {
        $script:failure = 'Activate a'
        { Invoke-XmipSoftwareRollout @roll } | Should-Throw -ExceptionMessage '*a during Activate*'
        $script:steps.Count | Should-Be 5
        Should-Invoke -ModuleName Xmip -CommandName Write-XmipAudit -Times 1 -Exactly `
            -ParameterFilter { $Severity -eq 'Error' -and $Phase -eq 'Failure' }
    }

    It 'requires administrator rights before contacting a node' {
        Mock -ModuleName Xmip Assert-XmipDeploymentAccess { throw 'denied' }
        { Invoke-XmipSoftwareRollout @roll } | Should-Throw -ExceptionMessage '*denied*'
        $script:steps.Count | Should-Be 0
    }

    It 'honours WhatIf and refuses duplicate, unknown and concurrent targets' {
        Invoke-XmipSoftwareRollout @roll -WhatIf
        $file = Join-Path $root 'xmip-rollout.lock'
        $lock = [IO.File]::Open($file, 'Create', 'ReadWrite', 'None')
        try { { Invoke-XmipSoftwareRollout @roll } | Should-Throw }
        finally { $lock.Dispose() }
        $roll.Node = @('a', 'a')
        { Invoke-XmipSoftwareRollout @roll } | Should-Throw
        $roll.Node = @('other')
        { Invoke-XmipSoftwareRollout @roll } | Should-Throw
        $script:steps.Count | Should-Be 0
    }
}

Describe 'Rollout connection' {
    It 'rejects SSH options and arbitrary session substitutes before connecting' {
        & (Get-Module Xmip) {
            foreach ($target in '-oProxyCommand=bad', "alias`n", @{ Transport = 'SSH' }) {
                { Invoke-XmipRolloutSession -HostMap $target -Request @{ phase = 'Check' } } |
                    Should-Throw -ExceptionMessage '*SSH alias*'
            }
        }
    }
}

Describe 'Target approval' {
    BeforeEach {
        Mock -ModuleName Xmip Import-XmipOperatorModule {}
        Mock -ModuleName Xmip Get-XmipClusterName { 'site' }
        Mock -ModuleName Xmip Assert-XmipDeploymentAccess {}
        Mock -ModuleName Xmip Write-XmipAudit {}
        $script:area = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $inbox = Join-Path $script:area 'drop'
        $release = Join-Path $script:area 'release'
        $null = [IO.Directory]::CreateDirectory($inbox)
        $design = Join-Path $script:area 'site.xmip'
        [IO.File]::WriteAllText($design, '[nodes.a]')
        $package = $IsWindows ? 'xmip-1-windows-x64.zip' : 'xmip-1-linux-x64.rpm'
        [IO.File]::WriteAllText((Join-Path $inbox $package), 'approved')
        [IO.File]::WriteAllText((Join-Path $inbox 'other.msu'), 'staged only')
        $set = Receive-XmipSoftware -Path $design -Drop $inbox -Destination $release
        $script:binding = @{
            phase    = 'Check'
            cluster  = 'site'
            node     = 'a'
            manifest = $set.ManifestSha256
            design   = (Get-FileHash $design).Hash
        }
        $policy = Join-Path $script:area 'approval.toml'
        $rules = @"
cluster = 'site'
node = 'a'
computer = '$([Environment]::MachineName)'
manifest = '$($binding.manifest)'
design = '$($binding.design)'
release = '$release'
package = '$package'
account = 'test'
ready_seconds = 42
"@
        [IO.File]::WriteAllText($policy, $rules)
        Mock -ModuleName Xmip Get-XmipRolloutRoot { $script:area }
        Mock -ModuleName Xmip Invoke-XmipNodeUpgrade {
            if ([IO.File]::ReadAllText($Instance.path) -ne 'approved') { throw 'wrong file' }
            return [bool] $Activate
        }
    }

    It 'stages only the assigned package and cleans the private copy' {
        $reply = & (Get-Module Xmip) { Invoke-XmipRolloutTarget -Request $args[0] } $binding
        $reply.Changed | Should-BeFalse
        $binding.policy = $reply.Policy
        $binding.phase = 'Activate'
        $reply = & (Get-Module Xmip) { Invoke-XmipRolloutTarget -Request $args[0] } $binding
        $reply.Changed | Should-BeTrue
        @(Get-ChildItem $area -Directory).Count | Should-Be 2
        Test-Path (Join-Path $release 'other.msu') | Should-BeTrue
    }

    It 'rejects a changed target authorization between checks' {
        $binding.policy = (Get-FileHash $policy).Hash
        $binding.phase = 'Activate'
        [IO.File]::AppendAllText($policy, "`n# changed")
        { & (Get-Module Xmip) { Invoke-XmipRolloutTarget -Request $args[0] } $binding } |
            Should-Throw -ExceptionMessage '*approval changed*'
    }

    It 'rejects the wrong node, other software and damaged packages before installation' {
        foreach ($replacement in 'other.msu', $package) {
            [IO.File]::WriteAllText($policy, $rules.Replace($package, $replacement))
            if ($replacement -eq $package) {
                [IO.File]::AppendAllText((Join-Path $release $package), 'changed')
            }
            { & (Get-Module Xmip) { Invoke-XmipRolloutTarget -Request $args[0] } $binding } |
                Should-Throw
        }
        $binding.node = 'b'
        { & (Get-Module Xmip) { Invoke-XmipRolloutTarget -Request $args[0] } $binding } |
            Should-Throw -ExceptionMessage '*does not approve*'
        Should-Invoke -ModuleName Xmip -CommandName Invoke-XmipNodeUpgrade -Times 0
    }
}

Describe 'Readiness of the restarted process' {
    It 'requires a new start and leaves the same build running on repeat' {
        & (Get-Module Xmip) {
            param($Area)
            $config = Join-Path $Area 'config'
            $data = Join-Path $Area 'data'
            $null = [IO.Directory]::CreateDirectory($config)
            $null = [IO.Directory]::CreateDirectory($data)
            $marker = Join-Path $data 'node.start.toml'
            [IO.File]::WriteAllText($marker, 'start = 1')
            $hash = 'c' * 64
            $signature = "[signature]`nnode = 'n'`ncluster = 'sha256:$hash'"
            [IO.File]::WriteAllText((Join-Path $config 'node.xmip'), $signature)
            $item = @{ node = 'n'; configuration = $config; design = $hash; path = $marker }
            $state = @{ stops = 0; current = $false; renew = $false }
            function Test-NodeServiceActive { $true }
            function Get-NodePending { '' }
            function Wait-NodeReadiness {}
            function Test-XmipInstalledBuild { $state.current }
            function Stop-NodeService {
                [CmdletBinding(SupportsShouldProcess)]
                param([string] $Name)
                if ($PSCmdlet.ShouldProcess($Name, 'Count test stop')) { $state.stops++ }
            }
            function Install-NodeBuild { $state.current = $true }
            function Start-NodeService {
                [CmdletBinding(SupportsShouldProcess)]
                param([string] $Name)
                if (-not $PSCmdlet.ShouldProcess($Name, 'Set test start number')) { return }
                if ($state.renew) { [IO.File]::WriteAllText($marker, 'start = 2') }
            }
            $change = @{ Instance = $item; Guard = {}; Activate = $true; Confirm = $false }
            $refused = $false
            try { $null = Invoke-XmipBuildChange @change }
            catch [InvalidOperationException] { $refused = $_.Exception.Message -like '*running*' }
            if (-not $refused) { throw 'Accepted a stale readiness report.' }
            $state.current = $false
            $state.renew = $true
            if (-not (Invoke-XmipBuildChange @change)) { throw 'Expected a restart.' }
            if (Invoke-XmipBuildChange @change) { throw 'Restarted an unchanged build.' }
            if ($state.stops -ne 2) { throw 'Unexpected service stops.' }
            $item.design = 'd' * 64
            try { $null = Invoke-XmipBuildChange @change }
            catch [UnauthorizedAccessException] { return }
            throw 'Accepted a slice from another design.'
        } $TestDrive
    }
}

Describe 'Approved Debian package comparison' {
    It 'checks all the installed programs even for the same version' {
        & (Get-Module Xmip) {
            param($Area)
            $source = Join-Path $Area 'contents/opt/xmip/bin'
            $target = Join-Path $Area 'installed'
            $null = [IO.Directory]::CreateDirectory($source)
            $null = [IO.Directory]::CreateDirectory($target)
            foreach ($file in 'xmip-service', 'xmip', 'libxmip_core_operate.so') {
                [IO.File]::WriteAllText((Join-Path $source $file), $file)
                [IO.File]::WriteAllText((Join-Path $target $file), $file)
            }
            $item = @{
                path    = Join-Path $Area 'xmip-test-linux-x64.deb'
                program = Join-Path $target 'xmip-service'
            }
            $metadata = @{ Package = 'xmip'; Architecture = 'amd64'; Version = '1.0' }
            function Invoke-DscProgram {
                param($Program, $Argument)
                if ($Program -eq 'dpkg-query') { return 'install ok installed 1.0' }
                if ($Program -eq 'dpkg-deb') { return $metadata[$Argument[-1]] }
                if ($Program -ne 'dpkg' -or $Argument[0] -ne '--no-act') {
                    throw 'Preflight must never install software.'
                }
            }
            if (-not (Test-XmipDebianBuild -Instance $item)) { throw 'Expected same build.' }
            [IO.File]::WriteAllText((Join-Path $target 'xmip'), 'another build')
            if (Test-XmipDebianBuild -Instance $item) { throw 'Missed changed CLI.' }
            $metadata.Package = 'other'
            try { $null = Test-XmipDebianBuild -Instance $item }
            catch [IO.InvalidDataException] { return }
            throw 'Accepted unrelated Debian package.'
        } $TestDrive
    }
}
