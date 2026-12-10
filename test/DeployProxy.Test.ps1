#requires -PSEdition Core
#requires -Version 7.7.0

<#
    The proxies of an environment the templates make, each a far end on a
    machine of its own, and each node's proxy settings as the infrastructure
    sets them (ADR-0079; the owner, 2026-12-09: "Xmip may reach, but
    firewall and proxy settings make the rules for reach of Xmip."), without
    a hypervisor and without building anything: the Reference Environment's
    cluster file naming its proxies and the stand-in beside it, read by the
    module's TOML reader, its cluster's name its [service] short_name.

    - The stand-in is read: each forward proxy's kind and port from the URLs
      naming it, a reverse proxy's nodes and how it tells them, each node's
      settings by their lower-case names. Refused in words: a proxy listed it
      does not describe or describes twice, one named two ways or by no
      node, a setting naming a proxy not listed, a node or a setting it does
      not know, a URL with a login, which the refusal never repeats, a way no
      proxy here is, and a reverse proxy in front of no node of the cluster
      or telling in a way it does not know.
    - Each proxy is a machine of its own, after the receivers and before the
      nodes, its address the next; AlmaLinux, online, and described as a
      forward or a reverse proxy far end. One named twice, as a node or as
      another far end, and one on Windows, are refused.
    - What each runs, written from the stand-in: Squid's squid.conf, Dante's
      sockd.conf, HAProxy's haproxy.cfg; each node's settings per family, a
      systemd drop-in and WinHTTP's server and bypass list.
    - msdsc's steps, Ansible's inventory and plays, and deployed.toml carry
      them; DSC evaluates the proxy's documents and the node's setting.
    - The resources' own steps, every program a stand-in: WinHTTP's setting
      read from its registry value, set and reset by netsh; the drop-in
      written and removed; a proxy's packages, configuration, booleans,
      opening and service, set and found as asked.

    Style: doc/governance/powershell-style.md
#>

BeforeAll {
    . (Join-Path $PSScriptRoot 'Initialize-XmipTest.ps1')

    [string] $script:Template = Join-Path $script:Root 'deploy/dsc/msdsc/environment'
    foreach ($part in 'Program.ps1', 'NodeFile.ps1', 'NodeOpening.ps1', 'NodeFirewalld.ps1',
        'NodeService.ps1', 'NodeProxy.ps1', 'NodeProxySetting.ps1') {
        . (Join-Path $script:Template $part)
    }
    [string] $script:Standin = 'reference-environment-proxy.toml'
    [string] $script:Configuration = & (Get-Module -Name Xmip) {
        (Get-XmipSystemTestLayout).Configuration }
    # The cluster's name as its file declares it, read with no build: the
    # Reference Environment declares no cluster_name, so its short_name.
    [string] $script:Cluster = & (Get-Module -Name Xmip) {
        param($Path)
        Get-TomlValue -Node (Read-XmipToml -Path $Path)['service'] -Name 'short_name'
    } $script:Configuration
    [bool] $script:HasDsc = $null -ne (Get-Command -Name dsc -ErrorAction SilentlyContinue)
    [char] $script:Dot = [char] 0x00B7

    # The nodes are configuration (ADR-0056, amendment 2026-10-03): each found
    # in the test cluster by what it declares and its place among those
    # declaring the same, never written. The Reference Environment's stand-in
    # sends the third node that sends alone and the one serving all three
    # through PRX1 and the second that sends alone through PRX2, and puts
    # RPX1 in front of the first that receives alone.
    $script:TestCluster = Get-XmipTestCluster
    function Get-ProxyNode {
        param([string] $Role)

        return @($script:TestCluster.Nodes | Where-Object {
                [string[]] $words = @($script:TestCluster.Role[$_] -split '[,+]' |
                        ForEach-Object { $_.Trim() })
                    ($words -join ', ') -eq $Role
                })
        }
        [string[]] $script:Receiving = Get-ProxyNode -Role 'receiving'
        [string[]] $script:Sending = Get-ProxyNode -Role 'sending'
        [string] $script:Serving = @(Get-ProxyNode -Role 'receiving, work-processing, sending')[0]
        [string] $script:Storage = @(Get-ProxyNode -Role 'storage')[0]
        [string] $script:Operator = @(Get-ProxyNode -Role 'operational, monitoring')[0]

        # A name no node of the cluster has, as configure's fixture makes it.
        [string] $script:Absent = "$($script:TestCluster.Nodes[0])-absent"

        # -Text with the nodes a case names before the test cluster is read,
        # {receiver}, {sender}, {second sender} and {absent}, named.
        function Resolve-ProxyNode {
            param([string] $Text)

            [string] $named = $Text.Replace('{receiver}', $script:Receiving[0])
            $named = $named.Replace('{second sender}', $script:Sending[1])
            $named = $named.Replace('{sender}', $script:Sending[0])
            return $named.Replace('{absent}', $script:Absent)
        }

        # The Reference Environment naming PRX1, PRX2 and RPX1 its proxies and
        # the stand-in beside it, or -Settings in its place, on an example
        # network; -Change changes the file read first.
        function New-ProxyEnvironment {
            param(
                [string] $Settings = '',
                [scriptblock] $Change = {},
                [string] $Technology = 'msdsc'
            )

            [string] $folder = Join-Path $TestDrive ([guid]::NewGuid().ToString('n'))
            [hashtable] $made = New-XmipTestEnvironment -Folder $folder -Technology $Technology
            $made.Facts.Network = '192.0.2.0/24'
            $made.Content['environment']['proxy'] = $script:Standin
            $made.Content['environment']['far_ends']['proxies'] = @('PRX1', 'PRX2', 'RPX1')
            & $Change $made.Content
            [scriptblock] $write = { param($Path, $Value) Write-XmipToml -Path $Path -Value $Value }
            & (Get-Module -Name Xmip) $write $made.File $made.Content
            [string] $beside = Join-Path $folder $script:Standin
            if ($Settings) {
                Set-Content -LiteralPath $beside -Value $Settings
            }
            else {
                Copy-Item -LiteralPath (Join-Path (Split-Path -Path $script:Configuration -Parent) (
                        $script:Standin)) -Destination $beside -Force
            }
            return $made
        }

        # What Deploy-XmipEnvironment reads of an environment, its run folder the test's.
        function Read-ProxyEnvironment {
            param([hashtable] $Environment)

            & (Get-Module -Name Xmip) {
                param($Made, $Estate, $Run, $Name)
                [hashtable] $reading = @{ Cluster = $Made.Content; Name = $Name; File = $Made.File
                    Technology = $Made.Technology; Hypervisor = $Made.Hypervisor
                    Facts = $Made.Facts; Estate = $Estate; Run = $Run
                }
                Get-XmipDeployEnvironment @reading
            } $Environment $script:Root ([string] $TestDrive) $script:Cluster
        }

        # Read-XmipDeployProxy of a cluster of three nodes, the first that
        # receives alone and the first two that send alone, which -Settings and
        # -Proxies name as {receiver}, {sender} and {second sender}; naming
        # -Proxies and proxy.toml, which holds -Settings; none where -Settings is
        # empty, -Named naming no file where it is not given.
        function Read-Proxy {
            param(
                [string] $Settings = '',
                [string[]] $Proxies = @('PRX1'),
                [string] $Named = 'proxy.toml'
            )

            [string] $folder = Join-Path $TestDrive ([guid]::NewGuid().ToString('n'))
            New-Item -ItemType Directory -Path $folder | Out-Null
            if ($Settings) {
                Set-Content -LiteralPath (Join-Path $folder 'proxy.toml') -Value (
                    Resolve-ProxyNode -Text $Settings)
            }
            [hashtable] $environment = @{ far_ends = @{
                    proxies = @($Proxies | ForEach-Object { Resolve-ProxyNode -Text $_ })
                }
            }
            if ($Named) {
                $environment['proxy'] = $Named
            }
            [Collections.Specialized.OrderedDictionary] $nodes = [ordered] @{}
            foreach ($node in $script:Receiving[0], $script:Sending[0], $script:Sending[1]) {
                $nodes[$node] = @{}
            }
            [hashtable] $cluster = @{ nodes = $nodes
                environment                 = $environment
            }
            & (Get-Module -Name Xmip) {
                param($Cluster, $File)
                Read-XmipDeployProxy -Cluster $Cluster -File $File
            } $cluster (Join-Path $folder 'cluster.xmip')
        }

        # The lines of a text, for a test that asks their order.
        function Get-Line {
            param([string] $Text)

            return @($Text -split "`n")
        }

        # WinHTTP's machine setting as its registry value holds it: a version, a
        # counter and -Flags, then -Server and -Bypass, each after its length.
        function New-WinHttpBlob {
            param([int] $Flags, [string] $Server = '', [string] $Bypass = '')

            [byte[]] $blob = [BitConverter]::GetBytes(24) + [BitConverter]::GetBytes(7) +
            [BitConverter]::GetBytes($Flags)
            foreach ($text in $Server, $Bypass) {
                $blob += [BitConverter]::GetBytes($text.Length)
                $blob += [Text.Encoding]::ASCII.GetBytes($text)
            }
            return , $blob
        }

        # DSC's answer for document -Name of the folder, every instance an Echo,
        # given -Value's parameters it declares: each Echo's output by name.
        function Invoke-EchoDocument {
            param([string] $Name, [hashtable] $Value)

            Write-XmipTestEchoDocument -Path (Join-Path $script:Template $Name) -Folder $TestDrive
            [string] $document = Join-Path $TestDrive $Name
            [hashtable] $given = @{}
            foreach ($key in @((Read-XmipTestYaml -Path $document).parameters.Keys)) {
                if ($Value.ContainsKey($key)) {
                    $given[$key] = $Value[$key]
                }
            }
            [string] $file = Join-Path $TestDrive "$Name.parameters.yaml"
            Write-XmipTestYaml -Path $file -Value @{ parameters = $given }
            [string] $json = dsc config --parameters-file $file get --file $document
            if ($LASTEXITCODE -ne 0) {
                throw "dsc could not evaluate $Name."
            }
            [hashtable] $answer = @{}
            foreach ($echo in ($json | ConvertFrom-Json -AsHashtable).results) {
                $answer[$echo.name] = $echo.result.actualState.output
            }
            return $answer
        }

        $script:Made = New-ProxyEnvironment
        $script:Read = Read-ProxyEnvironment -Environment $script:Made
        $script:Address = @{}
        foreach ($machine in $script:Read.Listed) {
            $script:Address[$machine.name] = $machine.address
        }
    }

    Describe 'The proxy settings beside the cluster file' {
        It 'reads each proxy from the URLs naming it, and each node''s settings' {
            $proxy = & (Get-Module -Name Xmip) {
                param($Made)
                Read-XmipDeployProxy -Cluster $Made.Content -File $Made.File
            } $script:Made

            @($proxy.Proxies.Keys) | Should -Be @('PRX1', 'PRX2', 'RPX1')
            "$($proxy.Proxies.PRX1.kind) $($proxy.Proxies.PRX1.port)" | Should -Be 'http 3128'
            "$($proxy.Proxies.PRX2.kind) $($proxy.Proxies.PRX2.port)" | Should -Be 'socks5 1080'
            $proxy.Proxies.RPX1.kind | Should -Be 'reverse'
            $proxy.Proxies.RPX1.in_front_of | Should -Be @($script:Receiving[0])
            $proxy.Proxies.RPX1.tells | Should -Be 'proxy-protocol'
            [string[]] $nodes = @($script:Sending[2], $script:Serving, $script:Sending[1])
            @($proxy.Nodes.Keys) | Should -Be $nodes
            @($proxy.Nodes[$script:Serving].Keys) | Should -Be @('https_proxy', 'no_proxy')
            $proxy.Nodes[$script:Sending[1]].all_proxy | Should -Be 'socks5://PRX2:1080'
        }

        It 'reads an upper-case setting where no lower-case one is written' {
            [string] $settings = ("[nodes.{sender}]`nHTTPS_PROXY = `"PRX1:8080`"`n" +
                "[[forward]]`nname = `"PRX1`"")
            $proxy = Read-Proxy -Settings $settings

            $proxy.Nodes[$script:Sending[0]].https_proxy | Should -Be 'PRX1:8080'
            "$($proxy.Proxies.PRX1.kind) $($proxy.Proxies.PRX1.port)" | Should -Be 'http 8080'
        }

        It 'is none where the cluster file names neither the settings nor a proxy' {
            Read-Proxy -Proxies @() -Named '' | Should -BeNullOrEmpty
        }

        It 'refuses proxies listed with no settings named, and settings not there' {
            { Read-Proxy -Named '' } | Should -Throw '*names no file of the proxy settings*'
            { Read-Proxy } | Should -Throw '*names proxy.toml, which is not there beside*'
        }

        It 'refuses <Case>' -ForEach @(
            @{ Case = 'a proxy listed it does not describe'; Proxies = @('PRX1', 'PRX2')
                Settings = ("[nodes.{sender}]`nhttps_proxy = `"http://PRX1:3128`"`n" +
                    "[[forward]]`nname = `"PRX1`"")
                Refusal  = '*names PRX2, which proxy.toml describes in no*'
            }
            @{ Case = 'a proxy described twice'; Proxies = @('PRX1')
                Settings = "[[forward]]`nname = `"PRX1`"`n[[reverse]]`nname = `"PRX1`""
                Refusal  = '*describes more than once*'
            }
            @{ Case = 'a forward proxy no node''s setting names'; Proxies = @('PRX1')
                Settings = "[[forward]]`nname = `"PRX1`""
                Refusal  = '*PRX1 in proxy.toml is not known: no node''s settings name it*'
            }
            @{ Case = 'a forward proxy named two ways'; Proxies = @('PRX1')
                Settings = ("[nodes.{sender}]`nhttps_proxy = `"http://PRX1:3128`"`n" +
                    "[nodes.{second sender}]`nall_proxy = `"socks5://PRX1`"`n" +
                    "[[forward]]`nname = `"PRX1`"")
                Refusal  = '*as http://PRX1:3128 and socks5://PRX1:1080*'
            }
            @{ Case = 'a setting naming a proxy not listed'; Proxies = @('PRX1')
                Settings = ("[nodes.{sender}]`nhttps_proxy = `"http://PRX1:3128`"`n" +
                    "http_proxy = `"http://PRY9:3128`"`n[[forward]]`nname = `"PRX1`"")
                Refusal  = '*names the proxy PRY9, which*does not list*'
            }
            @{ Case = 'a node of no cluster'; Proxies = @('PRX1')
                Settings = "[nodes.{absent}]`nhttps_proxy = `"http://PRX1:3128`""
                Refusal  = '*name {absent}, which is no node of the cluster*'
            }
            @{ Case = 'a setting the environment has no name for'; Proxies = @('PRX1')
                Settings = "[nodes.{sender}]`nftp_proxy = `"http://PRX1:3128`""
                Refusal  = '*name ftp_proxy, where the environment''s are*'
            }
            @{ Case = 'a way no proxy here is'; Proxies = @('PRX1')
                Settings = ("[nodes.{sender}]`nhttps_proxy = `"https://PRX1:3128`"`n" +
                    "[[forward]]`nname = `"PRX1`"")
                Refusal  = '*names the way ''https''*'
            }
            @{ Case = 'text that is no URL'; Proxies = @('PRX1')
                Settings = ("[nodes.{sender}]`nhttps_proxy = `"http://PRX1:port`"`n" +
                    "[[forward]]`nname = `"PRX1`"")
                Refusal  = '*is no proxy''s URL*'
            }
            @{ Case = 'a reverse proxy in front of no node'; Proxies = @('RPX1')
                Settings = "[[reverse]]`nname = `"RPX1`"`nin_front_of = []`ntells = `"forwarded`""
                Refusal  = '*RPX1 in proxy.toml stands in front of no node*'
            }
            @{ Case = 'a reverse proxy in front of a node of no cluster'; Proxies = @('RPX1')
                Settings = ("[[reverse]]`nname = `"RPX1`"`n" +
                    "in_front_of = [`"{absent}`"]`ntells = `"forwarded`"")
                Refusal  = '*RPX1 in proxy.toml stands in front of {absent}, which is no node*'
            }
            @{ Case = 'a reverse proxy telling in a way it does not know'; Proxies = @('RPX1')
                Settings = ("[[reverse]]`nname = `"RPX1`"`n" +
                    "in_front_of = [`"{receiver}`"]`ntells = `"smoke`"")
                Refusal  = '*tells ''smoke'', where a proxy tells by proxy-protocol*'
            }
        ) {
            { Read-Proxy -Settings $Settings -Proxies $Proxies } |
                Should -Throw "REFUSED: $(Resolve-ProxyNode -Text $Refusal)"
    }

    It 'refuses a URL with a login, never repeating it' {
        [string] $settings = ("[nodes.{sender}]`n" +
            "https_proxy = `"http://someone:pass-phrase@PRX1:3128`"`n[[forward]]`nname = `"PRX1`"")
        [string] $said = ''
        try {
            Read-Proxy -Settings $settings
        }
        catch {
            $said = $_.Exception.Message
        }

        $said | Should -BeLike 'REFUSED: *names a proxy with a login*'
        $said | Should -Not -Match 'pass-phrase|someone'
    }
}

Describe 'The proxies'' machines' {
    It 'lists each after the receivers and before the nodes, each address the next' {
        $environment = $script:Made.Content['environment']
        [string[]] $nodes = @($script:Made.Content['nodes'].Keys)
        [string[]] $far = @($environment['far_ends']['senders']) +
        @($environment['far_ends']['receivers'])
        [string[]] $proxies = @('PRX1', 'PRX2', 'RPX1')
        [string[]] $own = @($environment['machines'].Keys | Where-Object {
                $_ -notin $nodes -and $_ -notin $far -and $_ -notin $proxies })

        @($script:Read.Listed | ForEach-Object { $_.name }) |
            Should -Be @($own + $far + $proxies + $nodes)
        [int] $index = 2
        foreach ($machine in $script:Read.Listed) {
            $machine.address | Should -Be "192.0.2.$index"
            $index++
        }
    }

    It 'makes each an AlmaLinux machine with the way out and its name, described by what it is' {
        [hashtable[]] $proxies = @($script:Read.Listed | Where-Object { $_.kind -eq 'proxy' })

        @($proxies | ForEach-Object { $_.description }) | Should -Be @(
            "Forward proxy far end PRX1 $script:Dot AlmaLinux 10"
            "Forward proxy far end PRX2 $script:Dot AlmaLinux 10"
            "Reverse proxy far end RPX1 $script:Dot AlmaLinux 10")
        foreach ($proxy in $proxies) {
            $proxy.family | Should -Be 'Linux'
            $proxy.online | Should -BeTrue
            [hashtable] $machine = @($script:Read.Machines | Where-Object {
                    $_['name'] -eq "XMIP-$($proxy.name)" })[0]
            $machine['network']['gateway'] | Should -Be $script:Read.Gateway.machine.address
            # The name the nodes' settings give it, at its machine's address.
            @($script:Read.Names | Where-Object { $_.name -eq $proxy.name } |
                    ForEach-Object { $_.addresses }) | Should -Be @($proxy.address)
        }
        # The far ends a proxy stands before reach nothing past the network.
        @($script:Read.Listed | Where-Object { $_.kind -eq 'far end' -and $_.online }) |
            Should -BeNullOrEmpty
    }

    It 'refuses <Case>' -ForEach @(
        @{ Case = 'a proxy named twice'; Proxies = @('PRX1', 'PRX1'); Refusal = '*PRX1 twice*' }
        @{ Case = 'a proxy named as a node'; Proxies = @('{sender}')
            Refusal = '*{sender} twice, or as a node*'
        }
        @{ Case = 'a proxy named as a sender'; Proxies = @('EXTTX1'); Refusal = '*EXTTX1 twice*' }
    ) {
        $content = & (Get-Module -Name Xmip) { param($Path) Read-XmipToml -Path $Path } (
            $script:Made.File)
        $content['environment']['far_ends']['proxies'] = @($Proxies | ForEach-Object {
                Resolve-ProxyNode -Text $_ })
        [scriptblock] $resolve = { param($Content) Resolve-XmipDeployMachine -Cluster $Content }
        { & (Get-Module -Name Xmip) $resolve $content } |
            Should -Throw "REFUSED: $(Resolve-ProxyNode -Text $Refusal)"
    }

    It 'refuses a proxy on Windows, saying why' {
        [hashtable] $made = New-ProxyEnvironment -Change {
            param($Content)
            $Content['environment']['machines']['PRX2'] = [ordered] @{ os = 'WindowsServer2025' }
        }

        { Read-ProxyEnvironment -Environment $made } | Should -Throw (
            '*the proxy PRX2 runs WindowsServer2025, where a proxy''s machine is AlmaLinux*')
    }
}

Describe 'What each proxy runs' {
    It 'runs Squid for an HTTP proxy: CONNECT alone, to the far ends'' ports, nothing cached' {
        $software = @($script:Read.Proxies | Where-Object { $_.name -eq 'PRX1' })[0].software
        [string[]] $lines = Get-Line -Text $software.configuration

        "$($software.packages) $($software.service) $($software.path)" |
            Should -Be 'squid squid /etc/squid/squid.conf'
        $software.repository | Should -BeNullOrEmpty
        $software.ports | Should -Be @('3128/tcp')
        $software.booleans | Should -Be @('squid_connect_any')
        $lines[0] | Should -BeLike '#*'
        foreach ($line in 'http_port 3128', 'append_domain .xmip.test',
            'acl xmip_network src 192.0.2.0/24', 'acl xmip_ports port 22 80 443 7422',
            'acl xmip_connect method CONNECT', 'cache deny all') {
            $lines | Should -Contain $line
        }
        ($lines -join "`n") | Should -Not -Match 'xmip_refused'
        [Array]::IndexOf($lines, 'http_access deny !xmip_connect') |
            Should -BeLessThan ([Array]::IndexOf($lines, 'http_access allow xmip_network'))
        [Array]::IndexOf($lines, 'http_access allow xmip_network') |
            Should -BeLessThan ([Array]::IndexOf($lines, 'http_access deny all'))
    }

    It 'denies the far ends a forward proxy refuses, by name and by address, before it allows' {
        [string] $settings = ("[nodes.$($script:Sending[2])]`n" +
            "https_proxy = `"http://PRX1:3128`"`n" +
            "[nodes.$($script:Sending[1])]`nall_proxy = `"socks5://PRX2:1080`"`n" +
            "[[forward]]`nname = `"PRX1`"`nrefuses = [`"EXTRX3`"]`n" +
            "[[forward]]`nname = `"PRX2`"`nrefuses = [`"EXTRX3`"]`n" +
            "[[reverse]]`nname = `"RPX1`"`nin_front_of = [`"$($script:Receiving[0])`"]`n" +
            "tells = `"proxy-protocol`"")
        $read = Read-ProxyEnvironment -Environment (New-ProxyEnvironment -Settings $settings)
        [string] $far = @($read.Listed | Where-Object { $_.name -eq 'EXTRX3' })[0].address
        [string[]] $squid = Get-Line -Text @($read.Proxies | Where-Object {
                $_.name -eq 'PRX1' })[0].software.configuration
        [string] $sockd = @($read.Proxies | Where-Object {
                $_.name -eq 'PRX2' })[0].software.configuration

        $squid | Should -Contain 'acl xmip_refused_name dstdomain extrx3 extrx3.xmip.test'
        $squid | Should -Contain "acl xmip_refused_address dst $far"
        foreach ($denied in 'http_access deny xmip_refused_name',
            'http_access deny xmip_refused_address') {
            [Array]::IndexOf($squid, $denied) | Should -BeGreaterThan -1
            [Array]::IndexOf($squid, $denied) |
                Should -BeLessThan ([Array]::IndexOf($squid, 'http_access allow xmip_network'))
        }
        $sockd | Should -BeLike "*socks block {`n    from: 0.0.0.0/0 to: $far/32`n}*"
        $sockd | Should -BeLike "*socks block {`n    from: 0.0.0.0/0 to: extrx3.xmip.test`n}*"
        $sockd.IndexOf('socks block') | Should -BeLessThan $sockd.IndexOf('socks pass')
    }

    It 'runs Dante from EPEL for a SOCKS5 proxy, out from its address, CONNECT alone' {
        $software = @($script:Read.Proxies | Where-Object { $_.name -eq 'PRX2' })[0].software
        [string] $text = $software.configuration

        "$($software.packages) $($software.repository) $($software.service) $($software.path)" |
            Should -Be 'dante-server epel-release sockd /etc/sockd.conf'
        $software.ports | Should -Be @('1080/tcp')
        @($software.booleans) | Should -BeNullOrEmpty
        $text | Should -BeLike '#*'
        $text | Should -BeLike '*internal: 0.0.0.0 port = 1080*'
        $text | Should -BeLike "*external: $($script:Address['PRX2'])*"
        $text | Should -BeLike "*client pass {`n    from: 192.0.2.0/24 to: 0.0.0.0/0`n}*"
        foreach ($port in 22, 80, 443, 7422) {
            $text | Should -BeLike ("*socks pass {`n    from: 192.0.2.0/24 to: 0.0.0.0/0 port = " +
                "$port`n    command: connect`n}*")
        }
        $text | Should -Not -BeLike '*socks block*'
    }

    It 'runs HAProxy for a reverse proxy, each Receive Location''s port to the same port' {
        $software = @($script:Read.Proxies | Where-Object { $_.name -eq 'RPX1' })[0].software
        [string[]] $lines = Get-Line -Text $software.configuration

        "$($software.packages) $($software.service) $($software.path)" |
            Should -Be 'haproxy haproxy /etc/haproxy/haproxy.cfg'
        $software.ports | Should -Be @('7480-7579/tcp')
        $software.booleans | Should -Be @('haproxy_connect_any')
        [string] $first = $script:Receiving[0]
        foreach ($line in '    mode tcp', '    bind :7480-7579', '    option redispatch 1',
            '    retries 0', "    server $first $($script:Address[$first]) send-proxy-v2") {
            $lines | Should -Contain $line
        }
    }

    It 'writes HTTP and the header a reverse proxy tells by, across every node it fronts' {
        [string] $first = $script:Receiving[0]
        [string] $second = $script:Receiving[1]
        [string] $settings = (Get-Content -LiteralPath (Join-Path (Split-Path -Path (
                        $script:Configuration) -Parent) $script:Standin) -Raw).Replace(
            "in_front_of = [`"$first`"]", "in_front_of = [`"$first`", `"$second`"]").Replace(
            'tells = "proxy-protocol"', 'tells = "forwarded"')
        $read = Read-ProxyEnvironment -Environment (New-ProxyEnvironment -Settings $settings)
        [string[]] $lines = Get-Line -Text @($read.Proxies | Where-Object {
                $_.name -eq 'RPX1' })[0].software.configuration
        [hashtable] $at = @{}
        foreach ($machine in $read.Listed) {
            $at[$machine.name] = $machine.address
        }

        foreach ($line in '    mode http', '    option forwarded', '    retries 1',
            "    server $first $($at[$first])", "    server $second $($at[$second])") {
            $lines | Should -Contain $line
        }
        ($lines -join "`n") | Should -Not -Match 'send-proxy'
    }
}

Describe 'Each node''s proxy settings' {
    It 'gives each node its settings as a drop-in and as WinHTTP''s, none to one given none' {
        [hashtable] $setting = $script:Read.ProxySetting
        [string] $second = $script:Sending[1]
        [string] $third = $script:Sending[2]
        [string] $head = "# $second's proxy settings, as Deploy-XmipEnvironment gives them from " +
        "$script:Standin`n# (ADR-0079): the node reads them as it starts.`n[Service]`n"

        $setting[$second].dropIn | Should -Be ($head +
            "Environment=`"all_proxy=socks5://PRX2:1080`"`n" +
            "Environment=`"ALL_PROXY=socks5://PRX2:1080`"`n")
        $setting[$second].server | Should -Be 'socks=PRX2:1080'
        $setting[$third].server | Should -Be 'https=PRX1:3128'
        $setting[$third].bypass | Should -BeNullOrEmpty
        $setting[$script:Serving].dropIn | Should -BeLike (
            "*`nEnvironment=`"https_proxy=http://PRX1:3128`"`n" +
            "Environment=`"HTTPS_PROXY=http://PRX1:3128`"`nEnvironment=`"no_proxy=EXTRX3`"`n" +
            "Environment=`"NO_PROXY=EXTRX3`"`n")
        $setting[$script:Serving].bypass | Should -Be 'EXTRX3'
        foreach ($node in $script:Receiving[0], $script:Storage, $script:Operator) {
            "[$($setting[$node].dropIn)][$($setting[$node].server)][$($setting[$node].bypass)]" |
                Should -Be '[][][]'
        }
        @($setting.Keys | Sort-Object) | Should -Be @($script:Read.Nodes | ForEach-Object {
                $_.node } | Sort-Object)
    }

    It 'escapes what systemd reads, and gives WinHTTP each setting as it says it' {
        [hashtable] $given = & (Get-Module -Name Xmip) {
            param($Node)
            [Collections.Specialized.OrderedDictionary] $setting = [ordered] @{
                http_proxy = 'http://PRX1:3128'; https_proxy = 'PRX2:8080'
                all_proxy = 'http://PRX3'; no_proxy = '100%"x\y, .example.com;<local>  z'
            }
            Get-XmipDeployProxySetting -Node $Node -Setting $setting -Source 'p.toml'
        } $script:Sending[0]

        $given.dropIn |
            Should -BeLike '*Environment="no_proxy=100%%\"x\\y, .example.com;<local>  z"*'
        $given.server | Should -Be 'PRX3:80;https=PRX2:8080;http=PRX1:3128'
        $given.bypass | Should -Be '100%"x\y;.example.com;<local>;z'
    }
}

Describe 'How the environment carries them' {
    It 'applies each proxy after the far ends and before the nodes, each node given its own' {
        [hashtable[]] $steps = @(& (Get-Module -Name Xmip) {
                param($Read, $Estate, $Run)
                [hashtable] $state = @{ Folder = $Run; Key = 'key'; KnownHosts = 'known_hosts'
                    HostKey = @{}
                }
                Get-XmipDeployStep -Read $Read -State $state -Estate $Estate
            } $script:Read $script:Root ([string] $TestDrive))
        [string[]] $leaf = @($steps | ForEach-Object { Split-Path -Path $_.Document -Leaf })
        [int[]] $proxy = @(for ($index = 0; $index -lt $steps.Count; $index++) {
                if ($leaf[$index] -eq 'proxy.dsc.yaml') { $index }
            })
        [int] $lastFar = [Array]::LastIndexOf($leaf, 'far-end.dsc.yaml')
        [int] $firstNode = @(for ($index = 0; $index -lt $steps.Count; $index++) {
                if ($steps[$index].Value.ContainsKey('node')) { $index }
            })[0]

        @($proxy | ForEach-Object { $steps[$_].Name }) | Should -Be @('PRX1', 'PRX2', 'RPX1')
        $proxy[0] | Should -BeGreaterThan $lastFar
        $proxy[-1] | Should -BeLessThan $firstNode
        foreach ($index in $proxy) {
            [hashtable] $read = @($script:Read.Proxies | Where-Object {
                    $_.name -eq $steps[$index].Name })[0]
            $steps[$index].Value.software.configuration | Should -Be $read.software.configuration
            $steps[$index].Value.machine.address | Should -Be $read.machine.address
        }
        foreach ($step in @($steps | Where-Object { $_.Value.ContainsKey('node') })) {
            $step.Value.proxy.dropIn | Should -Be $script:Read.ProxySetting[$step.Name].dropIn
        }
    }

    It 'writes Ansible''s inventory with each proxy, and each node''s settings' {
        [string] $path = & (Get-Module -Name Xmip) {
            param($Read, $Estate, $Run)
            [hashtable] $state = @{ Folder = $Run; Key = 'key'; KnownHosts = 'known_hosts'
                HostKey = @{}
            }
            Write-XmipDeployInventory -Read $Read -State $state -Estate $Estate -Run $Run
        } $script:Read $script:Root ([string] $TestDrive)
        $children = (Read-XmipTestYaml -Path $path).all.children

        @($children.xmip_proxies.hosts.Keys | Sort-Object) |
            Should -Be @('XMIP-PRX1', 'XMIP-PRX2', 'XMIP-RPX1')
        $children.xmip_proxies.hosts['XMIP-PRX2'].xmip_proxy_name | Should -Be 'PRX2'
        $children.xmip_proxies.hosts['XMIP-PRX2'].xmip_proxy_software.service | Should -Be 'sockd'
        $children.linux.hosts.Keys | Should -Contain 'XMIP-RPX1'
        $children.xmip_nodes.hosts["XMIP-$($script:Sending[1])"].xmip_proxy_setting.server |
            Should -Be 'socks=PRX2:1080'
        [string] $given = $children.xmip_nodes.vars.xmip_proxy_setting_script
        $given | Should -Exist
        [IO.Path]::GetFullPath($given) |
            Should -Be ([IO.Path]::GetFullPath((Join-Path $script:Template 'NodeProxySetting.ps1')))
    }

    It 'plays the proxies after the names and before the nodes' {
        [string[]] $hosts = @(Read-XmipTestYaml -Path (Join-Path $script:Root (
                    'deploy/dsc/ansible/environment.yml')) | ForEach-Object { $_.hosts })
        [int] $proxies = [Array]::IndexOf($hosts, 'xmip_proxies')

        $proxies | Should -BeGreaterThan ([Array]::IndexOf($hosts, 'xmip_name_server'))
        $proxies | Should -BeLessThan ([Array]::IndexOf($hosts, 'xmip_nodes'))
    }

    It 'sets a node''s settings where the msdsc resource does, by the one WinHTTP script' {
        [string] $tasks = Join-Path $script:Root 'deploy/dsc/ansible/roles/xmip_node/tasks'
        [object[]] $linux = @(Read-XmipTestYaml -Path (Join-Path $tasks 'linux.yml'))
        [object[]] $windows = @(Read-XmipTestYaml -Path (Join-Path $tasks 'windows.yml'))
        $copy = @($linux | Where-Object { $_.Contains('ansible.builtin.copy') -and
                $_['ansible.builtin.copy'].dest -like '*proxy.conf' })[0]['ansible.builtin.copy']
        $winhttp = @($windows | Where-Object { $_.name -like '*WinHTTP*' })[0]
        [string] $body = $winhttp['ansible.windows.win_powershell'].script
        [string] $text = Get-Content -Raw -LiteralPath (
            Join-Path $script:Template 'NodeProxySetting.ps1')

        $copy.dest | Should -Be (Get-NodeProxyDropIn -Node '{{ xmip_node_name }}')
        $body | Should -BeLike "*lookup('ansible.builtin.file', xmip_proxy_setting_script)*"
        $body | Should -BeLike '*Test-NodeWinHttp*Set-NodeWinHttp*'
        # Handed whole to win_powershell: nothing Jinja reads, no #requires.
        $text | Should -Not -Match '\{\{|\{%|\{#|#requires'
    }

    It 'records each proxy''s address in deployed.toml, and reads it back' {
        [hashtable] $given = @{ Read = $script:Read; Folder = [string] $TestDrive
            Cluster = $script:Cluster
        }
        [hashtable] $deployed = InModuleScope Xmip -Parameters $given {
            param($Read, $Folder, $Cluster)
            $script:Folder = $Folder
            Mock Get-XmipDeployRunFolder { $script:Folder }
            Mock Get-XmipDeployStateFolder { $script:Folder }
            Write-XmipDeployedEnvironment -Read $Read -State @{ Folder = $Folder; Operator = '' }
            Read-XmipDeployedEnvironment -Cluster $Cluster
        }

        @($deployed.Proxies.Keys) | Should -Be @('PRX1', 'PRX2', 'RPX1')
        $deployed.Proxies.RPX1 | Should -Be $script:Address['RPX1']
        $deployed.Nodes[$script:Receiving[0]] |
            Should -Be $script:Address[$script:Receiving[0]]
    }
}

Describe 'The proxy''s documents, evaluated by DSC' {
    BeforeEach {
        if (-not $script:HasDsc) {
            Set-ItResult -Skipped -Because 'dsc (Microsoft DSC v3) is not on PATH'
        }
    }

    It 'applies proxy-software.dsc.yaml on the proxy''s machine, with what it runs alone' {
        [hashtable] $proxy = @($script:Read.Proxies | Where-Object { $_.name -eq 'PRX1' })[0]
        [hashtable] $value = @{ common = @{ linuxAccount = 'account'; secretPath = ''
                keyPath = 'key'; knownHosts = 'known_hosts'
            }; tools                   = $script:Read.Tools
            name = 'PRX1'; machine = $proxy.machine; software = $proxy.software
        }
        $machine = (Invoke-EchoDocument -Name 'proxy.dsc.yaml' -Value $value)['Proxy machine']

        $machine.type | Should -Be 'Xmip.Environment/Machine'
        $machine.properties.name | Should -Be 'XMIP-PRX1'
        $machine.properties.document | Should -Be 'proxy-software.dsc.yaml'
        $machine.properties.files.Count | Should -Be 0
        $machine.properties.parameters.name | Should -Be 'PRX1'
        $machine.properties.parameters.software.configuration |
            Should -Be $proxy.software.configuration
    }

    It 'gives Xmip.Node/Proxy each part of what the proxy runs' {
        [hashtable] $software = @($script:Read.Proxies | Where-Object {
                $_.name -eq 'PRX2' })[0].software
        $proxy = (Invoke-EchoDocument -Name 'proxy-software.dsc.yaml' -Value @{
                staging = 'staging'; name = 'PRX2'; software = $software
            })['Proxy']

        $proxy.type | Should -Be 'Xmip.Node/Proxy'
        foreach ($key in 'packages', 'repository', 'service', 'path', 'configuration', 'ports',
            'booleans') {
            "$($proxy.properties[$key])" | Should -Be "$($software[$key])" -Because $key
        }
        $proxy.properties.name | Should -Be 'PRX2'
    }

    It 'gives the node its settings before its package, by its family' {
        [hashtable] $value = @{ staging = 'staging'; family = 'Linux'; node = $script:Sending[1]
            cluster = $script:Cluster; account = 'xmip'; package = 'xmip.rpm'; names = ''
            layout = @{ program = '/opt/xmip/bin/xmip-service'; configuration = '/opt/xmip/config' }
            proxy  = $script:Read.ProxySetting[$script:Sending[1]]
        }
        $setting = (Invoke-EchoDocument -Name 'node.dsc.yaml' -Value $value)['Proxy settings']
        $package = Read-XmipTestYaml -Path (Join-Path $script:Template 'node.dsc.yaml')

        $setting.type | Should -Be 'Xmip.Node/ProxySetting'
        $setting.properties.family | Should -Be 'Linux'
        $setting.properties.dropIn | Should -Be $script:Read.ProxySetting[$script:Sending[1]].dropIn
        $setting.properties.server | Should -Be 'socks=PRX2:1080'
        @($package.resources | Where-Object { $_.name -eq 'Package' })[0].dependsOn |
            Should -Contain "[resourceId('Xmip.Node/ProxySetting', 'Proxy settings')]"
    }
}

Describe 'A node''s proxy settings on its machine, every program a stand-in' {
    It 'reads WinHTTP''s setting as the node does, none where it names no proxy' {
        [byte[]] $proxied = New-WinHttpBlob -Flags 3 -Server 'https=PRX1:3128' -Bypass 'EXTRX3'
        [byte[]] $none = New-WinHttpBlob -Flags 1 -Server 'PRX1:3128'
        [hashtable] $named = ConvertFrom-NodeWinHttpSetting -Blob $proxied
        [hashtable] $direct = ConvertFrom-NodeWinHttpSetting -Blob $none

        "$($named.server)|$($named.bypass)" | Should -Be 'https=PRX1:3128|EXTRX3'
        "$($direct.server)|$($direct.bypass)" | Should -Be '|'
        (ConvertFrom-NodeWinHttpSetting -Blob $null).server | Should -BeNullOrEmpty
    }

    It 'asks a bypass list only of a setting that names a proxy' {
        Mock Get-NodeWinHttp { @{ server = ''; bypass = '' } }
        Test-NodeWinHttp -Server '' -Bypass 'EXTRX3' | Should -BeTrue
        Test-NodeWinHttp -Server 'https=PRX1:3128' -Bypass '' | Should -BeFalse
        Mock Get-NodeWinHttp { @{ server = 'https=PRX1:3128'; bypass = '' } }
        Test-NodeWinHttp -Server 'https=PRX1:3128' -Bypass 'EXTRX3' | Should -BeFalse
        Test-NodeWinHttp -Server 'https=PRX1:3128' -Bypass '' | Should -BeTrue
    }

    It 'sets WinHTTP by netsh, and resets it where no proxy is named' {
        $global:XmipNetsh = [Collections.Generic.List[string]]::new()
        $global:XmipNetshExit = 0
        function global:netsh.exe {
            $global:XmipNetsh.Add($args -join ' ')
            $global:LASTEXITCODE = $global:XmipNetshExit
        }
        try {
            Set-NodeWinHttp -Server 'https=PRX1:3128' -Bypass 'EXTRX3;<local>' -Confirm:$false
            Set-NodeWinHttp -Server 'socks=PRX2:1080' -Bypass '' -Confirm:$false
            Set-NodeWinHttp -Server '' -Bypass 'EXTRX3' -Confirm:$false
            $global:XmipNetshExit = 1
            { Set-NodeWinHttp -Server '' -Bypass '' -Confirm:$false } |
                Should -Throw 'netsh winhttp reset proxy exited 1*'
        }
        finally {
            Remove-Item -Path 'Function:\netsh.exe'
        }

        @($global:XmipNetsh) | Should -Be @(
            'winhttp set proxy proxy-server=https=PRX1:3128 bypass-list=EXTRX3;<local>'
            'winhttp set proxy proxy-server=socks=PRX2:1080'
            'winhttp reset proxy'
            'winhttp reset proxy')
    }

    It 'gives a Windows node WinHTTP''s setting, then its Service step a restart' {
        Mock Get-NodeWinHttp { @{ server = ''; bypass = '' } }
        Mock Set-NodeWinHttp { }
        Mock Request-NodeFileRestart { }
        [hashtable] $instance = @{ node = $script:Sending[2]; family = 'Windows'
            configuration = 'config'; dropIn = "[Service]`n"; server = 'https=PRX1:3128'
            bypass = ''
        }

        (Get-NodeProxySettingState -Instance $instance)._exist | Should -BeFalse
        Set-NodeProxySetting -Instance $instance -Confirm:$false
        Should -Invoke Set-NodeWinHttp -Times 1 -Exactly -ParameterFilter {
            $Server -eq 'https=PRX1:3128' -and $Bypass -eq '' }
        Should -Invoke Request-NodeFileRestart -Times 1 -Exactly
        Mock Get-NodeWinHttp { @{ server = 'https=PRX1:3128'; bypass = '' } }
        (Get-NodeProxySettingState -Instance $instance)._exist | Should -BeTrue
    }

    It 'writes an AlmaLinux node''s drop-in and removes it where it is given none' {
        [string] $path = Join-Path $TestDrive "xmip-$($script:Sending[1]).service.d/proxy.conf"
        $script:DropIn = $path
        Mock Get-NodeProxyDropIn { $script:DropIn }
        Mock Invoke-DscProgram { }
        Mock Request-NodeFileRestart { }
        [string] $sender = $script:Sending[1]
        [hashtable] $given = @{ node = $sender; family = 'Linux'; configuration = 'config'
            dropIn = $script:Read.ProxySetting[$sender].dropIn; server = ''; bypass = ''
        }
        [hashtable] $none = $given.Clone()
        $none.dropIn = ''

        (Get-NodeProxySettingState -Instance $given)._exist | Should -BeFalse
        (Get-NodeProxySettingState -Instance $none)._exist | Should -BeTrue
        Set-NodeProxySetting -Instance $given -Confirm:$false
        [IO.File]::ReadAllText($path) | Should -BeExactly $given.dropIn
        (Get-NodeProxySettingState -Instance $given)._exist | Should -BeTrue
        (Get-NodeProxySettingState -Instance $none)._exist | Should -BeFalse
        Set-NodeProxySetting -Instance $none -Confirm:$false
        $path | Should -Not -Exist
        (Get-NodeProxySettingState -Instance $none)._exist | Should -BeTrue
        Should -Invoke Invoke-DscProgram -Times 2 -Exactly -ParameterFilter {
            $Program -eq 'systemctl' -and "$Argument" -eq 'daemon-reload' }
        Should -Invoke Request-NodeFileRestart -Times 2 -Exactly
    }
}

Describe 'A proxy on its machine, every program a stand-in' {
    BeforeEach {
        $script:Asked = [Collections.Generic.List[string]]::new()
        Mock Invoke-DscProgram { $script:Asked.Add("$Program $($Argument -join ' ')") }
        Mock Set-NodeOpening { $script:Asked.Add("open $Node $($Wanted -join ' ')") }
        Mock Test-NodeServiceRunning { $true }
    }

    It 'installs the repository first, then the proxy; configures, opens and starts it' {
        Mock Test-NodeProxyPackage { $false }
        Mock Test-NodeProxyBoolean { $true }
        Mock Test-NodeOpening { $false }
        Mock Test-NodeServiceActive { $false }
        [hashtable] $instance = @{ name = 'PRX2'; packages = @('dante-server')
            repository = 'epel-release'; service = 'sockd'; path = Join-Path $TestDrive 'sockd.conf'
            configuration = "# PRX2`nlogoutput: syslog`n"; ports = @('1080/tcp'); booleans = @()
        }

        Set-NodeProxy -Instance $instance -Confirm:$false

        [IO.File]::ReadAllText($instance.path) | Should -BeExactly $instance.configuration
        @($script:Asked) | Should -Be @('dnf install --assumeyes epel-release'
            'dnf install --assumeyes dante-server', 'open PRX2 1080/tcp', 'systemctl enable sockd'
            'systemctl start sockd')
    }

    It 'restarts a running proxy whose configuration changed, its booleans turned on' {
        [string] $path = Join-Path $TestDrive 'squid.conf'
        Set-Content -LiteralPath $path -Value 'the package''s own'
        Mock Test-NodeProxyPackage { $true }
        Mock Test-NodeProxyBoolean { $false }
        Mock Test-NodeOpening { $true }
        Mock Test-NodeServiceActive { $true }
        [hashtable] $instance = @{ name = 'PRX1'; packages = @('squid'); repository = ''
            service = 'squid'; path = $path; configuration = "http_port 3128`n"
            ports = @('3128/tcp'); booleans = @('squid_connect_any')
        }

        Set-NodeProxy -Instance $instance -Confirm:$false

        @($script:Asked) | Should -Be @('setsebool -P squid_connect_any on'
            'systemctl enable squid', 'systemctl restart squid')
    }

    It 'finds a proxy as asked in its desired state, and not where <Part> differs' -ForEach @(
        @{ Part = 'installed' }, @{ Part = 'configured' }, @{ Part = 'booleansOn' }
        @{ Part = 'opened' }, @{ Part = 'running' }
    ) {
        [string] $path = Join-Path $TestDrive 'haproxy.cfg'
        Set-Content -LiteralPath $path -Value 'global' -NoNewline
        [hashtable] $instance = @{ name = 'RPX1'; packages = @('haproxy'); repository = ''
            service = 'haproxy'; path = $path; configuration = 'global'
            ports = @('7480-7579/tcp'); booleans = @('haproxy_connect_any')
        }
        Mock Test-NodeProxyPackage { $true }
        Mock Test-NodeProxyBoolean { $true }
        Mock Test-NodeOpening { $true }
        (Get-NodeProxyState -Instance $instance)._exist | Should -BeTrue

        switch ($Part) {
            'installed' { Mock Test-NodeProxyPackage { $false } }
            'configured' { Set-Content -LiteralPath $path -Value 'other' -NoNewline }
            'booleansOn' { Mock Test-NodeProxyBoolean { $false } }
            'opened' { Mock Test-NodeOpening { $false } }
            'running' { Mock Test-NodeServiceRunning { $false } }
        }
        [hashtable] $state = Get-NodeProxyState -Instance $instance
        $state[$Part] | Should -BeFalse
        $state._exist | Should -BeFalse
    }
}
