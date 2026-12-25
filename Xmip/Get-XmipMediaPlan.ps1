function Get-XmipMediaPlan {
    <#
        .SYNOPSIS
            List the software needed by selected models. A missing input is a row.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Request
    )

    $layout = $Request.Layout
    $content = $Request.Content
    $models = $Request.Models
    $local = $IsWindows ? 'Windows' : 'Linux'
    $root = $layout.Root
    $stock = $Request.Stock
    $plan = $Request.Plan
    $needsGuests = $models -contains 'VirtualMachines'
    $installed = $needsGuests -or $models -contains 'ExistingMachines'
    $containers = $models -contains 'Containers'
    $records = [ordered]@{}

    # Use the same relative package layout as the builder. Never enumerate a
    # whole build directory or include a signed slice, cluster file or identity.
    $add = {
        param($Source, $Relative, $Kind, $Pin = '')
        $relative = $Relative.Replace('\', '/')
        Assert-XmipMediaPath -Relative $relative
        $origin = 'Xmip build'
        if ($stock -and $Kind -in 'Package', 'Library', 'Program') {
            $candidate = Join-Path $stock $relative
            if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                $Source = $candidate
                $origin = 'Local stock'
            }
        }
        $item = Get-Item -LiteralPath $Source -ErrorAction Ignore
        $resolved = $item ? $item.FullName : $Source
        if ($records.Contains($relative)) {
            if ($records[$relative].Source -cne $resolved) {
                throw [IO.InvalidDataException]::new("Conflicting inputs for $relative.")
            }
            return
        }
        $ready = $item -and -not $item.PSIsContainer -and $item.Length -gt 0 -and
        -not ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)
        $records[$relative] = [pscustomobject]@{
            State      = $ready ? 'Available' : 'Blocked'
            Kind       = $Kind
            Relative   = $relative
            Source     = $resolved
            Provenance = $origin
            Expected   = $Pin
        }
    }

    if ($models -contains 'Processes' -or $containers) {
        $service = Get-XmipSystemTestServicePath -Layout $layout
        $programs = @($layout.Roll, $layout.External)
        if ($models -contains 'Processes') {
            $programs += $layout.Cluster, $layout.Node
            $units = Get-XmipMediaModule -Content $content -Folder $layout.Examples -Family $local
            $programs += @($units | Where-Object { $_ })
        }
        foreach ($path in $programs) {
            $relative = [IO.Path]::GetRelativePath($root, $path)
            & $add $path $relative 'Program'
        }
        $servicePath = [IO.Path]::GetRelativePath((Get-XmipEstateLayout).Build, $service)
        & $add $service "target/$servicePath" 'Program'
    }

    $targets = @{}
    if ($installed) {
        foreach ($guest in $plan.Nodes) { $targets[$guest.family] = $true }
        $slicer = (Get-XmipBuiltProgram -Estate $root -Family $local).Service
        & $add $slicer ([IO.Path]::GetRelativePath($root, $slicer)) 'Program'
    }
    if ($containers) { $targets['Linux'] = $true }
    foreach ($family in @($targets.Keys | Sort-Object)) {
        $built = Get-XmipBuiltProgram -Estate $root -Family $family
        if ($installed -and $family -in @($plan.Nodes | ForEach-Object { $_.family })) {
            & $add $built.Package ([IO.Path]::GetRelativePath($root, $built.Package)) 'Package'
        }
        if ($containers -and $family -eq 'Linux') {
            & $add $built.Service ([IO.Path]::GetRelativePath($root, $built.Service)) 'Program'
        }
        $libraries = Get-XmipMediaModule -Content $content -Folder $built.Modules -Family $family
        foreach ($library in $libraries) {
            & $add $library ([IO.Path]::GetRelativePath($root, $library)) 'Library'
        }
    }
    $endpoints = @()
    if ($installed) { $endpoints += @($plan.FarEnds | ForEach-Object { $_.family }) }
    if ($containers) { $endpoints += 'Linux' }
    foreach ($family in @($endpoints | Sort-Object -Unique)) {
        $external = (Get-XmipBuiltProgram -Estate $root -Family $family).FarEnd
        & $add $external ([IO.Path]::GetRelativePath($root, $external)) 'Program'
    }

    if ($containers) {
        $image = Get-XmipContainerImage -Content $content -File $Request.File
        if ($image -notmatch '^[a-zA-Z0-9][a-zA-Z0-9./:_-]*(@sha256:[a-f0-9]{64})?$') {
            throw [IO.InvalidDataException]::new('Invalid container image reference.')
        }
        $state = 'Blocked'
        try {
            $tool = Get-XmipContainerTool
            $null = Invoke-XmipContainerTool -Tool $tool -Argument @('image', 'inspect', $image)
            $state = 'Available'
        }
        catch { Write-Verbose 'Load the screened image into the local engine before export.' }
        $records['container/image.tar'] = [pscustomobject]@{
            State    = $state
            Kind     = 'Container'
            Relative = 'container/image.tar'
            Source   = $image
            Expected = ''
        }
    }

    if ($needsGuests) {
        $environment = Get-TomlValue -Node $content -Name 'environment'
        $windows = @($plan.Machines | Where-Object family -EQ Windows |
                ForEach-Object { $_.machine })
        Assert-XmipGuestFamily -Hypervisor $Request.Provider -Windows $windows
        if ($Request.Provider -eq 'proxmox') {
            $site = $Request.Site ? (Read-XmipToml -Path $Request.Site) : $environment
            $null = Read-XmipProxmoxPlan -Environment $site -Machines $plan.Machines
        }
        else {
            $facts = @{ ImageFolder = $Request.Images; Hashes = @{} }
            $gaps = [Collections.Generic.List[string]]::new()
            $assets = @{ Facts = $facts; Content = $environment; Machines = $plan.Machines }
            $assets.ArchiveDirectory = $Request.Archives
            Add-XmipDeployImage @assets -Estate $root -Technology $Request.Technology -Missing $gaps
            foreach ($message in $gaps) {
                [pscustomobject]@{
                    Kind     = 'Media'
                    State    = 'Blocked'
                    Relative = $message
                    Source   = ''
                    Expected = ''
                }
            }
            foreach ($os in $facts.Images.Keys) {
                $iso = $facts.Images[$os]
                $sha = $facts.Hashes[$iso].sha256
                & $add $iso "images/$sha.iso" 'Image' $sha
            }
            foreach ($set in $facts.Tools.Values) {
                foreach ($archive in $set.Values) {
                    $leaf = Split-Path -Path $archive.path -Leaf
                    & $add $archive.path "images/$leaf" 'Tool' $archive.sha256
                }
            }
        }
    }

    if ($Request.Supplies) {
        $supply = Read-XmipToml -Path $Request.Supplies
        $base = Split-Path -Path $Request.Supplies -Parent
        $extras = @(Get-TomlValue -Node $supply -Name 'artifacts' -Default @())
        if (-not $extras.Count) { throw [IO.InvalidDataException]::new('Expected [[artifacts]].') }
        foreach ($extra in $extras) {
            $file = [string] (Get-TomlValue -Node $extra -Name 'file')
            $hash = [string] (Get-TomlValue -Node $extra -Name 'sha256')
            $version = [string] (Get-TomlValue -Node $extra -Name 'version')
            $origin = [string] (Get-TomlValue -Node $extra -Name 'origin')
            if ($hash -notmatch '^[a-f0-9]{64}$' -or $file -match '[/\\]' -or
                $file -notmatch '\.(rpm|deb|zip|tar|gz|xz|msi|exe|cab|msu|iso|tgz|whl)$' -or
                -not $version.Trim() -or -not $origin.Trim() -or $records.Contains("site/$file")) {
                throw [IO.InvalidDataException]::new('Check archive name, version and digest.')
            }
            Assert-XmipMediaPath -Relative $file
            & $add (Join-Path $base $file) "site/$file" 'Site' $hash
            $row = $records["site/$file"]
            $row | Add-Member -NotePropertyName Origin -NotePropertyValue $origin
            $row | Add-Member -NotePropertyName Version -NotePropertyValue $version
        }
    }
    $records.Values
}
