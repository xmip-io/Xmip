function Invoke-XmipSoftwareRollout {
    <#
        .SYNOPSIS
            Activate approved Xmip packages on running nodes in the specified order.

        .DESCRIPTION
            Verify every selected node before stopping any service. Each node copies
            its approved package from the internal release folder. Stop at the first
            failure. Running the command again checks installed builds before acting.

            The nodes are activated in the order a cluster starts them, whatever
            order -Node lists: witnesses, Storage nodes, then the rest. Before a
            Storage node or a witness is stopped every other one the design declares
            must answer that it is ready, selected or not, so a run for one node
            never stops what keeps Xmip Storage written. It is REFUSED otherwise,
            naming each that is not ready.

        .PARAMETER Path
            Saved cluster design matching the approved software inventory.

        .PARAMETER ApprovedSha256
            Independently approved SHA-256 of the software manifest.

        .PARAMETER Node
            The configured nodes to activate in this maintenance window, in any order.

        .PARAMETER HostMap
            Node names mapped to trusted OpenSSH aliases or open PowerShell sessions
            established over SSH. The caller owns and closes these sessions. With a
            Storage node or witness selected, it names every one of either in the
            design, those not selected too: they are asked whether they are ready.

        .PARAMETER SshConfig
            Optional administrator-managed OpenSSH client configuration for this deployment.

        .PARAMETER ControlDirectory
            Existing protected folder shared by the cluster’s Deployment Nodes.
            The filesystem must support exclusive file locks.

        .EXAMPLE
            $rollout = @{ Path = './site.xmip'; ApprovedSha256 = $approved; Node = $nodes }
            Invoke-XmipSoftwareRollout @rollout -HostMap $hosts -ControlDirectory ./control
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [ValidatePattern('^[a-fA-F0-9]{64}\z')]
        [string] $ApprovedSha256,

        [Parameter(Mandatory)]
        [string[]] $Node,

        [Parameter(Mandatory)]
        [hashtable] $HostMap,

        [Parameter(Mandatory)]
        [string] $ControlDirectory,

        [Parameter()]
        [string] $SshConfig
    )

    Import-XmipOperatorModule -NoBuild
    $design = (Get-Item -LiteralPath $Path).FullName
    $hash = (Get-FileHash -LiteralPath $design).Hash
    $cluster = Get-XmipClusterName -Path $design -RequireCluster
    Assert-XmipDeploymentAccess -Cluster $cluster -Mode Installed
    $plan = Get-XmipRolloutPlan -Content (Read-XmipToml -Path $design) -Node $Node -HostMap $HostMap
    $folder = (Get-Item -LiteralPath $ControlDirectory).FullName
    $file = Join-Path $folder 'xmip-rollout.lock'
    $ask = @{
        Design    = $design
        SshConfig = $SshConfig
        HostMap   = $HostMap
        Request   = @{ cluster = $cluster; design = $hash; manifest = $ApprovedSha256 }
    }
    if (-not $PSCmdlet.ShouldProcess(($plan.Node -join ', '), "Roll out $ApprovedSha256")) {
        return
    }
    $lock = [IO.File]::Open($file, 'OpenOrCreate', 'ReadWrite', 'None')
    try {
        $phase = 'Check'
        $policy = @{}
        foreach ($name in $plan.Node) {
            $policy[$name] = (Request-XmipRolloutNode @ask -Node $name -Phase $phase).Policy
        }
        # The peers outside this window too, before the first node is stopped.
        if ($plan.Stop.Count -gt 0) {
            $name = $plan.Stop[0]
            Assert-XmipRolloutPeer -Ask $ask -Node $name -Peer @(
                $plan.Peer | Where-Object { $_ -cnotin $plan.Node })
        }
        $phase = 'Activate'
        foreach ($name in $plan.Node) {
            if ($name -cin $plan.Stop) {
                Assert-XmipRolloutPeer -Ask $ask -Node $name -Peer @(
                    $plan.Peer | Where-Object { $_ -cne $name })
            }
            Request-XmipRolloutNode @ask -Node $name -Phase $phase -Policy $policy[$name]
        }
    }
    catch {
        $message = "Rollout stopped at $name during $phase. Administrator attention required."
        $stopped = $ask.Request + @{ node = $name; phase = $phase }
        $audit = @{ Action = 'Invoke-XmipSoftwareRollout'; Property = $stopped }
        Write-XmipAudit @audit -Phase Failure -Severity Error -Message $message -Built
        throw [InvalidOperationException]::new("$message $($_.Exception.Message)", $_.Exception)
    }
    finally { $lock.Dispose() }
}

function Get-XmipRolloutPlan {
    <#
        .SYNOPSIS
            The nodes selected in the order a cluster starts them, those of
            them Xmip Storage is written through, and every such node of the
            design: each Storage node and witness. Refused before any host is
            contacted: a node the design does not declare, one named twice, one
            with no host, and a peer of one of those with no host to ask.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        $Content,

        [Parameter(Mandatory)]
        [string[]] $Node,

        [Parameter(Mandatory)]
        [hashtable] $HostMap
    )

    [hashtable[]] $declared = @(Get-XmipDeployNode -Cluster $Content)
    [string[]] $names = @($declared | ForEach-Object { $_.name })
    foreach ($name in $Node) {
        if ($name -cnotin $names -or @($Node -ceq $name).Count -ne 1 -or -not $HostMap[$name]) {
            throw [ArgumentException]::new("Check the configured node and SSH host for '$name'.")
        }
    }
    [hashtable[]] $selected = @(Get-XmipDeployNodeOrder -Machine $declared |
            Where-Object { $_.name -cin $Node })
    [string[]] $peer = @($declared | Where-Object { $_.storage -or 'witness' -in $_.roles } |
            ForEach-Object { $_.name })
    [string[]] $stop = @($selected | ForEach-Object { $_.name } | Where-Object { $_ -cin $peer })
    [string[]] $unknown = @($peer | Where-Object { -not $HostMap[$_] })
    if ($stop.Count -gt 0 -and $unknown.Count -gt 0) {
        throw [ArgumentException]::new(
            "REFUSED: $($stop -join ', ') serves Xmip Storage, and HostMap names no host for " +
            "$($unknown -join ', '), which must answer ready before it is stopped.")
    }
    return @{
        Node = [string[]] @($selected | ForEach-Object { $_.name })
        Stop = $stop
        Peer = $peer
    }
}

function Assert-XmipRolloutPeer {
    <#
        .SYNOPSIS
            Ask each peer whether it stands ready, and refuse to stop the
            Storage node or witness -Node while one does not, naming every one that does
            not and why, so the last one ready is never stopped.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Ask,

        [Parameter(Mandatory)]
        [string] $Node,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Peer
    )

    [string[]] $absent = @(
        foreach ($name in $Peer) {
            try {
                $null = Request-XmipRolloutNode @Ask -Node $name -Phase 'Ready'
            }
            catch {
                "$name ($($_.Exception.Message))"
            }
        }
    )
    if ($absent.Count -gt 0) {
        throw [InvalidOperationException]::new(
            "REFUSED: $Node serves Xmip Storage and is not stopped while a peer is not ready: " +
            "$($absent -join '; ').")
    }
}

function Request-XmipRolloutNode {
    <#
        .SYNOPSIS
            One audited request to one node, answered by its own module: Check
            and Activate its approved package, or Ready, which asks it alone
            whether it stands ready. A reply that is not that node's, of that
            manifest and approval, is refused.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Node,

        [Parameter(Mandatory)]
        [ValidateSet('Check', 'Ready', 'Activate')]
        [string] $Phase,

        [Parameter(Mandatory)]
        [hashtable] $Request,

        [Parameter(Mandatory)]
        [hashtable] $HostMap,

        [Parameter(Mandatory)]
        [string] $Design,

        [Parameter()]
        [string] $SshConfig,

        [Parameter()]
        [string] $Policy
    )

    $asked = $Request + @{ node = $Node; phase = $Phase }
    if ($Phase -eq 'Activate') { $asked.policy = $Policy }
    Assert-XmipDeploymentAccess -Cluster $asked.cluster -Mode Installed
    if ($asked.design -ne (Get-FileHash -LiteralPath $Design).Hash) {
        throw [UnauthorizedAccessException]::new('The cluster design changed.')
    }
    $audit = @{ Action = 'Invoke-XmipSoftwareRollout'; Property = $asked }
    Write-XmipAudit @audit -Phase Begin
    $session = @{ HostMap = $HostMap[$Node]; Request = $asked; SshConfig = $SshConfig }
    $reply = @(Invoke-XmipRolloutSession @session)
    if ($reply.Count -ne 1 -or $reply[0].Node -cne $Node -or
        $reply[0].Manifest -ne $asked.manifest -or $reply[0].State -ne 'Ready' -or
        ($Phase -ne 'Ready' -and $reply[0].Policy -notmatch '^[a-f0-9]{64}\z') -or
        ($Phase -eq 'Activate' -and $reply[0].Policy -ne $Policy)) {
        throw [IO.InvalidDataException]::new('Missing or inconsistent readiness reply.')
    }
    Write-XmipAudit @audit -Phase Finished
    return $reply[0]
}
function Invoke-XmipRolloutSession {
    <#
        .SYNOPSIS
            Ask the target's installed module over authenticated OpenSSH.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [object] $HostMap,

        [Parameter(Mandatory)]
        [hashtable] $Request,

        [Parameter()]
        [string] $SshConfig
    )

    $data = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(
            (ConvertTo-Json -InputObject $Request -Compress)))
    $script = {
        $ErrorActionPreference = 'Stop'
        $line = if ($args.Count) { $args[0] } else { [Console]::ReadLine() }
        $bytes = [Convert]::FromBase64String($line)
        $approval = [Text.Encoding]::UTF8.GetString($bytes) | ConvertFrom-Json -AsHashtable
        $module = Import-Module Xmip -PassThru -ErrorAction Stop
        Push-Location -LiteralPath $module.ModuleBase
        try {
            $result = & $module {
                param($Binding)
                Invoke-XmipRolloutTarget -Request $Binding -Confirm:$false
            } $approval
        }
        finally { Pop-Location }
        'xmip-rollout-reply ' + (ConvertTo-Json -InputObject $result -Compress)
    }
    if ($HostMap -is [Management.Automation.Runspaces.PSSession]) {
        if ($HostMap.Transport -ne 'SSH' -or $HostMap.State -ne 'Opened') {
            throw [ArgumentException]::new('An open PowerShell session over SSH is required.')
        }
        $far = @{ Session = $HostMap; ScriptBlock = $script; ArgumentList = $data }
        return ConvertFrom-XmipRolloutReply -Line @(Invoke-Command @far -ErrorAction Stop)
    }
    if ($HostMap -isnot [string] -or $HostMap -notmatch '^[a-zA-Z0-9_][a-zA-Z0-9_.-]*\z') {
        throw [ArgumentException]::new('Expected an SSH alias or PowerShell session over SSH.')
    }
    $code = $script.ToString()
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($code))
    $remote = "pwsh -NoLogo -NoProfile -NonInteractive -OutputFormat Text -EncodedCommand $encoded"
    $options = @('-o', 'BatchMode=yes', '-o', 'StrictHostKeyChecking=yes', $HostMap, $remote)
    if ($SshConfig) {
        $options = @('-F', (Get-Item -LiteralPath $SshConfig).FullName) + $options
    }
    $lines = @($data | & ssh @options)
    if ($LASTEXITCODE -ne 0) { throw [IO.IOException]::new('SSH activation failed.') }
    return ConvertFrom-XmipRolloutReply -Line $lines
}

function ConvertFrom-XmipRolloutReply {
    <#
        .SYNOPSIS
            The one reply among what a target wrote. Its line opens with the
            word the target's script marks it with; a warning, a banner or any
            other line is the target's own and is shown, never read as the
            reply. Refused unless exactly one line is marked.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]] $Line
    )

    [string] $mark = 'xmip-rollout-reply '
    [string[]] $reply = @($Line | Where-Object {
            $_.StartsWith($mark, [StringComparison]::Ordinal) })
    foreach ($other in $Line | Where-Object { $_ -and $_ -cnotin $reply }) {
        Write-Verbose -Message "The target wrote: $other"
    }
    if ($reply.Count -ne 1) {
        throw [IO.InvalidDataException]::new(
            "Expected one marked reply from the target, not $($reply.Count).")
    }
    return $reply[0].Substring($mark.Length) | ConvertFrom-Json
}
