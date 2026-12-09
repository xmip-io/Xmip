#requires -PSEdition Core
#requires -Version 7.7.0

<#
    The firewall openings of a node machine (node.resource.ps1, kind
    Opening): exactly the ports xmip-service --listening says the node's
    configuration listens on.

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

function Get-NodeOpened {
    <#
    .SYNOPSIS
    The ports opened for the node: the inbound rules named xmip-<node>-* on
    Windows, the ports of firewalld's service xmip-<node> on Linux.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseCompatibleCmdlets', '',
        Justification = 'Windows only by design: the branch behind $IsWindows')]
    param(
        [Parameter(Mandatory)]
        [string] $Node
    )

    if ($IsWindows) {
        Get-NetFirewallRule -Name "xmip-$Node-*" -ErrorAction Ignore |
            ForEach-Object { $_.Name.Substring("xmip-$Node-".Length) -replace '-', '/' } |
            Sort-Object -Unique
        return
    }

    [string[]] $services = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', '--get-services'))

    if (("$services" -split '\s+') -notcontains "xmip-$Node") {
        return
    }

    [string[]] $ports = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--service=xmip-$Node", '--get-ports'))

    ("$ports" -split '\s+') | Where-Object { $_ } | Sort-Object -Unique
}

function Set-NodeOpened {
    <#
    .SYNOPSIS
    Open exactly the ports the configuration listens on, and close every
    other opening the node had.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseCompatibleCmdlets', '',
        Justification = 'Windows only by design: the branch behind $IsWindows')]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [string] $node = $Instance.node
    [string[]] $wanted = @(Get-NodeListening -Instance $Instance)

    if (-not $PSCmdlet.ShouldProcess("xmip-$node", "Open $($wanted -join ', ')")) {
        return
    }

    if ($IsWindows) {
        Get-NetFirewallRule -Name "xmip-$node-*" -ErrorAction Ignore |
            Remove-NetFirewallRule

        foreach ($port in $wanted) {
            [string] $number, [string] $protocol = $port -split '/'
            [hashtable] $rule = @{
                Name        = "xmip-$node-$number-$protocol"
                DisplayName = "Xmip node $node, $port"
                Direction   = 'Inbound'
                Action      = 'Allow'
                Protocol    = $protocol.ToUpperInvariant()
                LocalPort   = $number
            }
            $null = New-NetFirewallRule @rule
        }

        return
    }

    [string] $service = "xmip-$node"

    [string[]] $services = @(Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', '--get-services'))

    if (("$services" -split '\s+') -notcontains $service) {
        $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--new-service=$service")
    }

    foreach ($port in @(Get-NodeOpened -Node $node)) {
        $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--service=$service", "--remove-port=$port")
    }

    foreach ($port in $wanted) {
        $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
            '--permanent', "--service=$service", "--add-port=$port")
    }

    $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @(
        '--permanent', "--add-service=$service")
    $null = Invoke-DscProgram -Program 'firewall-cmd' -Argument @('--reload')
}

