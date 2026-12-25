function Get-XmipRolloutRoot {
    <#
        .SYNOPSIS
            Administrator-owned local policy and private staging area.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param()

    if ($IsWindows) { return Join-Path $env:ProgramData 'Xmip/rollout' }
    if ($IsLinux) { return '/var/lib/xmip/rollout' }
    throw [PlatformNotSupportedException]::new('Expected a Windows or Linux service host.')
}

function Get-XmipRolloutPackage {
    <#
        .SYNOPSIS
            Bind the local administrator's assignment to the reviewed internal release.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Request,

        [Parameter(Mandatory)]
        [string] $Policy,

        [Parameter(Mandatory)]
        [string] $Stage
    )

    $rule = Read-XmipToml -Path $Policy
    $values = @{}
    foreach ($key in 'node', 'cluster', 'computer', 'manifest', 'design', 'release',
        'package', 'account') {
        $value = Get-TomlValue -Node $rule -Name $key
        if ($value -isnot [string] -or -not $value.Trim()) {
            throw [IO.InvalidDataException]::new("Missing rollout setting $key.")
        }
        $values[$key] = $value
    }
    $name = $values.package
    Assert-XmipSoftwareFile -Name $name
    $suffix = $IsWindows ? 'windows-x64.zip' : 'linux-x64.rpm'
    if ($IsLinux -and $name.EndsWith('.deb', [StringComparison]::OrdinalIgnoreCase)) {
        $suffix = 'linux-x64.deb'
    }
    $ready = Get-TomlValue -Node $rule -Name 'ready_seconds'
    if ($values.node -cne $Request.node -or $values.cluster -cne $Request.cluster -or
        $values.computer -ne [Environment]::MachineName -or $values.design -ne $Request.design -or
        $values.manifest -ne $Request.manifest -or $name -notlike "xmip-*-$suffix" -or
        $values.node -notmatch '^[a-z0-9._-]+\z' -or
        -not [IO.Path]::IsPathFullyQualified($values.release) -or
        $ready -is [string] -or [int] $ready -le 0) {
        throw [UnauthorizedAccessException]::new('The target does not approve this rollout.')
    }
    # Only the assigned package crosses the share. Never re-read a remote index
    # after checking its digest. Other payloads may include multi-gigabyte ISOs.
    $index = Join-Path $Stage 'media.toml'
    $source = Join-Path $values.release 'media.toml'
    $link = [IO.FileAttributes]::ReparsePoint
    foreach ($path in $values.release, $source, (Join-Path $values.release $name)) {
        if ((Get-Item -LiteralPath $path -Force).Attributes -band $link) {
            throw [IO.InvalidDataException]::new('Links are not accepted for rollout.')
        }
    }
    [IO.File]::Copy($source, $index)
    if ((Get-FileHash -LiteralPath $index).Hash -ne $values.manifest) {
        throw [IO.InvalidDataException]::new('The release manifest differs from approval.')
    }
    $inventory = Read-XmipToml -Path $index
    $items = @(Get-TomlValue -Node $inventory -Name 'artifacts')
    $entry = @($items | Where-Object { (Get-TomlValue -Node $_ -Name 'file') -ceq $name })
    $models = @(Get-TomlValue -Node $inventory -Name 'models')
    if ((Get-TomlValue -Node $inventory -Name 'format') -ne 1 -or
        $models.Count -ne 1 -or $models[0] -ne 'Software' -or
        (Get-TomlValue -Node $inventory -Name 'design_sha256') -ne $Request.design -or
        $entry.Count -ne 1) {
        throw [IO.InvalidDataException]::new('Expected the approved node package and design.')
    }
    $values.digest = Get-TomlValue -Node $entry[0] -Name 'sha256'
    $values.ready = [int] $ready
    $values.configuration = $IsWindows ? (Join-Path $env:ProgramData 'Xmip/config') :
    '/opt/xmip/config'
    $values.program = $IsWindows ? (Join-Path $env:ProgramFiles 'Xmip/bin/xmip-service.exe') :
    '/opt/xmip/bin/xmip-service'
    return $values
}

function Invoke-XmipRolloutTarget {
    <#
        .SYNOPSIS
            Verify a private copy and the target's authority before any service change.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Request
    )

    Import-XmipOperatorModule -NoBuild
    Assert-XmipDeploymentAccess -Cluster $Request.cluster -Mode Installed
    $root = Get-XmipRolloutRoot
    $policy = Join-Path $root 'approval.toml'
    $hash = (Get-FileHash -LiteralPath $policy).Hash
    if ($Request.phase -notin 'Check', 'Activate' -or
        ($Request.phase -eq 'Activate' -and $Request.policy -ne $hash)) {
        throw [UnauthorizedAccessException]::new('The target approval changed. Repeat preflight.')
    }
    if (-not $PSCmdlet.ShouldProcess($Request.node, $Request.phase)) { return }
    $file = Join-Path $root 'activation.lock'
    $lock = [IO.File]::Open($file, 'OpenOrCreate', 'ReadWrite', 'None')
    try {
        $action = 'Invoke-XmipRolloutTarget'
        $stage = Join-Path $root ([guid]::NewGuid().ToString('N'))
        $null = New-Item -ItemType Directory -Path $stage -ErrorAction Stop
        try {
            $instance = Get-XmipRolloutPackage -Request $Request -Policy $policy -Stage $stage
            $instance.path = Join-Path $stage $instance.package
            [IO.File]::Copy((Join-Path $instance.release $instance.package), $instance.path)
            if ((Get-FileHash -LiteralPath $instance.path).Hash -ne $instance.digest) {
                throw [IO.InvalidDataException]::new('Package changed during transfer.')
            }
            $guard = {
                Assert-XmipDeploymentAccess -Cluster $Request.cluster -Mode Installed
                if ((Get-FileHash -LiteralPath $policy).Hash -ne $hash) {
                    throw [UnauthorizedAccessException]::new('Approval changed during staging.')
                }
            }
            & $guard
            $log = $Request + @{ package = $instance.package; sha256 = $instance.digest }
            Write-XmipAudit -Action $action -Phase Begin -Property $log
            $changed = Invoke-XmipNodeUpgrade -Instance $instance -Guard $guard `
                -Activate:($Request.phase -eq 'Activate') -Confirm:$false
            $log.changed = $changed
            Write-XmipAudit -Action $action -Phase Finished -Property $log
            return [pscustomobject]@{
                Node     = $instance.node
                State    = 'Ready'
                Policy   = $hash
                Manifest = $instance.manifest
                Package  = $instance.package
                Changed  = $changed
            }
        }
        finally { [IO.Directory]::Delete($stage, $true) }
    }
    catch {
        Write-XmipAudit -Action $action -Phase Failure -Severity Error -Property $Request -Built
        throw
    }
    finally { $lock.Dispose() }
}
