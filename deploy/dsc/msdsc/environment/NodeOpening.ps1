#requires -PSEdition Core
#requires -Version 7.7.0

<#
    The firewall openings of a node machine (node.resource.ps1, kind
    Opening): exactly the ports xmip-service --listening says the node's
    configuration listens on, each held to the far ends the environment's
    firewall opens it for, and on Windows an outbound rule for each outbound
    opening (ADR-0028, amendment 2026-12-08: the firewall's file is the one
    source for the enforcement on processes, the machines' own firewall
    rules and the Firewall & Proxy Report). The openings are what xmip-service
    --openings printed on the machine deploying the environment, shipped
    beside the node's slice as openings: a node holds neither the cluster's
    file nor the firewall's. firewalld lets every outbound connection
    through, so on Linux the outbound openings ask nothing of it. A proxy's
    machine (kind Proxy, NodeProxy.ps1) is opened the same way, for the
    ports its proxy listens on, open to any address.

    Each rule is said in words, the same for what is wanted and what is
    found: 7401/tcp, open to any address; 7480-7579/tcp, a range open to any
    address; 7480/tcp from 10.77.0.21, held to those addresses; out EXTRX1
    7422/tcp to 10.77.0.31, an outbound rule.

    Style: doc/governance/powershell-style.md
#>

Set-StrictMode -Version 3.0

function Get-NodeListening {
    <#
    .SYNOPSIS
    The ports the node's configuration listens on, as xmip-service
    --listening says them: 7401/tcp, or 5683/udp for a UDP Receive Location,
    one each.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [string[]] $argument = @('--configuration', $Instance.configuration, '--listening')

    Invoke-DscProgram -Program $Instance.program -Argument $argument |
        Where-Object { $_ -match '^\d+/(tcp|udp)\b' } |
        ForEach-Object { ($_ -split '\s+')[0] } | Sort-Object -Unique
}

function Read-NodeOpening {
    <#
    .SYNOPSIS
    The openings file's lines, each its Direction (inbound or outbound),
    Port (7480/tcp) and FarEnd; none where there is no file.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter()]
        [AllowEmptyString()]
        [string] $Path = ''
    )

    if ([string]::IsNullOrWhiteSpace($Path)) {
        return
    }

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return
    }

    foreach ($line in [IO.File]::ReadAllLines($Path)) {
        if ($line -cmatch '^(inbound|outbound) (\d+/(?:tcp|udp)) (\S+)$') {
            [pscustomobject] @{
                Direction = $Matches[1]
                Port      = $Matches[2]
                FarEnd    = $Matches[3]
            }
        }
    }
}

function Resolve-NodeAddress {
    <#
    .SYNOPSIS
    The IPv4 addresses the far end Name resolves to on this machine, as the
    environment's names step gives them; refused in words where none.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string] $Name
    )

    try {
        [System.Net.IPAddress[]] $found = [System.Net.Dns]::GetHostAddresses($Name)
    }
    catch [System.Net.Sockets.SocketException] {
        throw [System.InvalidOperationException]::new(
            "FAILED: the far end $Name resolves to no address here: $($_.Exception.Message)",
            $_.Exception)
    }

    [System.Net.Sockets.AddressFamily] $ipv4 = [System.Net.Sockets.AddressFamily]::InterNetwork
    [string[]] $addresses = @($found | Where-Object { $_.AddressFamily -eq $ipv4 } |
            ForEach-Object { $_.IPAddressToString })

    if ($addresses.Count -eq 0) {
        throw [System.InvalidOperationException]::new(
            "FAILED: the far end $Name resolves to no IPv4 address here")
    }

    return [string[]] $addresses
}

function Get-NodeAddressList {
    <#
    .SYNOPSIS
    The addresses of every far end named, sorted, once each, comma
    separated: 10.77.0.21,10.77.0.22.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string[]] $FarEnd
    )

    [string[]] $addresses = @(foreach ($name in $FarEnd) {
            Resolve-NodeAddress -Name $name
        })

    return (@($addresses | Sort-Object -Unique) -join ',')
}

function Get-NodeWanted {
    <#
    .SYNOPSIS
    The rules the node's machine is to hold, in words, sorted: each port the
    configuration listens on, held to the far ends an inbound opening of it
    names, open to any address where none does; with Outbound, a rule for
    each outbound opening.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance,

        [Parameter()]
        [bool] $Outbound = $IsWindows
    )

    [pscustomobject[]] $openings = @(Read-NodeOpening -Path ([string] $Instance['openings']))
    [string[]] $wanted = @(
        foreach ($port in @(Get-NodeListening -Instance $Instance)) {
            [string[]] $farEnds = @($openings |
                    Where-Object { $_.Direction -ceq 'inbound' -and $_.Port -ceq $port } |
                    ForEach-Object { $_.FarEnd } | Sort-Object -Unique)
            $farEnds.Count -eq 0 ? $port : "$port from $(Get-NodeAddressList -FarEnd $farEnds)"
        }
        if ($Outbound) {
            foreach ($opening in @($openings | Where-Object { $_.Direction -ceq 'outbound' })) {
                [string] $to = Get-NodeAddressList -FarEnd @($opening.FarEnd)
                "out $($opening.FarEnd) $($opening.Port) to $to"
            }
        }
    )

    $wanted | Sort-Object -Unique
}

function Get-NodeOpened {
    <#
    .SYNOPSIS
    The rules the node's machine holds, in words, sorted: the rules named
    xmip-<node>-* on Windows; on Linux firewalld's (NodeFirewalld.ps1).
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Node
    )

    if ($IsWindows) {
        Get-NodeWindowsOpened -Node $Node
        return
    }

    Get-NodeLinuxOpened -Node $Node
}

function Get-NodeWindowsOpened {
    <#
    .SYNOPSIS
    The rules named xmip-<node>-* in words: an inbound one by its port and
    the remote addresses it is held to, an outbound one by its far end, its
    port and its remote addresses.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseCompatibleCmdlets', '',
        Justification = 'Windows only by design: asked behind $IsWindows')]
    param(
        [Parameter(Mandatory)]
        [string] $Node
    )

    [string] $prefix = "xmip-$Node-"
    [object[]] $rules = @(Get-NetFirewallRule -Name "$prefix*" -ErrorAction Ignore)
    [string[]] $opened = @(foreach ($rule in $rules) {
            [string] $rest = $rule.Name.Substring($prefix.Length)
            [string[]] $remote = @(@(($rule | Get-NetFirewallAddressFilter).RemoteAddress) |
                    Where-Object { $_ -ne 'Any' } | Sort-Object)
            [string] $to = $remote -join ','
            [string] $port = $rest -creplace '-(tcp|udp)$', '/$1'
            if ($rest -cmatch '^out-(.+)-(\d+)-(tcp|udp)$') {
                "out $($Matches[1]) $($Matches[2])/$($Matches[3]) to $to"
            }
            else {
                $remote.Count -eq 0 ? $port : "$port from $to"
            }
        })

    $opened | Sort-Object -Unique
}

function ConvertTo-NodeFirewallRule {
    <#
    .SYNOPSIS
    The Windows Defender Firewall rule a wanted rule is, as
    New-NetFirewallRule takes it: inbound on its port, held to its
    addresses where it names them; outbound to its far end's port and
    addresses.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [string] $Node,

        [Parameter(Mandatory)]
        [string] $Wanted
    )

    if ($Wanted -cmatch '^out (\S+) (\d+)/(tcp|udp) to (\S+)$') {
        return @{
            Name          = "xmip-$Node-out-$($Matches[1])-$($Matches[2])-$($Matches[3])"
            DisplayName   = "Xmip node $Node, out to $($Matches[1]) $($Matches[2])/$($Matches[3])"
            Direction     = 'Outbound'
            Action        = 'Allow'
            Protocol      = $Matches[3].ToUpperInvariant()
            RemotePort    = $Matches[2]
            RemoteAddress = @($Matches[4] -split ',')
        }
    }

    if ($Wanted -cnotmatch '^(\d+(?:-\d+)?)/(tcp|udp)(?: from (\S+))?$') {
        throw [System.ArgumentException]::new("FAILED: '$Wanted' is no rule of node $Node")
    }

    [hashtable] $rule = @{
        Name        = "xmip-$Node-$($Matches[1])-$($Matches[2])"
        DisplayName = "Xmip node $Node, $($Matches[1])/$($Matches[2])"
        Direction   = 'Inbound'
        Action      = 'Allow'
        Protocol    = $Matches[2].ToUpperInvariant()
        LocalPort   = $Matches[1]
    }
    if ($Matches.ContainsKey(3)) {
        $rule.RemoteAddress = @($Matches[3] -split ',')
    }

    return $rule
}

function Set-NodeOpened {
    <#
    .SYNOPSIS
    Make exactly the rules wanted, and close every other rule the node had.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    Set-NodeOpening -Node $Instance.node -Wanted @(Get-NodeWanted -Instance $Instance)
}

function Test-NodeOpening {
    <#
    .SYNOPSIS
    Whether exactly the rules Wanted are made for Node, as Set-NodeOpening
    makes them: on Linux the running firewall holding its service too,
    which the set reloads it with. A proxy's machine asks it (NodeProxy.ps1).
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Node,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Wanted
    )

    [string] $asked = @($Wanted | Sort-Object -Unique) -join ','
    if ((@(Get-NodeOpened -Node $Node) -join ',') -ne $asked) {
        return $false
    }
    if ($IsWindows -or $asked -eq '') {
        return $true
    }

    # firewall-cmd's exit code is the answer: not 0 where the running
    # firewall does not hold the service.
    [int] $code = & {
        $PSNativeCommandUseErrorActionPreference = $false
        & firewall-cmd "--query-service=xmip-$Node" *> $null
        $LASTEXITCODE
    }

    return $code -eq 0
}

function Set-NodeOpening {
    <#
    .SYNOPSIS
    Make exactly the rules Wanted for Node, each in words, and close every
    other rule it had: the rules named xmip-<node>-* on Windows, firewalld's
    on Linux (NodeFirewalld.ps1).
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseCompatibleCmdlets', '',
        Justification = 'Windows only by design: the branch behind $IsWindows')]
    param(
        [Parameter(Mandatory)]
        [string] $Node,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Wanted
    )

    if (-not $PSCmdlet.ShouldProcess("xmip-$Node", "Open $($Wanted -join '; ')")) {
        return
    }

    if ($IsWindows) {
        Get-NetFirewallRule -Name "xmip-$Node-*" -ErrorAction Ignore |
            Remove-NetFirewallRule

        foreach ($opening in $Wanted) {
            [hashtable] $rule = ConvertTo-NodeFirewallRule -Node $Node -Wanted $opening
            $null = New-NetFirewallRule @rule
        }

        return
    }

    Set-NodeLinuxOpened -Node $Node -Wanted $Wanted
}
