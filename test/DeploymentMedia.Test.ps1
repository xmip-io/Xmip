#requires -PSEdition Core

BeforeAll {
    . (Join-Path $PSScriptRoot 'Initialize-XmipTest.ps1')
    # Read before a test stands in for the loading of the operator module.
    $script:Cluster = Get-XmipTestCluster
    $script:configuration = Join-Path $PSScriptRoot 'core/system-test/configuration'
    $script:files = @(Get-ChildItem $script:configuration -Filter '*.xmip')
    $script:design = $script:files[0].FullName

    function Write-TestStock {
        [CmdletBinding(SupportsShouldProcess)]
        param($Rows, $Folder)

        if (-not $PSCmdlet.ShouldProcess($Folder, 'Stage test inputs')) { return }

        foreach ($row in $Rows | Where-Object Kind -In Program, Package, Library) {
            $file = Join-Path $Folder $row.Relative
            $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
            [IO.File]::WriteAllText($file, "fixture $($row.Relative)")
        }
    }
}

Describe 'Offline software preparation' {
    BeforeEach {
        Mock -ModuleName Xmip Import-XmipOperatorModule {}
        Mock -ModuleName Xmip Get-XmipClusterName { 'test' }
        $case = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $stock = Join-Path $case 'stock'
        $script:output = Join-Path $case 'out'
        $request = @{ Path = $script:design; Model = 'Processes'; Stock = $stock }
        $rows = New-XmipDeploymentMedia @request -PlanOnly
        Write-TestStock -Rows $rows -Folder $stock
    }

    It 'keeps the design and private state out and returns an independent digest' {
        $null = New-Item -ItemType File -Path (Join-Path $stock 'node.key')
        $result = New-XmipDeploymentMedia @request -Destination $script:output
        $result.Files | Should-Be $rows.Count
        $result.Approval | Should-Be 'Separate review required'
        $inventory = Get-Content -LiteralPath (Join-Path $script:output 'media.toml') -Raw
        $inventory.Contains('node.key') | Should-BeFalse
        $inventory.Contains($script:design) | Should-BeFalse
        $inventory.Contains('Local stock') | Should-BeTrue
        $verify = @{ Path = $script:output; ManifestSha256 = $result.ManifestSha256 }
        (Test-XmipDeploymentMedia @verify -Design $script:design).Integrity | Should-Be 'Verified'
        { New-XmipDeploymentMedia @request -Destination $script:output } |
            Should-Throw -ExceptionMessage '*preserved*'
    }

    It 'checks a second design locally without copying it' {
        $result = New-XmipDeploymentMedia @request -Destination $script:output
        $verify = @{ Path = $script:output; ManifestSha256 = $result.ManifestSha256 }
        { Test-XmipDeploymentMedia @verify -Design $script:files[1].FullName } |
            Should-Throw -ExceptionMessage '*revision*'
    }

    It 'refuses a modified manifest even when the software is unchanged' {
        $result = New-XmipDeploymentMedia @request -Destination $script:output
        Add-Content -LiteralPath (Join-Path $script:output 'media.toml') -Value '# modified'
        { Test-XmipDeploymentMedia -Path $script:output -ManifestSha256 $result.ManifestSha256 } |
            Should-Throw -ExceptionMessage '*trusted digest*'
    }

    It 'refuses missing, extra and same-length changed bytes' {
        $result = New-XmipDeploymentMedia @request -Destination $script:output
        $verify = @{ Path = $script:output; ManifestSha256 = $result.ManifestSha256 }
        $file = Join-Path $script:output $rows[0].Relative
        $extra = Join-Path $script:output 'extra.dll'
        [IO.File]::WriteAllText($extra, 'extra')
        { Test-XmipDeploymentMedia @verify } | Should-Throw -ExceptionMessage '*Unexpected*'
        [IO.File]::Delete($extra)
        $bytes = [IO.File]::ReadAllBytes($file)
        $bytes[0] = $bytes[0] -bxor 1
        [IO.File]::WriteAllBytes($file, $bytes)
        { Test-XmipDeploymentMedia @verify } | Should-Throw -ExceptionMessage '*Invalid artifact*'
        [IO.File]::Delete($file)
        { Test-XmipDeploymentMedia @verify } | Should-Throw -ExceptionMessage '*Missing artifacts*'
    }

    It 'does not stage on WhatIf' {
        New-XmipDeploymentMedia @request -Destination $script:output -WhatIf
        Test-Path -LiteralPath $script:output | Should-BeFalse
    }

    It 'prepares site dependencies by name, version and pinned digest' {
        $file = Join-Path $stock 'cache.rpm'
        [IO.File]::WriteAllText($file, 'cache package')
        $digest = (Get-FileHash -LiteralPath $file).Hash
        $site = Join-Path $stock 'supply.toml'
        Set-Content -LiteralPath $site -Value @"
[[artifacts]]
file = 'cache.rpm'
version = '2.1'
origin = 'site archive'
sha256 = '$digest'
"@
        $request.Supplies = $site
        $result = New-XmipDeploymentMedia @request -Destination $script:output
        $result.Files | Should-Be ($rows.Count + 1)
        $text = Get-Content (Join-Path $script:output 'media.toml') -Raw
        $text.Contains('site archive') | Should-BeTrue
        [IO.File]::WriteAllText($file, 'different')
        $other = Join-Path $case 'failed'
        { New-XmipDeploymentMedia @request -Destination $other } |
            Should-Throw -ExceptionMessage '*Digest mismatch*'
        Test-Path $other | Should-BeFalse
        @(Get-ChildItem $case -Force -Filter '.xmip-media-*').Count | Should-Be 0
    }

    It 'refuses unsafe or ambiguous paths on either operating system' {
        foreach ($bad in '../key', 'a/../b', 'C:/x', 'a\b', 'x:alternate', 'CON', '/absolute') {
            { & (Get-Module Xmip) { param($Name) Assert-XmipMediaPath -Relative $Name } $bad } |
                Should-Throw -ExceptionMessage '*nonportable*'
        }
    }

    It 'asks for exactly the declared libraries on each system' {
        $result = & (Get-Module Xmip) {
            param($Root)
            $config = @{ modules = @(@{ name = 'x-y' }, @{ name = 'other' }) }
            foreach ($family in 'Windows', 'Linux') {
                Get-XmipMediaModule -Content $config -Family $family -Folder $Root
            }
        } $stock
        $result.Count | Should-Be 4
        $result[0] | Should-Be (Join-Path $stock 'x_y.dll')
        $result[2] | Should-Be (Join-Path $stock 'libx_y.so')
    }

    It 'blocks a missing module in an existing folder' {
        $unit = $rows | Where-Object Relative -Like '*/examples/*' | Select-Object -First 1
        $file = Join-Path $stock $unit.Relative
        [IO.File]::WriteAllText($file, '')
        { New-XmipDeploymentMedia @request -Destination $script:output } |
            Should-Throw -ExceptionMessage '*missing inputs*'
        Test-Path $script:output | Should-BeFalse
    }

    It 'collects all models for each design and exports only the local image' {
        Mock -ModuleName Xmip Get-XmipContainerTool { 'local' }
        Mock -ModuleName Xmip Invoke-XmipContainerTool {
            if ($Argument[1] -eq 'save') {
                [IO.File]::WriteAllText($Argument[3], 'image')
            }
            elseif ($Argument[1] -ne 'inspect') { throw 'Unexpected network request' }
        }
        Mock -ModuleName Xmip Get-XmipDeployHypervisor { 'hyperv' }
        Mock -ModuleName Xmip Add-XmipDeployImage {
            $Facts.Images = @{}
            $Facts.Tools = @{}
        }
        $request.Model = 'Processes', 'Containers', 'VirtualMachines', 'ExistingMachines'
        foreach ($design in $script:files) {
            $request.Path = $design.FullName
            $items = New-XmipDeploymentMedia @request -PlanOnly
            Write-TestStock -Rows $items -Folder $stock
            $folder = Join-Path $TestDrive $design.BaseName
            $result = New-XmipDeploymentMedia @request -Destination $folder
            $result.Models.Count | Should-Be 4
            $result.Files | Should-Be $items.Count
            Test-Path (Join-Path $folder 'container/image.tar') | Should-BeTrue
        }
        [hashtable] $pulled = @{
            CommandName     = 'Invoke-XmipContainerTool'
            ParameterFilter = { $Argument -contains 'pull' }
        }
        Should-Invoke -ModuleName Xmip @pulled -Times 0 -Exactly
    }

    It 'does not fall back to a registry when an image is missing' {
        Mock -ModuleName Xmip Get-XmipContainerTool { 'local' }
        Mock -ModuleName Xmip Invoke-XmipContainerTool { throw 'uncached' }
        $request.Model = 'Containers'
        $items = New-XmipDeploymentMedia @request -PlanOnly
        ($items | Where-Object Kind -EQ Container).State | Should-Be 'Blocked'
        { New-XmipDeploymentMedia @request -Destination $script:output } |
            Should-Throw -ExceptionMessage '*container/image.tar*'
        Test-Path $script:output | Should-BeFalse
    }

    It 'requires all VM media before creating an output directory' {
        Mock -ModuleName Xmip Get-XmipDeployHypervisor { 'hyperv' }
        $request.Model = 'VirtualMachines'
        $request.ImageFolder = $case
        $items = New-XmipDeploymentMedia @request -PlanOnly
        $gaps = @($items | Where-Object Kind -EQ Media)
        ($gaps.Count -gt 1) | Should-BeTrue
        { New-XmipDeploymentMedia @request -Destination $script:output } |
            Should-Throw -ExceptionMessage '*missing inputs*'
        Test-Path $script:output | Should-BeFalse
    }

    It 'preserves a verified ISO and rejects changed installation media' {
        Mock -ModuleName Xmip Get-XmipDeployHypervisor { 'hyperv' }
        $iso = Join-Path $case 'fixture.iso'
        [IO.File]::WriteAllText($iso, 'sample installation media')
        $digest = (Get-FileHash -LiteralPath $iso).Hash.ToLowerInvariant()
        $path = Join-Path $case 'machine.xmip'
        Set-Content -LiteralPath $path -Value @"
[service]
cluster_name = '$($script:Cluster.Name)'
[nodes.$($script:Cluster.Nodes[0])]
roles = ['receive']
[environment.machine]
os = 'sample'
[environment.images.sample]
family = 'Linux'
sha256 = '$digest'
"@
        $request.Path = $path
        $request.Model = 'VirtualMachines'
        $request.Technology = 'ansible'
        $request.ImageFolder = $case
        $items = New-XmipDeploymentMedia @request -PlanOnly
        Write-TestStock -Rows $items -Folder $stock
        $result = New-XmipDeploymentMedia @request -Destination $script:output
        Test-Path (Join-Path $result.Path "images/$digest.iso") | Should-BeTrue
        [IO.File]::WriteAllText($iso, 'changed')
        $request.ImageFolder = Join-Path $case 'changed'
        $null = New-Item -Path $request.ImageFolder -ItemType Directory
        Copy-Item -LiteralPath $iso -Destination $request.ImageFolder
        $items = New-XmipDeploymentMedia @request -PlanOnly
        ($items | Where-Object Kind -EQ Media).State | Should-Be 'Blocked'
    }

    It 'finds pinned tools in a separate archive folder and checks each digest' {
        $tools = Join-Path $case 'tools'
        $null = [IO.Directory]::CreateDirectory($tools)
        $iso = Join-Path $case 'sample.iso'
        [IO.File]::WriteAllText($iso, 'sample image')
        $sha = (Get-FileHash $iso).Hash
        $data = @{
            images = @{ machine = @{ sha256 = $sha } }
        }
        $machines = @(@{ os = 'machine'; family = 'Linux'; kind = 'node'; name = 'x' })
        foreach ($name in 'powershell', 'dsc') {
            [IO.File]::WriteAllText((Join-Path $tools "$name.zip"), 'sample image')
        }
        $script:mediaHash = $sha
        Mock -ModuleName Xmip Read-XmipToml {
            $entries = @{}
            foreach ($tool in 'powershell', 'dsc') {
                $part = @{ file = "$tool.zip"; sha256 = $script:mediaHash }
                $entries[$tool] = @{ archive = @{ linux = $part } }
            }
            return @{ prerequisite = $entries }
        }
        $imageFolder = Join-Path $case 'iso'
        $null = [IO.Directory]::CreateDirectory($imageFolder)
        Copy-Item -LiteralPath $iso -Destination $imageFolder
        $options = @{
            Facts            = @{ ImageFolder = $imageFolder; Hashes = @{} }
            ArchiveDirectory = $tools
            Content          = $data
            Machines         = $machines
            Estate           = $case
            Technology       = 'msdsc'
        }
        & (Get-Module Xmip) { param($ArgsTable) Add-XmipDeployImage @ArgsTable } $options
        $options.Facts.Tools.Linux.Count | Should-Be 2
        [IO.File]::WriteAllText((Join-Path $tools 'dsc.zip'), 'tampered')
        $options.Missing = [Collections.Generic.List[string]]::new()
        & (Get-Module Xmip) { param($ArgsTable) Add-XmipDeployImage @ArgsTable } $options
        $options.Missing.Count | Should-Be 1
        $options.Missing[0] | Should-MatchString 'dsc.zip'
    }
}
