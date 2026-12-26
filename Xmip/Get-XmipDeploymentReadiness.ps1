function Get-XmipDeploymentReadiness {
    <#
        .SYNOPSIS
            Check a saved cluster on this controller before creating any infrastructure.

        .DESCRIPTION
            Returns one row per check. Blocked needs a correction. Unverified needs
            evidence from the target. Passed covers only the named check. No build,
            image pull, remote probe, certificate issuance or deployment is attempted.

        .PARAMETER Path
            One saved .xmip cluster file.

        .PARAMETER Model
            Processes, Containers, VirtualMachines or ExistingMachines. Defaults to
            all four. ExistingMachines includes physical hosts and existing VMware guests.

        .PARAMETER Hypervisor
            Hyper-V (hyperv), libvirt or proxmox. Defaults to the local VM provider.

        .PARAMETER Technology
            The virtual machine orchestrator. Proxmox requires ansible.

        .PARAMETER ProxmoxSite
            Site TOML with approved templates, network and VM IDs.

        .PARAMETER ImageFolder
            Screened local installation media, as for Deploy-XmipEnvironment.

        .PARAMETER ArchiveDirectory
            Optional separate source of PowerShell and DSC archives for media preparation.

        .PARAMETER DiskFolder
            VM disk destination on the host.

        .PARAMETER Uplink
            External switch or bridge for a configured gateway.

        .PARAMETER WindowsHost
            Windows host used by the Linux Ansible controller.

        .PARAMETER Mode
            Installed by default. Development and Test follow the installer access rules.

        .EXAMPLE
            Get-XmipDeploymentReadiness -Path ./site.xmip | Format-Table -Wrap
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string] $Path,

        [Parameter()]
        [ValidateSet('Processes', 'Containers', 'VirtualMachines', 'ExistingMachines')]
        [string[]] $Model = @('Processes', 'Containers', 'VirtualMachines', 'ExistingMachines'),

        [Parameter()]
        [ValidateSet('hyperv', 'libvirt', 'proxmox')]
        [string] $Hypervisor = '',

        [Parameter()]
        [ValidateSet('msdsc', 'ansible')]
        [string] $Technology = 'msdsc',

        [Parameter()]
        [string] $ProxmoxSite,

        [Parameter()]
        [string] $ImageFolder,

        [Parameter()]
        [string] $ArchiveDirectory,

        [Parameter()]
        [string] $DiskFolder,

        [Parameter()]
        [string] $Uplink,

        [Parameter()]
        [string] $WindowsHost,

        [Parameter()]
        [ValidateSet('Installed', 'Development', 'Test')]
        [string] $Mode = 'Installed'
    )

    $ErrorActionPreference = 'Stop'
    $file = $Path
    $cluster = ''
    $context = @{ Model = 'Shared'; File = $file; Cluster = '' }
    try {
        $item = Get-Item -LiteralPath $Path
        if ($item.PSIsContainer -or $item.Extension -ne '.xmip') {
            throw [ArgumentException]::new()
        }
        $file = $item.FullName
        $context.File = $file
        $content = Read-XmipToml -Path $file
    }
    catch {
        Get-XmipReadinessRow -Context $context -Check 'Design' -State Blocked -Detail (
            'Select one readable TOML cluster file.')
        return
    }

    try {
        Import-XmipOperatorModule -NoBuild
        $cluster = Get-XmipClusterName -Path $file -RequireCluster
        if ($cluster -in '.', '..' -or $cluster -match '[/\\:]') {
            throw [InvalidOperationException]::new()
        }
        $context.Cluster = $cluster
        Get-XmipReadinessRow -Context $context -Check 'Cluster' -State Passed -Detail $cluster
    }
    catch {
        Get-XmipReadinessRow -Context $context -Check 'Cluster' -State Blocked -Detail (
            'Check the cluster design and provide the matching Xmip operator module.')
    }
    $layout = Get-XmipSystemTestLayout
    try {
        $volume = (Get-Item -LiteralPath $layout.Root).PSDrive
        $free = [math]::Round($volume.Free / 1GB, 2)
        $cores = [Environment]::ProcessorCount
        Get-XmipReadinessRow -Context $context -Check 'Capacity' -State Unverified -Detail (
            "$cores logical processors, $free GiB free on the workspace volume. " +
            'Check workload requirements and the target storage separately.')
    }
    catch {
        Get-XmipReadinessRow -Context $context -Check 'Capacity' -State Unverified -Detail (
            'Check local CPU and workspace disk capacity.')
    }
    $plan = $null
    try {
        $plan = Get-XmipDeployPlan -Cluster $content -File $file
        if (-not $plan.Nodes.Count) { throw [InvalidOperationException]::new() }
        Get-XmipReadinessRow -Context $context -Check 'Workloads' -State Passed -Detail (
            "$($plan.Nodes.Count) nodes, $($plan.FarEnds.Count) external test endpoints.")
    }
    catch {
        $plan = $null
        Get-XmipReadinessRow -Context $context -Check 'Workloads' -State Blocked -Detail (
            'Review machine placement, roles, images and referenced proxy files.')
    }
    foreach ($choice in @($Model | Select-Object -Unique)) {
        $context.Model = $choice
        if ($choice -in 'Processes', 'Containers') {
            if (-not ($IsWindows -or $IsLinux)) {
                Get-XmipReadinessRow -Context $context -Check 'Runtime' -State Blocked -Detail (
                    'Run Xmip nodes on Windows or Linux.')
            }
            try {
                $service = Get-XmipSystemTestServicePath -Layout $layout
                if (-not (Test-Path -LiteralPath $service -PathType Leaf)) {
                    throw [IO.FileNotFoundException]::new()
                }
                Get-XmipReadinessRow -Context $context -Check Service -State Passed -Detail $service
            }
            catch {
                Get-XmipReadinessRow -Context $context -Check Service -State Blocked -Detail (
                    'Build the controller service using the System Test profile.')
            }
            $programs = @('Roll')
            if ($choice -eq 'Processes') { $programs += 'Cluster', 'Node' }
            if ($plan -and $plan.FarEnds.Count) { $programs += 'External' }
            foreach ($program in $programs) {
                $binary = $layout.$program
                if (Test-Path -LiteralPath $binary -PathType Leaf) {
                    Get-XmipReadinessRow -Context $context -Check $program -State Passed -Detail (
                        $binary)
                }
                else {
                    Get-XmipReadinessRow -Context $context -Check $program -State Blocked -Detail (
                        "Build $binary.")
                }
            }
            if ($choice -eq 'Containers') {
                Get-XmipContainerReadiness -Context $context -Content $content -Estate $layout.Root
            }
            else {
                [hashtable] $library = @{
                    Family = $IsWindows ? 'Windows' : 'Linux'
                    Folder = $layout.Examples
                }
                Get-XmipLibraryReadiness -Context $context -Content $content @library
            }
        }
        elseif ($plan) {
            $request = @{
                Context    = $context
                Plan       = $plan
                Content    = $content
                Estate     = $layout.Root
                Given      = $PSBoundParameters
                Technology = $Technology
                Hypervisor = $Hypervisor
                Mode       = $Mode
            }
            Get-XmipMachineReadiness @request
        }
        else {
            Get-XmipReadinessRow -Context $context -Check 'Plan' -State Blocked -Detail (
                'Resolve the shared workload check.')
        }
        Get-XmipReadinessRow -Context $context -Check 'Connectivity' -State Unverified -Detail (
            'Run Permission, Firewall & Proxy from the intended hosts to verify access.')
    }
}

function Get-XmipReadinessRow {
    <#
        .SYNOPSIS
            Keep the evidence scoped to its cluster and deployment model.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [hashtable] $Context,

        [Parameter(Mandatory, Position = 1)]
        [string] $Check,

        [Parameter(Mandatory, Position = 2)]
        [ValidateSet('Passed', 'Blocked', 'Unverified')]
        [string] $State,

        [Parameter(Mandatory, Position = 3)]
        [string] $Detail
    )

    [pscustomobject]@{
        Model   = $Context.Model
        Check   = $Check
        State   = $State
        Detail  = $Detail
        Cluster = $Context.Cluster
        File    = $Context.File
    }
}

function Get-XmipContainerReadiness {
    <#
        .SYNOPSIS
            Inspect local images only. Never pull a missing image.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Context,

        [Parameter(Mandatory)]
        $Content,

        [Parameter(Mandatory)]
        [string] $Estate
    )

    try {
        $tool = Get-XmipContainerTool
        Get-XmipReadinessRow -Context $Context -Check 'Engine' -State Passed -Detail $tool
    }
    catch {
        Get-XmipReadinessRow -Context $Context -Check 'Engine' -State Blocked -Detail (
            'Install WSL containers or Linux Podman.')
        $tool = ''
    }
    try {
        $image = Get-XmipContainerImage -Content $Content -File $Context.File
        if ($image -match '^[-@]|\s|@.*@') { throw [ArgumentException]::new() }
        if ($tool) {
            $null = Invoke-XmipContainerTool -Tool $tool -Argument @('image', 'inspect', $image)
            Get-XmipReadinessRow -Context $Context -Check 'Local image' -State Passed -Detail (
                'The configured image is local.')
        }
        else {
            Get-XmipReadinessRow -Context $Context -Check 'Local image' -State Unverified -Detail (
                'Check after engine setup.')
        }
    }
    catch {
        Get-XmipReadinessRow -Context $Context -Check 'Local image' -State Blocked -Detail (
            'Check environment.container.image and stage the approved image in the local engine.')
    }
    try {
        $built = Get-XmipContainerBuild -Estate $Estate -Content $Content
        Get-XmipLibraryReadiness -Context $Context -Content $Content -Family Linux -Folder (
            $built.Modules)
        Get-XmipReadinessRow -Context $Context -Check 'Build' -State Passed -Detail (
            'Linux service and endpoint binaries are present.')
    }
    catch {
        Get-XmipReadinessRow -Context $Context -Check 'Build' -State Blocked -Detail (
            'Stage Linux binaries and required modules.')
    }
}
