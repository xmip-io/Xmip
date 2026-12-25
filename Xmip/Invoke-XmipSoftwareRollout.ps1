function Invoke-XmipSoftwareRollout {
    <#
        .SYNOPSIS
            Activate approved Xmip packages on running nodes in the specified order.

        .DESCRIPTION
            Verify every selected node before stopping any service. Each node copies
            its approved package from the internal release folder. Stop at the first
            failure. Running the command again checks installed builds before acting.

        .PARAMETER Path
            Saved cluster design matching the approved software inventory.

        .PARAMETER ApprovedSha256
            Independently approved SHA-256 of the software manifest.

        .PARAMETER Node
            Ordered subset of configured node names for this maintenance window.

        .PARAMETER HostMap
            Node names mapped to trusted OpenSSH aliases or open PowerShell sessions
            established over SSH. The caller owns and closes these sessions.

        .PARAMETER SshConfig
            Optional administrator-managed OpenSSH client configuration for this deployment.

        .PARAMETER ControlDirectory
            Existing protected folder shared by the cluster’s Deployment Nodes.
            The filesystem must support exclusive file locks.

        .EXAMPLE
            Invoke-XmipSoftwareRollout -Path ./site.xmip -ApprovedSha256 $approved -Node $order `
                -HostMap $hosts -ControlDirectory ./control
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
    $content = Read-XmipToml -Path $design
    $names = @(Get-TomlKey -Node (Get-TomlValue -Node $content -Name 'nodes'))
    $requests = @{}
    foreach ($name in $Node) {
        if ($name -cnotin $names -or $requests.ContainsKey($name) -or -not $HostMap[$name]) {
            throw [ArgumentException]::new("Check the configured node and SSH host for '$name'.")
        }
        $requests[$name] = @{
            cluster  = $cluster
            node     = $name
            design   = $hash
            manifest = $ApprovedSha256
        }
    }
    $folder = (Get-Item -LiteralPath $ControlDirectory).FullName
    $file = Join-Path $folder 'xmip-rollout.lock'
    if (-not $PSCmdlet.ShouldProcess(($Node -join ', '), "Roll out $ApprovedSha256")) { return }
    $lock = [IO.File]::Open($file, 'OpenOrCreate', 'ReadWrite', 'None')
    $action = 'Invoke-XmipSoftwareRollout'
    try {
        foreach ($phase in 'Check', 'Activate') {
            foreach ($name in $Node) {
                $request = $requests[$name]
                $request.phase = $phase
                Assert-XmipDeploymentAccess -Cluster $cluster -Mode Installed
                if ($hash -ne (Get-FileHash -LiteralPath $design).Hash) {
                    throw [UnauthorizedAccessException]::new('The cluster design changed.')
                }
                Write-XmipAudit -Action $action -Phase Begin -Property $request
                $reply = @(Invoke-XmipRolloutSession -HostMap $HostMap[$name] -Request $request `
                        -SshConfig $SshConfig)
                if ($reply.Count -ne 1 -or $reply[0].Node -cne $name -or
                    $reply[0].Manifest -ne $ApprovedSha256 -or $reply[0].State -ne 'Ready' -or
                    $reply[0].Policy -notmatch '^[a-f0-9]{64}\z' -or
                    ($phase -eq 'Activate' -and $reply[0].Policy -ne $request.policy)) {
                    throw [IO.InvalidDataException]::new('Missing or inconsistent readiness reply.')
                }
                $request.policy = $reply[0].Policy
                Write-XmipAudit -Action $action -Phase Finished -Property $request
                if ($phase -eq 'Activate') { $reply[0] }
            }
        }
    }
    catch {
        $message = "Rollout stopped at $name during $phase. Administrator attention required."
        Write-XmipAudit -Action $action -Phase Failure -Severity Error -Message $message `
            -Property $request -Built
        throw [InvalidOperationException]::new("$message $($_.Exception.Message)", $_.Exception)
    }
    finally { $lock.Dispose() }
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
        ConvertTo-Json -InputObject $result -Compress
    }
    if ($HostMap -is [Management.Automation.Runspaces.PSSession]) {
        if ($HostMap.Transport -ne 'SSH' -or $HostMap.State -ne 'Opened') {
            throw [ArgumentException]::new('An open PowerShell session over SSH is required.')
        }
        $lines = @(Invoke-Command -Session $HostMap -ScriptBlock $script -ArgumentList $data -ErrorAction Stop)
        return ($lines -join [Environment]::NewLine) | ConvertFrom-Json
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
    ($lines -join [Environment]::NewLine) | ConvertFrom-Json
}
