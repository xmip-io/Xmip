#requires -PSEdition Core
#requires -Version 7.7.1

<#
    The build a node machine runs: whether the one a package ships is the one
    installed, every file of it, and its installation. One rule, asked by the
    node's Package step (NodePackage.ps1) and by a rollout to a running node
    (Xmip/Invoke-XmipNodeUpgrade.ps1). Until 2026-12-25 the first compared
    xmip-service.exe alone, so a changed xmip or library never reached a
    Windows machine.
    Dot-sourced by node.resource.ps1, Xmip/Invoke-XmipNodeUpgrade.ps1 and
    test/MsdscEnvironment.Test.ps1.

    Style: doc/governance/powershell-style.md
#>

Set-StrictMode -Version 3.0

function Test-NodeBuildInstalled {
    <#
    .SYNOPSIS
    Whether every file the package at -Instance.path ships is installed as
    it ships it: the portable archive's by their SHA-256, a .deb's the same,
    and an .rpm's by the header's SHA-256 of the package installed, whose
    files rpm finds unchanged. So a build made again under the same version
    reaches the machine too, and a file changed since is found.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    switch ([IO.Path]::GetExtension($Instance.path)) {
        '.zip' {
            return Test-NodeArchiveInstalled -Instance $Instance
        }
        '.deb' {
            return Test-NodeDebianInstalled -Instance $Instance
        }
        default {
            [string] $shipped = Get-NodePackageDigest -Path $Instance.path
            return $shipped -and (Get-NodePackageDigest) -eq $shipped -and (Test-NodeRpmFile)
        }
    }
}

function Get-NodePackageDigest {
    <#
    .SYNOPSIS
    The SHA-256 of an .rpm's header, rpm's own: of the file -Path names, or
    of the package xmip installed where -Path is not given; nothing where
    none is installed.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter()]
        [string] $Path = ''
    )

    [string[]] $query = $Path ? @('-qp', $Path) : @('-q', 'xmip')
    # rpm's exit code is the answer: 1 where the package is not installed.
    $PSNativeCommandUseErrorActionPreference = $false
    [string[]] $said = @(& rpm @query --queryformat '%{SHA256HEADER}' 2>$null)
    if ($LASTEXITCODE -ne 0) {
        return ''
    }
    return ($said -join '').Trim()
}

function Test-NodeRpmFile {
    <#
    .SYNOPSIS
    Whether every file of the installed .rpm still has the bytes it was
    installed with, as rpm records them. What rpm also records of a file and
    no build is made of, its times, owner and mode, is not asked.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    # rpm's exit code is the answer: not 0 where a file differs or is gone.
    $PSNativeCommandUseErrorActionPreference = $false
    [string[]] $asked = @('--verify', '--nodeps', '--noscripts', '--nomtime', '--nouser',
        '--nogroup', '--nomode', '--nocaps', '--nordev', 'xmip')
    $null = & rpm @asked 2>$null
    return $LASTEXITCODE -eq 0
}

function Test-NodeDebianInstalled {
    <#
    .SYNOPSIS
    Whether the .deb at -Instance.path is the version installed and every
    program it ships lies in the installed programs' folder with its bytes,
    read from the package unpacked into a private folder of its own.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    $PSNativeCommandUseErrorActionPreference = $false
    # dpkg-query's exit code is the answer: 1 where the package is not known.
    [string] $installed = (& dpkg-query --show '--showformat=${Status} ${Version}' xmip 2>$null
    ) -join ''
    if ($LASTEXITCODE -ne 0 -or $installed -cnotmatch '^install ok installed (\S+)$') {
        return $false
    }
    [string] $current = $Matches[1]
    [string] $shipped = (Invoke-DscProgram -Program 'dpkg-deb' -Argument @(
            '--field', $Instance.path, 'Version')) -join ''
    if ($current -cne $shipped) {
        return $false
    }

    [string] $folder = (New-TemporaryDirectory -Prefix 'xmip-build-').FullName
    try {
        $null = Invoke-DscProgram -Program 'dpkg-deb' -Argument @(
            '--extract', $Instance.path, $folder)
        [string] $bin = Join-Path -Path $folder -ChildPath 'opt/xmip/bin'
        [IO.FileInfo[]] $programs = @(Get-ChildItem -LiteralPath $bin -File -Force)
        [string] $into = Get-NodeProgramFolder -Instance $Instance
        [IO.FileInfo[]] $differ = @($programs | Where-Object {
                -not (Test-NodeFileHash -Path (Join-Path -Path $into -ChildPath $_.Name) -Hash (
                        Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash) })
        return $programs.Count -gt 0 -and $differ.Count -eq 0
    }
    finally {
        Remove-Item -LiteralPath $folder -Recurse -Force
    }
}

function Test-NodeArchiveInstalled {
    <#
    .SYNOPSIS
    Whether every program the portable archive at -Instance.path ships lies
    in the installed programs' folder with its bytes.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [string] $into = Get-NodeProgramFolder -Instance $Instance
    $zip = [IO.Compression.ZipFile]::OpenRead($Instance.path)
    try {
        foreach ($entry in @(Get-NodeArchiveProgram -Archive $zip)) {
            [string] $placed = Join-Path -Path $into -ChildPath $entry.Name
            if (-not (Test-NodeFileHash -Path $placed -Hash (Get-NodeEntryHash -Entry $entry))) {
                return $false
            }
        }
    }
    finally {
        $zip.Dispose()
    }
    return $true
}

function Get-NodeArchiveProgram {
    <#
    .SYNOPSIS
    The programs a portable archive ships, each an entry of xmip/bin with a
    name of its own and xmip-service.exe among them; refused where it holds
    anything else but its README, so nothing is installed that was not
    compared.
    #>
    [CmdletBinding()]
    [OutputType([System.IO.Compression.ZipArchiveEntry[]])]
    param(
        [Parameter(Mandatory)]
        [System.IO.Compression.ZipArchive] $Archive
    )

    [hashtable] $seen = @{}
    foreach ($entry in $Archive.Entries) {
        [string] $file = $entry.FullName
        if ($file -ceq 'xmip/README.md') {
            continue
        }
        if ($file -cnotmatch '^xmip/bin/[a-zA-Z0-9._+ -]*[a-zA-Z0-9_+-]\z' -or
            $seen.ContainsKey($file)) {
            throw [IO.InvalidDataException]::new(
                "REFUSED: the node package holds '$file', which is no program of its own.")
        }
        $seen[$file] = $entry
    }
    if (-not $seen.ContainsKey('xmip/bin/xmip-service.exe')) {
        throw [IO.InvalidDataException]::new(
            'REFUSED: the node package ships no xmip-service.exe.')
    }
    return $seen.Values
}

function Get-NodeEntryHash {
    <#
    .SYNOPSIS
    The SHA-256 of what the zip entry -Entry holds, as Get-FileHash says a
    file's.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [System.IO.Compression.ZipArchiveEntry] $Entry
    )

    $stream = $Entry.Open()
    try {
        return (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash
    }
    finally {
        $stream.Dispose()
    }
}

function Test-NodeFileHash {
    <#
    .SYNOPSIS
    Whether the file at -Path is there and its SHA-256 is -Hash.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [string] $Hash
    )

    return (Test-Path -LiteralPath $Path -PathType Leaf) -and
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -eq $Hash
}

function Get-NodeProgramFolder {
    <#
    .SYNOPSIS
    The folder the node's programs are installed in: the one that holds
    -Instance.program where the instance names it, else where its package
    puts them on this system.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    if ($Instance['program']) {
        return Split-Path -Path $Instance.program -Parent
    }
    return $IsWindows ? (Join-Path -Path $env:ProgramFiles -ChildPath 'Xmip\bin') : '/opt/xmip/bin'
}

function Expand-NodeEntry {
    <#
    .SYNOPSIS
    The file the zip entry -Entry holds written into the folder
    -Destination, replaced where it is there, with the access its folder
    gives. .NET writes a file it replaces in the temporary folder first and
    moves it, so on Windows the file kept that folder's access, the
    administrators' alone: the node's account could not open its unit
    (2026-11-21) nor, installed a second time, its own program (2026-12-30).
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [System.IO.Compression.ZipArchiveEntry] $Entry,

        [Parameter(Mandatory)]
        [string] $Destination
    )

    [string] $placed = Join-Path -Path $Destination -ChildPath $Entry.Name
    [IO.Compression.ZipFileExtensions]::ExtractToFile($Entry, $placed, $true)
    if ($IsWindows) {
        $null = Invoke-DscProgram -Program 'icacls.exe' -Argument @($placed, '/reset')
    }
}

function Expand-NodeArchive {
    <#
    .SYNOPSIS
    The programs of the portable archive at -Instance.path written into the
    installed programs' folder, each read from the archive itself. Nothing
    is unpacked elsewhere first, so no folder another account may write to
    holds what is installed, and nothing but the archive's own programs
    reaches the machine.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [string] $into = Get-NodeProgramFolder -Instance $Instance
    $null = New-Item -ItemType Directory -Path $into -Force
    $zip = [IO.Compression.ZipFile]::OpenRead($Instance.path)
    try {
        foreach ($entry in @(Get-NodeArchiveProgram -Archive $zip)) {
            Expand-NodeEntry -Entry $entry -Destination $into
        }
    }
    finally {
        $zip.Dispose()
    }
}

function Install-NodeBuild {
    <#
    .SYNOPSIS
    The package's programs installed by its own install, which registers and
    starts the node's service: on Windows the portable archive's
    xmip-service --install, on AlmaLinux the .rpm, upgraded over another
    build or installed.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    if ($IsWindows) {
        # The portable archive, Windows's package until the MSI is built (the
        # owner, 2026-11-21, archive now): its programs placed where the MSI
        # lays them, Program Files\Xmip\bin, and installed by the one command
        # every package runs, over the configuration folder the MSI uses.
        Expand-NodeArchive -Instance $Instance
        [string] $configuration = Join-Path -Path $env:ProgramData -ChildPath (
            'Xmip\config\cluster.xmip')
        [string[]] $argument = @(
            '--configuration', $configuration, '--node', $Instance.node,
            '--cluster', $Instance.cluster, '--account', $Instance.account, '--install'
        )
        [string] $service = Join-Path -Path (Get-NodeProgramFolder -Instance $Instance) -ChildPath (
            'xmip-service.exe')
        $null = Invoke-DscProgram -Program $service -Argument $argument

        return
    }

    $env:XMIP_NODE = $Instance.node
    $env:XMIP_CLUSTER = $Instance.cluster
    $env:XMIP_ACCOUNT = $Instance.account
    if ([IO.Path]::GetExtension($Instance.path) -eq '.deb') {
        $null = Invoke-DscProgram -Program dpkg -Argument @('--install', $Instance.path)
        return
    }
    # rpm's own upgrade, the same version again included, runs the package's
    # postinstall.sh, which installs the node again and restarts it.
    if (Get-NodePackageDigest) {
        [string[]] $upgrade = @('--upgrade', '--replacepkgs', '--replacefiles', $Instance.path)
        $null = Invoke-DscProgram -Program 'rpm' -Argument $upgrade
        return
    }
    # Every repository off: the package needs systemd alone, which every
    # machine has, and a machine with no network, or no name server that
    # reaches the mirrors, installs it as one that has (2026-11-21, the
    # Hyper-V environment's AlmaLinux machines).
    [string[]] $install = @('install', '--assumeyes', '--disablerepo=*', $Instance.path)
    $null = Invoke-DscProgram -Program 'dnf' -Argument $install
}
