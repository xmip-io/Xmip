function Test-XmipInstalledBuild {
    <#
        .SYNOPSIS
            Check the package identity and compare the build with this installation.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    if ($IsLinux -and [IO.Path]::GetExtension($Instance.path) -eq '.deb') {
        return Test-XmipDebianBuild -Instance $Instance
    }
    if ($IsLinux) {
        $query = @('-qp', '--queryformat', '%{NAME}', $Instance.path)
        $name = Invoke-DscProgram -Program rpm -Argument $query
        $digest = Get-NodePackageDigest -Path $Instance.path
        $installed = Get-NodePackageDigest
        if (($name -join '') -cne 'xmip' -or $digest -notmatch '^[a-f0-9]{64}\z' -or
            $installed -notmatch '^[a-f0-9]{64}\z') {
            throw [IO.InvalidDataException]::new('Expected an installed Xmip RPM and its update.')
        }
        if ($installed -eq $digest) { return $true }
        $test = @('--upgrade', '--test', '--replacepkgs', '--replacefiles', $Instance.path)
        $null = Invoke-DscProgram -Program rpm -Argument $test
        return $false
    }

    $zip = [IO.Compression.ZipFile]::OpenRead($Instance.path)
    try {
        $installed = Split-Path $Instance.program -Parent
        $same = $true
        $seen = @{}
        foreach ($entry in $zip.Entries) {
            $file = $entry.FullName
            if ($file -ceq 'xmip/README.md') { continue }
            Assert-XmipMediaPath -Relative $file
            if ($file -cnotmatch '^xmip/bin/[^/]+\z' -or $seen.ContainsKey($file)) {
                throw [IO.InvalidDataException]::new('Unexpected Windows node package layout.')
            }
            $seen[$file] = $true
            $target = Join-Path $installed $entry.Name
            $hash = Get-NodeEntryHash -Entry $entry
            if (-not (Test-Path -LiteralPath $target -PathType Leaf) -or
                (Get-FileHash -LiteralPath $target).Hash -ne $hash) { $same = $false }
        }
        if (-not $seen.ContainsKey('xmip/bin/xmip-service.exe')) {
            throw [IO.InvalidDataException]::new('The Windows node service is missing.')
        }
        return $same
    }
    finally { $zip.Dispose() }
}

function Invoke-XmipNodeUpgrade {
    <#
        .SYNOPSIS
            Use the guest DSC installer and the running service's readiness contract.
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

    $resources = Join-Path (Get-XmipRepositoryRoot) 'deploy/dsc/msdsc/environment'
    foreach ($part in 'Program', 'NodePackage', 'NodeService') {
        . (Join-Path $resources "$part.ps1")
    }
    Invoke-XmipBuildChange -Instance $Instance -Guard $Guard -Activate:$Activate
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
    if (-not (Test-NodeServiceActive -Name $service) -or
        (Get-NodePending -Configuration $Instance.configuration)) {
        throw [InvalidOperationException]::new('Expected a running service with no pending deploy.')
    }
    Wait-NodeReadiness -Instance $Instance
    Assert-XmipRunningSlice -Instance $Instance
    $current = Test-XmipInstalledBuild -Instance $Instance
    if (-not $Activate -or $current) { return $false }
    if (-not $PSCmdlet.ShouldProcess($service, 'Activate approved node package')) { return $false }

    $Instance.unpack = Split-Path $Instance.path -Parent
    $before = @($env:XMIP_NODE, $env:XMIP_CLUSTER, $env:XMIP_ACCOUNT)
    try {
        $homePath = Split-Path $Instance.configuration -Parent
        $marker = Join-Path $homePath 'data/node.start.toml'
        $previous = (Get-FileHash -LiteralPath $marker).Hash
        & $Guard
        Assert-XmipRunningSlice -Instance $Instance
        Stop-NodeService -Name $service -Confirm:$false
        Install-NodeBuild -Instance $Instance
        if (-not (Test-XmipInstalledBuild -Instance $Instance)) {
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

function Test-XmipDebianBuild {
    <#
        .SYNOPSIS
            Check Debian package identity, version and actual installed files offline.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    $package = $Instance.path
    $field = @('--field', $package)
    $name = Invoke-DscProgram -Program dpkg-deb -Argument ($field + 'Package')
    $arch = Invoke-DscProgram -Program dpkg-deb -Argument ($field + 'Architecture')
    $version = Invoke-DscProgram -Program dpkg-deb -Argument ($field + 'Version')
    $query = @('--show', '--showformat=${Status} ${Version}', 'xmip')
    $current = Invoke-DscProgram -Program dpkg-query -Argument $query
    if (($name -join '') -cne 'xmip' -or ($arch -join '') -cne 'amd64' -or
        ($current -join '') -cnotmatch '^install ok installed (\S+)$') {
        throw [IO.InvalidDataException]::new('Expected an installed Xmip Debian package.')
    }
    $installed = $Matches[1]
    $check = @('--no-act', '--install', $package)
    $null = Invoke-DscProgram -Program dpkg -Argument $check
    $folder = Join-Path (Split-Path $package -Parent) 'contents'
    if (-not (Test-Path -LiteralPath $folder)) {
        $extract = @('--extract', $package, $folder)
        $null = Invoke-DscProgram -Program dpkg-deb -Argument $extract
    }
    $bin = Join-Path $folder 'opt/xmip/bin'
    $same = $installed -ceq ($version -join '')
    foreach ($file in 'xmip-service', 'xmip', 'libxmip_core_operate.so') {
        $source = Join-Path $bin $file
        $target = Join-Path (Split-Path $Instance.program -Parent) $file
        $hash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
        if (-not (Test-Path -LiteralPath $target -PathType Leaf) -or
            (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne $hash) {
            $same = $false
        }
    }
    return $same
}
