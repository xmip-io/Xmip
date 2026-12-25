# The site a deployed node's package is built as (deploy/package/README.md).
[string] $script:XmipDeploySite = 'personal-computer'

# The account each AlmaLinux machine's kickstart makes, which is given the
# environment's own SSH key: Xmip's choice, never asked.
[string] $script:XmipDeployLinuxAccount = 'xmip-admin'

function Get-XmipDeployHypervisor {
    <#
        .SYNOPSIS
            The kind of virtual machine this host makes: hyperv on Windows,
            libvirt (KVM) on Linux; refused in words on macOS, which has
            neither. The one answer Deploy-XmipEnvironment and
            Start-XmipTest -VirtualMachine both take (ADR-0015, amendment
            2026-11-25).

        .DESCRIPTION
            -Hypervisor overrides it for one case alone: Ansible's controller
            does not run on Windows, so a Windows host's Hyper-V machines are
            made by Ansible from WSL, a Linux guest, and the WSL command
            Deploy-XmipEnvironment names on Windows carries -Hypervisor
            hyperv. Microsoft DSC applies its documents on the machine it
            runs on, so msdsc takes the host's own kind alone.

        .PARAMETER Hypervisor
            The kind given, hyperv or libvirt; empty, the host's.

        .PARAMETER Technology
            msdsc or ansible: what makes the machines.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter()]
        [AllowEmptyString()]
        [string] $Hypervisor = '',

        [Parameter()]
        [string] $Technology = 'msdsc'
    )

    [string] $own = if ($IsWindows) { 'hyperv' } elseif ($IsLinux) { 'libvirt' } else { '' }
    if (-not $own) {
        throw [System.PlatformNotSupportedException]::new(
            'REFUSED: this host makes no virtual machine Xmip deploys: Hyper-V on ' +
            'Windows, or KVM through libvirt on Linux; macOS has neither.')
    }
    if (-not $Hypervisor -or $Hypervisor -eq $own) {
        return $own
    }
    if ($Hypervisor -eq 'proxmox') {
        if ($Technology -ne 'ansible' -or -not $IsLinux) {
            throw [System.PlatformNotSupportedException]::new(
                'REFUSED: Proxmox VE requires -Technology ansible on Linux or WSL.')
        }
        return 'proxmox'
    }
    if ($Hypervisor -eq 'hyperv' -and $IsLinux -and $Technology -eq 'ansible') {
        return 'hyperv'
    }
    throw [System.ArgumentException]::new(
        "REFUSED: this host makes $own virtual machines; -Hypervisor $Hypervisor is " +
        'taken only by Ansible from WSL, making a Windows host''s Hyper-V machines.')
}

function Get-XmipAccountFolder {
    <#
        .SYNOPSIS
            This account's own Xmip folder on this machine: Xmip in
            %LOCALAPPDATA% on Windows; elsewhere xmip in $XDG_STATE_HOME, or
            in ~/.local/state. The runtime keeps a cluster's authority there
            where no folder is named (runtime::signed::own_folder; ADR-0031,
            amendment 2026-11-25), and a deployment its images.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param()

    if ($IsWindows) {
        return Join-Path -Path $env:LOCALAPPDATA -ChildPath 'Xmip'
    }
    [string] $base = $env:XDG_STATE_HOME ? $env:XDG_STATE_HOME :
    (Join-Path -Path $HOME -ChildPath '.local/state')
    return Join-Path -Path $base -ChildPath 'xmip'
}

function Get-XmipDeployHost {
    <#
        .SYNOPSIS
            What this host gives an environment, each a default Xmip takes
            and a person gives only where it cannot choose (the owner,
            2026-11-25): the network, the disks' folder, the uplink, the
            images and tools, the build each machine is given, and what the
            private state keeps for it. Refused in words where one is not
            there, naming what makes it.

        .DESCRIPTION
            A fact given once, as a parameter of Deploy-XmipEnvironment, is
            kept in the private state (host.toml) and taken by every later
            run that gives none. Kept, given, then Xmip's own:

            - Network: a free private /24 on this host, 10.77.<n>.0/24, the
              first no address or route of the host overlaps.
            - Root: Hyper-V's folder of virtual hard disks, or libvirt's
              /var/lib/libvirt/images, with Xmip-<cluster>.
            - Uplink, where the cluster names a gateway: the host's one
              external switch (Hyper-V) or bridge (libvirt).
            - Images: each found under the image folder by its SHA-256, the
              folder images in the account's Xmip folder where none is
              given; the tools Microsoft DSC is brought with found there by
              the names and SHA-256 prerequisite.toml gives them.
            - The build of this tree, .local-work/package/<version>: each
              family's package, module libraries and far-end program, and
              this host's xmip-service, which slices and signs.
            - The private state's: the cluster's authority, each machine's
              certificate, the operator's certificate and, for Windows
              machines, the Administrator secret.

        .PARAMETER Cluster
            The cluster's name.

        .PARAMETER Content
            The cluster file, as Read-XmipToml reads it.

        .PARAMETER Machines
            The machines, as Resolve-XmipDeployMachine resolves them.

        .PARAMETER Hypervisor
            hyperv or libvirt (Get-XmipDeployHypervisor).

        .PARAMETER Technology
            msdsc or ansible.

        .PARAMETER Given
            What Deploy-XmipEnvironment was given: ImageFolder, DiskFolder,
            Uplink, WindowsHost, Mode and Operator, each where given.

        .PARAMETER Kept
            What the private state kept, Read-XmipDeployHost's.

        .PARAMETER Estate
            The estate's root.

        .PARAMETER State
            The private state's folder.

        .PARAMETER HostOnly
            Leave the independent media and build checks to the readiness report.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSReviewUnusedParameter', 'Given',
        Justification = 'Read in the script block $fact, which every fact is asked through')]
    param(
        [Parameter(Mandatory)]
        [string] $Cluster,

        [Parameter(Mandatory)]
        [AllowNull()]
        $Content,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [hashtable[]] $Machines,

        [Parameter(Mandatory)]
        [string] $Hypervisor,

        [Parameter(Mandatory)]
        [string] $Technology,

        [Parameter()]
        [System.Collections.IDictionary] $Given = @{},

        [Parameter()]
        [hashtable] $Kept = @{},

        [Parameter(Mandatory)]
        [string] $Estate,

        [Parameter(Mandatory)]
        [string] $State,

        [Parameter()]
        [switch] $HostOnly
    )

    [scriptblock] $fact = {
        param([string] $Name)
        if ($Given.Keys -contains $Name -and $Given[$Name]) { return $Given[$Name] }
        if ($Kept.Keys -contains $Name -and $Kept[$Name]) { return $Kept[$Name] }
        return $null
    }
    $environment = Get-TomlValue -Node $Content -Name 'environment' -Default $null
    [hashtable] $facts = @{
        Hashes       = $Kept.Contains('Hashes') ? $Kept['Hashes'] : @{}
        LinuxAccount = $script:XmipDeployLinuxAccount
        Authority    = Join-Path -Path $State -ChildPath 'authority'
        Identity     = Join-Path -Path $State -ChildPath 'identity'
        Operator     = ''
        Secret       = Join-Path -Path $State -ChildPath 'secret.xml'
        WindowsHost  = [string] (& $fact 'WindowsHost')
        Given        = @{}
    }
    $facts.Network = [string] (& $fact 'Network')
    if (-not $facts.Network) {
        $facts.Network = [string] (Get-TomlValue -Node $environment -Name 'network' -Default '')
    }
    if ($Hypervisor -eq 'proxmox') {
        $binding = if ($Given['ProxmoxSite']) {
            Read-XmipToml -Path $Given['ProxmoxSite']
        }
        else { $environment }
        $site = Get-TomlValue -Node $binding -Name 'proxmox' -Default $null
        $prefix = Get-TomlValue -Node $environment -Name 'network' -Default ''
        $facts.Network = Get-TomlValue -Node $site -Name 'network' -Default $prefix
        if (-not $facts.Network) {
            throw [System.IO.InvalidDataException]::new(
                'REFUSED: supply a routed subnet in proxmox.network or environment.network.')
        }
        $facts.Proxmox = Read-XmipProxmoxPlan -Environment $binding -Machines $Machines
    }
    elseif (-not $facts.Network) {
        $facts.Network = Get-XmipDeployFreeNetwork -Taken @(Get-XmipDeployHostPrefix)
    }
    [string] $disks = [string] (& $fact 'DiskFolder')
    if ($Hypervisor -eq 'proxmox') {
        $disks = $State
    }
    elseif (-not $disks) {
        $disks = Get-XmipDeployDiskRoot -Hypervisor $Hypervisor
    }
    $facts.Root = Join-Path -Path $disks -ChildPath "Xmip-$Cluster"
    $facts.Uplink = ''
    if (Get-TomlValue -Node $environment -Name 'gateway' -Default '') {
        if ($Hypervisor -eq 'proxmox') {
            $facts.Uplink = Get-TomlValue -Node $site -Name 'uplink' -Default ''
            if ($facts.Uplink -notmatch '^[a-zA-Z][a-zA-Z0-9_.-]{0,14}$' -or
                -not $facts.Proxmox.bridge -or $facts.Uplink -eq $facts.Proxmox.bridge) {
                throw [System.IO.InvalidDataException]::new(
                    'REFUSED: the gateway needs distinct proxmox.bridge and proxmox.uplink.')
            }
        }
        else {
            $facts.Uplink = Get-XmipDeployUplink -Given ([string] (& $fact 'Uplink')) -Hypervisor (
                $Hypervisor)
        }
    }
    if ($Technology -eq 'ansible' -and $Hypervisor -eq 'hyperv' -and -not $facts.WindowsHost) {
        throw [System.ArgumentException]::new(
            'REFUSED: Ansible makes Hyper-V machines from its controller, which reaches ' +
            'the Windows host at the address -WindowsHost names.')
    }
    # Installation mode and the shortcut belong only to this invocation.
    # An earlier test certificate on disk must not confer a production role.
    [string[]] $namedOperators = @(& $fact 'Operator' | Where-Object {
            $_ -and $_.Trim() -ne '*'
        })
    $facts.Operators = $namedOperators
    if ($Given['Mode'] -in 'Development', 'Test' -and
        @($Given['Operator'] | ForEach-Object { ([string] $_).Trim() }) -contains '*') {
        $facts.Operator = Join-Path -Path $State -ChildPath 'operator'
        [string] $subject = "CN=$([Environment]::UserName)"
        $facts.Operators = @($subject) + @($namedOperators | Where-Object { $_ -ne $subject })
    }
    if ($namedOperators.Count -gt 0) {
        $facts.Given['Operator'] = $namedOperators
    }
    [string] $images = [string] (& $fact 'ImageFolder')
    if (-not $images) {
        $images = Join-Path -Path (Get-XmipAccountFolder) -ChildPath 'images'
    }
    $facts.ImageFolder = $images
    foreach ($key in 'ImageFolder', 'DiskFolder', 'Uplink', 'WindowsHost') {
        $named = & $fact $key
        if ($named) {
            $facts.Given[$key] = $named
        }
    }
    $facts.Given['Network'] = $facts.Network
    if ($HostOnly) {
        return $facts
    }
    if ($Hypervisor -eq 'proxmox') {
        $facts.Images = @{}
        $facts.Tools = @{}
    }
    else {
        Add-XmipDeployImage -Facts $facts -Content $environment -Machines $Machines -Technology (
            $Technology) -Estate $Estate
    }
    Add-XmipDeployBuild -Facts $facts -Content $Content -Machines $Machines -Estate $Estate
    return $facts
}

function Read-XmipDeployHost {
    <#
        .SYNOPSIS
            The host facts the private state kept, host.toml, as
            Get-XmipDeployHost takes them: each by its parameter's name, and
            the images' SHA-256 already read, by path; empty where none is
            kept.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [string] $Folder
    )

    [string] $path = Join-Path -Path $Folder -ChildPath 'host.toml'
    [hashtable] $kept = @{ Hashes = @{} }
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        return $kept
    }
    $read = Read-XmipToml -Path $path
    foreach ($key in 'Network', 'ImageFolder', 'DiskFolder', 'Uplink', 'WindowsHost') {
        $kept[$key] = [string] (Get-TomlValue -Node $read -Name $key -Default '')
    }
    $kept['Operator'] = @(Get-TomlValue -Node $read -Name 'Operator' -Default @())
    $hashes = Get-TomlValue -Node $read -Name 'Hashes' -Default $null
    foreach ($file in @(Get-TomlKey -Node $hashes)) {
        $hash = Get-TomlValue -Node $hashes -Name $file
        $kept.Hashes[$file] = ConvertTo-XmipTomlTable -Node $hash
    }
    return $kept
}

function Write-XmipDeployHost {
    <#
        .SYNOPSIS
            Keeps in the private state, host.toml, each host fact given or
            chosen, so a later run takes it unasked, and the images'
            SHA-256 read, so an image's gigabytes are read once.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Folder,

        [Parameter(Mandatory)]
        [hashtable] $Facts
    )

    [Collections.Specialized.OrderedDictionary] $kept = [ordered] @{}
    foreach ($key in @($Facts.Given.Keys | Sort-Object)) {
        $kept[$key] = $Facts.Given[$key]
    }
    $kept['Hashes'] = $Facts.Hashes
    Write-XmipToml -Path (Join-Path -Path $Folder -ChildPath 'host.toml') -Value $kept
}
