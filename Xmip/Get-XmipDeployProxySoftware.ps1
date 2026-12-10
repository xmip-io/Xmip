# The ports a forward proxy lets a tunnel reach, the far ends' own: SFTP's
# 22, HTTP's 80, HTTPS's 443, and 7422, where the System Tests' receivers
# serve SFTP (xmip-service --slice --bind, "port 7422 where it names none").
[int[]] $script:XmipDeployProxyFarPort = @(22, 80, 443, 7422)

# The ports a reverse proxy listens on, every one a Receive Location of the
# environment may listen on: each listens on a port of its own from 7480
# (xmip-service --slice --listen; configure's LISTENING_PORT), and the
# environment knows which is a node's only on the node's own machine
# (xmip-service --listening), so the proxy hands each connection to the same
# port of the node, which refuses one on a port it does not listen on.
[int] $script:XmipDeployReceiveFirst = 7480
[int] $script:XmipDeployReceiveCount = 100

function Get-XmipDeployProxySoftware {
    <#
        .SYNOPSIS
            What one proxy's machine runs, as both technologies place it:
            packages, the AlmaLinux packages it is; repository, the package
            that brings the repository they come from, installed first, empty
            where AlmaLinux's own hold them; service, its systemd unit; path,
            its configuration file, and configuration, that file's text;
            ports, what its firewall opens; and booleans, the SELinux
            booleans it needs on.

        .PARAMETER Name
            The proxy.

        .PARAMETER Proxy
            What it is, Read-XmipDeployProxy's.

        .PARAMETER Address
            Its machine's address.

        .PARAMETER Read
            What Get-XmipDeployEnvironment read, each machine addressed.

        .PARAMETER Source
            The stand-in's file name, which the configuration names.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [hashtable] $Proxy,

        [Parameter(Mandatory)]
        [string] $Address,

        [Parameter(Mandatory)]
        [hashtable] $Read,

        [Parameter(Mandatory)]
        [string] $Source
    )

    [hashtable] $asked = @{ Name = $Name; Proxy = $Proxy; Read = $Read; Source = $Source }

    switch ($Proxy.kind) {
        'http' {
            return @{
                packages      = @('squid')
                repository    = ''
                service       = 'squid'
                path          = '/etc/squid/squid.conf'
                ports         = @("$($Proxy.port)/tcp")
                booleans      = @('squid_connect_any')
                configuration = Get-XmipDeployConnectProxyText @asked
            }
        }
        'socks5' {
            return @{
                packages      = @('dante-server')
                repository    = 'epel-release'
                service       = 'sockd'
                path          = '/etc/sockd.conf'
                ports         = @("$($Proxy.port)/tcp")
                booleans      = @()
                configuration = Get-XmipDeploySocksProxyText @asked -Address $Address
            }
        }
        default {
            [int] $last = $script:XmipDeployReceiveFirst + $script:XmipDeployReceiveCount - 1
            return @{
                packages      = @('haproxy')
                repository    = ''
                service       = 'haproxy'
                path          = '/etc/haproxy/haproxy.cfg'
                ports         = @("$script:XmipDeployReceiveFirst-$last/tcp")
                booleans      = @('haproxy_connect_any')
                configuration = Get-XmipDeployReverseProxyText @asked
            }
        }
    }
}

function Get-XmipDeployProxyRefused {
    <#
        .SYNOPSIS
            The far ends a forward proxy refuses, each by its name, by its
            name in the environment's domain, and, where the environment runs
            it, by its machine's address.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Proxy,

        [Parameter(Mandatory)]
        [hashtable] $Read
    )

    [string] $domain = $Read.Common.domainName
    [string[]] $refuses = @($Proxy.refuses)
    [string[]] $names = @(
        foreach ($refused in $refuses) {
            $refused.ToLowerInvariant()
            "$($refused.ToLowerInvariant()).$domain"
        }
    )
    [string[]] $addresses = @(
        $Read.Listed | Where-Object { $_.name -in $refuses } | ForEach-Object { $_.address }
    )

    return @{ names = $names; addresses = $addresses }
}

function Get-XmipDeployConnectProxyText {
    <#
        .SYNOPSIS
            squid.conf of an HTTP CONNECT proxy: listening on its port, each
            request a CONNECT from the environment's network to a far end's
            port, the far ends it refuses denied by name and by address,
            nothing cached, and a name with no dot in it looked up in the
            environment's domain, as the far ends are named.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [hashtable] $Proxy,

        [Parameter(Mandatory)]
        [hashtable] $Read,

        [Parameter(Mandatory)]
        [string] $Source
    )

    [hashtable] $refused = Get-XmipDeployProxyRefused -Proxy $Proxy -Read $Read
    # Each kind of refusal an acl and a deny, written only where it names a
    # far end.
    [bool] $byName = $refused.names.Count -gt 0
    [bool] $byAddress = $refused.addresses.Count -gt 0
    [string[]] $acl = @(
        if ($byName) {
            "acl xmip_refused_name dstdomain $($refused.names -join ' ')"
        }
        if ($byAddress) {
            "acl xmip_refused_address dst $($refused.addresses -join ' ')"
        }
    )
    [string[]] $deny = @(
        if ($byName) {
            'http_access deny xmip_refused_name'
        }
        if ($byAddress) {
            'http_access deny xmip_refused_address'
        }
    )
    [string[]] $lines = @(
        "# $Name, an HTTP CONNECT proxy of the Xmip environment: Squid, as"
        "# Deploy-XmipEnvironment writes it from $Source (ADR-0079). Every crossing"
        '# is a tunnel to a far end''s port, and nothing is cached.'
        "http_port $($Proxy.port)"
        "append_domain .$($Read.Common.domainName)"
        "acl xmip_network src $($Read.Common.network.prefix)"
        "acl xmip_ports port $($script:XmipDeployProxyFarPort -join ' ')"
        'acl xmip_connect method CONNECT'
        $acl
        $deny
        'http_access deny !xmip_connect'
        'http_access deny !xmip_ports'
        'http_access allow xmip_network'
        'http_access deny all'
        'cache deny all'
        'coredump_dir /var/spool/squid'
    )
    return ($lines -join "`n") + "`n"
}

function Get-XmipDeploySocksProxyText {
    <#
        .SYNOPSIS
            sockd.conf of a SOCKS5 proxy: listening on its port, out from its
            machine's address, no login, each request a CONNECT from the
            environment's network to a far end's port, the far ends it
            refuses blocked by address and by name.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [hashtable] $Proxy,

        [Parameter(Mandatory)]
        [hashtable] $Read,

        [Parameter(Mandatory)]
        [string] $Source,

        [Parameter(Mandatory)]
        [string] $Address
    )

    [hashtable] $refused = Get-XmipDeployProxyRefused -Proxy $Proxy -Read $Read
    [string] $network = $Read.Common.network.prefix
    [string[]] $lines = @(
        "# $Name, a SOCKS5 proxy of the Xmip environment: Dante's sockd, as"
        "# Deploy-XmipEnvironment writes it from $Source (ADR-0079). Every crossing"
        '# is a CONNECT to a far end''s port.'
        'logoutput: syslog'
        "internal: 0.0.0.0 port = $($Proxy.port)"
        "external: $Address"
        'clientmethod: none'
        'socksmethod: none'
        'user.privileged: root'
        'user.unprivileged: nobody'
        "client pass {`n    from: $network to: 0.0.0.0/0`n}"
        foreach ($far in @(@($refused.addresses | ForEach-Object { "$_/32" }) + $refused.names)) {
            "socks block {`n    from: 0.0.0.0/0 to: $far`n}"
        }
        foreach ($port in $script:XmipDeployProxyFarPort) {
            "socks pass {`n    from: $network to: 0.0.0.0/0 port = $port`n    command: connect`n}"
        }
    )
    return ($lines -join "`n") + "`n"
}

function Get-XmipDeployReverseProxyText {
    <#
        .SYNOPSIS
            haproxy.cfg of a reverse proxy: listening on every port a Receive
            Location of the environment may listen on, each connection handed
            to the same port of a node it stands in front of, the next one
            where that one refuses it, telling it whom the connection is for
            as the stand-in says: the PROXY protocol v2 over TCP, or a
            Forwarded or X-Forwarded-For header over HTTP.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [hashtable] $Proxy,

        [Parameter(Mandatory)]
        [hashtable] $Read,

        [Parameter(Mandatory)]
        [string] $Source
    )

    [int] $last = $script:XmipDeployReceiveFirst + $script:XmipDeployReceiveCount - 1
    # Each way of telling: the mode, the backend's option, each server's.
    [hashtable] $told = @{
        'proxy-protocol'  = @('tcp', '', ' send-proxy-v2')
        'forwarded'       = @('http', '    option forwarded', '')
        'x-forwarded-for' = @('http', '    option forwardfor', '')
    }
    [string[]] $tell = $told[$Proxy.tells]
    [string[]] $lines = @(
        "# $Name, a reverse proxy of the Xmip environment: HAProxy, as"
        "# Deploy-XmipEnvironment writes it from $Source (ADR-0079), in front of"
        "# $($Proxy.in_front_of -join ', '), telling by $($Proxy.tells)."
        'global', '    log /dev/log local0', '    user haproxy', '    group haproxy'
        '    maxconn 4096', ''
        'defaults', "    mode $($tell[0])", '    log global', '    timeout connect 5s'
        '    timeout client 1m', '    timeout server 1m', ''
        "frontend xmip-$Name", "    bind :$script:XmipDeployReceiveFirst-$last"
        "    default_backend xmip-$Name", ''
        "backend xmip-$Name", '    balance roundrobin', '    option redispatch 1'
        "    retries $($Proxy.in_front_of.Count - 1)"
        if ($tell[1]) {
            $tell[1]
        }
        foreach ($node in $Proxy.in_front_of) {
            [string] $at = @($Read.Listed | Where-Object { $_.name -ceq $node })[0].address
            "    server $node $at$($tell[2])"
        }
    )
    return ($lines -join "`n") + "`n"
}
