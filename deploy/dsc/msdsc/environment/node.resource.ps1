#requires -PSEdition Core
#requires -Version 7.7.0

<#
    The Xmip resources a node machine runs (README.md): what Microsoft DSC
    v3 has no built-in resource for, on Windows and on AlmaLinux alike. A
    resource manifest beside this file names each kind, and DSC runs this
    script with the kind and the operation, the instance's properties as
    JSON on standard input; it answers the instance's state as JSON.

    - Account: the node's service account, made where it is not there. On
      Windows a virtual account, NT SERVICE\xmip-<node>, exists with its
      service and is never made.
    - File: a file in place, the same bytes as its source; private where
      asked, readable by its owner alone.
    - Package: the estate's package installed, which runs xmip-service
      --install with the node, the cluster and the account; a node that ran
      before is left to its Service step to wait for (NodeService.ps1).
    - Slice: the node's configuration, node.xmip, as the machine deploying
      the environment sliced and signed it, writable by the node's account
      and the administrators alone (NodeAccess.ps1), and, where the node is
      installed, the configuration it runs, as xmip-service --activation
      says; a running node whose slice changed or that does not run it is
      left to its Service step to restart.
    - Opening: a firewall opening for each port xmip-service --listening
      says the node's configuration listens on, and no other, each held to
      the far ends the environment's firewall opens it for, as the openings
      shipped beside the slice say (NodeOpening.ps1, NodeFirewalld.ps1).
    - Service: the node's service running and started with the machine,
      after every step that changes what it runs: restarted once where one
      of them asked it, and a node this deploy restarted waited for once
      until it is ready, as xmip-service --readiness says, before the next
      node is deployed (ADR-0056, amendment 2026-11-24).
    - ProxySetting: the node's proxy settings as the infrastructure sets
      them (ADR-0079): a systemd drop-in of its service on AlmaLinux,
      WinHTTP's machine setting on Windows; none where it is given none.
    - Membership: who holds which role on the node (ADR-0009, amendment
      2026-12-26): the snapshot the administrators approved, placed before
      the package, whose install puts the first in place, and a later one
      put in place while the node runs.
    - Proxy: on a proxy's machine, an AlmaLinux machine of the environment's
      own, its proxy installed, configured, opened and running (ADR-0079,
      clause 7).

    Every rule about the node is xmip-service's; this only asks it and puts
    files where it reads them.

    Style: doc/governance/powershell-style.md
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('Account', 'File', 'Package', 'Slice', 'Opening', 'Service', 'Program', 'Proxy',
        'ProxySetting', 'Membership')]
    [string] $Kind,

    [Parameter(Mandatory)]
    [ValidateSet('get', 'set', 'test')]
    [string] $Operation
)

$ErrorActionPreference = 'Stop'
# A program that fails stops the resource; a caller whose exit code is an
# answer sets this $false in its own scope.
$PSNativeCommandUseErrorActionPreference = $true
Set-StrictMode -Version 3.0

[string[]] $parts = @('Program.ps1', 'NodeMachine.ps1', 'NodeFile.ps1', 'NodeOpening.ps1',
    'NodeFirewalld.ps1', 'NodeAccess.ps1', 'NodeBuild.ps1', 'NodePackage.ps1', 'NodeProgram.ps1',
    'NodeService.ps1', 'NodeProxy.ps1', 'NodeProxySetting.ps1',
    'NodeMembership.ps1')

foreach ($part in $parts) {
    . (Join-Path -Path $PSScriptRoot -ChildPath $part)
}

[hashtable] $instance = [Console]::In.ReadToEnd() | ConvertFrom-Json -AsHashtable
[hashtable] $state = switch ($Operation) {
    'get' {
        Get-NodeMachineState -Kind $Kind -Instance $instance
    }
    'test' {
        [hashtable] $found = Get-NodeMachineState -Kind $Kind -Instance $instance
        $found['_inDesiredState'] = Test-NodeMachineState -State $found
        $found
    }
    'set' {
        Set-NodeMachineState -Kind $Kind -Instance $instance
        Get-NodeMachineState -Kind $Kind -Instance $instance
    }
}

$state | ConvertTo-Json -Compress -Depth 10
