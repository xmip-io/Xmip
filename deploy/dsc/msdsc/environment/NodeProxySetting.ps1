<#
    A node's proxy settings on its machine (node.resource.ps1, kind
    ProxySetting; ADR-0079): what Deploy-XmipEnvironment gives the node from
    the proxy settings its cluster file names, set where the infrastructure
    sets them (Add-XmipDeployProxy). On AlmaLinux a systemd drop-in of the
    node's service, /etc/systemd/system/xmip-<node>.service.d/proxy.conf,
    giving it the environment's variables in both cases; on Windows WinHTTP's
    machine setting, as netsh winhttp set proxy sets it, which the node reads
    after its own [proxy] and the environment's variables (ADR-0079, clause
    1). A node given none has neither: its drop-in removed, WinHTTP reaching
    directly. The node reads them as it starts, so one changed while it runs
    leaves its Service step a restart (Request-NodeFileRestart).

    One home for both technologies (ADR-0015, amendment 2026-11-24):
    node.resource.ps1 dot-sources it, and Ansible's xmip_node role hands it
    whole to win_powershell on Windows, so its Windows functions ask nothing
    of this folder and need no PowerShell 7, and it names no edition or
    version it requires: no ternary, no ?? here, which Windows PowerShell
    does not parse.

    Style: doc/governance/powershell-style.md
#>

Set-StrictMode -Version 3.0

function ConvertFrom-NodeWinHttpSetting {
    <#
    .SYNOPSIS
    WinHTTP's machine setting as its registry value WinHttpSettings holds it,
    as the node reads it (xmip-core-library-proxy, platform.rs): a version
    and a counter, the flags at byte 8, a proxy where 0x2 is set, then the
    proxy server's text and the bypass list's, each after its length.
    Answers server and bypass, both empty where it names no proxy.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        [AllowEmptyCollection()]
        [byte[]] $Blob
    )

    [string[]] $text = @('', '')
    [bool] $named = $null -ne $Blob -and $Blob.Length -ge 16 -and (
        [BitConverter]::ToInt32($Blob, 8) -band 2) -ne 0

    if (-not $named) {
        return @{ server = ''; bypass = '' }
    }

    [int] $at = 12

    for ([int] $index = 0; $index -lt 2 -and $at + 4 -le $Blob.Length; $index++) {
        [int] $length = [BitConverter]::ToInt32($Blob, $at)
        $at += 4

        if ($length -lt 0 -or $at + $length -gt $Blob.Length) {
            break
        }

        $text[$index] = [Text.Encoding]::ASCII.GetString($Blob, $at, $length)
        $at += $length
    }

    return @{ server = $text[0]; bypass = $text[1] }
}

function Get-NodeWinHttp {
    <#
    .SYNOPSIS
    WinHTTP's machine setting on this Windows machine: server and bypass,
    both empty where it reaches directly.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param()

    [string] $key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Internet Settings\Connections'
    $held = Get-ItemProperty -LiteralPath $key -Name 'WinHttpSettings' -ErrorAction Ignore
    [byte[]] $blob = $null

    if ($null -ne $held) {
        $blob = $held.WinHttpSettings
    }

    return ConvertFrom-NodeWinHttpSetting -Blob $blob
}

function Test-NodeWinHttp {
    <#
    .SYNOPSIS
    Whether WinHTTP's machine setting is -Server and -Bypass; a bypass list
    is asked only of a setting that names a proxy.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Server,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Bypass
    )

    [hashtable] $found = Get-NodeWinHttp
    [string] $wanted = ''

    if ($Server) {
        $wanted = $Bypass
    }

    return $found.server -ceq $Server -and $found.bypass -ceq $wanted
}

function Set-NodeWinHttp {
    <#
    .SYNOPSIS
    WinHTTP's machine setting made -Server, with -Bypass where it names one,
    by netsh winhttp set proxy; reset to reaching directly where -Server is
    empty. Its own call to netsh, not Invoke-DscProgram's, so Ansible hands
    this file alone.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Server,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Bypass
    )

    [string[]] $argument = @('winhttp', 'reset', 'proxy')

    if ($Server) {
        $argument = @(
            'winhttp', 'set', 'proxy', "proxy-server=$Server"
            if ($Bypass) {
                "bypass-list=$Bypass"
            }
        )
    }

    if (-not $PSCmdlet.ShouldProcess('WinHTTP', "netsh $($argument -join ' ')")) {
        return
    }

    # The exit code is checked by hand, so the failure carries what netsh said.
    $PSNativeCommandUseErrorActionPreference = $false
    [string[]] $said = @(& netsh.exe @argument 2>&1 | ForEach-Object { "$_" })

    if ($LASTEXITCODE -ne 0) {
        throw [System.InvalidOperationException]::new(
            "netsh $($argument -join ' ') exited $LASTEXITCODE`: $($said -join ' ')")
    }
}

function Get-NodeProxyDropIn {
    <#
    .SYNOPSIS
    Where the node's proxy settings are its service's on AlmaLinux: a
    systemd drop-in of the unit xmip-<node>.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Node
    )

    return "/etc/systemd/system/xmip-$Node.service.d/proxy.conf"
}

function Get-NodeProxySettingState {
    <#
    .SYNOPSIS
    The node's proxy settings as they are found, by the machine's family:
    _exist where they are those asked, WinHTTP's server and bypass on
    Windows, and the drop-in's text on AlmaLinux, none there where it is
    given none.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [hashtable] $state = $Instance.Clone()

    if ($Instance.family -eq 'Windows') {
        $state._exist = Test-NodeWinHttp -Server $Instance.server -Bypass $Instance.bypass
        return $state
    }

    [string] $path = Get-NodeProxyDropIn -Node $Instance.node
    [bool] $there = Test-Path -LiteralPath $path -PathType Leaf
    $state._exist = if ($Instance.dropIn) {
        $there -and [IO.File]::ReadAllText($path) -ceq $Instance.dropIn
    }
    else {
        -not $there
    }

    return $state
}

function Set-NodeProxySetting {
    <#
    .SYNOPSIS
    Give the node its proxy settings: on AlmaLinux its drop-in written, or
    removed where it is given none, and systemd told; on Windows WinHTTP's
    machine setting. A node that runs is left a restart by its Service step.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    if (-not $PSCmdlet.ShouldProcess("xmip-$($Instance.node)", 'Give it its proxy settings')) {
        return
    }

    if ($Instance.family -eq 'Windows') {
        Set-NodeWinHttp -Server $Instance.server -Bypass $Instance.bypass -Confirm:$false
    }
    else {
        [string] $path = Get-NodeProxyDropIn -Node $Instance.node

        if ($Instance.dropIn) {
            $null = New-Item -ItemType Directory -Force -Path (Split-Path -Path $path -Parent)
            [IO.File]::WriteAllText($path, [string] $Instance.dropIn)
        }
        else {
            Remove-Item -LiteralPath $path -Force -ErrorAction Ignore
        }

        $null = Invoke-DscProgram -Program 'systemctl' -Argument @('daemon-reload')
    }

    Request-NodeFileRestart -Instance $Instance
}
