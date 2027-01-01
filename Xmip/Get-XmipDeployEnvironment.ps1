function Get-XmipDeployEnvironment {
    <#
        .SYNOPSIS
            A cluster file's environment read once for both technologies:
            what its virtual machines and its nodes are, with what this host
            gives them, every value a template needs checked, so a missing
            one is refused in words before anything is made.

        .DESCRIPTION
            One file says what an environment is: the cluster file, its nodes
            and, in [environment], its far ends, machines, network and images
            (ADR-0015, amendment 2026-11-25; the owner, 2026-11-25: *I still
            don't get why there is a need for two files?*), and beside it the
            proxy settings its [environment] proxy names, which stand in for
            the infrastructure's (ADR-0079, Read-XmipDeployProxy). Resolve-XmipDeployMachine
            lists its machines, one for each node and far end and each machine
            of its own, in the order their addresses are given: the host takes
            the network's first address, the machines the next. The host
            facts, Get-XmipDeployHost's, give the rest. Microsoft DSC's
            documents are given their parameters from this, and Ansible's
            inventory is written from it: the YAML each tool reads is
            generated, never configuration.

            Refused: a technology with no template for the hypervisor; a
            Windows machine on a Linux host, which is not made yet (ADR-0015,
            the third amendment of 2026-11-22); a network too small for its
            machines; a domain controller or gateway that is no Windows
            machine of the environment.

        .PARAMETER Cluster
            The cluster file, as Read-XmipToml reads it.

        .PARAMETER Name
            The cluster's name, as the file declares it (Get-XmipClusterName).

        .PARAMETER File
            The cluster file's path, each node's configuration sliced from it.

        .PARAMETER Technology
            msdsc or ansible: the template set that makes it all.

        .PARAMETER Hypervisor
            hyperv or libvirt, Get-XmipDeployHypervisor's.

        .PARAMETER Facts
            What this host gives the environment, Get-XmipDeployHost's.

        .PARAMETER Estate
            The estate's root.

        .PARAMETER Run
            The run folder, .local-work/deploy/<cluster>.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        $Cluster,

        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [string] $File,

        [Parameter(Mandatory)]
        [ValidateSet('msdsc', 'ansible')]
        [string] $Technology,

        [Parameter(Mandatory)]
        [string] $Hypervisor,

        [Parameter(Mandatory)]
        [hashtable] $Facts,

        [Parameter(Mandatory)]
        [string] $Estate,

        [Parameter(Mandatory)]
        [string] $Run
    )

    [string] $relative = ($Technology -eq 'msdsc') ?
    "deploy/dsc/msdsc/$Hypervisor/machine.dsc.yaml" :
    "deploy/dsc/ansible/roles/xmip_machine/tasks/$Hypervisor.yml"
    [string] $template = Join-Path -Path $Estate -ChildPath $relative
    if (-not (Test-Path -LiteralPath $template -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new(
            "REFUSED: $Technology has no template for the hypervisor '$Hypervisor': $template",
            $template)
    }
    $environment = Get-TomlValue -Node $Cluster -Name 'environment' -Default $null
    $images = Get-TomlValue -Node $environment -Name 'images' -Default $null
    $plan = $Facts['Plan'] ?? (Get-XmipDeployPlan -Cluster $Cluster -File $File)
    [hashtable] $proxy = $plan.Proxy
    [hashtable[]] $listed = $plan.Machines
    [string[]] $windows = @($listed | Where-Object { $_.family -eq 'Windows' } |
            ForEach-Object { $_.machine })
    Assert-XmipGuestFamily -Hypervisor $Hypervisor -Windows $windows
    $range = Get-XmipGuestRange -Facts $Facts -Listed $listed
    [string] $hostAddress = ConvertFrom-XmipDeployNumber -Number ($range.First + 1)
    for ([int] $index = 0; $index -lt $listed.Count; $index++) {
        $listed[$index]['address'] = ConvertFrom-XmipDeployNumber -Number (
            $range.First + 2 + $index)
    }
    [string] $controller = Get-TomlValue -Node $environment -Name 'domain_controller' -Default ''
    $named = $listed | Where-Object { $_.name -eq $controller } | Select-Object -First 1
    [string] $dnsServer = $named ? $named.address : $hostAddress
    [string] $environmentName = "Xmip-$Name"
    [string] $gateway = Get-TomlValue -Node $environment -Name 'gateway' -Default ''
    [bool] $online = @($listed | Where-Object { $_.online }).Count -gt 0
    [hashtable] $common = @{
        environment  = $environmentName
        root         = $Facts.Root
        secretPath   = $windows.Count -gt 0 -and $Hypervisor -ne 'proxmox' ? $Facts.Secret : ''
        linuxAccount = $Facts.LinuxAccount
        domainName   = Get-TomlValue -Node $environment -Name 'domain' -Default 'xmip.test'
        network      = @{
            name         = $environmentName
            bridge       = "virbr-$($Name.ToLowerInvariant())"
            prefix       = $Facts.Network
            gateway      = $hostAddress
            prefixLength = [int] $range.Length
            dnsServer    = $dnsServer
            enableNat    = $online -and -not $gateway
        }
    }
    if ($Hypervisor -eq 'proxmox' -and $Facts.Proxmox.bridge) {
        $common.network.bridge = $Facts.Proxmox.bridge
    }
    [hashtable[]] $machines = @(foreach ($machine in $listed) {
            [hashtable] $value = $common.Clone()
            $value['name'] = $machine.machine
            $value['address'] = $machine.address
            $value['description'] = $machine.description
            $value['network'] = $common.network.Clone()
            if (-not $machine.online) {
                $value['network']['gateway'] = ''
            }
            $value['image'] = ConvertTo-XmipTomlTable -Node (Get-TomlValue -Node $images -Name (
                    $machine.os))
            if ($Hypervisor -eq 'proxmox') {
                $value['proxmox'] = $Facts.Proxmox.guests[$machine.name]
            }
            else {
                $value['image']['path'] = $Facts.Images[$machine.os]
            }
            $value['memoryGB'] = [int] $machine.memory_gb
            [hashtable] $sized = @{ name = $machine.machine; memory_gb = $machine.memory_gb
                dynamic_memory = $machine.dynamic_memory
            }
            $value['dynamicMemory'] = Get-XmipDeployDynamicMemory -Machine $sized -Hypervisor (
                $Hypervisor) -Family $machine.family
            $value['cpu'] = [int] $machine.cpu
            $value['diskGB'] = [int] $machine.disk_gb
            $value['pool'] = $environmentName
            $value
        })
    # Witness first if configured, then Storage, then the file's
    # order: what the node steps install in.
    [hashtable[]] $nodes = @($plan.Nodes | ForEach-Object {
            @{ node = $_.name; machine = @{ name = $_.machine; address = $_.address
                    family = $_.family
                }
            }
        })
    [hashtable] $read = @{
        Name       = $environmentName
        Technology = $Technology
        Hypervisor = $Hypervisor
        Template   = Split-Path -Path $template -Parent
        Common     = $common
        Machines   = $machines
        Listed     = $listed
        Names      = @(Get-XmipDeployName -Listed $listed -Cluster $Name)
        NameServer = $named ?
        @{ name = $named.machine; address = $named.address; family = $named.family } : $null
        Nodes      = $nodes
        Placed     = $plan.Placed
        Bind       = $plan.Bind
        Listen     = $plan.Listen
        Cluster    = $Name
        File       = $File
        Sha256     = (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash.ToLowerInvariant()
        Host       = $Facts.WindowsHost
        Tools      = $Facts.Tools
    }
    if ($Hypervisor -eq 'proxmox') {
        $read.Host = $Facts.Proxmox.host
        $read.Snippets = $Facts.Proxmox.snippets
    }
    Add-XmipDeployDomain -Environment $environment -Read $read
    Add-XmipDeployGateway -Environment $environment -Read $read -Uplink $Facts.Uplink
    if ($nodes.Count -gt 0) {
        $read['Node'] = Get-XmipDeployNodeValue -Facts $Facts -Run $Run -Read $read
    }
    Add-XmipDeployFarEnd -Read $read -Facts $Facts
    Add-XmipDeployProxy -Read $read -Proxy $proxy
    return $read
}

function Get-XmipDeployNodeValue {
    <#
        .SYNOPSIS
            What every node of the environment is given: the cluster's file,
            this host's xmip-service that slices and signs it, the authority
            that signs and the folder of each node's certificate, the far
            ends its Send Ports put on, who holds which role, and the package for
            each family a node runs on.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Facts,

        [Parameter(Mandatory)]
        [string] $Run,

        [Parameter(Mandatory)]
        [hashtable] $Read
    )

    # The far ends a Send Port puts on, the receivers in their order, each
    # Receive Location listening on its node for the senders' push (ADR-0028,
    # amendment 2026-11-22).
    [hashtable] $given = @{
        configuration = $Read.File
        slicer        = $Facts.Slicer
        authority     = $Facts.Authority
        identity      = $Facts.Identity
        farEnd        = $Read.Bind
        listen        = $Read.Listen
        # Who holds which role on the nodes (Write-XmipDeployMembership).
        membership    = $Facts.Membership
        slices        = Join-Path -Path $Run -ChildPath 'slice'
    }
    [hashtable] $packages = @{ Linux = @{}; Windows = @{} }
    foreach ($family in @($Facts.Packages.Keys)) {
        [hashtable] $package = $Facts.Packages[$family].Clone()
        $package['file'] = 'xmip' + [IO.Path]::GetExtension($package.path)
        # The module libraries as one file, which msdsc sends beside the
        # package: a zip, empty where the cluster names none, written once the
        # run holds its lock (Invoke-XmipDeployStep).
        $package['archive'] = Join-Path -Path $Run -ChildPath (
            "modules-$($family.ToLowerInvariant()).zip")
        $packages[$family] = $package
    }
    $given['packages'] = $packages
    return $given
}

function New-XmipDeployModuleArchive {
    <#
        .SYNOPSIS
            The module libraries of each family's [packages.<family>]
            modules folder as the one zip its archive names, which msdsc
            sends beside the package and the node unpacks into its
            configuration folder; an empty zip where it names none. Written
            over what is there.

        .PARAMETER Packages
            The environment's packages, by family, as
            Get-XmipDeployEnvironment reads them.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Writes the run''s own file; Deploy-XmipEnvironment asks ShouldProcess')]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Packages
    )

    foreach ($package in @($Packages.Values | Where-Object { $_['archive'] })) {
        [object[]] $libraries = $package['modules'] ?
        @(Get-ChildItem -LiteralPath $package['modules'] -File) : @()
        [string] $folder = Split-Path -Path $package['archive'] -Parent
        $null = New-Item -ItemType Directory -Path $folder -Force
        $file = [System.IO.File]::Open($package['archive'], [System.IO.FileMode]::Create)
        $zip = [System.IO.Compression.ZipArchive]::new(
            $file, [System.IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($library in $libraries) {
                $null = [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                    $zip, $library.FullName, $library.Name)
            }
        }
        finally {
            $zip.Dispose()
            $file.Dispose()
        }
    }
}

function Get-XmipDeployName {
    <#
        .SYNOPSIS
            The names the environment adds to its machines' own: each node,
            each far end and each proxy at its machine's address, found by
            its own name (ADR-0028, amendment 2026-11-22), a proxy by the
            name the nodes' proxy settings give it (ADR-0079), and the
            cluster at every address that runs one of its nodes.

        .PARAMETER Listed
            The machines, Resolve-XmipDeployMachine's, each with its address.

        .PARAMETER Cluster
            The cluster's name.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [hashtable[]] $Listed,

        [Parameter(Mandatory)]
        [string] $Cluster
    )

    foreach ($machine in @($Listed | Where-Object { $_.kind -ne 'machine' })) {
        @{ name = $machine.name; addresses = @($machine.address) }
    }
    [string[]] $running = @($Listed | Where-Object { $_.kind -eq 'node' } |
            ForEach-Object { $_.address })
    if ($running.Count -gt 0) {
        @{ name = $Cluster; addresses = $running }
    }
}

function Get-XmipDeployHostLine {
    <#
        .SYNOPSIS
            The lines each node machine keeps in its hosts file: every node,
            far end and proxy by its name at its machine's address, since a
            node reaches each of them by name and its machine may ask no DNS
            server that knows them. The cluster's own name, at many
            addresses, is the DNS server's alone.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Read
    )

    [string[]] $lines = @($Read.Names | Where-Object { $_.name -cne $Read.Cluster } |
            ForEach-Object { "$($_.addresses[0]) $($_.name)" })
    return $lines -join "`n"
}

function Assert-XmipGuestFamily {
    <#
        .SYNOPSIS
            Check the provider against the configured Windows machines.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $Hypervisor,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Windows
    )

    if ($Hypervisor -eq 'libvirt' -and $windows.Count -gt 0) {
        throw [System.PlatformNotSupportedException]::new(
            "REFUSED: a Linux host makes no Windows machine yet, $($windows -join ', '): " +
            'their Administrator secret is read on Windows alone and PowerShell on Linux has ' +
            'no WinRM client (ADR-0015, the third amendment of 2026-11-22). A smaller plan is a ' +
            'smaller cluster file, its every machine AlmaLinux.')
    }
}

function Get-XmipGuestRange {
    <#
        .SYNOPSIS
            Reserve addresses for the host and all configured guests.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Facts,

        [Parameter(Mandatory)]
        [hashtable[]] $Listed
    )

    $range = ConvertTo-XmipDeployRange -Prefix $Facts.Network
    if ($range.First + $listed.Count + 2 -gt $range.Last) {
        throw [System.IO.InvalidDataException]::new(
            "REFUSED: $($Facts.Network) holds too few addresses for the host and " +
            "$($listed.Count) machines.")
    }
    return $range
}
