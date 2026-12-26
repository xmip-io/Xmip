#requires -PSEdition Core

<#
.SYNOPSIS
    What every test file starts from: the estate root and one loaded copy of
    the module.

.DESCRIPTION
    Dot-sourced first in each test file's BeforeAll:

        . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    It sets $script:Root to the estate root, resolved, and imports
    Xmip/Xmip.psd1 after removing every copy already loaded. Pester runs the
    whole test/ directory in one session and several files import the module;
    two loaded copies make InModuleScope throw "Multiple script or manifest
    modules named 'Xmip' are currently loaded", which reads as a broken test.

    It also defines Get-XmipTestCluster, the one place a PowerShell test
    takes a cluster's or a node's name from (ADR-0056, amendment 2026-10-03),
    and Read-XmipTestYaml and Write-XmipTestYaml, the module's YAML reader
    and writer for a test. Get-XmipTestFloor is a prerequisite's floor as
    prerequisite.toml declares it. New-XmipTestEnvironment is the System
    Tests' cluster file with what this host would give its machines and
    nodes, as files of the test's own; Read-XmipTestEnvironment,
    Get-XmipTestDeployStep and Write-XmipTestInventory are what
    Deploy-XmipEnvironment reads, applies and writes of it.
    Write-XmipTestEchoDocument is a DSC document with every instance an
    Echo, which DSC evaluates and nothing runs.

    Not a test file: Pester is told its extension, .Test.ps1, and this is not
    one.

    Style: doc/governance/powershell-style.md
#>

$script:Root = (Resolve-Path -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath '..')).Path

Get-Module -Name Xmip -All | Remove-Module -Force -ErrorAction Ignore
Import-Module -Name (Join-Path -Path $script:Root -ChildPath 'Xmip/Xmip.psd1') -Force

function Read-XmipTestYaml {
    <#
        .SYNOPSIS
        A YAML file read by the module's one reader (Read-XmipYaml.ps1).
    #>
    [CmdletBinding()]
    [OutputType([object])]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    return (& (Get-Module -Name Xmip) { param($Path) Read-XmipYaml -Path $Path } $Path)
}

function Write-XmipTestYaml {
    <#
        .SYNOPSIS
        A YAML file written by the module's one writer (Read-XmipYaml.ps1).
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Value
    )

    & (Get-Module -Name Xmip) {
        param($Path, $Value)
        Write-XmipYaml -Path $Path -Value $Value
    } $Path $Value
}

function Write-XmipTestEchoDocument {
    <#
        .SYNOPSIS
        A copy of the DSC document -Path in -Folder, under its own name, in
        YAML, whose every instance is an Echo of its type and properties, its
        condition kept, so evaluating it says what DSC makes of the
        document's expressions and changes nothing. Its directives are left
        out: an elevated security context is the real run's alone.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [string] $Folder
    )

    [hashtable] $document = Read-XmipTestYaml -Path $Path
    $document.Remove('directives')
    $document.resources = @(foreach ($instance in $document.resources) {
            [hashtable] $output = @{ type = $instance.type; properties = $instance.properties }
            [hashtable] $echo = @{ name = $instance.name; type = 'Microsoft.DSC.Debug/Echo'
                properties = @{ output = $output }
            }
            if ($instance.Contains('condition')) {
                $echo.condition = $instance.condition
            }
            $echo
        })
    [string] $copy = Join-Path -Path $Folder -ChildPath (Split-Path -Path $Path -Leaf)
    Write-XmipTestYaml -Path $copy -Value $document
}

function Get-XmipTestCluster {
    <#
        .SYNOPSIS
        The test cluster: its file, its name, its nodes in ordinal order and
        its scope.

        .DESCRIPTION
        What the Rust tests read through configure's fixture and the .NET
        tests through TestCluster: the Reference Environment, the one cluster
        every test runs against, named as its file names it (ADR-0028,
        amendment 2026-11-28). A test names a node by its role or its place
        here, never by a literal (the owner, 2026-10-03). Throws when the file
        is not there or names no cluster or no node.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param()

    # The module's one reading of a cluster's file, the one a run takes its
    # nodes from (Write-XmipTestCluster.ps1), called in its own scope.
    $read = & (Get-Module -Name Xmip) {
        Read-XmipTestCluster -Path (Get-XmipTestClusterPath)
    }

    if ($read.Nodes.Count -eq 0) {
        throw [System.IO.InvalidDataException]::new(
            "the test cluster $($read.Path) declares no node")
    }

    return $read
}

function Get-XmipTestFloor {
    <#
        .SYNOPSIS
        A prerequisite's floor, the minimum prerequisite.toml declares for
        it, read by the module's TOML reader: what a test holds a file's
        stated requirement to, so a raise is written in the manifest alone.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Name
    )

    $prerequisite = & (Get-Module -Name Xmip) {
        Read-XmipToml -Path (
            Join-Path -Path (Get-XmipRepositoryRoot) -ChildPath 'prerequisite.toml')
    }
    [string] $floor = [string] $prerequisite.prerequisite.$Name.minimum

    if ([string]::IsNullOrEmpty($floor)) {
        throw [System.IO.InvalidDataException]::new(
            "prerequisite.toml declares no minimum for $Name")
    }

    return $floor
}

function Get-XmipTestMachineName {
    <#
        .SYNOPSIS
        Every virtual machine the Reference Environment's file asks for, in
        name order: each node, each far end and proxy, and each machine of its
        own. Read from the file's lines and by nothing of the module, so a
        plan the module made is held to the file and never to itself.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param()

    [string] $file = Join-Path -Path $script:Root -ChildPath (
        'test/core/system-test/configuration/Common Recommended Environment.xmip')
    [string] $table = '^\[(?:nodes|environment\.machines)\.([A-Za-z0-9_-]+)\]'
    [string] $list = '^(?:senders|receivers|proxies) = \[([^\]]+)\]'
    [string[]] $names = @(foreach ($line in [IO.File]::ReadAllLines($file)) {
            if ($line -match $table) {
                $Matches[1]
            }
            elseif ($line -match $list) {
                [regex]::Matches($Matches[1], '"([^"]+)"') | ForEach-Object { $_.Groups[1].Value }
            }
        })
    $names | ForEach-Object { "XMIP-$_" } | Sort-Object -Unique
}

function New-XmipTestEnvironment {
    <#
        .SYNOPSIS
        An environment as Deploy-XmipEnvironment reads it, with no host: the
        Reference Environment, read by the module's TOML reader, and the
        host facts its machines and nodes need given as files of the test's
        own under -Folder, so what the command makes of it is held with no
        hypervisor, image, authority, build or package. Answers Content,
        the file read; File, a copy of it under -Folder; Facts; Technology;
        Hypervisor; and Folder.

        .DESCRIPTION
        -Linux makes every machine AlmaLinux and names no domain controller
        and no gateway, as a Linux host's environment is until it makes
        Windows machines (ADR-0015, amendment 2026-11-25). -Hypervisor is
        hyperv unless given, libvirt with -Linux.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Test fixture: writes only into the test''s own -Folder')]
    param(
        [Parameter(Mandatory)]
        [string] $Folder,

        [Parameter()]
        [string] $Technology = 'msdsc',

        [Parameter()]
        [string] $Hypervisor = '',

        [Parameter()]
        [switch] $Linux
    )

    $null = New-Item -Path $Folder -ItemType Directory -Force
    [string] $source = (& (Get-Module -Name Xmip) { Get-XmipSystemTestLayout }).Configuration
    $content = & (Get-Module -Name Xmip) { param($Path) Read-XmipToml -Path $Path } $source
    if ($Linux) {
        $environment = $content['environment']
        $environment.Remove('domain_controller')
        $environment.Remove('gateway')
        $environment['machine']['os'] = 'AlmaLinux10'
        $environment['machine'].Remove('dynamic_memory')
        foreach ($name in @($environment['machines'].Keys)) {
            $environment['machines'][$name]['os'] = 'AlmaLinux10'
            $environment['machines'][$name].Remove('dynamic_memory')
        }
        $Hypervisor = ($Hypervisor -ne '') ? $Hypervisor : 'libvirt'
    }
    $Hypervisor = ($Hypervisor -ne '') ? $Hypervisor : 'hyperv'
    foreach ($each in 'xmip-service', 'xmip.rpm', 'xmip.zip', 'pwsh.tar.gz', 'dsc.tar.gz',
        'pwsh.zip', 'dsc.zip', 'image.iso', 'xmip-system-test-external',
        'xmip-system-test-external.exe') {
        Set-Content -LiteralPath (Join-Path -Path $Folder -ChildPath $each) -Value $each
    }
    # The file as changed, so a command reading it reads what the test reads.
    [string] $file = Join-Path -Path $Folder -ChildPath 'cluster.xmip'
    & (Get-Module -Name Xmip) {
        param($Path, $Value)
        Write-XmipToml -Path $Path -Value $Value
    } $file $content
    # The proxy settings it names, beside it, where Read-XmipDeployProxy
    # reads them (ADR-0079).
    [string] $proxy = [string] $content['environment']['proxy']
    if ($proxy) {
        [string] $named = Join-Path -Path (Split-Path -Path $source -Parent) -ChildPath $proxy
        Copy-Item -LiteralPath $named -Destination (Join-Path -Path $Folder -ChildPath $proxy)
    }
    [hashtable] $images = @{}
    foreach ($os in @($content['environment']['images'].Keys)) {
        $images[$os] = Join-Path -Path $Folder -ChildPath 'image.iso'
    }
    [hashtable] $facts = @{
        Network      = '10.77.0.0/24'
        Root         = Join-Path -Path $Folder -ChildPath 'disks'
        Uplink       = 'Uplink'
        WindowsHost  = '127.0.0.1'
        Operators    = @('tester')
        Membership   = Join-Path -Path $Folder -ChildPath 'state/membership'
        LinuxAccount = 'account'
        Authority    = Join-Path -Path $Folder -ChildPath 'state/authority'
        Identity     = Join-Path -Path $Folder -ChildPath 'state/identity'
        Operator     = Join-Path -Path $Folder -ChildPath 'state/operator'
        Secret       = Join-Path -Path $Folder -ChildPath 'state/secret.xml'
        Images       = $images
        Tools        = @{
            Linux   = @{
                pwsh = @{ path = Join-Path -Path $Folder -ChildPath 'pwsh.tar.gz'; sha256 = 'ab' }
                dsc  = @{ path = Join-Path -Path $Folder -ChildPath 'dsc.tar.gz'; sha256 = 'cd' }
            }
            Windows = @{
                pwsh = @{ path = Join-Path -Path $Folder -ChildPath 'pwsh.zip'; sha256 = 'ef' }
                dsc  = @{ path = Join-Path -Path $Folder -ChildPath 'dsc.zip'; sha256 = '01' }
            }
        }
        Packages     = @{
            Linux   = @{ path = Join-Path -Path $Folder -ChildPath 'xmip.rpm' }
            Windows = @{ path = Join-Path -Path $Folder -ChildPath 'xmip.zip' }
        }
        Programs     = @{
            Linux   = @{
                path = Join-Path -Path $Folder -ChildPath 'xmip-system-test-external'
                file = 'xmip-system-test-external'
            }
            Windows = @{
                path = Join-Path -Path $Folder -ChildPath 'xmip-system-test-external.exe'
                file = 'xmip-system-test-external.exe'
            }
        }
        Slicer       = Join-Path -Path $Folder -ChildPath 'xmip-service'
        Hashes       = @{}
        Given        = @{}
    }
    return @{
        Content    = $content
        File       = $file
        Facts      = $facts
        Technology = $Technology
        Hypervisor = $Hypervisor
        Folder     = $Folder
    }
}

function Read-XmipTestEnvironment {
    <#
        .SYNOPSIS
        The environment New-XmipTestEnvironment made, as
        Get-XmipDeployEnvironment reads it, its run folder -Run.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Environment,

        [Parameter(Mandatory)]
        [string] $Run
    )

    [string] $cluster = (Get-XmipTestCluster).Name
    & (Get-Module -Name Xmip) {
        param($Environment, $Estate, $Run, $Cluster)
        [hashtable] $reading = @{
            Cluster    = $Environment.Content
            Name       = $Cluster
            File       = $Environment.File
            Technology = $Environment.Technology
            Hypervisor = $Environment.Hypervisor
            Facts      = $Environment.Facts
            Estate     = $Estate
            Run        = $Run
        }
        Get-XmipDeployEnvironment @reading
    } $Environment $script:Root $Run $cluster
}

function Get-XmipTestDeployStep {
    <#
        .SYNOPSIS
        Microsoft DSC's steps for an environment as Deploy-XmipEnvironment
        applies them: the module's own reading of New-XmipTestEnvironment's
        and its steps, the private state a stand-in naming no file.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Environment,

        [Parameter(Mandatory)]
        [string] $Run
    )

    [hashtable] $read = Read-XmipTestEnvironment -Environment $Environment -Run $Run
    & (Get-Module -Name Xmip) {
        param($Read, $Estate, $Run)
        [hashtable] $state = @{
            Folder     = $Run
            Key        = 'key'
            KnownHosts = 'known_hosts'
            HostKey    = @{}
        }
        Get-XmipDeployStep -Read $Read -State $state -Estate $Estate
    } $read $script:Root $Run
}

function Write-XmipTestInventory {
    <#
        .SYNOPSIS
        Ansible's inventory for an environment as Deploy-XmipEnvironment
        writes it into -Run, and its path; the private state a stand-in
        naming no file.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Environment,

        [Parameter(Mandatory)]
        [string] $Run
    )

    [hashtable] $read = Read-XmipTestEnvironment -Environment $Environment -Run $Run
    & (Get-Module -Name Xmip) {
        param($Read, $Estate, $Run)
        [hashtable] $state = @{
            Folder     = $Run
            Key        = 'key'
            KnownHosts = 'known_hosts'
            HostKey    = @{}
        }
        Write-XmipDeployInventory -Read $Read -State $state -Estate $Estate -Run $Run
    } $read $script:Root $Run
}
