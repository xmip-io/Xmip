function Get-XmipMachineReadiness {
    <#
        .SYNOPSIS
            Check infrastructure without taking the deployment lock or writing private state.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Context,

        [Parameter(Mandatory)]
        [hashtable] $Plan,

        [Parameter(Mandatory)]
        $Content,

        [Parameter(Mandatory)]
        [string] $Estate,

        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Given,

        [Parameter(Mandatory)]
        [string] $Technology,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Hypervisor,

        [Parameter(Mandatory)]
        [string] $Mode
    )

    $cluster = $Context.Cluster
    $machines = $Plan.Machines
    $kept = @{}
    $folder = ''
    if ($cluster) {
        try {
            Assert-XmipDeploymentAccess -Cluster $cluster -Mode $Mode
            Get-XmipReadinessRow -Context $Context -Check 'Access' -State Passed -Detail (
                "Deployment access checked in $Mode.")
            $run = Get-XmipDeployRunFolder -Cluster $cluster
            $folder = Get-XmipDeployStateFolder -Name $cluster -Run $run
            $kept = Read-XmipDeployHost -Folder $folder
            Get-XmipIdentityReadiness -Context $Context -Plan $Plan -Folder $folder
        }
        catch {
            $folder = ''
            Get-XmipReadinessRow -Context $Context -Check 'State' -State Blocked -Detail (
                'Verify Administrator membership and access to the private deployment state.')
        }
    }
    else {
        Get-XmipReadinessRow -Context $Context -Check 'State' -State Unverified -Detail (
            'Verify cluster identity before checking permissions and certificates.')
    }
    try {
        $packages = @{}
        Add-XmipDeployBuild -Facts $packages -Content $Content -Machines $machines -Estate $Estate
        foreach ($family in $packages.Packages.Keys) {
            $folderPath = $packages.Packages[$family]['modules']
            if ($folderPath) {
                [hashtable] $library = @{ Family = $family; Folder = $folderPath }
                Get-XmipLibraryReadiness -Context $Context -Content $Content @library
            }
        }
        Get-XmipReadinessRow -Context $Context -Check 'Packages' -State Passed -Detail (
            'Node packages, endpoint programs and slicer are present.')
    }
    catch {
        Get-XmipReadinessRow -Context $Context -Check 'Packages' -State Blocked -Detail (
            'Stage the node packages, modules, external test binaries and controller slicer.')
    }
    if ($Context.Model -eq 'ExistingMachines') {
        Get-XmipReadinessRow -Context $Context -Check 'Target inventory' -State Unverified -Detail (
            'Check host capacity, OS, service identities and remote access on existing machines.')
        return
    }

    $environment = Get-TomlValue -Node $Content -Name 'environment'
    try {
        $kind = Get-XmipDeployHypervisor -Hypervisor $Hypervisor -Technology $Technology
        if (($Given['ProxmoxSite'] -and $kind -ne 'proxmox') -or
            ($Technology -eq 'ansible' -and $IsWindows)) {
            throw [ArgumentException]::new()
        }
        Get-XmipReadinessRow -Context $Context -Check 'Controller' -State Passed -Detail (
            "$kind with $Technology")
    }
    catch {
        Get-XmipReadinessRow -Context $Context -Check 'Controller' -State Blocked -Detail (
            'Use a supported host. Proxmox requires a Linux Ansible controller.')
        return
    }
    $remote = $kind -eq 'proxmox' -or ($kind -eq 'hyperv' -and -not $IsWindows)
    $tools = @($Technology -eq 'ansible' ? 'ansible-playbook' : 'dsc')
    if (-not $remote) {
        $tools += $kind -eq 'hyperv' ? 'Get-VMHost' : 'virsh'
    }
    foreach ($tool in $tools) {
        if (Get-Command -Name $tool -ErrorAction Ignore) {
            Get-XmipReadinessRow -Context $Context -Check $tool -State Passed -Detail (
                'Available on the controller.')
        }
        else {
            Get-XmipReadinessRow -Context $Context -Check $tool -State Blocked -Detail (
                "Install $tool on the controller.")
        }
    }
    if ($kind -eq 'hyperv' -and $IsWindows -and -not (Test-XmipDeployElevated)) {
        Get-XmipReadinessRow -Context $Context -Check 'Elevation' -State Blocked -Detail (
            'Run Hyper-V deployment from an elevated PowerShell session.')
    }
    try {
        $windows = @($machines | Where-Object family -EQ Windows | ForEach-Object { $_.machine })
        Assert-XmipGuestFamily -Hypervisor $kind -Windows $windows
        Get-XmipReadinessRow -Context $Context -Check 'Guests' -State Passed -Detail (
            "$($machines.Count) machines for $kind.")
    }
    catch {
        Get-XmipReadinessRow -Context $Context -Check 'Guests' -State Blocked -Detail (
            'This libvirt deployment requires Linux guests. Review the selected images.')
    }
    Get-XmipCapacityReadiness -Context $Context -Machines $machines -Kind $kind -Remote $remote
    if ($kind -ne 'proxmox') {
        $images = $Given['ImageFolder'] ?? $kept['ImageFolder'] ??
        (Join-Path (Get-XmipAccountFolder) 'images')
        try {
            $media = @{ ImageFolder = $images; Hashes = @{} }
            $missing = [Collections.Generic.List[string]]::new()
            Add-XmipDeployImage -Facts $media -Content $environment -Machines $machines -Estate (
                $Estate) -Technology $Technology -Missing $missing -ArchiveDirectory (
                $Given['ArchiveDirectory'])
            foreach ($gap in $missing) {
                Get-XmipReadinessRow -Context $Context -Check 'Media' -State Blocked -Detail $gap
            }
            if (-not $missing.Count) {
                Get-XmipReadinessRow -Context $Context -Check 'Media' -State Passed -Detail (
                    'Installation media match their hashes.')
            }
        }
        catch {
            $detail = $_.Exception.Message
            if ($detail -notlike 'REFUSED:*') { $detail = 'Check the screened image folder.' }
            Get-XmipReadinessRow -Context $Context -Check 'Media' -State Blocked -Detail $detail
        }
    }
    else {
        Get-XmipReadinessRow -Context $Context -Check 'Templates' -State Unverified -Detail (
            'Confirm approved template IDs, guest initialization and SSH trust on the host.')
    }
    try {
        # HostOnly never opens the calculated state paths. Use a neutral placeholder
        # while access is unverified so site and subnet checks can still run.
        $hosted = @{
            Cluster    = $folder ? $cluster : 'preview'
            State      = $folder ? $folder : $Estate
            Content    = $Content
            Machines   = $machines
            Hypervisor = $kind
            Technology = $Technology
            Given      = $Given
            Kept       = $kept
            Estate     = $Estate
        }
        $facts = Get-XmipDeployHost @hosted -HostOnly
        $null = Get-XmipGuestRange -Facts $facts -Listed $machines
        if (-not $remote -and $facts.Uplink -and
            $facts.Uplink -notin @(Get-XmipDeployHostSwitch -Hypervisor $kind)) {
            throw [InvalidOperationException]::new('REFUSED: select an existing external uplink.')
        }
        Get-XmipReadinessRow -Context $Context -Check 'Host plan' -State Passed -Detail (
            "Address space for $($machines.Count) guests on $($facts.Network).")
    }
    catch {
        $detail = $_.Exception.Message
        if ($detail -notlike 'REFUSED:*') {
            $detail = 'Check site bindings, disk location, subnet and external switch or bridge.'
        }
        Get-XmipReadinessRow -Context $Context -Check 'Host plan' -State Blocked -Detail $detail
    }
}

function Get-XmipCapacityReadiness {
    <#
        .SYNOPSIS
            Compare configured guest memory with this host only for local providers.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseCompatibleCmdlets', '',
        Justification = 'Get-CimInstance is called only on Windows. Linux reads MemAvailable.')]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Context,

        [Parameter(Mandatory)]
        [hashtable[]] $Machines,

        [Parameter(Mandatory)]
        [string] $Kind,

        [Parameter(Mandatory)]
        [bool] $Remote
    )

    [double] $startup = 0
    [double] $minimum = 0
    [double] $disks = 0
    try {
        foreach ($guest in $Machines) {
            $dynamic = Get-XmipDeployDynamicMemory -Machine $guest -Hypervisor $Kind -Family (
                $guest.family)
            $boot = $Kind -eq 'proxmox' -and $dynamic.Count ? $dynamic.maximumMB / 1024 :
            $guest.memory_gb
            $startup += $boot
            $minimum += $dynamic.Count ? $dynamic.minimumMB / 1024 : $boot
            $disks += $guest.disk_gb
        }
    }
    catch {
        Get-XmipReadinessRow -Context $Context -Check 'Memory' -State Blocked -Detail (
            'Check guest memory ranges and balloon support for this provider.')
        return
    }
    $demand = "Guest memory in GiB, minimum $minimum, startup $startup."
    Get-XmipReadinessRow -Context $Context -Check 'Virtual disks' -State Unverified -Detail (
        "$disks GiB logical capacity. Verify physical space and thin provisioning on the host.")
    if ($Remote) {
        Get-XmipReadinessRow -Context $Context -Check 'Memory' -State Unverified -Detail (
            "$demand Verify on the VM host.")
        return
    }
    try {
        if ($IsWindows) {
            $free = (Get-CimInstance -ClassName Win32_OperatingSystem).FreePhysicalMemory * 1KB
        }
        else {
            $line = Select-String -LiteralPath '/proc/meminfo' -Pattern '^MemAvailable:\s+(\d+)'
            $free = [long] $line.Matches[0].Groups[1].Value * 1KB
        }
        if ($free -le 0) { throw [InvalidOperationException]::new() }
        $available = [math]::Round($free / 1GB, 2)
        $state = if ($free -lt $minimum * 1GB) { 'Blocked' }
        elseif ($free -lt $startup * 1GB) { 'Unverified' }
        else { 'Passed' }
        Get-XmipReadinessRow -Context $Context -Check 'Memory' -State $state -Detail (
            "$demand $available GiB available now. Allow for host overhead.")
    }
    catch {
        Get-XmipReadinessRow -Context $Context -Check 'Memory' -State Unverified -Detail (
            "$demand Check current host capacity.")
    }
}

function Get-XmipIdentityReadiness {
    <#
        .SYNOPSIS
            Inspect public certificates only and check that companion files exist.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Context,

        [Parameter(Mandatory)]
        [hashtable] $Plan,

        [Parameter(Mandatory)]
        [string] $Folder
    )

    $pending = 0
    foreach ($target in @($Plan.Nodes) + @($Plan.FarEnds)) {
        $name = $target.name
        if ($name -in '.', '..' -or $name -match '[/\\:]') {
            Get-XmipReadinessRow -Context $Context -Check 'Identity' -State Blocked -Detail (
                'Check the machine name.')
            continue
        }
        $directory = Join-Path $Folder "identity/$name"
        $path = Join-Path $directory 'node.pem'
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            $pending++
            continue
        }
        try {
            $pem = [IO.File]::ReadAllText($path)
            $cert = [Security.Cryptography.X509Certificates.X509Certificate2]::CreateFromPem($pem)
            try {
                $now = [datetime]::Now
                if ($cert.NotBefore -gt $now -or $cert.NotAfter -le $now) {
                    throw [InvalidOperationException]::new()
                }
                foreach ($part in 'anchors.pem', 'node.key') {
                    if (-not (Test-Path -LiteralPath (Join-Path $directory $part) -PathType Leaf)) {
                        throw [IO.FileNotFoundException]::new()
                    }
                }
            }
            finally { $cert.Dispose() }
            Get-XmipReadinessRow -Context $Context -Check "Identity $name" -State Passed -Detail (
                'Files present, dates valid.')
        }
        catch {
            Get-XmipReadinessRow -Context $Context -Check "Identity $name" -State Blocked -Detail (
                'Renew the certificate or restore its companion files.')
        }
    }
    if ($pending) {
        Get-XmipReadinessRow -Context $Context -Check 'Identity' -State Unverified -Detail (
            "$pending identities await provisioning. Verify trust after issuance.")
    }
}
