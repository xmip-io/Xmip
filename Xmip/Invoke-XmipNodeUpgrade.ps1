function Assert-XmipBuildPackage {
    <#
        .SYNOPSIS
            Refuse a package that is not Xmip's for this host, or one a dry run
            of its own installer refuses. Changes nothing.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    $package = $Instance.path
    $kind = [IO.Path]::GetExtension($package)
    if ($kind -eq '.zip') {
        $zip = [IO.Compression.ZipFile]::OpenRead($package)
        try {
            foreach ($entry in @(Get-NodeArchiveProgram -Archive $zip)) {
                Assert-XmipMediaPath -Relative $entry.FullName
            }
        }
        finally { $zip.Dispose() }
        return
    }
    if ($kind -eq '.deb') {
        $field = @('--field', $package)
        $name = Invoke-DscProgram -Program dpkg-deb -Argument ($field + 'Package')
        $arch = Invoke-DscProgram -Program dpkg-deb -Argument ($field + 'Architecture')
        $query = @('--show', '--showformat=${Status}', 'xmip')
        $current = Invoke-DscProgram -Program dpkg-query -Argument $query
        if (($name -join '') -cne 'xmip' -or ($arch -join '') -cne 'amd64' -or
            ($current -join '') -cne 'install ok installed') {
            throw [IO.InvalidDataException]::new('Expected an installed Xmip Debian package.')
        }
        $null = Invoke-DscProgram -Program dpkg -Argument @('--no-act', '--install', $package)
        return
    }
    $query = @('-qp', '--queryformat', '%{NAME}', $package)
    $name = Invoke-DscProgram -Program rpm -Argument $query
    if (($name -join '') -cne 'xmip' -or -not (Get-NodePackageDigest)) {
        throw [IO.InvalidDataException]::new('Expected an installed Xmip RPM and its update.')
    }
    $test = @('--upgrade', '--test', '--replacepkgs', '--replacefiles', $package)
    $null = Invoke-DscProgram -Program rpm -Argument $test
}
function Invoke-XmipNodeUpgrade {
    <#
        .SYNOPSIS
            Use the guest DSC installer and the running service's readiness contract.
            With -Ready only ask that contract of the node, changing nothing.
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Upgrade')]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance,

        [Parameter(Mandatory, ParameterSetName = 'Upgrade')]
        [scriptblock] $Guard,

        [Parameter(ParameterSetName = 'Upgrade')]
        [switch] $Activate,

        [Parameter(Mandatory, ParameterSetName = 'Ready')]
        [switch] $Ready
    )

    $resources = Join-Path (Get-XmipRepositoryRoot) 'deploy/dsc/msdsc/environment'
    foreach ($part in 'Program', 'NodeBuild', 'NodeService') {
        . (Join-Path $resources "$part.ps1")
    }
    if ($Ready) {
        Assert-XmipNodeReady -Instance $Instance
        return $false
    }
    Invoke-XmipBuildChange -Instance $Instance -Guard $Guard -Activate:$Activate
}

function Assert-XmipNodeReady {
    <#
        .SYNOPSIS
            Refuse a node that does not run the approved design and stand ready.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    if (-not (Test-NodeServiceActive -Name "xmip-$($Instance.node)") -or
        (Get-NodePending -Configuration $Instance.configuration)) {
        throw [InvalidOperationException]::new('Expected a running service with no pending deploy.')
    }
    Wait-NodeReadiness -Instance $Instance
    Assert-XmipRunningSlice -Instance $Instance
}

function Assert-XmipRunningSlice {
    <#
        .SYNOPSIS
            Bind the slice checked by service readiness to the approved cluster save.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    $slice = Read-XmipToml -Path (Join-Path $Instance.configuration 'node.xmip')
    $signature = Get-TomlValue -Node $slice -Name 'signature'
    if ((Get-TomlValue -Node $signature -Name 'cluster') -ne "sha256:$($Instance.design)" -or
        (Get-TomlValue -Node $signature -Name 'node') -cne $Instance.node) {
        throw [UnauthorizedAccessException]::new('The running slice belongs to another design.')
    }
}

function Invoke-XmipBuildChange {
    <#
        .SYNOPSIS
            Complete one restart only after the new process publishes readiness.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance,

        [Parameter(Mandatory)]
        [scriptblock] $Guard,

        [Parameter()]
        [switch] $Activate
    )

    $service = "xmip-$($Instance.node)"
    Assert-XmipNodeReady -Instance $Instance
    Assert-XmipBuildPackage -Instance $Instance
    $current = Test-NodeBuildInstalled -Instance $Instance
    if (-not $Activate -or $current) { return $false }
    if (-not $PSCmdlet.ShouldProcess($service, 'Activate approved node package')) { return $false }

    $before = @($env:XMIP_NODE, $env:XMIP_CLUSTER, $env:XMIP_ACCOUNT)
    try {
        $homePath = Split-Path $Instance.configuration -Parent
        $marker = Join-Path $homePath 'data/node.start.toml'
        $previous = (Get-FileHash -LiteralPath $marker).Hash
        & $Guard
        Assert-XmipRunningSlice -Instance $Instance
        Stop-NodeService -Name $service -Confirm:$false
        Install-NodeBuild -Instance $Instance
        if (-not (Test-NodeBuildInstalled -Instance $Instance)) {
            throw [InvalidOperationException]::new('Installed build differs from approval.')
        }
        Start-NodeService -Name $service -Confirm:$false
        Wait-NodeReadiness -Instance $Instance
        Assert-XmipRunningSlice -Instance $Instance
        if ((Get-FileHash -LiteralPath $marker).Hash -eq $previous -or
            -not (Test-NodeServiceActive -Name $service)) {
            throw [InvalidOperationException]::new('Updated service is not running.')
        }
        return $true
    }
    finally {
        $env:XMIP_NODE, $env:XMIP_CLUSTER, $env:XMIP_ACCOUNT = $before
    }
}
