function New-XmipDeploymentMedia {
    <#
        .SYNOPSIS
            Prepare local software for screening and offline transfer.

        .DESCRIPTION
            Plans against a saved cluster. Never downloads, installs, loads an image or
            activates software. Keeps the configuration, identities and Party Secrets at
            their site. The returned manifest digest must travel by a trusted route.

        .PARAMETER Path
            A saved cluster file.

        .PARAMETER Model
            The deployment models to include. Shared artifacts are copied once.

        .PARAMETER Destination
            A new folder below an existing directory. Existing folders are refused.

        .PARAMETER PlanOnly
            List required local inputs without creating media.

        .PARAMETER ImageFolder
            Root containing screened ISO images and guest tool archives.

        .PARAMETER ArchiveDirectory
            Separate folder of PowerShell and DSC archives. Defaults to ImageFolder.

        .PARAMETER Stock
            Supplemental software tree mirroring the relative paths in the plan.
            An exact match takes precedence over a local build.

        .PARAMETER Supplies
            A local TOML inventory of additional site software and expected digests.

        .PARAMETER Technology
            Guest orchestrator, msdsc or ansible.

        .PARAMETER Hypervisor
            Guest provider. Defaults to the controller's own provider.

        .PARAMETER ProxmoxSite
            Separate Proxmox site bindings. These stay at the site.

        .EXAMPLE
            New-XmipDeploymentMedia -Path ./site.xmip -Model Processes -PlanOnly

        .EXAMPLE
            New-XmipDeploymentMedia -Path ./site.xmip -Model Processes -Destination ./transfer
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Write')]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [ValidateSet('Processes', 'Containers', 'VirtualMachines', 'ExistingMachines')]
        [string[]] $Model,

        [Parameter(Mandatory, ParameterSetName = 'Write')]
        [string] $Destination,

        [Parameter(Mandatory, ParameterSetName = 'Plan')]
        [switch] $PlanOnly,

        [Parameter()]
        [string] $ImageFolder,

        [Parameter()]
        [string] $ArchiveDirectory,

        [Parameter()]
        [string] $Stock,

        [Parameter()]
        [string] $Supplies,

        [Parameter()]
        [ValidateSet('msdsc', 'ansible')]
        [string] $Technology = 'msdsc',

        [Parameter()]
        [ValidateSet('hyperv', 'libvirt', 'proxmox')]
        [string] $Hypervisor = '',

        [Parameter()]
        [string] $ProxmoxSite
    )

    $ErrorActionPreference = 'Stop'
    $file = Get-Item -LiteralPath $Path
    if ($file.PSIsContainer -or $file.Extension -ne '.xmip') {
        throw [ArgumentException]::new('Select one saved .xmip cluster file.')
    }
    Import-XmipOperatorModule -NoBuild
    $initial = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    $null = Get-XmipClusterName -Path $file.FullName -RequireCluster
    $content = Read-XmipToml -Path $file.FullName
    $layout = Get-XmipSystemTestLayout
    $provider = ''
    $plan = $null
    if ($Model -contains 'VirtualMachines') {
        $provider = Get-XmipDeployHypervisor -Hypervisor $Hypervisor -Technology $Technology
    }
    if ($ProxmoxSite -and $provider -ne 'proxmox') {
        throw [ArgumentException]::new('Use Proxmox bindings only for a Proxmox site.')
    }
    if ($Model -contains 'VirtualMachines' -or $Model -contains 'ExistingMachines' -or
        $Model -contains 'Containers') {
        $plan = Get-XmipDeployPlan -Cluster $content -File $file.FullName
        if (-not $plan.Nodes.Count) { throw [IO.InvalidDataException]::new('No nodes placed.') }
    }
    $request = @{
        Archives   = $ArchiveDirectory
        Layout     = $layout
        Models     = @($Model | Sort-Object -Unique)
        Content    = $content
        File       = $file.FullName
        Plan       = $plan
        Provider   = $provider
        Site       = $ProxmoxSite
        Technology = $Technology
        Stock      = $Stock
        Supplies   = $Supplies ? (Get-Item -LiteralPath $Supplies).FullName : ''
        Images     = $ImageFolder ? $ImageFolder : (Join-Path (Get-XmipAccountFolder) 'images')
    }
    $rows = @(Get-XmipMediaPlan -Request $request)
    if ($PlanOnly) { return $rows }
    $missing = @($rows | Where-Object State -EQ Blocked)
    if ($missing.Count) {
        $details = ($missing | ForEach-Object { $_.Relative }) -join [Environment]::NewLine
        throw [IO.FileNotFoundException]::new("Supply all missing inputs first.`n$details")
    }
    $final = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
    if (Test-Path -LiteralPath $final) {
        throw [IO.IOException]::new('Select a new destination. Existing media are preserved.')
    }
    $parent = Split-Path -Path $final -Parent
    if (-not [IO.Directory]::Exists($parent)) {
        throw [IO.DirectoryNotFoundException]::new('Choose an existing parent directory.')
    }
    if (-not $PSCmdlet.ShouldProcess($final, 'Stage local software for security screening')) {
        return
    }

    $cargo = Read-XmipToml -Path (Join-Path $layout.Root 'Cargo.toml')
    $package = Get-TomlValue -Node $cargo -Name 'package'
    $manifest = [ordered]@{
        format        = 1
        version       = [string] (Get-TomlValue -Node $package -Name 'version')
        prepared_utc  = [datetime]::UtcNow.ToString('o')
        controller    = $IsWindows ? 'Windows' : 'Linux'
        architecture  = [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
        models        = $request.Models
        provider      = $provider
        technology    = $provider ? $Technology : ''
        design_sha256 = $initial
    }
    $temporary = Join-Path $parent ('.xmip-media-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -Path $temporary -ItemType Directory
    try {
        $manifest.artifacts = @(foreach ($row in $rows) {
                Copy-XmipMediaArtifact -Row $row -Folder $temporary -Confirm:$false
            })
        if ($manifest.artifacts.Count -ne $rows.Count) {
            throw [IO.IOException]::new('Incomplete software inventory.')
        }
        if ($initial -ne (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash) {
            throw [IO.IOException]::new('The design changed during preparation. Run again.')
        }
        $index = Join-Path $temporary 'media.toml'
        Write-XmipToml -Path $index -Value $manifest -NoClobber
        $hash = (Get-FileHash -LiteralPath $index -Algorithm SHA256).Hash
        $result = Test-XmipDeploymentMedia -Path $temporary -ManifestSha256 $hash -Design (
            $file.FullName)
        [IO.Directory]::Move($temporary, $final)
        $result.Path = $final
        return $result
    }
    finally {
        if ([IO.Directory]::Exists($temporary) -and
            [IO.Path]::GetDirectoryName($temporary) -eq $parent -and
            [IO.Path]::GetFileName($temporary) -match '^\.xmip-media-[0-9a-f]{32}$') {
            [IO.Directory]::Delete($temporary, $true)
        }
    }
}

function Copy-XmipMediaArtifact {
    <#
        .SYNOPSIS
            Copy one artifact at a time and bind the actual bytes to the inventory.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [pscustomobject] $Row,

        [Parameter(Mandatory)]
        [string] $Folder
    )

    $path = Join-Path $Folder $Row.Relative
    if (-not $PSCmdlet.ShouldProcess($path, 'Copy software')) { return }
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
    $origin = ''
    if ($Row.Kind -eq 'Container') {
        $tool = Get-XmipContainerTool
        $null = Invoke-XmipContainerTool -Tool $tool -Argument @(
            'image', 'save', '--output', $path, $Row.Source)
        $origin = $Row.Source
    }
    else {
        $origin = $Row.Provenance
        [IO.File]::Copy($Row.Source, $path, $false)
        if ($Row.Kind -eq 'Tool') { $origin = 'prerequisite.toml' }
        if ($Row.Kind -eq 'Image') { $origin = 'environment.images' }
        if ($Row.Kind -eq 'Site') { $origin = $Row.Origin }
    }
    $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    if ($Row.Expected -and $Row.Expected -ne $hash) {
        throw [IO.InvalidDataException]::new("Digest mismatch for $($Row.Relative).")
    }
    $record = @{
        file   = $Row.Relative
        kind   = $Row.Kind
        origin = $origin
        bytes  = (Get-Item -LiteralPath $path).Length
        sha256 = $hash
    }
    if ($Row.Kind -eq 'Site') { $record.version = $Row.Version }
    return $record
}
