function Write-XmipDeployInventory {
    <#
        .SYNOPSIS
            Ansible's inventory for an environment, written from its
            cluster file into the run folder as inventory.yml, and its
            path: generated YAML, never configuration (CONTRIBUTING).

        .DESCRIPTION
            The groups deploy/dsc/ansible/environment.yml plays to:

            - xmip_hypervisor_host: where the machines are made. On libvirt
              this machine, reached locally, with the system's Python,
              which has libvirt's binding; the machines with the values
              Microsoft DSC's machine documents are given, and the network.
            - linux and windows: how each machine is reached. AlmaLinux over
              SSH with the environment's own key and its known_hosts,
              checked strictly; Windows over WinRM as its Administrator,
              PowerShell 7 its interpreter.
            - xmip_nodes: each machine that runs a node, its node, its
              certificate's folder, its package and its proxy settings, in
              the order the file lists them, with what every node is given.
            - xmip_proxies: each proxy's machine, the proxy and what it runs
              (Add-XmipDeployProxy; ADR-0079).
            - xmip_name_server: the machine at the network's DNS server,
              where one of the machines is.
            - xmip_gateway: the network's gateway machine, where the file
              names one, with the network's prefix and the one script it
              runs, deploy/dsc/machine/WindowsGateway.ps1.

            Every group is written, empty where nothing is in it, so a play
            to one plays to none rather than a pattern Ansible warns of.

        .PARAMETER Read
            The environment as Get-XmipDeployEnvironment read it.

        .PARAMETER State
            The private state Initialize-XmipDeployState made.

        .PARAMETER Estate
            The estate's root.

        .PARAMETER Run
            The run folder.

        .PARAMETER Prepare
            Prepare files for the guest DSC resources before applying.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Read,

        [Parameter(Mandatory)]
        [hashtable] $State,

        [Parameter(Mandatory)]
        [string] $Estate,

        [Parameter(Mandatory)]
        [string] $Run,

        [Parameter()]
        [switch] $Prepare
    )

    [Collections.Specialized.OrderedDictionary] $linux = [ordered] @{}
    [Collections.Specialized.OrderedDictionary] $windows = [ordered] @{}
    [object[]] $machines = @(Get-XmipDeployMachine -Read $Read -State $State)
    foreach ($machine in $machines) {
        [hashtable] $reached = @{ ansible_host = $machine['address'] }
        if ($machine['image'].family -eq 'Windows') {
            $windows[$machine['name']] = $reached
        }
        else {
            $linux[$machine['name']] = $reached
        }
    }
    # A libvirt host is this controller, its Python the system's, which has
    # libvirt's binding; a Hyper-V host is the Windows host, over WinRM.
    [hashtable] $hypervisorHost = ($Read.Hypervisor -eq 'hyperv') ?
    @{
        $Read.Host = @{
            ansible_connection       = 'winrm'
            ansible_port             = 5985
            ansible_winrm_transport  = 'ntlm'
            ansible_pwsh_interpreter = 'pwsh'
        }
    } :
    @{
        localhost = @{
            ansible_connection         = 'local'
            ansible_python_interpreter = '/usr/bin/python3'
        }
    }
    if ($Read.Hypervisor -eq 'proxmox') {
        $hypervisorHost = @{
            xmip_proxmox_controller = @{
                ansible_host            = $Read.Host
                ansible_connection      = 'ssh'
                ansible_ssh_common_args = '-o StrictHostKeyChecking=yes'
            }
        }
    }
    [Collections.Specialized.OrderedDictionary] $children = [ordered] @{
        xmip_hypervisor_host = @{
            hosts = $hypervisorHost
            vars  = [ordered] @{
                xmip_hypervisor         = $Read.Hypervisor
                xmip_root               = $Read.Common.root
                xmip_network            = $Read.Common.network
                xmip_network_machines   = @($Read.Machines | ForEach-Object {
                        @{ name = $_['name']; address = $_['address'] } })
                xmip_names              = $Read.Names
                xmip_machines           = $machines
                xmip_machine_definition =
                Join-Path -Path $Estate -ChildPath 'deploy', 'dsc', 'machine', 'machine.ps1'
                xmip_state              = $State.Folder
            }
        }
        linux                = @{
            hosts = $linux
            vars  = [ordered] @{
                ansible_connection           = 'ssh'
                ansible_user                 = $Read.Common.linuxAccount
                ansible_ssh_private_key_file = $State.Key
                ansible_ssh_common_args      = "-o UserKnownHostsFile=$($State.KnownHosts) " +
                '-o StrictHostKeyChecking=yes'
                # AlmaLinux's own Python, named, never discovered: one
                # installed later is never taken instead.
                ansible_python_interpreter   = '/usr/bin/python3'
            }
        }
        windows              = @{
            hosts = $windows
            vars  = [ordered] @{
                ansible_connection       = 'winrm'
                ansible_port             = 5985
                ansible_winrm_transport  = 'ntlm'
                ansible_user             = 'Administrator'
                ansible_pwsh_interpreter = 'pwsh'
            }
        }
    }
    if ($Read.Hypervisor -eq 'proxmox') {
        # Cloud-init generates unique keys. Trust only site-pinned hosts or their CA.
        $children.linux.vars.ansible_ssh_common_args = '-o StrictHostKeyChecking=yes'
        $children.windows.vars = [ordered] @{
            ansible_connection           = 'ssh'
            ansible_shell_type           = 'powershell'
            ansible_user                 = 'Administrator'
            ansible_ssh_private_key_file = $State.Key
            ansible_ssh_common_args      = '-o StrictHostKeyChecking=yes'
        }
        if ($Read.Domain) {
            $children.xmip_hypervisor_host.vars.xmip_controller = $Read.Domain.controller.name
            $children.xmip_hypervisor_host.vars.xmip_members = @(
                $Read.Domain.members | ForEach-Object { $_.name })
        }
    }
    [Collections.Specialized.OrderedDictionary] $nodes = [ordered] @{}
    foreach ($node in $Read.Nodes) {
        $package = $Read.Node.packages[$node.machine.family]
        $nodes[$node.machine.name] = @{
            xmip_node_name     = $node.node
            xmip_identity      = Join-Path -Path $Read.Node.identity -ChildPath $node.node
            xmip_package       = $package.path
            xmip_proxy_setting = $Read.ProxySetting[$node.node]
        }
        [string] $modules = Get-TomlValue -Node $package -Name 'modules' -Default ''
        if ($modules) {
            $nodes[$node.machine.name].xmip_modules = $modules
        }
    }
    $children['xmip_nodes'] = @{ hosts = $nodes }
    if ($nodes.Count -gt 0) {
        $children['xmip_nodes'].vars = [ordered] @{
            xmip_cluster_configuration = $Read.Node.configuration
            xmip_slicer                = $Read.Node.slicer
            xmip_authority             = $Read.Node.authority
            xmip_far_end               = $Read.Node.farEnd
            xmip_listen                = $Read.Node.listen
            xmip_membership_source     = $Read.Node.membership
            xmip_proxy_setting_script  = Join-Path -Path $Estate -ChildPath (
                'deploy', 'dsc', 'msdsc', 'environment', 'NodeProxySetting.ps1')
        }
    }
    [Collections.Specialized.OrderedDictionary] $proxies = [ordered] @{}
    foreach ($proxy in @($Read['Proxies'] | Where-Object { $_ })) {
        $proxies[$proxy.machine.name] = @{
            xmip_proxy_name = $proxy.name; xmip_proxy_software = $proxy.software
        }
    }
    $children['xmip_proxies'] = @{ hosts = $proxies }
    $children['xmip_name_server'] = @{
        hosts = ($null -ne $Read.NameServer) ? @{ $Read.NameServer.name = @{} } : @{}
        vars  = @{ xmip_managed_zone = $Read.Hypervisor -eq 'proxmox' -and [bool] $Read.Domain }
    }
    $children['xmip_gateway'] = @{
        hosts = ($null -ne $Read.Gateway) ? @{ $Read.Gateway.machine.name = @{} } : @{}
        vars  = [ordered] @{
            xmip_network_prefix = $Read.Common.network.prefix
            xmip_gateway_script =
            Join-Path -Path $Estate -ChildPath 'deploy', 'dsc', 'machine', 'WindowsGateway.ps1'
        }
    }
    $children['xmip_far_ends'] = @{ hosts = @{} }
    if ($Read.Hypervisor -eq 'proxmox') {
        Add-XmipDeployGuest -Read $Read -Children $children -Estate $Estate -Prepare:$Prepare
    }
    [hashtable] $inventory = @{
        all = [ordered] @{
            vars     = [ordered] @{
                xmip_environment  = $Read.Name
                xmip_cluster_name = $Read.Cluster
                xmip_domain       = $Read.Common.domainName
            }
            children = $children
        }
    }
    [string] $path = Join-Path -Path $Run -ChildPath 'inventory.yml'
    Write-XmipYaml -Path $path -Value $inventory
    return $path
}
