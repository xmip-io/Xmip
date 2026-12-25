function Get-XmipDeployPlan {
    <#
        .SYNOPSIS
            Resolve the machines, ordered workloads and slice bindings once
            for DSC, Ansible and headless containers.

        .PARAMETER Cluster
            The parsed cluster document.

        .PARAMETER File
            The cluster file, used to resolve the site's proxy definitions.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        $Cluster,

        [Parameter(Mandatory)]
        [string] $File
    )

    $proxy = Read-XmipDeployProxy -Cluster $Cluster -File $File
    [hashtable[]] $machines = @(Resolve-XmipDeployMachine -Cluster $Cluster -Proxy $proxy)
    [hashtable[]] $nodes = @(Get-XmipDeployNodeOrder -Machine $machines)
    $environment = Get-TomlValue -Node $Cluster -Name 'environment' -Default $null
    $sides = Get-TomlValue -Node $environment -Name 'far_ends' -Default $null
    [string[]] $receivers = @(Get-TomlValue -Node $sides -Name 'receivers' -Default @())
    return @{
        Machines = $machines
        Proxy    = $proxy
        Nodes    = $nodes
        FarEnds  = @($machines | Where-Object { $_.kind -eq 'far end' })
        Placed   = @($nodes | ForEach-Object { $_.name }) -join ','
        Bind     = $receivers -join ','
        Listen   = $receivers.Count -gt 0
    }
}
