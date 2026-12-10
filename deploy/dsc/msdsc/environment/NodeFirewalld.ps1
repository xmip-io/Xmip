#requires -PSEdition Core
#requires -Version 7.7.0

<#
    The firewall openings of a node machine on Linux, as firewalld holds
    them (NodeOpening.ps1 says which): its service xmip-<node> holding each
    port open to any address, and for each port held to the far ends the
    environment's firewall opens it for an ipset xmip-<node>-<port>-<protocol>
    of their addresses and a rich rule accepting the port from it alone
    (ADR-0028, amendment 2026-12-08). firewalld lets every outbound
    connection through, so the outbound openings ask nothing of it.

    Style: doc/governance/powershell-style.md
#>

Set-StrictMode -Version 3.0

function Get-NodeLinuxOpened {
    <#
    .SYNOPSIS
    The rules firewalld holds for the node, in words, sorted: the ports of
    its service xmip-<node>, open to any address, and each port a rich rule
    holds to the addresses of an ipset xmip-<node>-<port>-<protocol>.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string] $Node
    )

    [string[]] $listing = @('--permanent', '--list-rich-rules')
    [string] $rules = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument $listing) -join "`n"
    [string[]] $open = @(Get-NodeServicePort -Node $Node)
    [string[]] $held = @(
        foreach ($set in @(Get-NodeIpSet -Node $Node)) {
            # A set no rule holds opens nothing.
            if ($set -cnotmatch '-(\d+)-(tcp|udp)$' -or -not $rules.Contains("ipset=`"$set`"")) {
                continue
            }

            [string] $port = "$($Matches[1])/$($Matches[2])"
            [string[]] $entries = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
                    '--permanent', "--ipset=$set", '--get-entries'))
            [string[]] $from = @(("$entries" -split '\s+') | Where-Object { $_ } | Sort-Object)
            "$port from $($from -join ',')"
        }
    )

    return [string[]] @($open + $held | Sort-Object -Unique)
}

function Get-NodeServicePort {
    <#
    .SYNOPSIS
    The ports of firewalld's service xmip-<node>, open to any address; none
    where the service is not there.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string] $Node
    )

    [string[]] $services = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', '--get-services'))

    if (("$services" -split '\s+') -notcontains "xmip-$Node") {
        return [string[]] @()
    }

    [string[]] $ports = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--service=xmip-$Node", '--get-ports'))

    return [string[]] @(("$ports" -split '\s+') | Where-Object { $_ } | Sort-Object -Unique)
}

function Get-NodeIpSet {
    <#
    .SYNOPSIS
    firewalld's ipsets of the node, xmip-<node>-<port>-<protocol>.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string] $Node
    )

    [string[]] $sets = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', '--get-ipsets'))

    return [string[]] @(("$sets" -split '\s+') | Where-Object { $_ -clike "xmip-$Node-*" })
}

function ConvertTo-NodeRichRule {
    <#
    .SYNOPSIS
    The firewalld rich rule that holds Port, 7480/tcp, to the addresses of
    the ipset Set.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Set,

        [Parameter(Mandatory)]
        [string] $Port
    )

    [string] $number, [string] $protocol = $Port -split '/'

    return "rule family=`"ipv4`" source ipset=`"$Set`" port port=`"$number`" " +
    "protocol=`"$protocol`" accept"
}

function Set-NodeLinuxOpened {
    <#
    .SYNOPSIS
    On firewalld: the node's service xmip-<node> holding exactly the ports
    and ranges wanted open to any address, an ipset and a rich rule for each port held
    to addresses, every other ipset of the node and its rule removed, and
    the firewall reloaded.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Its one caller, Set-NodeOpening, asks ShouldProcess before it runs')]
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Node,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Wanted
    )

    [string] $service = "xmip-$Node"
    [string[]] $services = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', '--get-services'))

    if (("$services" -split '\s+') -notcontains $service) {
        $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--new-service=$service")
    }

    foreach ($port in @(Get-NodeServicePort -Node $Node)) {
        $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--service=$service", "--remove-port=$port")
    }

    foreach ($port in @($Wanted | Where-Object { $_ -cmatch '^\d+(-\d+)?/(tcp|udp)$' })) {
        $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--service=$service", "--add-port=$port")
    }

    Remove-NodeIpSet -Node $Node

    foreach ($held in @($Wanted | Where-Object { $_ -cmatch ' from ' })) {
        Add-NodeIpSet -Node $Node -Wanted $held
    }

    $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
        '--permanent', "--add-service=$service")
    $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @('--reload')
}

function Remove-NodeIpSet {
    <#
    .SYNOPSIS
    Every ipset of the node removed, and each rich rule that names one
    first.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Its one caller, Set-NodeLinuxOpened, runs where Set-NodeOpening asked')]
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Node
    )

    [string[]] $rules = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', '--list-rich-rules'))

    foreach ($rule in @($rules | Where-Object { $_.Contains("ipset=`"xmip-$Node-") })) {
        $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--remove-rich-rule=$rule")
    }

    foreach ($set in @(Get-NodeIpSet -Node $Node)) {
        $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--delete-ipset=$set")
    }
}

function Add-NodeIpSet {
    <#
    .SYNOPSIS
    A wanted rule held to addresses, 7480/tcp from 10.77.0.21, made on
    firewalld: the ipset xmip-<node>-7480-tcp holding the addresses, and a
    rich rule accepting the port from it alone.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Node,

        [Parameter(Mandatory)]
        [string] $Wanted
    )

    if ($Wanted -cnotmatch '^((\d+)/(tcp|udp)) from (\S+)$') {
        throw [System.ArgumentException]::new(
            "FAILED: '$Wanted' is no rule of node $Node held to addresses")
    }

    [string] $port = $Matches[1]
    [string] $set = "xmip-$Node-$($Matches[2])-$($Matches[3])"
    [string[]] $addresses = @($Matches[4] -split ',')
    $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
        '--permanent', "--new-ipset=$set", '--type=hash:ip')

    foreach ($address in $addresses) {
        $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--ipset=$set", "--add-entry=$address")
    }

    [string] $rule = ConvertTo-NodeRichRule -Set $set -Port $port
    $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
        '--permanent', "--add-rich-rule=$rule")
}
