#requires -PSEdition Core

<#
    The Microsoft DSC v3 template for Hyper-V (deploy/dsc/msdsc/hyperv)
    without Hyper-V: what can be held on any machine, unelevated, without
    membership of Hyper-V Administrators.

    - The documents parse as YAML, read by the module's YAML reader; each
      declares every parameter it uses and uses every one it declares; the
      network's asks for elevation as a whole, a machine's for none, and no
      manifest elevates a method. Only the template's own resources are
      used, each given every property its manifest requires and none it
      does not declare, and DSC finds both manifests.
    - The Reference Environment (ADR-0015, amendment 2026-11-25), as
      Deploy-XmipEnvironment applies it: the network, then each machine,
      each step evaluated by DSC with every resource replaced by
      Microsoft.DSC.Debug/Echo, each machine its description, the one line
      its VM's notes hold; each machine, with its memory, processors and
      disk, the machine README.md's table names. A step whose dsc fails is
      refused, tested or set: every resource answers what is not there as
      absent.
    - The install answers: a Windows machine's autounattend.xml parses,
      names its computer and image and holds no plain-text password; an
      AlmaLinux machine's kickstart gives its host name, static address,
      key and Hyper-V's clock, the environment its image names and a desktop
      started to it; each a gateway where its node declares online, XMIP-RX1
      alone, through the gateway machine, and none elsewhere; the answer
      medium is an ISO with the label its installer reads.
    - The resources' get, test and set, every Hyper-V and network command a
      stub over a host held in memory: a switch, a NAT and a machine that
      are not there answered absent, a host's refusal kept an error, an
      absent network and machine made, an uplink that is not one external
      switch refused and never made, a gateway machine given its Uplink and
      never booted from it, an Uplink on any other machine refused, a
      machine given dynamic memory between its least and its most, a
      Windows 11 machine's TPM given
      before its media and Enter pressed for its first twenty seconds, a
      machine still installing answered by its state alone, a VM with two
      adapters refused, an installed one's media removed.

    The VMs themselves are proved by running the template:
    deploy/dsc/msdsc/hyperv/README.md.

    Style: doc/governance/powershell-style.md
#>
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '',
    Justification = 'Stub with the real signature')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSUseShouldProcessForStateChangingFunctions', '',
    Justification = 'Stubs over a host held in memory, which change nothing else')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidOverwritingBuiltInCmdlets', '',
    Justification = 'Stubs that stand in for the cmdlets the resources call')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSAvoidUsingConvertToSecureStringWithPlainText', '',
    Justification = 'A test password for an answer file of the test''s own')]
param()

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    [string] $script:Template = Join-Path -Path $script:Root -ChildPath 'deploy/dsc/msdsc/hyperv'
    . (Join-Path -Path $script:Template -ChildPath 'HyperVResource.ps1')
    [bool] $script:HasDsc = $null -ne (Get-Command -Name dsc -ErrorAction Ignore)
    [string] $script:NoDsc = 'dsc (Microsoft DSC v3) is not on PATH; README.md installs it'
    [string[]] $script:Document = @('network.dsc.yaml', 'machine.dsc.yaml')

    $script:Parsed = @{}
    foreach ($name in $script:Document) {
        $script:Parsed[$name] =
        Read-XmipTestYaml -Path (Join-Path -Path $script:Template -ChildPath $name)
    }
    $script:Made =
    New-XmipTestEnvironment -Folder (Join-Path -Path $TestDrive -ChildPath 'environment')
    $script:Read = Read-XmipTestEnvironment -Environment $script:Made -Run ([string] $TestDrive)
    # The file's steps of this template as Deploy-XmipEnvironment applies them.
    [hashtable[]] $script:Steps = @(Get-XmipTestDeployStep -Environment $script:Made -Run (
            [string] $TestDrive) | Where-Object {
            [IO.Path]::GetFullPath((Split-Path -Path $_.Document -Parent)) -eq
            [IO.Path]::GetFullPath($script:Template) })
    $script:Machine = @($script:Steps | Select-Object -Skip 1 |
            ForEach-Object { [pscustomobject] $_.Value })

    # A resource manifest of the folder, read by the module's YAML reader.
    function Read-Manifest {
        param(
            [Parameter(Mandatory)]
            [string] $Type
        )

        [string] $file = ($Type -replace '^Xmip\.', 'xmip-' -replace '/', '-').ToLowerInvariant()
        return Read-XmipTestYaml -Path (
            Join-Path -Path $script:Template -ChildPath "$file.dsc.resource.yaml")
    }

    # Each step of the cluster file evaluated by DSC as Echoes, with the
    # parameters its document declares: each step's Echo results by name.
    function Invoke-EchoEnvironment {
        foreach ($name in $script:Document) {
            [string] $path = Join-Path -Path $script:Template -ChildPath $name
            Write-XmipTestEchoDocument -Path $path -Folder $TestDrive
        }
        [hashtable] $result = @{}
        foreach ($step in $script:Steps) {
            [string] $document =
            Join-Path -Path $TestDrive -ChildPath (Split-Path -Path $step.Document -Leaf)
            [Collections.IDictionary] $declared = (Read-XmipTestYaml -Path $document).parameters
            [hashtable] $value = @{}
            foreach ($name in $declared.Keys) {
                $value[$name] = $step.Value[$name]
            }
            [string] $file = Join-Path -Path $TestDrive -ChildPath "$($step.Name).parameters.yaml"
            Write-XmipTestYaml -Path $file -Value @{ parameters = $value }
            [string] $json = dsc config --parameters-file $file get --file $document
            if ($LASTEXITCODE -ne 0) {
                throw [System.InvalidOperationException]::new(
                    "dsc could not evaluate the cluster file's $($step.Name).")
            }
            [hashtable] $instance = @{}
            foreach ($echo in ($json | ConvertFrom-Json -AsHashtable).results) {
                $instance[$echo.name] = $echo.result.actualState.output
            }
            $result[$step.Name] = $instance
        }
        return $result
    }

    # A Hyper-V host held in memory for the resources' get, test and set:
    # every Hyper-V and network command they call is a stub over it, and
    # each one that changes it is recorded in $script:Called, in order.
    function Reset-FakeHost {
        $script:Fake = @{
            Switch = @(); Address = @(); Nat = @(); Vm = @(); Tpm = $false
            Firmware = [pscustomobject] @{
                SecureBoot = 'Off'; SecureBootTemplate = ''; BootOrder = @()
            }
        }
        $script:Called = [Collections.Generic.List[string]]::new()
        Get-ChildItem -LiteralPath $TestDrive -Directory -Filter 'XMIP-*' |
            Remove-Item -Recurse -Force
    }

    function Add-FakeSwitch {
        param([string] $Name, [string] $Type)
        $script:Fake.Switch += [pscustomobject] @{ Name = $Name; SwitchType = $Type }
    }

    function Add-FakeAddress {
        param([string] $Alias, [string] $Address, [string] $Origin, [int] $PrefixLength = 24)
        $script:Fake.Address += [pscustomobject] @{ InterfaceAlias = $Alias
            IPAddress = $Address; PrefixLength = $PrefixLength; PrefixOrigin = $Origin
        }
    }

    function New-FakeDrive {
        param([int] $Location, [string] $Path)
        return [pscustomobject] @{ ControllerNumber = 0; ControllerLocation = $Location
            Path = $Path
        }
    }

    function New-FakeBoot {
        param([int] $Location)
        return [pscustomobject] @{
            BootType = 'Drive'
            Device   = [pscustomobject] @{ ControllerLocation = $Location }
        }
    }

    # A machine's instance as its document gives it: an AlmaLinux machine,
    # or a Windows 11 one with its TPM and its Administrator's secret file,
    # its image a file of the test's own.
    function New-FakeInstance {
        param([string] $Family)
        [string] $iso = Join-Path -Path $TestDrive -ChildPath 'image.iso'
        Set-Content -LiteralPath $iso -Value 'an installation image' -NoNewline
        [string] $key = Join-Path -Path $TestDrive -ChildPath 'xmip.pub'
        Set-Content -LiteralPath $key -Value (
            'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDummyKeyForTheTestOnly test')
        [hashtable] $image = @{
            path               = $iso
            family             = $Family
            tpm                = $false
            sha256             = (Get-FileHash -LiteralPath $iso -Algorithm SHA256).Hash
            secureBootTemplate = 'MicrosoftUEFICertificateAuthority'
        }
        [hashtable] $instance = @{
            name             = 'XMIP-IN01'
            address          = '10.77.0.61'
            description      = "Receiving node IN01 $([char] 0x00B7) AlmaLinux 10"
            root             = [string] $TestDrive
            memoryGB         = 4
            cpu              = 2
            diskGB           = 32
            domainName       = 'xmip.test'
            network          = @{
                name         = 'Xmip'
                gateway      = '10.77.0.1'
                prefixLength = 24
                dnsServer    = '10.77.0.10'
            }
            linuxAccount     = 'account'
            sshPublicKeyPath = $key
            secretPath       = ''
            image            = $image
        }
        if ($Family -eq 'Windows') {
            $instance['name'] = 'XMIP-DEV01'
            $instance['address'] = '10.77.0.30'
            $instance['description'] = "Developer machine DEV01 $([char] 0x00B7) Windows 11 Pro"
            [string] $secret = Join-Path -Path $TestDrive -ChildPath 'secret.xml'
            [securestring] $password = ConvertTo-SecureString -String 'Pa55word' -AsPlainText -Force
            [pscredential]::new('Administrator', $password) |
                Export-Clixml -LiteralPath $secret
            $instance['secretPath'] = $secret
            $image['edition'] = 'Windows 11 Pro'
            $image['secureBootTemplate'] = 'MicrosoftWindows'
            $image['tpm'] = $true
        }
        return $instance
    }

    # A VM on the fake host exactly as the instance needs it.
    function Add-FakeMachine {
        param([hashtable] $Instance, [string] $State)
        [string] $disk = Get-HyperVMachineDisk -Instance $Instance
        $null = New-Item -Path (Split-Path -Path $disk -Parent) -ItemType Directory -Force
        [string] $mac = Get-MachineMacAddress -Address $Instance['address'] -Prefix (
            $script:HyperVMacPrefix)
        [Collections.IDictionary] $dynamic = Get-MachineDynamicMemory -Instance $Instance
        [bool] $on = $dynamic.Count -gt 0
        $script:Fake.Vm += [pscustomobject] @{
            Name                        = $Instance['name']
            State                       = $State
            ProcessorCount              = [long] $Instance['cpu']
            MemoryStartup               = [long] $Instance['memoryGB'] * 1GB
            DynamicMemoryEnabled        = $on
            MemoryMinimum               = $on ? [long] $dynamic['minimumMB'] * 1MB : 512MB
            MemoryMaximum               = $on ? [long] $dynamic['maximumMB'] * 1MB : 1TB
            AutomaticCheckpointsEnabled = $false
            Notes                       = $Instance['description']
            HardDrives                  = @(New-FakeDrive -Location 0 -Path $disk)
            DVDDrives                   = @(
                New-FakeDrive -Location 1 -Path ''
                New-FakeDrive -Location 2 -Path ''
            )
            NetworkAdapters             = @([pscustomobject] @{
                    Name       = 'Network Adapter'
                    SwitchName = $Instance['network'].name
                    MacAddress = $mac
                })
        }
        if ([string] $Instance['network']['uplink']) {
            [string] $uplink = Get-MachineMacAddress -Address $Instance['address'] -Prefix (
                $script:HyperVMacPrefix) -Uplink
            $script:Fake.Vm[-1].NetworkAdapters += [pscustomobject] @{
                Name       = 'Uplink'
                SwitchName = $Instance['network']['uplink']
                MacAddress = $uplink
            }
        }
        $script:Fake.Firmware = [pscustomobject] @{
            SecureBoot         = 'On'
            SecureBootTemplate = $Instance['image'].secureBootTemplate
            BootOrder          = @(0, 1, 2 | ForEach-Object { New-FakeBoot -Location $_ })
        }
        $script:Fake.Tpm = [bool] $Instance['image'].tpm
    }

    function Get-VMSwitch {
        return $script:Fake.Switch
    }

    function New-VMSwitch {
        param([string] $Name, [string] $SwitchType)
        $script:Called.Add("New-VMSwitch $Name $SwitchType")
        Add-FakeSwitch -Name $Name -Type $SwitchType
    }

    function Get-NetIPAddress {
        param([string] $AddressFamily)
        return $script:Fake.Address
    }

    function New-NetIPAddress {
        param([string] $InterfaceAlias, [string] $IPAddress, [int] $PrefixLength)
        $script:Called.Add("New-NetIPAddress $InterfaceAlias $IPAddress/$PrefixLength")
        Add-FakeAddress -Alias $InterfaceAlias -Address $IPAddress -Origin 'Manual' -PrefixLength (
            $PrefixLength)
    }

    function Remove-NetIPAddress {
        [CmdletBinding(SupportsShouldProcess)]
        param([Parameter(ValueFromPipeline)] [object] $InputObject)
        process {
            [string] $text = "$($InputObject.IPAddress)/$($InputObject.PrefixLength)"
            if (-not $PSCmdlet.ShouldProcess($text, 'Remove')) {
                return
            }
            $script:Called.Add("Remove-NetIPAddress $text")
            $script:Fake.Address = @($script:Fake.Address | Where-Object {
                    "$($_.IPAddress)/$($_.PrefixLength)" -ne $text })
        }
    }

    function Get-NetNat {
        return $script:Fake.Nat
    }

    function New-NetNat {
        param([string] $Name, [string] $InternalIPInterfaceAddressPrefix)
        $script:Called.Add("New-NetNat $Name $InternalIPInterfaceAddressPrefix")
        $script:Fake.Nat += [pscustomobject] @{
            Name = $Name; InternalIPInterfaceAddressPrefix = $InternalIPInterfaceAddressPrefix
        }
    }

    function Remove-NetNat {
        [CmdletBinding(SupportsShouldProcess)]
        param([string] $Name)
        if (-not $PSCmdlet.ShouldProcess($Name, 'Remove')) {
            return
        }
        $script:Called.Add("Remove-NetNat $Name")
        $script:Fake.Nat = @($script:Fake.Nat | Where-Object { $_.Name -ne $Name })
    }

    function Get-VM {
        return $script:Fake.Vm
    }

    function New-VHD {
        param([string] $Path, [long] $SizeBytes, [switch] $Dynamic)
        $script:Called.Add('New-VHD')
        $null = New-Item -Path $Path -ItemType File
    }

    function New-VM {
        param([string] $Name, [int] $Generation, [long] $MemoryStartupBytes,
            [string] $VHDPath, [string] $SwitchName, [string] $Path)
        $script:Called.Add('New-VM')
        $script:Fake.Vm += [pscustomobject] @{
            Name = $Name; State = 'Off'; ProcessorCount = 1; MemoryStartup = $MemoryStartupBytes
            DynamicMemoryEnabled = $true; MemoryMinimum = 512MB; MemoryMaximum = 1TB
            AutomaticCheckpointsEnabled = $true; Notes = ''
            HardDrives = @(New-FakeDrive -Location 0 -Path $VHDPath); DVDDrives = @()
            NetworkAdapters = @([pscustomobject] @{ Name = 'Network Adapter'
                    SwitchName = $SwitchName; MacAddress = '000000000000'
                })
        }
    }

    # An adapter of the VM by its name, as Hyper-V's commands take it.
    function Get-FakeAdapter {
        param([string] $Name)
        return @($script:Fake.Vm[0].NetworkAdapters | Where-Object { $_.Name -eq $Name })[0]
    }

    function Add-VMNetworkAdapter {
        param([string] $VMName, [string] $Name = 'Network Adapter', [string] $SwitchName)
        $script:Called.Add("Add-VMNetworkAdapter $Name $SwitchName")
        $script:Fake.Vm[0].NetworkAdapters += [pscustomobject] @{ Name = $Name
            SwitchName = $SwitchName; MacAddress = '000000000000'
        }
    }

    function Set-VM {
        param([string] $Name, [long] $ProcessorCount, [switch] $StaticMemory,
            [switch] $DynamicMemory, [long] $MemoryMinimumBytes, [long] $MemoryMaximumBytes,
            [long] $MemoryStartupBytes, [bool] $AutomaticCheckpointsEnabled, [string] $Notes)
        $script:Called.Add($DynamicMemory ?
            "Set-VM dynamic $($MemoryMinimumBytes / 1MB)-$($MemoryMaximumBytes / 1MB)" : 'Set-VM')
        [object] $vm = $script:Fake.Vm[0]
        $vm.ProcessorCount = $ProcessorCount
        $vm.DynamicMemoryEnabled = [bool] $DynamicMemory -and -not $StaticMemory
        if ($DynamicMemory) {
            $vm.MemoryMinimum = $MemoryMinimumBytes
            $vm.MemoryMaximum = $MemoryMaximumBytes
        }
        $vm.MemoryStartup = $MemoryStartupBytes
        $vm.AutomaticCheckpointsEnabled = $AutomaticCheckpointsEnabled
        $vm.Notes = $Notes
    }

    function Connect-VMNetworkAdapter {
        param([string] $VMName, [string] $Name, [string] $SwitchName)
        $script:Called.Add("Connect-VMNetworkAdapter $Name".Replace(' Network Adapter', ''))
        (Get-FakeAdapter -Name $Name).SwitchName = $SwitchName
    }

    function Set-VMNetworkAdapter {
        param([string] $VMName, [string] $Name, [string] $StaticMacAddress)
        $script:Called.Add("Set-VMNetworkAdapter $StaticMacAddress")
        (Get-FakeAdapter -Name $Name).MacAddress = $StaticMacAddress
    }

    function Get-VMNetworkAdapter {
        param([string] $VMName)
        return $script:Fake.Vm[0].NetworkAdapters
    }

    function Add-VMDvdDrive {
        param([string] $VMName, [int] $ControllerNumber, [int] $ControllerLocation)
        $script:Called.Add("Add-VMDvdDrive $ControllerLocation")
        $script:Fake.Vm[0].DVDDrives += New-FakeDrive -Location $ControllerLocation -Path ''
    }

    function Get-VMDvdDrive {
        param([string] $VMName, [int] $ControllerNumber, [int] $ControllerLocation)
        [bool] $every = -not $PSBoundParameters.ContainsKey('ControllerLocation')
        return @($script:Fake.Vm[0].DVDDrives | Where-Object {
                $every -or $_.ControllerLocation -eq $ControllerLocation })
    }

    function Set-VMDvdDrive {
        param([string] $VMName, [int] $ControllerNumber, [int] $ControllerLocation,
            [string] $Path)
        $script:Called.Add("Set-VMDvdDrive $ControllerLocation")
        $script:Fake.Vm[0].DVDDrives |
            Where-Object { $_.ControllerLocation -eq $ControllerLocation } |
            ForEach-Object { $_.Path = $Path }
    }

    function Get-VMHardDiskDrive {
        param([string] $VMName, [int] $ControllerNumber, [int] $ControllerLocation)
        return @($script:Fake.Vm[0].HardDrives | Where-Object {
                $_.ControllerLocation -eq $ControllerLocation })
    }

    function Get-VMFirmware {
        param([string] $VMName)
        return $script:Fake.Firmware
    }

    function Set-VMFirmware {
        param([string] $VMName, [string] $EnableSecureBoot, [string] $SecureBootTemplate,
            [object[]] $BootOrder)
        [int[]] $drives = @($BootOrder | Where-Object {
                $null -ne $_.PSObject.Properties['ControllerLocation'] } |
                ForEach-Object { $_.ControllerLocation })
        $script:Called.Add("Set-VMFirmware $($drives -join ',')")
        $script:Fake.Firmware = [pscustomobject] @{
            SecureBoot = $EnableSecureBoot; SecureBootTemplate = $SecureBootTemplate
            BootOrder = @($drives | ForEach-Object { New-FakeBoot -Location $_ })
        }
    }

    function Get-VMSecurity {
        param([string] $VMName)
        return [pscustomobject] @{ TpmEnabled = $script:Fake.Tpm }
    }

    function Set-VMKeyProtector {
        param([string] $VMName, [switch] $NewLocalKeyProtector)
        $script:Called.Add('Set-VMKeyProtector')
    }

    function Enable-VMTPM {
        param([string] $VMName)
        $script:Called.Add('Enable-VMTPM')
        $script:Fake.Tpm = $true
    }

    function Start-VM {
        param([string] $Name)
        $script:Called.Add('Start-VM')
        $script:Fake.Vm[0].State = 'Running'
    }
}

Describe 'The documents and the resources' {
    It 'parses <_> as YAML' -ForEach @('network.dsc.yaml', 'machine.dsc.yaml') {
        $script:Parsed[$_] | Should-NotBeNull
    }

    It 'declares in <_> every parameter it uses, and uses every one' -ForEach @(
        'network.dsc.yaml', 'machine.dsc.yaml') {
        [string] $text =
        Get-Content -LiteralPath (Join-Path -Path $script:Template -ChildPath $_) -Raw
        [string[]] $used = @([regex]::Matches($text, "parameters\('(\w+)'\)") |
                ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
        [string[]] $declared = @($script:Parsed[$_].parameters.Keys | Sort-Object)
        ($used -join ',') | Should-Be ($declared -join ',')
    }

    It 'requires DSC''s floor or newer in <Name>, elevated whole: <Elevated>' -ForEach @(
        @{ Name = 'network.dsc.yaml'; Elevated = $true }
        @{ Name = 'machine.dsc.yaml'; Elevated = $false }
    ) {
        # A switch's host address and NAT are an administrator's to set; a
        # member of Hyper-V Administrators manages VMs unelevated.
        [Collections.IDictionary] $directives = $script:Parsed[$Name].directives
        $directives.version | Should-Be "^$(Get-XmipTestFloor -Name 'dsc')"
        $directives.Contains('securityContext') | Should-Be $Elevated
        if ($Elevated) {
            $directives.securityContext | Should-Be 'elevated'
        }
    }

    It 'elevates no method of <_>: the documents say what is elevated' -ForEach @(
        'Xmip.HyperV/Network', 'Xmip.HyperV/Machine') {
        [Collections.IDictionary] $manifest = Read-Manifest -Type $_
        @('get', 'set', 'test' | Where-Object {
                $manifest[$_].Contains('requireSecurityContext') }) | Should-BeCollection -Count 0
    }

    It 'uses only the template''s own resources, run in PowerShell 7' {
        [string[]] $types = @($script:Document | ForEach-Object {
                $script:Parsed[$_].resources | ForEach-Object { $_.type } })
        $types | Should-BeCollection @('Xmip.HyperV/Network', 'Xmip.HyperV/Machine')
        [string] $others = 'HyperVDsc|NetworkingDsc|WindowsPowerShell|PowerShellScript'
        foreach ($file in Get-ChildItem -LiteralPath $script:Template -File) {
            Get-Content -LiteralPath $file.FullName -Raw | Should-NotMatchString $others -Because (
                "$($file.Name) uses Xmip's own resources")
        }
    }

    It 'gives <_> every property its manifest requires, and none it does not declare' -ForEach @(
        'network.dsc.yaml', 'machine.dsc.yaml') {
        [Collections.IDictionary] $resource = @($script:Parsed[$_].resources)[0]
        [Collections.IDictionary] $schema = (Read-Manifest -Type $resource.type).schema
        [string[]] $given = @($resource.properties.Keys)
        $schema.required | Where-Object { $_ -notin $given } | Should-BeCollection -Count 0
        $given |
            Where-Object { -not $schema.properties.Contains($_) } |
            Should-BeCollection -Count 0
    }

    It 'finds both Xmip resources of the folder' {
        if (-not $script:HasDsc) {
            Set-ItResult -Skipped -Because $script:NoDsc
        }
        [string] $path = $env:PATH
        try {
            $env:PATH = "$script:Template$([System.IO.Path]::PathSeparator)$path"
            [string[]] $found = @(dsc resource list 'Xmip.HyperV/*' | ConvertFrom-Json |
                    ForEach-Object { $_.type } | Sort-Object)
        }
        finally {
            $env:PATH = $path
        }
        $found | Should-BeCollection @('Xmip.HyperV/Machine', 'Xmip.HyperV/Network')
    }
}

Describe 'The System Tests'' cluster file' {
    BeforeAll {
        if ($script:HasDsc) {
            $script:Evaluated = Invoke-EchoEnvironment
        }
    }

    It 'applies the network, then each machine, with every parameter declared' {
        $script:Steps[0].Name | Should-Be 'network'
        [string[]] $machines = @($script:Read.Machines | ForEach-Object { $_['name'] })
        @($script:Steps | Select-Object -Skip 1 | ForEach-Object { $_.Name }) |
            Should-BeCollection $machines
        foreach ($step in $script:Steps) {
            [Collections.IDictionary] $declared = (
                Read-XmipTestYaml -Path $step.Document).parameters
            foreach ($name in $declared.Keys) {
                $step.Value.ContainsKey($name) | Should-BeTrue -Because "$($step.Name) $name"
            }
        }
    }

    It 'gives the network every value it asks for' {
        if (-not $script:HasDsc) {
            Set-ItResult -Skipped -Because $script:NoDsc
        }
        [hashtable] $network = $script:Evaluated['network']['Network'].properties
        # The switch and the NAT named for the cluster, Xmip-<cluster>; the
        # host on the network's first address.
        $network.name | Should-Be "Xmip-$($script:Read.Cluster)"
        $network.environment | Should-Be "Xmip-$($script:Read.Cluster)"
        $network.gateway | Should-Be '10.77.0.1'
        $network.prefixLength | Should-Be 24
        $network.prefix | Should-Be '10.77.0.0/24'
        # The gateway machine is the way out, over the uplink the host facts found.
        $network.nat | Should-BeFalse
        $network.uplink | Should-Be 'Uplink'
    }

    It 'gives each machine its own values' {
        if (-not $script:HasDsc) {
            Set-ItResult -Skipped -Because $script:NoDsc
        }
        foreach ($machine in $script:Machine) {
            [hashtable] $vm = $script:Evaluated[$machine.name]['Machine'].properties
            foreach ($key in 'name', 'description', 'address', 'memoryGB', 'cpu', 'diskGB',
                'root') {
                $vm[$key] | Should-Be $machine.$key -Because "$($machine.name) $key"
            }
            $vm.network.name | Should-Be "Xmip-$($script:Read.Cluster)"
            $vm.image.family | Should-Be $machine.image.family
            $vm.dynamicMemory.maximumMB | Should-Be $machine.dynamicMemory.maximumMB
        }
    }

    It 'gives a gateway to the machine of each node that declares online and each proxy''s' {
        # RX1 and TX3 alone of the nodes reach past the network in the file,
        # through the gateway machine, the domain controller (the owner,
        # 2026-11-24: "A good choice would be the DC"), and each proxy's
        # machine, which installs from the repositories (ADR-0079), its
        # address before the nodes'; the host keeps its address on the switch.
        $nodes = $script:Made.Content['nodes']
        [string[]] $online = @($nodes.Keys | Where-Object {
                'online' -in @($nodes[$_]['capabilities']) } | ForEach-Object { "XMIP-$_" })
        $online.Count | Should-BeGreaterThan 0
        [string[]] $proxies = @($script:Made.Content['environment']['far_ends']['proxies'] |
                Where-Object { $_ } | ForEach-Object { "XMIP-$_" })
        [string[]] $out = @($script:Machine | Where-Object { $_.network.gateway } |
                ForEach-Object { $_.name })
        $out | Should-BeCollection @($proxies + $online)
        @($script:Machine | Where-Object { $_.network.gateway } |
                ForEach-Object { $_.network.gateway } | Sort-Object -Unique) |
                Should-BeCollection @($script:Read.Gateway.machine.address)
        $script:Read.Common.network.gateway | Should-Be '10.77.0.1'
    }

    It 'gives the gateway machine alone a second adapter, on the uplink' {
        [string] $gateway = "XMIP-$($script:Made.Content['environment']['gateway'])"
        [string[]] $up = @($script:Machine | Where-Object { $_.network.uplink } |
                ForEach-Object { $_.name })
        $up | Should-BeCollection @($gateway)
        if ($script:HasDsc) {
            $script:Evaluated[$gateway]['Machine'].properties.network.uplink |
                Should-Be 'Uplink'
        }
    }

    It 'gives every machine dynamic memory, from its memory_gb up to its most' {
        foreach ($machine in $script:Machine) {
            [hashtable] $dynamic = $machine.dynamicMemory
            $dynamic.minimumMB | Should-BeLessThanOrEqual ($machine.memoryGB * 1024)
            $dynamic.maximumMB | Should-BeGreaterThanOrEqual ($machine.memoryGB * 1024)
        }
    }

    It 'refuses a step whose dsc <_> fails, never reading it as not yet made' -ForEach @(
        'test', 'set') {
        if (-not $script:HasDsc) {
            Set-ItResult -Skipped -Because $script:NoDsc
        }
        [string] $operation = $_
        Mock -ModuleName Xmip dsc { $global:LASTEXITCODE = 1 }
        {
            InModuleScope Xmip -Parameters @{
                Step = $script:Steps[0]; Operation = $operation; Log = [string] $TestDrive
            } {
                param($Step, $Operation, $Log)
                Invoke-XmipDeployStep -Step $Step -Operation $Operation -Log $Log
            }
        } | Should-Throw -ExceptionMessage "REFUSED: network: dsc $operation exit 1*"
    }
}

Describe 'The planned machines' {
    It 'has unique names, addresses and MACs, every address on the network' {
        # ForEach-Object, not .address: an array's .Address is its own method.
        [string[]] $addresses = @($script:Machine | ForEach-Object { $_.address })
        [string[]] $macs = @($addresses | ForEach-Object {
                Get-MachineMacAddress -Address $_ -Prefix $script:HyperVMacPrefix })
        $script:Machine.Count | Should-Be $script:Read.Machines.Count
        @($script:Machine | ForEach-Object { $_.name } | Sort-Object -Unique).Count |
            Should-Be $script:Machine.Count
        @($addresses | Sort-Object -Unique).Count | Should-Be $script:Machine.Count
        @($macs | Sort-Object -Unique).Count | Should-Be $script:Machine.Count
        [string] $prefix = $script:Read.Common.network.prefix
        [string] $mask = Get-MachineNetmask -PrefixLength ([int] ($prefix -replace '^.*/', ''))
        [uint32] $want = ([ipaddress] ($prefix -replace '/.*$')).Address
        $addresses | Where-Object {
            (([ipaddress] $_).Address -band ([ipaddress] $mask).Address) -ne $want
        } | Should-BeCollection -Count 0
    }

    It 'is the environment README.md names, in its order, with its memory, processors and disk' {
        [string] $readme =
        Get-Content -LiteralPath (Join-Path -Path $script:Template -ChildPath 'README.md') -Raw
        # | Machine | Operating system | Role | Memory | CPUs | Disk |
        [string] $row = '(?m)^\| (XMIP-\S+) \|[^|]*\|[^|]*\| ([\d.]+), ([\d.]+)-([\d.]+) GiB \| ' +
        '(\d+) \| (\d+) GiB \|\r?$'
        [string[]] $rows = @([regex]::Matches($readme, $row) | ForEach-Object {
                @($_.Groups | Select-Object -Skip 1 | ForEach-Object { $_.Value }) -join ' ' })
        [string[]] $machines = @($script:Machine | ForEach-Object {
                "$($_.name) $($_.memoryGB) $($_.dynamicMemory.minimumMB / 1024) " +
                "$($_.dynamicMemory.maximumMB / 1024) $($_.cpu) $($_.diskGB)" })
        ($rows -join "`n") | Should-Be ($machines -join "`n")
    }
}

Describe 'The install answers' {
    It 'selects Standard Core unless a machine asks for Datacenter Core' {
        $folder = Join-Path -Path $TestDrive -ChildPath 'server-editions'
        $made = New-XmipTestEnvironment -Folder $folder
        $machines = $made.Content['environment']['machines']
        $servers = @($machines.Keys | Where-Object { $machines[$_]['os'] -eq 'WindowsServer2025' })
        $machines[$servers[1]]['os'] = 'WindowsServer2025Datacenter'
        $steps = Get-XmipTestDeployStep -Environment $made -Run ([string] $TestDrive)
        $password = ConvertTo-SecureString -String 'Pa55word' -AsPlainText -Force
        $expected = @{}
        $expected[$servers[0]] = 'SERVERSTANDARDCORE'
        $expected[$servers[1]] = 'SERVERDATACENTERCORE'
        foreach ($node in $expected.Keys) {
            $vm = @($steps | Where-Object {
                    $_.Document -like '*machine.dsc.yaml' -and $_.Name -like "*-$node"
                })
            $vm.Count | Should-Be 1
            $machine = [pscustomobject] $vm[0].Value
            $mac = Get-MachineMacAddress -Address $machine.address -Prefix $script:HyperVMacPrefix
            $argsForSetup = @{ Machine = $machine; MacAddress = $mac }
            $answer = Get-MachineWindowsAnswer @argsForSetup -AdministratorPassword $password
            $answer | Should-MatchString "<Value>Windows Server 2025 $($expected[$node])</Value>"
        }
    }

    It 'gives each Windows machine an answer that names and addresses it, its password hidden' {
        [securestring] $password = ConvertTo-SecureString -String 'Pa55word' -AsPlainText -Force
        foreach ($machine in @($script:Machine | Where-Object { $_.image.family -eq 'Windows' })) {
            [string] $raw = Get-MachineMacAddress -Address $machine.address -Prefix (
                $script:HyperVMacPrefix)
            [hashtable] $asked = @{
                Machine = $machine; MacAddress = $raw; AdministratorPassword = $password
            }
            [string] $text = Get-MachineWindowsAnswer @asked
            [xml] $answer = $text
            $answer.unattend | Should-NotBeNull
            $text | Should-MatchString "<ComputerName>$($machine.name)</ComputerName>"
            # The static address on the adapter with its MAC: an environment's
            # own network has no DHCP server (2026-11-21).
            [string] $dashed = $raw -replace '(..)(?!$)', '$1-'
            $text | Should-MatchString "<Identifier>$dashed</Identifier>"
            $text | Should-MatchString (
                "<IpAddress wcm:action=`"add`" wcm:keyValue=`"1`">$([regex]::Escape(
                $machine.address))/$($machine.network.prefixLength)</IpAddress>")
            # A route out where the machine has a gateway, and none where not.
            if ($machine.network.gateway) {
                $text | Should-MatchString (
                    "<NextHopAddress>$([regex]::Escape($machine.network.gateway))<")
            }
            else {
                $text | Should-NotMatchString '<Routes>|<NextHopAddress>'
            }
            $text | Should-MatchString "<Value>$([regex]::Escape($machine.image.edition))</Value>"
            $text | Should-NotMatchString 'Pa55word'
            $text | Should-MatchString '<PlainText>false</PlainText>'
            $text | Should-NotMatchString "`r"
        }
    }

    It 'gives each AlmaLinux machine a kickstart with its host name, address, key and clock' {
        [string] $key = 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDummyKeyForTheTestOnly'
        foreach ($machine in @($script:Machine | Where-Object { $_.image.family -eq 'Linux' })) {
            [string] $raw = Get-MachineMacAddress -Address $machine.address -Prefix (
                $script:HyperVMacPrefix)
            [hashtable] $asked = @{
                Machine      = $machine
                PublicKey    = $key
                MacAddress   = $raw
                GuestPackage = $script:HyperVGuestPackage
                Clock        = $script:HyperVClock
            }
            [string] $kickstart = Get-MachineKickstart @asked
            [string] $mac = $raw -replace '(..)(?!$)', '$1:'
            $kickstart | Should-MatchString '(?m)^hyperv-daemons$'
            [string] $hostName = "$($machine.name.ToLowerInvariant()).xmip.test"
            $kickstart |
                Should-MatchString "--device=$mac --bootproto=static --ip=$($machine.address) "
            # A gateway where the machine reaches past the network, the gateway
            # machine's address, none where not.
            [string] $route = $machine.network.gateway ?
            "--gateway=$([regex]::Escape($script:Read.Gateway.machine.address)) " : ''
            $kickstart | Should-MatchString "--netmask=255\.255\.255\.0 $route--nameserver="
            $kickstart | Should-MatchString "--hostname=$([regex]::Escape($hostName)) "
            $kickstart | Should-MatchString ([regex]::Escape("sshkey --username=account `"$key`""))
            # chrony keeps Hyper-V's clock: no machine but one reaches a pool.
            $kickstart | Should-MatchString '(?m)^chrony$'
            $kickstart | Should-MatchString 'refclock PHC /dev/ptp_hyperv '
            # systemd's own udev rules link the clock (50-udev-default.rules).
            $kickstart | Should-NotMatchString 'udev'
            $kickstart | Should-NotMatchString "`r"
        }
    }

    It 'keeps the reference machines headless' {
        [string] $key = 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDummyKeyForTheTestOnly'
        [object[]] $linux = @($script:Machine | Where-Object { $_.image.family -eq 'Linux' })
        foreach ($machine in $linux) {
            [hashtable] $asked = @{ Machine = $machine; PublicKey = $key
                MacAddress = '00155D000001'; GuestPackage = 'hyperv-daemons'
            }
            [string] $kickstart = Get-MachineKickstart @asked
            [string] $environment = "$($machine.image['environment'])"
            if ($environment) {
                $kickstart | Should-MatchString "(?m)^@\^$([regex]::Escape($environment))$"
                $kickstart | Should-MatchString '(?m)^xconfig --startxonboot$'
                $kickstart | Should-NotMatchString '(?m)^skipx$'
            }
            else {
                $kickstart | Should-MatchString '(?m)^@\^minimal-environment$'
                $kickstart | Should-MatchString '(?m)^skipx$'
            }
        }
        foreach ($guest in $script:Machine | Where-Object { $_.image.family -eq 'Windows' }) {
            $guest.image.edition | Should-MatchString 'CORE$'
        }
        @($linux | Where-Object { $_.image['environment'] } | ForEach-Object { $_.name }) |
            Should-BeCollection -Count 0
    }

    It 'writes an answer medium with the label <Label>' -ForEach @(
        @{ Label = 'XMIP'; File = 'autounattend.xml' }
        @{ Label = 'OEMDRV'; File = 'ks.cfg' }
    ) {
        if (-not $IsWindows) {
            Set-ItResult -Skipped -Because 'the image mastering API is Windows''s'
        }
        [string] $path = Join-Path -Path $TestDrive -ChildPath "$Label.iso"
        [hashtable] $medium = @{ Label = $Label; File = [ordered] @{ $File = "answer`n" } }
        New-MachineAnswerMedium -Path $path -Medium $medium -Confirm:$false
        [byte[]] $bytes = [IO.File]::ReadAllBytes($path)
        # The primary volume descriptor is at 0x8000; its volume name at 40.
        [Text.Encoding]::ASCII.GetString($bytes, 0x8028, 32).Trim() | Should-Be $Label
    }
}

Describe 'The network, every Hyper-V and network command a stub' {
    BeforeAll {
        $script:Network = @{
            name = 'Xmip'; environment = 'Xmip-HyperV'; prefix = '10.77.0.0/24'
            gateway = '10.77.0.1'; prefixLength = 24; nat = $true
        }
    }

    BeforeEach {
        Reset-FakeHost
    }

    It 'answers a switch, its address and NAT that are not there as absent, never refused' {
        [hashtable] $got = Invoke-HyperVResource -Kind Network -Operation get -Instance (
            $script:Network)
        $got._exist | Should-BeFalse
        $got.findings | Should-ContainCollection 'Xmip: absent.'
        $got.findings | Should-ContainCollection 'Xmip-HyperV: NAT for 10.77.0.0/24 absent.'
        $got.Contains('_inDesiredState') | Should-BeFalse
        $got.name | Should-Be 'Xmip'
        (Invoke-HyperVResource -Kind Network -Operation test -Instance $script:Network).
        _inDesiredState | Should-BeFalse
    }

    It 'keeps the host''s refusal to list its switches an error' {
        function Get-VMSwitch { throw 'You do not have the required permission.' }
        { Invoke-HyperVResource -Kind Network -Operation get -Instance $script:Network } |
            Should-Throw -ExceptionMessage '*required permission*'
    }

    It 'makes an absent network, then finds it in its desired state and changes nothing' {
        [hashtable] $set = Invoke-HyperVResource -Kind Network -Operation set -Instance (
            $script:Network)
        $set._exist | Should-BeTrue
        $set._inDesiredState | Should-BeTrue
        $script:Called | Should-BeCollection @('New-VMSwitch Xmip Internal',
            'New-NetIPAddress vEthernet (Xmip) 10.77.0.1/24', 'New-NetNat Xmip-HyperV 10.77.0.0/24')
        $script:Called.Clear()
        $null = Invoke-HyperVResource -Kind Network -Operation set -Instance $script:Network
        $script:Called | Should-BeCollection -Count 0
    }

    It 'leaves the gateway the switch adapter''s one manual address, and removes NAT turned off' {
        Add-FakeSwitch -Name 'Xmip' -Type 'Internal'
        Add-FakeAddress -Alias 'vEthernet (Xmip)' -Address '10.78.0.1' -Origin 'Manual'
        Add-FakeAddress -Alias 'vEthernet (Xmip)' -Address '169.254.170.15' -Origin 'WellKnown'
        $script:Fake.Nat = @([pscustomobject] @{
                Name = 'Xmip-HyperV'; InternalIPInterfaceAddressPrefix = '10.77.0.0/24'
            })
        [hashtable] $off = $script:Network.Clone()
        $off['nat'] = $false
        (Invoke-HyperVResource -Kind Network -Operation set -Instance $off)._inDesiredState |
            Should-BeTrue
        $script:Called | Should-BeCollection @('Remove-NetIPAddress 10.78.0.1/24',
            'New-NetIPAddress vEthernet (Xmip) 10.77.0.1/24', 'Remove-NetNat Xmip-HyperV')
    }

    It 'refuses a switch of the name that is not internal, and changes nothing' {
        Add-FakeSwitch -Name 'Xmip' -Type 'External'
        { Invoke-HyperVResource -Kind Network -Operation set -Instance $script:Network } |
            Should-Throw -ExceptionMessage 'REFUSED: Xmip: not one internal switch (External)*'
        $script:Called | Should-BeCollection -Count 0
    }

    It 'finds an uplink that is not one external switch, refuses it and never makes it' {
        # The uplink takes a host adapter: the owner's to make (HyperVUplink.ps1).
        [hashtable] $gateway = $script:Network.Clone()
        $gateway['nat'] = $false
        $gateway['uplink'] = 'Outside'
        [string[]] $found = @((Invoke-HyperVResource -Kind Network -Operation get -Instance (
                    $gateway)).findings)
        @($found -like 'Outside: not one external switch (absent)*New-VMSwitch*') |
            Should-BeCollection -Count 1
        Add-FakeSwitch -Name 'Outside' -Type 'Internal'
        { Invoke-HyperVResource -Kind Network -Operation set -Instance $gateway } |
            Should-Throw -ExceptionMessage 'REFUSED: Outside: not one external switch (Internal)*'
        $script:Called | Should-BeCollection -Count 0
    }

    It 'makes the network beside an external uplink, with no NAT of the host''s' {
        [hashtable] $gateway = $script:Network.Clone()
        $gateway['nat'] = $false
        $gateway['uplink'] = 'Outside'
        Add-FakeSwitch -Name 'Outside' -Type 'External'
        (Invoke-HyperVResource -Kind Network -Operation set -Instance $gateway)._inDesiredState |
            Should-BeTrue
        $script:Called | Should-BeCollection @('New-VMSwitch Xmip Internal',
            'New-NetIPAddress vEthernet (Xmip) 10.77.0.1/24')
    }
}

Describe 'The machine, every Hyper-V command a stub' {
    BeforeAll {
        # The answer medium is written by MachineAnswer.ps1, held above; an
        # AlmaLinux guest answers SSH only where an It says so.
        function New-MachineAnswerMedium {
            [CmdletBinding(SupportsShouldProcess)]
            param([string] $Path, [hashtable] $Medium)
            $script:Called.Add("New-MachineAnswerMedium $($Medium.Label)")
            Set-Content -LiteralPath $Path -Value $Medium.Label
        }

        function Test-Connection {
            return $false
        }
    }

    BeforeEach {
        Reset-FakeHost
        $script:Linux = New-FakeInstance -Family 'Linux'
    }

    It 'answers a machine that is not there as absent, never refused' {
        [hashtable] $got = Invoke-HyperVResource -Kind Machine -Operation get -Instance (
            $script:Linux)
        $got._exist | Should-BeFalse
        $got.installation | Should-Be 'Absent'
        $got.running | Should-BeFalse
        $got.findings | Should-BeCollection @('XMIP-IN01: absent.')
        (Invoke-HyperVResource -Kind Machine -Operation test -Instance $script:Linux).
        _inDesiredState | Should-BeFalse
    }

    It 'keeps the host''s refusal to list its VMs an error' {
        function Get-VM { throw 'You do not have the required permission.' }
        { Invoke-HyperVResource -Kind Machine -Operation test -Instance $script:Linux } |
            Should-Throw -ExceptionMessage '*required permission*'
    }

    It 'makes an absent machine, gives it its hardware and media, and starts it installing' {
        [hashtable] $set = Invoke-HyperVResource -Kind Machine -Operation set -Instance (
            $script:Linux)
        $script:Called | Should-BeCollection @(
            'New-VHD', 'New-VM', 'Set-VM', 'Connect-VMNetworkAdapter',
            'Set-VMNetworkAdapter 00155D4D003D', 'Add-VMDvdDrive 1', 'Add-VMDvdDrive 2',
            'Set-VMFirmware 0,1,2', 'New-MachineAnswerMedium OEMDRV', 'Set-VMDvdDrive 1',
            'Set-VMDvdDrive 2', 'Start-VM')
        # Its role and system in one line, the VM's notes.
        $script:Fake.Vm[0].Notes | Should-Be $script:Linux['description']
        $set._exist | Should-BeTrue
        $set.installation | Should-Be 'Installing'
        $set.running | Should-BeTrue
        $set.findings | Should-BeCollection @('XMIP-IN01: Installing, running True.')
        $set._inDesiredState | Should-BeFalse
    }

    It 'gives a machine dynamic memory between its least and its most, then finds it as it is' {
        $script:Linux['dynamicMemory'] = @{ minimumMB = 512; maximumMB = 3072 }
        $null = Invoke-HyperVResource -Kind Machine -Operation set -Instance $script:Linux
        $script:Called | Should-ContainCollection 'Set-VM dynamic 512-3072'
        [object] $vm = $script:Fake.Vm[0]
        $vm.DynamicMemoryEnabled | Should-BeTrue
        $vm.MemoryStartup | Should-Be 4GB
        Get-HyperVHardwareFinding -Instance $script:Linux -Vm $vm | Should-BeCollection -Count 0
        $vm.MemoryMaximum = 2GB
        Get-HyperVHardwareFinding -Instance $script:Linux -Vm $vm |
            Should-Be "XMIP-IN01: its MemoryMaximum is $(2GB), not $(3GB)."
    }

    It 'gives a Windows 11 machine its TPM before its media, then presses Enter as it starts' {
        if (-not $IsWindows) {
            # Its answer carries the Administrator secret, which Export-Clixml
            # encrypts only on Windows and only Windows reads: off Windows it
            # is refused, as DeployMachine.Test.ps1 holds.
            Set-ItResult -Skipped -Because 'a Windows machine''s secret is Windows''s alone'
        }
        [hashtable] $windows = New-FakeInstance -Family 'Windows'
        function Get-CimInstance {
            param([string] $Namespace, [string] $ClassName, [string] $Filter)
            return [pscustomobject] @{
                Class       = $ClassName
                ElementName = $Filter -replace "^ElementName = '(.*)'$", '$1'
            }
        }
        function Get-CimAssociatedInstance {
            param([object] $InputObject, [string] $ResultClassName)
            return [pscustomobject] @{
                Name = "$ResultClassName of $($InputObject.Class) $($InputObject.ElementName)"
            }
        }
        function Invoke-CimMethod {
            param([object] $InputObject, [string] $MethodName, [hashtable] $Arguments)
            $script:Called.Add("$($InputObject.Name) $MethodName $($Arguments.keyCode)")
        }
        function Start-Sleep {
            param([int] $Milliseconds)
            $script:Slept += $Milliseconds
        }
        # PowerShell Direct does not answer while Windows installs.
        function Invoke-Command { }
        $script:Slept = 0
        [hashtable] $set = Invoke-HyperVResource -Kind Machine -Operation set -Instance $windows
        [string[]] $press = @('Msvm_Keyboard of Msvm_ComputerSystem XMIP-DEV01 TypeKey 13') * 40
        [string[]] $steps = @(
            'New-VHD', 'New-VM', 'Set-VM', 'Connect-VMNetworkAdapter',
            'Set-VMNetworkAdapter 00155D4D001E', 'Add-VMDvdDrive 1', 'Add-VMDvdDrive 2',
            'Set-VMFirmware 0,1,2', 'Set-VMKeyProtector', 'Enable-VMTPM',
            'New-MachineAnswerMedium XMIP', 'Set-VMDvdDrive 1', 'Set-VMDvdDrive 2', 'Start-VM')
        $script:Called | Should-BeCollection ($steps + $press)
        $script:Slept | Should-Be 20000
        $set.installation | Should-Be 'Installing'
        $set.findings | Should-BeCollection @('XMIP-DEV01: Installing, running True.')
    }

    It 'answers its state alone while it installs: nothing on another stream before it' {
        # DSC reads the first line a resource writes as its answer, and
        # pwsh -File writes a warning to standard output too.
        Add-FakeMachine -Instance $script:Linux -State 'Running'
        [object[]] $written = @(Invoke-HyperVResource -Kind Machine -Operation set -Instance (
                $script:Linux) *>&1)
        $written.Count | Should-Be 1
        $written[0] | Should-HaveType [hashtable]
        $written[0].installation | Should-Be 'Installing'
        $written[0]._inDesiredState | Should-BeFalse
        $script:Called | Should-BeCollection -Count 0
    }

    It 'refuses a VM with two adapters, never giving both its MAC, and changes nothing' {
        Add-FakeMachine -Instance $script:Linux -State 'Off'
        $script:Fake.Vm[0].NetworkAdapters += [pscustomobject] @{ Name = 'Network Adapter'
            SwitchName = 'Default Switch'; MacAddress = '00155D000001'
        }
        Get-HyperVHardwareFinding -Instance $script:Linux -Vm $script:Fake.Vm[0] |
            Should-Be 'XMIP-IN01: has not one adapter, on Xmip, with the MAC 00155D4D003D.'
        { Invoke-HyperVResource -Kind Machine -Operation set -Instance $script:Linux } |
            Should-Throw -ExceptionMessage 'REFUSED: XMIP-IN01 has 2 adapters, not one*'
        $script:Called | Should-BeCollection -Count 0
    }

    It 'gives a gateway machine its Uplink, its own MAC, and never boots from it' {
        Add-FakeMachine -Instance $script:Linux -State 'Off'
        $script:Linux['network']['uplink'] = 'Outside'
        Get-HyperVHardwareFinding -Instance $script:Linux -Vm $script:Fake.Vm[0] | Should-Be (
            'XMIP-IN01: has not one adapter Uplink, on Outside, with the MAC 02155D4D003D.')
        function Set-VMFirmware {
            param([string] $VMName, [string] $EnableSecureBoot, [string] $SecureBootTemplate,
                [object[]] $BootOrder)
            $script:Booted = @($BootOrder | Where-Object {
                    $null -ne $_.PSObject.Properties['Name'] } | ForEach-Object { $_.Name })
        }
        Set-HyperVHardware -Instance $script:Linux -Confirm:$false
        $script:Called | Should-BeCollection @('Set-VM', 'Connect-VMNetworkAdapter',
            'Set-VMNetworkAdapter 00155D4D003D', 'Add-VMNetworkAdapter Uplink Outside',
            'Connect-VMNetworkAdapter Uplink', 'Set-VMNetworkAdapter 02155D4D003D')
        $script:Booted | Should-BeCollection @('Network Adapter')
        Get-HyperVHardwareFinding -Instance $script:Linux -Vm $script:Fake.Vm[0] |
            Should-BeCollection -Count 0
    }

    It 'refuses an Uplink on a machine that is no gateway, never removing it' {
        $script:Linux['network']['uplink'] = 'Outside'
        Add-FakeMachine -Instance $script:Linux -State 'Off'
        $script:Linux['network']['uplink'] = ''
        Get-HyperVHardwareFinding -Instance $script:Linux -Vm $script:Fake.Vm[0] |
            Should-Be 'XMIP-IN01: has an adapter Uplink.'
        { Set-HyperVHardware -Instance $script:Linux -Confirm:$false } |
            Should-Throw -ExceptionMessage 'REFUSED: XMIP-IN01 has 2 adapters, not one;*'
        $script:Called | Should-BeCollection -Count 0
    }

    It 'removes an installed guest''s media and is then in its desired state' {
        $null = Invoke-HyperVResource -Kind Machine -Operation set -Instance $script:Linux
        function Test-Connection { $true }
        [hashtable] $set = Invoke-HyperVResource -Kind Machine -Operation set -Instance (
            $script:Linux)
        @($script:Fake.Vm[0].DVDDrives | Where-Object { $_.Path }) | Should-BeCollection -Count 0
        Test-Path -LiteralPath (Join-Path -Path $TestDrive -ChildPath 'XMIP-IN01/answer.iso') |
            Should-BeFalse
        Test-Path -LiteralPath (Join-Path -Path $TestDrive -ChildPath 'XMIP-IN01/installed') |
            Should-BeTrue
        $set.installation | Should-Be 'Done'
        $set._inDesiredState | Should-BeTrue
    }

    It 'finds nothing to change in hardware that is as the machine needs' {
        [hashtable] $windows = New-FakeInstance -Family 'Windows'
        Add-FakeMachine -Instance $windows -State 'Off'
        Get-HyperVHardwareFinding -Instance $windows -Vm $script:Fake.Vm[0] |
            Should-BeCollection -Count 0
    }

    It 'finds a VM that boots a DVD drive before its disk, and one with dynamic memory' {
        Add-FakeMachine -Instance $script:Linux -State 'Off'
        $script:Fake.Firmware.BootOrder = @(New-FakeBoot -Location 1; New-FakeBoot -Location 0)
        $script:Fake.Vm[0].DynamicMemoryEnabled = $true
        [string[]] $found = @(Get-HyperVHardwareFinding -Instance $script:Linux -Vm (
                $script:Fake.Vm[0]))
        [string] $boot = 'XMIP-IN01: does not boot its disk first, then its DVD drives.'
        $found | Should-ContainCollection $boot
        $found | Should-ContainCollection 'XMIP-IN01: its DynamicMemoryEnabled is True, not False.'
    }

    It 'refuses to change the hardware of a VM that is not off, never stopping it' {
        Add-FakeMachine -Instance $script:Linux -State 'Running'
        { Set-HyperVHardware -Instance $script:Linux -Confirm:$false } |
            Should-Throw -ExceptionMessage 'REFUSED: XMIP-IN01 is Running*'
        $script:Called | Should-BeCollection -Count 0
    }

    It 'says a VM never started is NotStarted, a started one Installing, an installed one Done' {
        Add-FakeMachine -Instance $script:Linux -State 'Off'
        [object] $vm = $script:Fake.Vm[0]
        Get-HyperVInstallationState -Instance $script:Linux -Vm $vm | Should-Be 'NotStarted'
        $vm.State = 'Running'
        Get-HyperVInstallationState -Instance $script:Linux -Vm $vm | Should-Be 'Installing'
        $vm.State = 'Off'
        $null = New-Item -Path (
            Join-Path -Path $TestDrive -ChildPath 'XMIP-IN01/installed') -ItemType File -Force
        Get-HyperVInstallationState -Instance $script:Linux -Vm $vm | Should-Be 'Done'
        (Invoke-HyperVResource -Kind Machine -Operation test -Instance $script:Linux).
        _inDesiredState | Should-BeFalse
    }
}
