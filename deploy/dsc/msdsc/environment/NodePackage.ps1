#requires -PSEdition Core
#requires -Version 7.7.0

<#
    The estate's package on a node machine (node.resource.ps1, kind
    Package): the one shipped, installed, which registers the node's
    service, with the module libraries and the names it is given. Whether the
    build installed is the one shipped, and its installation, are
    NodeBuild.ps1's.
    Dot-sourced by node.resource.ps1 and by test/MsdscEnvironment.Test.ps1.

    Style: doc/governance/powershell-style.md
#>

Set-StrictMode -Version 3.0

function Test-NodeRegistered {
    <#
    .SYNOPSIS
    Whether the node's service, xmip-<node>, is registered with the
    machine's service manager.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Node
    )

    return Test-NodeServiceRegistered -Name "xmip-$Node"
}

function Test-NodePackage {
    <#
    .SYNOPSIS
    Whether the package has installed the node: its service registered, its
    module libraries and names in place, and every file the package ships
    installed as it ships it (NodeBuild.ps1).
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    if (-not (Test-NodeRegistered -Node $Instance.node)) {
        return $false
    }

    if (-not (Test-NodeModuleLibrary -Instance $Instance)) {
        return $false
    }

    if ((Get-NodeNamesBlock) -ne (Get-NodeNamesWanted -Instance $Instance)) {
        return $false
    }

    # A membership placed and never put in place: the install does the first.
    if ($Instance['program']) {
        [hashtable] $place = Get-NodeMembershipPlace -Instance $Instance
        if ((Test-Path -LiteralPath $place.settings -PathType Leaf) -and
            -not (Test-Path -LiteralPath $place.members -PathType Leaf)) {
            return $false
        }
    }

    return Test-NodeBuildInstalled -Instance $Instance
}

function Get-NodeModulesPath {
    <#
    .SYNOPSIS
    The zip of module libraries -Instance.modules names, or nothing where it
    names none; refused where it names one that is not there, so a node is
    never found current without the libraries asked of it.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [string] $path = $Instance['modules']
    if (-not $path) {
        return $null
    }
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new(
            "REFUSED: the module libraries $path the node names are not there.", $path)
    }
    return $path
}

function Test-NodeModuleLibrary {
    <#
    .SYNOPSIS
    Whether every module library the zip -Instance.modules holds lies in the
    configuration folder as it is in the zip, by its SHA-256, so a library
    built again reaches the node whatever its length; true where the
    instance names none (2026-11-22: compared by length, a library of the
    same length was found current).
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseCompatibleCmdlets', '',
        Justification = 'Windows only by design: the branch behind $IsWindows')]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [string] $modules = Get-NodeModulesPath -Instance $Instance
    if (-not $modules) {
        return $true
    }

    $zip = [System.IO.Compression.ZipFile]::OpenRead($modules)
    try {
        foreach ($entry in $zip.Entries) {
            [string] $placed = Join-Path -Path $Instance['configuration'] -ChildPath $entry.Name
            if (-not (Test-Path -LiteralPath $placed) -or
                (Get-FileHash -LiteralPath $placed -Algorithm SHA256).Hash -ne
                (Get-NodeEntryHash -Entry $entry)) {
                return $false
            }
            # On Windows the node's account reads a library by its folder's
            # grant alone, which one inheriting nothing never has.
            if ($IsWindows -and (Get-Acl -LiteralPath $placed).AreAccessRulesProtected) {
                return $false
            }
        }
    }
    finally {
        $zip.Dispose()
    }
    return $true
}

$script:NodeNamesBegin = "# BEGIN Xmip: the cluster's nodes"
$script:NodeNamesEnd = "# END Xmip: the cluster's nodes"

function Get-NodeHostsPath {
    <#
    .SYNOPSIS
    The machine's hosts file.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param()

    if ($IsWindows) {
        return Join-Path -Path $env:SystemRoot -ChildPath 'System32\drivers\etc\hosts'
    }
    return '/etc/hosts'
}

function Get-NodeNamesWanted {
    <#
    .SYNOPSIS
    The lines -Instance.names asks the hosts file's Xmip block to hold.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    return (@(([string] $Instance['names']) -split "`r?`n" | Where-Object { $_.Trim() }) -join "`n")
}

function Get-NodeNamesBlock {
    <#
    .SYNOPSIS
    The lines the hosts file's Xmip block holds now; empty where it has none.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param()

    [string] $path = Get-NodeHostsPath
    [string[]] $lines = @(Get-Content -LiteralPath $path -ErrorAction Ignore)
    [int] $begin = [array]::IndexOf($lines, $script:NodeNamesBegin)
    [int] $end = [array]::IndexOf($lines, $script:NodeNamesEnd)
    if ($begin -lt 0 -or $end -le $begin) {
        return ''
    }
    return (@($lines[($begin + 1)..($end - 1)] | Where-Object { $_.Trim() }) -join "`n")
}

function Set-NodeNamesBlock {
    <#
    .SYNOPSIS
    The hosts file's Xmip block written to hold -Instance.names, every other
    line of the file kept as it is; nothing where it names none.
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'None')]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [string] $wanted = Get-NodeNamesWanted -Instance $Instance
    if (-not $wanted) {
        return
    }
    [string] $path = Get-NodeHostsPath
    if (-not $PSCmdlet.ShouldProcess($path, 'Write the cluster''s nodes')) {
        return
    }
    [string[]] $lines = @(Get-Content -LiteralPath $path -ErrorAction Ignore)
    [int] $begin = [array]::IndexOf($lines, $script:NodeNamesBegin)
    [int] $end = [array]::IndexOf($lines, $script:NodeNamesEnd)
    [bool] $held = $begin -ge 0 -and $end -gt $begin
    [string[]] $kept = @(for ($at = 0; $at -lt $lines.Count; $at++) {
            if (-not ($held -and $at -ge $begin -and $at -le $end)) {
                $lines[$at]
            }
        })
    [string[]] $written = $kept + $script:NodeNamesBegin + ($wanted -split "`n") +
    $script:NodeNamesEnd
    Set-Content -LiteralPath $path -Value $written
}

function Install-NodeModuleLibrary {
    <#
    .SYNOPSIS
    The module libraries of the zip -Instance.modules unpacked into the
    node's configuration folder, where each library_path is read (ADR-0066,
    amendment 2026-11-21); nothing where it names none.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [string] $modules = Get-NodeModulesPath -Instance $Instance
    if (-not $modules) {
        return
    }
    $null = New-Item -ItemType Directory -Path $Instance['configuration'] -Force
    Expand-NodeZip -Path $modules -Destination $Instance['configuration']
    if (-not $IsWindows) {
        return
    }
    # Each library inherits its folder's access, to which xmip-service
    # --install --account adds the node's account: one unpacked inheriting
    # nothing was read by the administrators alone, and the node could not
    # open its unit (2026-11-21, the Hyper-V environment's first
    # work-processing node).
    $zip = [System.IO.Compression.ZipFile]::OpenRead($modules)
    try {
        foreach ($entry in $zip.Entries) {
            [string] $placed = Join-Path -Path $Instance['configuration'] -ChildPath $entry.Name
            $null = Invoke-DscProgram -Program 'icacls.exe' -Argument @($placed, '/reset')
        }
    }
    finally {
        $zip.Dispose()
    }
}

function Expand-NodeZip {
    <#
    .SYNOPSIS
    A zip unpacked into a folder, each file there replaced, by .NET's own
    ZipFile: the PowerShell 7 brought to an AlmaLinux machine could not load
    Microsoft.PowerShell.Archive, so Expand-Archive was not there
    (2026-11-21, the Hyper-V environment's first Storage node).
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [string] $Destination
    )

    [System.IO.Compression.ZipFile]::ExtractToDirectory($Path, $Destination, $true)
}

function Install-NodePackage {
    <#
    .SYNOPSIS
    Install the estate's package, telling it the node, the cluster and the
    account: on Windows the portable archive's xmip-service, given them as
    arguments, on AlmaLinux the .rpm's XMIP_NODE, XMIP_CLUSTER and
    XMIP_ACCOUNT. Either runs xmip-service --install, which
    lays the node out by the slice already in place, and registers and
    starts the node's service as that account. An .rpm of another build is
    installed over the one there, an upgrade or the same version again. A
    node that ran before is left to its Service step to wait for until it is
    ready, once, on the program installed here (Set-NodeService): its
    install restarted it after every file before it was placed, so it is not
    restarted again (ADR-0056, amendment 2026-11-24).
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    if (-not $PSCmdlet.ShouldProcess($Instance.path, "Install node $($Instance.node)")) {
        return
    }

    # Before the install, which starts the node: it opens its units and
    # reaches its Storage nodes by name as it starts. A node running holds
    # its units open, so it is stopped first (2026-11-21, the first
    # work-processing node, on Windows),
    # and once installed waited for until it is ready by its Service step,
    # before the next node is deployed (ADR-0056, amendments 2026-11-23 and
    # 2026-11-24).
    [bool] $ran = Test-NodeServiceActive -Name "xmip-$($Instance.node)"
    Stop-NodeService -Name "xmip-$($Instance.node)" -Confirm:$false
    Install-NodeModuleLibrary -Instance $Instance
    Set-NodeNamesBlock -Instance $Instance
    Install-NodeBuild -Instance $Instance
    if ($ran) {
        Set-NodePending -Configuration $Instance.configuration -Pending 'ready' -Confirm:$false
    }
}
