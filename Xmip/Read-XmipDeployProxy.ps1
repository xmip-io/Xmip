# The environment's names of a node's proxy settings, in lower case: each is
# read lower case first and upper case after, as curl reads them and the
# node does (ADR-0079, clause 1; xmip-core-library-proxy, environment.rs).
[string[]] $script:XmipDeployProxyVariable = @('http_proxy', 'https_proxy', 'all_proxy', 'no_proxy')

# How a reverse proxy tells a node whom a connection is for (ADR-0079,
# clause 4): the PROXY protocol v2, or a header it writes.
[string[]] $script:XmipDeployProxyTell = @('proxy-protocol', 'forwarded', 'x-forwarded-for')

function Read-XmipDeployProxy {
    <#
        .SYNOPSIS
            The proxies of a cluster file's environment and each node's proxy
            settings, read from the file its [environment] proxy names beside
            it, the stand-in for the infrastructure's settings (ADR-0079,
            clause 5); $null where the cluster file names neither that file
            nor [environment.far_ends] proxies.

        .DESCRIPTION
            The owner, 2026-12-09: "Xmip may reach, but firewall and proxy
            settings make the rules for reach of Xmip." The stand-in writes
            each node's settings under [nodes.<node>] in the environment's
            own names, each forward proxy in [[forward]] by the host the
            settings name it by, and each reverse proxy in [[reverse]]. A
            forward proxy's kind and port are those of the URLs naming it:
            http:// an HTTP CONNECT proxy, socks5:// a SOCKS5 proxy.

            Answers Path, the stand-in; Proxies, by name in the order
            [environment.far_ends] proxies lists them, each its kind (http,
            socks5 or reverse), a forward proxy's port and the far ends it
            refuses, a reverse proxy's nodes it stands in front of and how it
            tells; and Nodes, each node's settings by their lower-case names.

            Refused in words: proxies listed with no stand-in named, a
            stand-in not there, a listed proxy it does not describe or
            describes twice, a forward proxy no node's setting names or names
            two ways, a setting naming a proxy proxies does not list, a node
            or a setting it does not know, a URL neither http:// nor socks5://
            or with a login in it, and a reverse proxy in front of no node of
            the cluster or telling in a way it does not know.

        .PARAMETER Cluster
            The cluster file, as Read-XmipToml reads it.

        .PARAMETER File
            The cluster file's path, which the stand-in is named relative to.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        $Cluster,

        [Parameter(Mandatory)]
        [string] $File
    )

    $environment = Get-TomlValue -Node $Cluster -Name 'environment' -Default $null
    $farEnds = Get-TomlValue -Node $environment -Name 'far_ends' -Default $null
    [string[]] $listed = @(Get-TomlValue -Node $farEnds -Name 'proxies' -Default @())
    [string] $named = Get-TomlValue -Node $environment -Name 'proxy' -Default ''

    if ([string]::IsNullOrEmpty($named)) {
        if ($listed.Count -gt 0) {
            throw [System.IO.InvalidDataException]::new(
                "REFUSED: [environment.far_ends] proxies names $($listed -join ', '), and " +
                '[environment] proxy names no file of the proxy settings, which say what each ' +
                'proxy runs.')
        }
        return $null
    }

    [string] $path = Join-Path -Path (Split-Path -Path $File -Parent) -ChildPath $named

    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new(
            "REFUSED: [environment] proxy names $named, which is not there beside the " +
            'cluster file.', $path)
    }

    $settings = Read-XmipToml -Path $path
    [string[]] $nodeNames = @(Get-TomlKey -Node (Get-TomlValue -Node $Cluster -Name 'nodes'))
    [hashtable] $asked = @{ Settings = $settings; Node = $nodeNames; Source = $named }
    [Collections.Specialized.OrderedDictionary] $nodes = Read-XmipDeployProxySetting @asked
    [Collections.Specialized.OrderedDictionary] $proxies = [ordered] @{}

    foreach ($name in @($listed | Select-Object -Unique)) {
        $proxies[$name] = Get-XmipDeployProxyKind @asked -Name $name -Nodes $nodes
    }

    Assert-XmipDeployProxyListed -Nodes $nodes -Listed $listed -Source $named
    return @{ Path = $path; Proxies = $proxies; Nodes = $nodes }
}

function Read-XmipDeployProxySetting {
    <#
        .SYNOPSIS
            Each node's proxy settings the stand-in writes, by node, each
            setting by its lower-case name, its value read lower case first:
            refused where it names no node of the cluster or a setting the
            environment has no name for.
    #>
    [CmdletBinding()]
    [OutputType([Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        $Settings,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Node,

        [Parameter(Mandatory)]
        [string] $Source
    )

    $given = Get-TomlValue -Node $Settings -Name 'nodes' -Default $null
    [Collections.Specialized.OrderedDictionary] $read = [ordered] @{}

    foreach ($name in @(Get-TomlKey -Node $given)) {
        if ($name -cnotin $Node) {
            throw [System.IO.InvalidDataException]::new(
                "REFUSED: the proxy settings in $Source name $name, which is no node of " +
                'the cluster.')
        }
        $table = Get-TomlValue -Node $given -Name $name

        foreach ($key in @(Get-TomlKey -Node $table)) {
            if ($key.ToLowerInvariant() -notin $script:XmipDeployProxyVariable) {
                throw [System.IO.InvalidDataException]::new(
                    "REFUSED: $name's proxy settings in $Source name $key, where the " +
                    "environment's are $($script:XmipDeployProxyVariable -join ', '), in " +
                    'either case.')
            }
        }

        [Collections.Specialized.OrderedDictionary] $one = [ordered] @{}

        foreach ($variable in $script:XmipDeployProxyVariable) {
            [string] $capital = $variable.ToUpperInvariant()
            [string] $upper = Get-TomlValue -Node $table -Name $capital -Default ''
            [string] $value = Get-TomlValue -Node $table -Name $variable -Default $upper

            if (-not [string]::IsNullOrWhiteSpace($value)) {
                $one[$variable] = $value.Trim()
            }
        }
        $read[$name] = $one
    }
    return $read
}

function ConvertFrom-XmipDeployProxyUrl {
    <#
        .SYNOPSIS
            The proxy a setting's URL names, its kind, host and port, as the
            node reads it: http:// or no scheme an HTTP CONNECT proxy, port
            80 where it names none; socks5:// or socks5h:// a SOCKS5 proxy,
            port 1080 where it names none (xmip-core-library-proxy, proxy.rs).

        .DESCRIPTION
            Refused in words that never repeat the text, which may hold a
            password: a login in it, which an environment's proxy does not
            ask, any other scheme, and text that is no proxy's URL.

        .PARAMETER Text
            The setting's value.

        .PARAMETER Where
            Whose setting it is, for the refusal.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [string] $Text,

        [Parameter(Mandatory)]
        [string] $Where
    )

    if ($Text.Contains('@')) {
        throw [System.IO.InvalidDataException]::new(
            "REFUSED: $Where names a proxy with a login, which an environment's proxy does " +
            'not ask: write its host and port alone.')
    }

    [string] $pattern = '^(?:(?<scheme>[A-Za-z][A-Za-z0-9+.-]*)://)?' +
    '(?<host>\[[^\]]+\]|[^:/\[\]]+)(?::(?<port>\d{1,5}))?/?$'
    [Text.RegularExpressions.Match] $match = [regex]::Match($Text.Trim(), $pattern)

    if (-not $match.Success) {
        throw [System.IO.InvalidDataException]::new(
            "REFUSED: $Where is no proxy's URL: [scheme://]host[:port].")
    }

    [Text.RegularExpressions.Group] $given = $match.Groups['scheme']
    [string] $scheme = $given.Success ? $given.Value.ToLowerInvariant() : 'http'
    [hashtable] $kinds = @{ http = 'http'; socks5 = 'socks5'; socks5h = 'socks5' }

    if (-not $kinds.ContainsKey($scheme)) {
        throw [System.IO.InvalidDataException]::new(
            "REFUSED: $Where names the way '$scheme', where an environment's proxies are " +
            'http:// (Squid) and socks5:// (Dante).')
    }

    [string] $kind = $kinds[$scheme]
    [int] $standard = ($kind -eq 'http') ? 80 : 1080
    [Text.RegularExpressions.Group] $named = $match.Groups['port']
    [int] $port = $named.Success ? [int] $named.Value : $standard

    return @{ kind = $kind; host = $match.Groups['host'].Value; port = $port }
}

function Get-XmipDeployProxyUrl {
    <#
        .SYNOPSIS
            Every proxy the nodes' settings name, one for each setting that
            names one: its node, its setting, and the proxy's kind, host and
            port.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [Collections.Specialized.OrderedDictionary] $Nodes,

        [Parameter(Mandatory)]
        [string] $Source
    )

    foreach ($node in @($Nodes.Keys)) {
        foreach ($variable in @($Nodes[$node].Keys | Where-Object { $_ -ne 'no_proxy' })) {
            [hashtable] $named = @{
                Text  = $Nodes[$node][$variable]
                Where = "$node's $variable in $Source"
            }
            [hashtable] $url = ConvertFrom-XmipDeployProxyUrl @named
            $url['node'] = $node
            $url['variable'] = $variable
            $url
        }
    }
}

function Get-XmipDeployProxyKind {
    <#
        .SYNOPSIS
            What one proxy [environment.far_ends] proxies lists is, as the
            stand-in describes it: a forward proxy's kind and port, those of
            the URLs naming it, and the far ends it refuses; a reverse
            proxy's nodes and how it tells them whom a connection is for.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [AllowNull()]
        $Settings,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Node,

        [Parameter(Mandatory)]
        [Collections.Specialized.OrderedDictionary] $Nodes,

        [Parameter(Mandatory)]
        [string] $Source
    )

    [object[]] $described = @(
        foreach ($side in 'forward', 'reverse') {
            foreach ($entry in @(Get-TomlValue -Node $Settings -Name $side -Default @())) {
                if ((Get-TomlValue -Node $entry -Name 'name' -Default '') -ceq $Name) {
                    @{ side = $side; entry = $entry }
                }
            }
        }
    )

    if ($described.Count -ne 1) {
        [string] $none = 'in no [[forward]] or [[reverse]]'
        [string] $twice = 'more than once, where a proxy is one machine of one kind'
        [string] $why = ($described.Count -eq 0) ? $none : $twice
        throw [System.IO.InvalidDataException]::new(
            "REFUSED: [environment.far_ends] proxies names $Name, which $Source describes $why.")
    }

    if ($described[0].side -eq 'reverse') {
        [hashtable] $reverse = @{
            Name = $Name; Entry = $described[0].entry; Node = $Node; Source = $Source
        }
        return Get-XmipDeployReverseProxy @reverse
    }

    [hashtable[]] $urls = @(Get-XmipDeployProxyUrl -Nodes $Nodes -Source $Source |
            Where-Object { $_.host -eq $Name })
    [string[]] $ways = @($urls | ForEach-Object { "$($_.kind)://$($_.host):$($_.port)" } |
            Sort-Object -Unique)

    if ($ways.Count -ne 1) {
        [string] $none = 'no node''s settings name it'
        [string] $twice = "the settings name it as $($ways -join ' and '), where it runs one proxy"
        [string] $why = ($ways.Count -eq 0) ? $none : $twice
        throw [System.IO.InvalidDataException]::new(
            "REFUSED: the forward proxy $Name in $Source is not known: $why.")
    }

    [string[]] $refuses = @(Get-TomlValue -Node $described[0].entry -Name 'refuses' -Default @())
    return @{ kind = $urls[0].kind; port = $urls[0].port; refuses = $refuses }
}

function Get-XmipDeployReverseProxy {
    <#
        .SYNOPSIS
            A reverse proxy's [[reverse]] entry: the nodes it stands in front
            of, each a node of the cluster, and how it tells them whom a
            connection is for.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        $Entry,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Node,

        [Parameter(Mandatory)]
        [string] $Source
    )

    [string[]] $front = @(Get-TomlValue -Node $Entry -Name 'in_front_of' -Default @())

    if ($front.Count -eq 0) {
        throw [System.IO.InvalidDataException]::new(
            "REFUSED: the reverse proxy $Name in $Source stands in front of no node.")
    }

    foreach ($fronted in $front) {
        if ($fronted -cnotin $Node) {
            throw [System.IO.InvalidDataException]::new(
                "REFUSED: the reverse proxy $Name in $Source stands in front of $fronted, " +
                'which is no node of the cluster.')
        }
    }

    [string] $said = Get-TomlValue -Node $Entry -Name 'tells' -Default ''
    [string] $tells = $said.ToLowerInvariant()

    if ($tells -notin $script:XmipDeployProxyTell) {
        throw [System.IO.InvalidDataException]::new(
            "REFUSED: the reverse proxy $Name in $Source tells '$tells', where a proxy tells " +
            "by $($script:XmipDeployProxyTell -join ', ').")
    }

    return @{ kind = 'reverse'; in_front_of = $front; tells = $tells }
}

function Assert-XmipDeployProxyListed {
    <#
        .SYNOPSIS
            Refuses a node's setting that names a proxy [environment.far_ends]
            proxies does not list: each proxy the settings name runs on a
            machine of the environment, or the node reaches nothing through it.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [Collections.Specialized.OrderedDictionary] $Nodes,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Listed,

        [Parameter(Mandatory)]
        [string] $Source
    )

    foreach ($url in @(Get-XmipDeployProxyUrl -Nodes $Nodes -Source $Source)) {
        if ($url.host -notin $Listed) {
            throw [System.IO.InvalidDataException]::new(
                "REFUSED: $($url.node)'s $($url.variable) in $Source names the proxy " +
                "$($url.host), which [environment.far_ends] proxies does not list: each proxy " +
                'the settings name runs on a machine of the environment.')
        }
    }
}
