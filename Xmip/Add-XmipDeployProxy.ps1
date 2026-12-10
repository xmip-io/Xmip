function Add-XmipDeployProxy {
    <#
        .SYNOPSIS
            The proxies an environment runs, each on a machine of its own,
            added to what Get-XmipDeployEnvironment read: Proxies, each with
            its machine and what it runs; and ProxySetting, by node, the
            proxy settings each node's machine is given, none where the
            stand-in names none for it.

        .DESCRIPTION
            ADR-0079, clauses 5 and 7: the forward proxies run Squid for an
            http:// URL and Dante for a socks5:// one, and a reverse proxy
            HAProxy, from AlmaLinux's repositories and, for Dante, EPEL's;
            each configuration is written here from the stand-in, the one
            text both technologies place. A node's settings go into the
            environment of its service on AlmaLinux, a systemd drop-in, and
            into WinHTTP's machine setting on Windows, the one a Windows
            service reaches by.

        .PARAMETER Read
            What Get-XmipDeployEnvironment read, each machine addressed.

        .PARAMETER Proxy
            The stand-in as Read-XmipDeployProxy read it; $null where the
            cluster file names none.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Read,

        [Parameter(Mandatory)]
        [AllowNull()]
        [hashtable] $Proxy
    )

    [string] $source = ($null -ne $Proxy) ? (Split-Path -Path $Proxy.Path -Leaf) : ''
    $Read['Proxies'] = @(
        foreach ($listed in @($Read.Listed | Where-Object { $_.kind -eq 'proxy' })) {
            [hashtable] $asked = @{
                Name    = $listed.name
                Proxy   = $Proxy.Proxies[$listed.name]
                Address = $listed.address
                Read    = $Read
                Source  = $source
            }
            [hashtable] $machine = @{
                name    = $listed.machine
                address = $listed.address
                family  = $listed.family
            }
            @{
                name     = $listed.name
                software = Get-XmipDeployProxySoftware @asked
                machine  = $machine
            }
        }
    )
    [hashtable] $settings = @{}

    foreach ($node in @($Read.Nodes)) {
        [bool] $given = $null -ne $Proxy -and $Proxy.Nodes.Contains($node.node)
        [Collections.IDictionary] $setting = $given ? $Proxy.Nodes[$node.node] : [ordered] @{}
        [hashtable] $named = @{ Node = $node.node; Setting = $setting; Source = $source }
        $settings[$node.node] = Get-XmipDeployProxySetting @named
    }

    $Read['ProxySetting'] = $settings
}

function Get-XmipDeployProxySetting {
    <#
        .SYNOPSIS
            A node's proxy settings as its machine is given them: dropIn, the
            systemd drop-in of its service on AlmaLinux, each setting in both
            cases, empty where it has none; server and bypass, WinHTTP's on
            Windows, empty where it reaches directly.

        .DESCRIPTION
            WinHTTP is given each setting as it says it, nothing decided:
            all_proxy as host:port for every scheme, https_proxy as
            https=host:port, http_proxy as http=host:port, and a SOCKS5
            proxy, which WinHTTP itself does not speak, as socks=host:port,
            how Windows writes one and the node reads it
            (xmip-core-library-proxy, platform.rs); no_proxy's entries as the
            bypass list, separated by semicolons.

        .PARAMETER Node
            The node.

        .PARAMETER Setting
            Its settings, Read-XmipDeployProxy's, by lower-case name.

        .PARAMETER Source
            The stand-in's file name, which the drop-in names.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [string] $Node,

        [Parameter(Mandatory)]
        [Collections.IDictionary] $Setting,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Source
    )

    [string[]] $lines = @(
        foreach ($variable in @($Setting.Keys)) {
            # systemd reads % as a specifier and a quoted value's \ and " as escapes.
            [string] $escaped = $Setting[$variable] -replace '\\', '\\' -replace '"', '\"'
            [string] $value = $escaped -replace '%', '%%'

            foreach ($name in $variable, $variable.ToUpperInvariant()) {
                "Environment=`"$name=$value`""
            }
        }
    )
    [string[]] $head = @(
        "# $Node's proxy settings, as Deploy-XmipEnvironment gives them from $Source"
        '# (ADR-0079): the node reads them as it starts.'
        '[Service]'
    )
    [string] $dropIn = ($lines.Count -gt 0) ? (($head + $lines) -join "`n") : ''
    [string[]] $parts = @(
        foreach ($variable in 'all_proxy', 'https_proxy', 'http_proxy') {
            if (-not $Setting.Contains($variable)) {
                continue
            }

            [hashtable] $asked = @{ Text = $Setting[$variable]; Where = "$Node's $variable" }
            [hashtable] $url = ConvertFrom-XmipDeployProxyUrl @asked
            [string] $at = "$($url.host):$($url.port)"

            if ($url.kind -eq 'socks5') {
                "socks=$at"
            }
            elseif ($variable -eq 'all_proxy') {
                $at
            }
            else {
                "$($variable.Split('_')[0])=$at"
            }
        }
    )
    [string] $bypass = ''

    if ($Setting.Contains('no_proxy')) {
        $bypass = @($Setting['no_proxy'] -split '[,;\s]+' | Where-Object { $_ }) -join ';'
    }

    return @{
        dropIn = $dropIn ? "$dropIn`n" : ''
        server = @($parts | Select-Object -Unique) -join ';'
        bypass = $bypass
    }
}
