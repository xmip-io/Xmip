#requires -PSEdition Core
#requires -Version 7.7.0

<#
    The firewall openings of a node machine (node.resource.ps1, kind
    Opening): exactly the ports xmip-service --listening says the node's
    configuration listens on; and of a proxy's machine (kind Proxy), the
    ports its proxy listens on.

    Style: doc/governance/powershell-style.md
#>

Set-StrictMode -Version Latest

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
        [Parameter(Mandatory = $true)]
        [hashtable] $Instance
    )

    [string[]] $argument = @('--configuration', $Instance.configuration, '--listening')

    return @(Invoke-DscProgram -Program $Instance.program -Argument $argument |
            Where-Object { $_ -match '^\d+/(tcp|udp)\b' } |
            ForEach-Object { ($_ -split '\s+')[0] } | Sort-Object -Unique)
}

function Get-NodeOpened {
    <#
    .SYNOPSIS
    The ports opened for the node: the inbound rules named xmip-<node>-* on
    Windows, the ports of firewalld's service xmip-<node> on Linux.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Node
    )

    if ($IsWindows) {
        return @(Get-NetFirewallRule -Name "xmip-$Node-*" -ErrorAction SilentlyContinue |
                ForEach-Object { $_.Name.Substring("xmip-$Node-".Length) -replace '-', '/' } |
                Sort-Object -Unique)
    }

    [string[]] $services = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', '--get-services'))

    if (("$services" -split '\s+') -notcontains "xmip-$Node") {
        return @()
    }

    [string[]] $ports = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--service=xmip-$Node", '--get-ports'))

    return @(("$ports" -split '\s+') | Where-Object { $_ } | Sort-Object -Unique)
}

function Set-NodeOpened {
    <#
    .SYNOPSIS
    Open exactly the ports the configuration listens on, and close every
    other opening the node had.
    #>
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory = $true)]
        [hashtable] $Instance
    )

    Set-NodeOpening -Node $Instance.node -Port @(Get-NodeListening -Instance $Instance)
}

function Test-NodeOpening {
    <#
    .SYNOPSIS
    Whether exactly -Port is opened for -Node, as Set-NodeOpening opens it:
    on Linux the running firewall holding its service too, which the set
    reloads it with. A proxy's machine asks it (NodeProxy.ps1).
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Node,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]] $Port
    )

    [string] $wanted = @($Port | Sort-Object -Unique) -join ','
    if ((@(Get-NodeOpened -Node $Node) -join ',') -ne $wanted) {
        return $false
    }
    if ($IsWindows -or $wanted -eq '') {
        return $true
    }
    & firewall-cmd "--query-service=xmip-$Node" *> $null
    return $LASTEXITCODE -eq 0
}

function Set-NodeOpening {
    <#
    .SYNOPSIS
    Open exactly -Port for -Node, each 7401/tcp or a range, 7480-7579/tcp,
    and close every other opening it had: inbound rules named
    xmip-<node>-* on Windows, firewalld's service xmip-<node> on Linux,
    reloaded.
    #>
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Node,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]] $Port
    )

    [string[]] $wanted = @($Port)

    if (-not $PSCmdlet.ShouldProcess("xmip-$Node", "Open $($wanted -join ', ')")) {
        return
    }

    if ($IsWindows) {
        Get-NetFirewallRule -Name "xmip-$Node-*" -ErrorAction SilentlyContinue |
            Remove-NetFirewallRule

        foreach ($each in $wanted) {
            [string] $number, [string] $protocol = $each -split '/'
            [hashtable] $rule = @{
                Name        = "xmip-$Node-$number-$protocol"
                DisplayName = "Xmip node $Node, $each"
                Direction   = 'Inbound'
                Action      = 'Allow'
                Protocol    = $protocol.ToUpperInvariant()
                LocalPort   = $number
            }
            New-NetFirewallRule @rule | Out-Null
        }

        return
    }

    [string] $service = "xmip-$Node"

    [string[]] $services = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', '--get-services'))

    if (("$services" -split '\s+') -notcontains $service) {
        Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--new-service=$service") | Out-Null
    }

    foreach ($each in @(Get-NodeOpened -Node $Node)) {
        Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--service=$service", "--remove-port=$each") | Out-Null
    }

    foreach ($each in $wanted) {
        Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--service=$service", "--add-port=$each") | Out-Null
    }

    Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
        '--permanent', "--add-service=$service") | Out-Null
    Invoke-DscProgram -Program 'firewall-cmd' -Argument @('--reload') | Out-Null
}

