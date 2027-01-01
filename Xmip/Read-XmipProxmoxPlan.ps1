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
    [string] $bridge = Get-TomlValue -Node $site -Name 'bridge' -Default ''
    if ($bridge -and $bridge -notmatch '^[a-zA-Z][a-zA-Z0-9_.-]{0,14}$') {
        throw [System.IO.InvalidDataException]::new('REFUSED: invalid proxmox.bridge.')
    }
    # The storage a Linux guest's host key lies in until the guest has taken it.
    [string] $snippets = Get-TomlValue -Node $site -Name 'snippets' -Default 'local'
    if ($snippets -notmatch '^[a-zA-Z][a-zA-Z0-9_.-]*$') {
        throw [System.IO.InvalidDataException]::new(
            'REFUSED: proxmox.snippets must name a storage of the Proxmox host.')
    }
    $templates = Get-TomlValue -Node $site -Name 'templates' -Default $null
    $ids = Get-TomlValue -Node $site -Name 'vmids' -Default $null
    [hashtable] $guests = @{}
    [long[]] $reserved = @(foreach ($key in Get-TomlKey -Node $templates) {
            Get-TomlValue -Node $templates -Name $key
        })
    foreach ($machine in $Machines) {
        [string] $name = $machine.name
        if ($machine.family -notin 'Linux', 'Windows') {
            throw [System.NotSupportedException]::new(
                "REFUSED: Proxmox needs a Linux or Windows template for $name.")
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
        if ($bridge) { $guests[$name].bridge = $bridge }
    }
    return @{ host = $server; guests = $guests; bridge = $bridge; snippets = $snippets }
}
