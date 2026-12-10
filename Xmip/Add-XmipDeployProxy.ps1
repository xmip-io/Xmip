#requires -Version 7.7.0

Set-StrictMode -Version Latest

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
        $Proxy
    )

    [string] $source = if ($null -ne $Proxy) { Split-Path -Path $Proxy.Path -Leaf } else { '' }
    $Read['Proxies'] = @($Read.Listed | Where-Object { $_.kind -eq 'proxy' } | ForEach-Object {
            [hashtable] $asked = @{ Name = $_.name; Proxy = $Proxy.Proxies[$_.name]
                Address = $_.address; Read = $Read; Source = $source
            }
            @{ name = $_.name; software = Get-XmipDeployProxySoftware @asked
                machine = @{ name = $_.machine; address = $_.address; family = $_.family }
            }
        })
    [hashtable] $settings = @{}
    foreach ($node in @($Read.Nodes)) {
        $given = if ($null -ne $Proxy -and $Proxy.Nodes.Contains($node.node)) {
            $Proxy.Nodes[$node.node]
        }
        else { [ordered] @{} }
        [hashtable] $named = @{ Node = $node.node; Setting = $given; Source = $source }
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

    [string[]] $lines = @(foreach ($variable in @($Setting.Keys)) {
            # systemd reads % as a specifier and a quoted value's \ and " as escapes.
            [string] $value = $Setting[$variable] -replace '\\', '\\' -replace '"', '\"' -replace (
                '%', '%%')
            foreach ($name in $variable, $variable.ToUpperInvariant()) {
                "Environment=`"$name=$value`""
            }
        })
    [string] $dropIn = if ($lines.Count -gt 0) {
        (@("# $Node's proxy settings, as Deploy-XmipEnvironment gives them from $Source",
            '# (ADR-0079): the node reads them as it starts.', '[Service]') + $lines) -join "`n"
    }
    else { '' }
    [string[]] $parts = @(foreach ($variable in 'all_proxy', 'https_proxy', 'http_proxy') {
            if ($Setting.Contains($variable)) {
                [hashtable] $url = ConvertFrom-XmipDeployProxyUrl -Text $Setting[$variable] -Where (
                    "$Node's $variable")
                [string] $at = "$($url.host):$($url.port)"
                if ($url.kind -eq 'socks5') { "socks=$at" }
                elseif ($variable -eq 'all_proxy') { $at }
                else { "$($variable.Split('_')[0])=$at" }
            }
        })
    [string] $bypass = if ($Setting.Contains('no_proxy')) {
        @($Setting['no_proxy'] -split '[,;\s]+' | Where-Object { $_ }) -join ';'
    }
    else { '' }
    return @{ dropIn = if ($dropIn) { "$dropIn`n" } else { '' }
        server = @($parts | Select-Object -Unique) -join ';'; bypass = $bypass
    }
}
