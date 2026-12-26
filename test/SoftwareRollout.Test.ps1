#requires -PSEdition Core

[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseCompatibleCmdlets', '',
    Justification = 'Get-Acl is asked on Windows alone')]
param()

BeforeAll {
    . (Join-Path $PSScriptRoot 'Initialize-XmipTest.ps1')
    # Read before a test stands in for the loading of the operator module.
    [string[]] $script:Nodes = (Get-XmipTestCluster).Nodes
}

Describe 'Deployment Node rollout' {
    BeforeEach {
        Mock -ModuleName Xmip Import-XmipOperatorModule {}
        Mock -ModuleName Xmip Get-XmipClusterName { 'site' }
        Mock -ModuleName Xmip Assert-XmipDeploymentAccess {}
        Mock -ModuleName Xmip Write-XmipAudit {}
        $first, $second, $third, $app = $script:Nodes[0..3]
        $root = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $null = [IO.Directory]::CreateDirectory($root)
        $design = Join-Path $root 'site.xmip'
        # The design lists them otherwise than a cluster starts them.
        [IO.File]::WriteAllText($design, @"
[nodes.$app]
roles = 'sending'
[nodes.$first]
roles = 'storage'
[nodes.$second]
roles = 'storage'
[nodes.$third]
roles = 'witness'
"@)
        $script:roll = @{
            Path             = $design
            Node             = @($app, $second, $third, $first)
            HostMap          = @{ $app = 'one'; $first = 'two'; $second = 'three'; $third = 'four' }
            ControlDirectory = $root
            ApprovedSha256   = 'a' * 64
            Confirm          = $false
        }
        $script:steps = [Collections.Generic.List[string]]::new()
        $script:failure = @()
        # The far side alone is stood in for: what each node would answer.
        Mock -ModuleName Xmip Invoke-XmipRolloutSession {
            $step = "$($Request.phase) $($Request.node)"
            $script:steps.Add($step)
            if ($step -in $script:failure) { throw 'not ready' }
            [pscustomobject]@{
                Node     = $Request.node
                State    = 'Ready'
                Policy   = 'b' * 64
                Manifest = $Request.manifest
            }
        }
    }

    It 'checks all, then activates as a cluster starts, whatever order was asked' {
        $result = Invoke-XmipSoftwareRollout @roll
        ($result.Node -join ',') | Should-Be "$third,$first,$second,$app"
        @($script:steps | Where-Object { $_ -notlike 'Ready *' }) | Should-BeCollection @(
            "Check $third", "Check $first", "Check $second", "Check $app",
            "Activate $third", "Activate $first", "Activate $second", "Activate $app")
    }

    It 'asks every other Storage node and witness right before it stops a Storage node' {
        $null = Invoke-XmipSoftwareRollout @roll
        foreach ($node in $first, $second) {
            $other = $node -eq $first ? $second : $first
            $at = $script:steps.IndexOf("Activate $node")
            @($script:steps.GetRange($at - 2, 2)) |
                Should-BeCollection @("Ready $other", "Ready $third")
        }
    }

    It 'refuses to stop the second Storage node while the first, not selected, is down' {
        # The first failed in an earlier run, and only the second is asked for.
        $roll.Node = @($second)
        $script:failure = @("Ready $first")
        { Invoke-XmipSoftwareRollout @roll } |
            Should-Throw -ExceptionMessage "*REFUSED: $second*not ready: $first (not ready)*"
        @($script:steps | Where-Object { $_ -like 'Activate *' }) | Should-BeCollection -Count 0
    }

    It 'names every peer that fell after the checks, and stops nothing more' {
        $script:failure = @("Ready $first", "Ready $second")
        { Invoke-XmipSoftwareRollout @roll } |
            Should-Throw -ExceptionMessage "*$third during Activate*REFUSED*$first (*$second (*"
        @($script:steps | Where-Object { $_ -like 'Activate *' }) | Should-BeCollection -Count 0
    }

    It 'refuses to stop the witness while a Storage node, not selected, is down' {
        # The Storage node left is written only while the witness renews its lease.
        $roll.Node = @($third)
        $script:failure = @("Ready $first")
        { Invoke-XmipSoftwareRollout @roll } |
            Should-Throw -ExceptionMessage "*REFUSED: $third*not ready: $first (not ready)*"
        @($script:steps | Where-Object { $_ -like 'Activate *' }) | Should-BeCollection -Count 0
    }

    It 'refuses a Storage node whose peer the map gives no host, before contacting any' {
        $roll.Node = @($second)
        $roll.HostMap = @{ $second = 'three'; $third = 'four' }
        { Invoke-XmipSoftwareRollout @roll } |
            Should-Throw -ExceptionMessage "REFUSED: $second*no host for $first*"
        { Invoke-XmipSoftwareRollout @roll -WhatIf } | Should-Throw -ExceptionMessage 'REFUSED*'
        $script:steps.Count | Should-Be 0
    }

    It 'asks no Storage peer for a node that keeps none' {
        $roll.Node = @($app)
        $roll.HostMap = @{ $app = 'one' }
        $null = Invoke-XmipSoftwareRollout @roll
        @($script:steps) | Should-BeCollection @("Check $app", "Activate $app")
    }

    It 'leaves every service alone on a failed preflight' {
        $script:failure = @("Check $app")
        { Invoke-XmipSoftwareRollout @roll } | Should-Throw -ExceptionMessage "*$app during Check*"
        $script:steps.Count | Should-Be 4
    }

    It 'reports the failed node and does not advance without readiness' {
        $script:failure = @("Activate $first")
        { Invoke-XmipSoftwareRollout @roll } |
            Should-Throw -ExceptionMessage "*$first during Activate*"
        $script:steps[-1] | Should-Be "Activate $first"
        $audited = @{ ModuleName = 'Xmip'; CommandName = 'Write-XmipAudit'; Times = 1 }
        Should-Invoke @audited -Exactly -ParameterFilter {
            $Severity -eq 'Error' -and $Phase -eq 'Failure'
        }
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
        $roll.Node = @($app, $app)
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

    It 'reads the marked reply alone among a target''s warnings' {
        # ssh is a script that runs the command it is handed on this computer,
        # so the target's own script answers, over an installed module that
        # warns as it is imported and as it works.
        $area = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $module = Join-Path $area 'modules/Xmip'
        $null = [IO.Directory]::CreateDirectory($module)
        [IO.File]::WriteAllText((Join-Path $area 'ssh.ps1'), @"
`$words = `$args[-1] -split ' '
`$input | & (Join-Path `$PSHOME 'pwsh') @(`$words | Select-Object -Skip 1)
"@)
        [IO.File]::WriteAllText((Join-Path $module 'Xmip.psm1'), @'
Write-Warning -Message 'an older directory snapshot'
function Invoke-XmipRolloutTarget {
    [CmdletBinding(SupportsShouldProcess)]
    param($Request)
    Write-Warning -Message 'one replica is catching up'
    [pscustomobject]@{ Node = $Request.node; State = 'Ready' }
}
'@)
        $path, $modules = $env:PATH, $env:PSModulePath
        try {
            $env:PATH = $area + [IO.Path]::PathSeparator + $path
            $env:PSModulePath = (Join-Path $area 'modules') + [IO.Path]::PathSeparator + $modules
            $asked = @{ HostMap = 'far'; Request = @{ node = 'a'; phase = 'Activate' } }
            $reply = & (Get-Module Xmip) {
                param($Asked)
                Invoke-XmipRolloutSession @Asked
            } $asked
            $reply.Node | Should-Be 'a'
            $reply.State | Should-Be 'Ready'
        }
        finally { $env:PATH, $env:PSModulePath = $path, $modules }
    }

    It 'refuses a target that marks no reply, or more than one' {
        & (Get-Module Xmip) {
            [string] $marked = 'xmip-rollout-reply {}'
            foreach ($line in @('WARNING: {"State":"Ready"}'), @(), @($marked, $marked)) {
                { ConvertFrom-XmipRolloutReply -Line $line } |
                    Should-Throw -ExceptionMessage 'Expected one marked reply*'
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
        $node = $script:Nodes[0]
        $script:area = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $inbox = Join-Path $script:area 'drop'
        $release = Join-Path $script:area 'release'
        $null = [IO.Directory]::CreateDirectory($inbox)
        $design = Join-Path $script:area 'site.xmip'
        [IO.File]::WriteAllText($design, "[nodes.$node]")
        $package = $IsWindows ? 'xmip-1-windows-x64.zip' : 'xmip-1-linux-x64.rpm'
        [IO.File]::WriteAllText((Join-Path $inbox $package), 'approved')
        [IO.File]::WriteAllText((Join-Path $inbox 'other.msu'), 'staged only')
        $set = Receive-XmipSoftware -Path $design -Drop $inbox -Destination $release
        $script:binding = @{
            phase    = 'Check'
            cluster  = 'site'
            node     = $node
            manifest = $set.ManifestSha256
            design   = (Get-FileHash $design).Hash
        }
        $policy = Join-Path $script:area 'approval.toml'
        $rules = @"
cluster = 'site'
node = '$node'
computer = '$([Environment]::MachineName)'
manifest = '$($binding.manifest)'
design = '$($binding.design)'
release = '$release'
package = '$package'
account = 'test'
ready_seconds = 42
"@
        [IO.File]::WriteAllText($policy, $rules)
        # As an administrator provisions them: nobody else's to write.
        & (Get-Module Xmip) {
            foreach ($path in $args) { Protect-XmipDeployPath -Path $path }
        } $script:area $policy
        Mock -ModuleName Xmip Get-XmipRolloutRoot { $script:area }
        $script:stage = $null
        Mock -ModuleName Xmip Invoke-XmipNodeUpgrade {
            if ([IO.File]::ReadAllText($Instance.path) -ne 'approved') { throw 'wrong file' }
            $folder = Get-Item -LiteralPath (Split-Path $Instance.path -Parent)
            $script:stage = $IsWindows ? (Get-Acl $folder).AreAccessRulesProtected :
            ($folder.UnixMode -eq 'drwx------')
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

    It 'keeps the copy in a folder of its own that nobody else may open' {
        $null = & (Get-Module Xmip) { Invoke-XmipRolloutTarget -Request $args[0] } $binding
        $script:stage | Should-BeTrue
    }

    It 'refuses a rollout folder or an approval another account can change' {
        foreach ($open in $script:area, $policy) {
            if ($IsWindows) {
                $null = icacls.exe $open /grant '*S-1-5-32-545:(W)'
            }
            else {
                & chmod o+w $open
            }
            { & (Get-Module Xmip) { Invoke-XmipRolloutTarget -Request $args[0] } $binding } |
                Should-Throw -ExceptionMessage "REFUSED: $open can be changed by*"
            & (Get-Module Xmip) { Protect-XmipDeployPath -Path $args[0] } $open
        }
        Should-Invoke -ModuleName Xmip -CommandName Invoke-XmipNodeUpgrade -Times 0
        $null = & (Get-Module Xmip) { Invoke-XmipRolloutTarget -Request $args[0] } $binding
    }

    It 'answers whether it is ready with no approval, no package and nothing changed' {
        [IO.File]::Delete($policy)
        Mock -ModuleName Xmip Invoke-XmipNodeUpgrade {
            if (-not $Ready -or $Instance.design -ne $script:binding.design) { throw 'not asked' }
            return $false
        }
        $binding.phase = 'Ready'
        $reply = & (Get-Module Xmip) { Invoke-XmipRolloutTarget -Request $args[0] } $binding
        "$($reply.Node) $($reply.State) $($reply.Manifest)" |
            Should-Be "$node Ready $($binding.manifest)"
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
            function Assert-XmipBuildPackage {}
            function Test-NodeBuildInstalled { $state.current }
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
