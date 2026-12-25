function Read-XmipProxmoxPlan {
    <#
        .SYNOPSIS
            Resolve the site's Proxmox SSH alias, approved template IDs by
            image and stable VM IDs by logical machine before any clone.

        .PARAMETER Environment
            The environment table of the selected cluster.

        .PARAMETER Machines
            The machines from Resolve-XmipDeployMachine.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        $Environment,

        [Parameter(Mandatory)]
        [hashtable[]] $Machines
    )

    $site = Get-TomlValue -Node $Environment -Name 'proxmox' -Default $null
    [string] $server = Get-TomlValue -Node $site -Name 'host' -Default ''
    if ($server -notmatch '^[a-z0-9][a-z0-9.-]*$') {
        throw [System.IO.InvalidDataException]::new(
            'REFUSED: environment.proxmox.host must name a trusted SSH host.')
    }
    $templates = Get-TomlValue -Node $site -Name 'templates' -Default $null
    $ids = Get-TomlValue -Node $site -Name 'vmids' -Default $null
    [hashtable] $guests = @{}
    [long[]] $reserved = @(foreach ($key in Get-TomlKey -Node $templates) {
            Get-TomlValue -Node $templates -Name $key
        })
    foreach ($machine in $Machines) {
        [string] $name = $machine.name
        if ($machine.family -ne 'Linux' -or $null -ne $machine.dynamic_memory) {
            throw [System.NotSupportedException]::new(
                "REFUSED: Proxmox needs a Linux template with fixed memory for $name.")
        }
        [long] $template = Get-TomlValue -Node $templates -Name $machine.os -Default 0
        [long] $id = Get-TomlValue -Node $ids -Name $name -Default 0
        if ($template -lt 100 -or $template -gt 999999999 -or
            $id -lt 100 -or $id -gt 999999999 -or $id -in $reserved) {
            throw [System.IO.InvalidDataException]::new(
                "REFUSED: check environment.proxmox.templates.$($machine.os) and " +
                "vmids.$name. Each guest needs a distinct VM ID outside the templates.")
        }
        $reserved += $id
        $guests[$name] = @{ template = $template; vmid = $id }
    }
    return @{ host = $server; guests = $guests }
}
