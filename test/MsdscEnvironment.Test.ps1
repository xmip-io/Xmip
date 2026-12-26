#requires -PSEdition Core

<#
    The environment templates (deploy/dsc/msdsc/environment and
    deploy/dsc/ansible; ADR-0015, amendment 2026-10-21) without the
    machines: what can be held on any machine, unelevated.

    - The Microsoft DSC v3 documents parse as YAML, read by the module's
      YAML reader and evaluated by DSC below; each document declares every
      parameter it uses and uses every one it declares — but staging, which
      Xmip.Environment/Machine gives every document it applies.
    - Every document requires DSC's floor, prerequisite.toml's, and none
      asks for elevation whole; each resource manifest elevates exactly the
      methods that need administrator rights.
    - The resource manifests of the folder are found by DSC.
    - The Ansible role makes node.xmip the node's alone to write, and masks
      the node's key, never logging or diffing it; ansible-playbook
      --syntax-check where Ansible is here, SKIPPED where it is not.
    - The Reference Environment on Hyper-V (ADR-0015, amendment
      2026-11-25) runs through DSC as Deploy-XmipEnvironment applies it,
      with every resource replaced by Microsoft.DSC.Debug/Echo: the names
      are given every node machine's address, each node machine is given its
      node's files and values and the environment's known_hosts, each node
      the receivers of [environment.far_ends], each far end its program,
      each proxy what it runs (test/DeployProxy.Test.ps1 holds the rest),
      and every node the file declares is mapped to a machine of its own.
    - An AlmaLinux machine is reached over OpenSSH with the environment's
      key and known_hosts, checked strictly, and DSC is brought to it only
      from a tarball whose SHA-256 is the one named.
    - A Windows machine is reached through Invoke-EnvironmentCommand alone,
      and what it warns of stays off the resource's answer: a domain join
      and the Started step run as DSC runs them, the machine a Windows
      PowerShell session of this computer's own (Windows; SKIPPED off it).
    - The Xmip resources' own steps that touch nothing but a folder:
      a file in place, the ports a configuration listens on, the staging
      folder, and node.xmip made the node's alone to write on a file of the
      test's own (Windows ACLs or Linux owner, group and mode).

    The machines themselves are proved by running Deploy-XmipEnvironment:
    deploy/dsc/README.md.

    Style: doc/governance/powershell-style.md
#>
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '',
    Justification = 'Stub with the real signature')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSUseShouldProcessForStateChangingFunctions', '',
    Justification = 'Test stubs and helpers change nothing but the test drive')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSAvoidUsingConvertToSecureStringWithPlainText', '',
    Justification = 'A test password for a session of this computer''s own')]
param()

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    [string] $script:Template =
    Join-Path -Path $script:Root -ChildPath 'deploy/dsc/msdsc/environment'
    foreach ($part in 'Program.ps1', 'NodeMachine.ps1', 'NodeFile.ps1', 'NodeOpening.ps1',
        'NodeFirewalld.ps1', 'NodeAccess.ps1', 'NodeBuild.ps1', 'NodePackage.ps1',
        'NodeProgram.ps1', 'NodeService.ps1', 'NodeProxy.ps1', 'NodeProxySetting.ps1',
        'NodeMembership.ps1', 'EnvironmentSsh.ps1',
        'EnvironmentMachine.ps1',
        'EnvironmentSlice.ps1', 'EnvironmentDomain.ps1') {
        . (Join-Path -Path $script:Template -ChildPath $part)
    }
    [bool] $script:HasDsc = $null -ne (Get-Command -Name dsc -ErrorAction Ignore)
    [string] $script:NoDsc = 'dsc (Microsoft DSC v3) is not on PATH; README.md installs it'
    [string[]] $script:Document = @('machine.dsc.yaml', 'names.dsc.yaml', 'node.dsc.yaml',
        'name.dsc.yaml', 'domain.dsc.yaml', 'gateway.dsc.yaml', 'started.dsc.yaml',
        'far-end.dsc.yaml', 'far-end-program.dsc.yaml', 'proxy.dsc.yaml',
        'proxy-software.dsc.yaml')

    # The Reference Environment on Hyper-V as Deploy-XmipEnvironment
    # applies it: its steps of this folder, the names and each node, each
    # evaluated with the values of the parameters its document declares.
    # The machine an instance is applied on by its step's name, its slice as
    # "<name> slice".
    $script:Made =
    New-XmipTestEnvironment -Folder (Join-Path -Path $TestDrive -ChildPath 'environment')
    $script:Read = Read-XmipTestEnvironment -Environment $script:Made -Run ([string] $TestDrive)
    [hashtable[]] $script:Steps = @(Get-XmipTestDeployStep -Environment $script:Made -Run (
            [string] $TestDrive) | Where-Object {
            [IO.Path]::GetFullPath((Split-Path -Path $_.Document -Parent)) -eq
            [IO.Path]::GetFullPath($script:Template) })
    $script:Nodes = @{}
    foreach ($step in $script:Steps | Where-Object { $_.Value.ContainsKey('node') }) {
        $script:Nodes[$step.Name] = $step.Value.machine
    }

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
                if ($step.Value.ContainsKey($name)) {
                    $value[$name] = $step.Value[$name]
                }
            }
            [string] $file = Join-Path -Path $TestDrive -ChildPath "$($step.Name).parameters.yaml"
            Write-XmipTestYaml -Path $file -Value @{ parameters = $value }
            [string] $json = dsc config --parameters-file $file get --file $document
            if ($LASTEXITCODE -ne 0) {
                throw [System.InvalidOperationException]::new(
                    "dsc could not evaluate the cluster file's $($step.Name).")
            }
            foreach ($echo in ($json | ConvertFrom-Json -AsHashtable).results) {
                $output = $echo.result.actualState.output
                switch ($output.type) {
                    'Xmip.Environment/Machine' { $result[$step.Name] = $output.properties }
                    'Xmip.Environment/Slice' { $result["$($step.Name) slice"] = $output.properties }
                }
            }
        }
        return $result
    }

    # environment.resource.ps1 set as DSC runs it, the instance on standard
    # input, its machine a Windows PowerShell session of this computer's own
    # whose commands -Machine stubs there, given the folder its state is
    # kept in; PowerShell Remoting writes from it as from PowerShell Direct
    # and WinRM. Hyper-V is never asked. Answers standard output and error.
    function Invoke-EnvironmentResourceHere {
        param(
            [Parameter(Mandatory)]
            [string] $Kind,

            [Parameter(Mandatory)]
            [hashtable] $Instance,

            [Parameter(Mandatory)]
            [string] $Machine
        )

        [string] $secret = Join-Path -Path $TestDrive -ChildPath 'administrator.xml'
        [securestring] $password = ConvertTo-SecureString -String 'Pa55word' -AsPlainText -Force
        [pscredential]::new('Administrator', $password) | Export-Clixml -LiteralPath $secret
        $Instance.secretPath = $secret
        [string] $stub = Join-Path -Path $TestDrive -ChildPath "$Kind.machine.ps1"
        Set-Content -LiteralPath $stub -Value $Machine
        [string] $probe = Join-Path -Path $TestDrive -ChildPath "$Kind.probe.ps1"
        Set-Content -LiteralPath $probe -Value @'
param($Resource, $Kind, $Stub, $Folder)
$global:MachineStub = [scriptblock]::Create((Get-Content -LiteralPath $Stub -Raw))
$global:MachineFolder = $Folder
function global:Get-VM { }
function global:New-PSSession {
    [CmdletBinding()]
    param($VMName, $ComputerName, $Credential)
    $session = Microsoft.PowerShell.Core\New-PSSession -UseWindowsPowerShell
    $null = Invoke-Command -Session $session -ArgumentList $MachineFolder -ScriptBlock $MachineStub
    $session
}
& $Resource -Kind $Kind -Operation set
'@
        [string] $resource = Join-Path -Path $script:Template -ChildPath 'environment.resource.ps1'
        [string] $said = Join-Path -Path $TestDrive -ChildPath "$Kind.err"
        [string[]] $out = @($Instance | ConvertTo-Json -Depth 5 -Compress |
                & pwsh -NoLogo -NonInteractive -NoProfile -File $probe $resource $Kind $stub (
                    [string] $TestDrive) 2> $said)
        return @{ Out = $out; Error = @(Get-Content -LiteralPath $said) }
    }

    if ($script:HasDsc) {
        $script:Parsed = @{}
        foreach ($name in $script:Document) {
            $script:Parsed[$name] =
            Read-XmipTestYaml -Path (Join-Path -Path $script:Template -ChildPath $name)
        }
    }

    $script:Declared = InModuleScope Xmip { Read-XmipSystemTestCluster }
}

Describe 'The documents' {
    BeforeEach {
        if (-not $script:HasDsc) {
            Set-ItResult -Skipped -Because $script:NoDsc
        }
    }

    It 'parses <_> as YAML' -ForEach @('machine.dsc.yaml', 'names.dsc.yaml', 'node.dsc.yaml',
        'name.dsc.yaml', 'domain.dsc.yaml', 'gateway.dsc.yaml', 'started.dsc.yaml',
        'far-end.dsc.yaml', 'far-end-program.dsc.yaml', 'proxy.dsc.yaml',
        'proxy-software.dsc.yaml') {
        $script:Parsed[$_] | Should-NotBeNull
    }

    It 'declares in <_> every parameter it uses, and uses every one' -ForEach @(
        'machine.dsc.yaml', 'names.dsc.yaml', 'node.dsc.yaml', 'name.dsc.yaml',
        'domain.dsc.yaml', 'gateway.dsc.yaml', 'started.dsc.yaml',
        'far-end.dsc.yaml', 'far-end-program.dsc.yaml', 'proxy.dsc.yaml',
        'proxy-software.dsc.yaml') {
        [string] $text =
        Get-Content -LiteralPath (Join-Path -Path $script:Template -ChildPath $_) -Raw
        [string[]] $used = @(@([regex]::Matches($text, "parameters\('(\w+)'\)") |
                    ForEach-Object { $_.Groups[1].Value }) + 'staging' | Sort-Object -Unique)
        [string[]] $declared = @(@($script:Parsed[$_].parameters.Keys) + 'staging' |
                Sort-Object -Unique)
        ($used -join ',') | Should-Be ($declared -join ',')
    }

    It 'requires DSC''s floor or newer in <_>' -ForEach @('machine.dsc.yaml',
        'names.dsc.yaml', 'node.dsc.yaml', 'name.dsc.yaml', 'domain.dsc.yaml',
        'gateway.dsc.yaml', 'started.dsc.yaml',
        'far-end.dsc.yaml', 'far-end-program.dsc.yaml', 'proxy.dsc.yaml',
        'proxy-software.dsc.yaml') {
        $script:Parsed[$_].directives.version | Should-Be "^$(Get-XmipTestFloor -Name 'dsc')"
    }

    It 'leaves elevation in <_> to each resource, never the whole document' -ForEach @(
        'machine.dsc.yaml', 'names.dsc.yaml', 'node.dsc.yaml', 'name.dsc.yaml',
        'domain.dsc.yaml', 'gateway.dsc.yaml', 'started.dsc.yaml',
        'far-end.dsc.yaml', 'far-end-program.dsc.yaml', 'proxy.dsc.yaml',
        'proxy-software.dsc.yaml') {
        $script:Parsed[$_].directives.Contains('securityContext') | Should-BeFalse
    }

    It 'elevates exactly the methods of <Type> that need administrator rights' -ForEach @(
        @{ Type = 'Xmip.Environment/Machine'; Elevated = @() }
        @{ Type = 'Xmip.Environment/Slice'; Elevated = @() }
        @{ Type = 'Xmip.Environment/Started'; Elevated = @() }
        @{ Type = 'Xmip.Environment/Domain'; Elevated = @() }
        @{ Type = 'Xmip.Environment/Gateway'; Elevated = @() }
        @{ Type = 'Xmip.Environment/Name'; Elevated = @('get', 'set', 'test') }
        @{ Type = 'Xmip.Node/Account'; Elevated = @('set') }
        @{ Type = 'Xmip.Node/File'; Elevated = @('get', 'set', 'test') }
        @{ Type = 'Xmip.Node/Opening'; Elevated = @('get', 'set', 'test') }
        @{ Type = 'Xmip.Node/Package'; Elevated = @('set') }
        @{ Type = 'Xmip.Node/Service'; Elevated = @('set') }
        @{ Type = 'Xmip.Node/Slice'; Elevated = @('get', 'set', 'test') }
        @{ Type = 'Xmip.Node/Program'; Elevated = @('get', 'set', 'test') }
        @{ Type = 'Xmip.Node/Proxy'; Elevated = @('get', 'set', 'test') }
        @{ Type = 'Xmip.Node/ProxySetting'; Elevated = @('get', 'set', 'test') }
        @{ Type = 'Xmip.Node/Membership'; Elevated = @('get', 'set', 'test') }
    ) {
        [string] $file = ($Type -replace '^Xmip\.', 'xmip-' -replace '/', '-').ToLowerInvariant()
        [hashtable] $manifest = Read-XmipTestYaml -Path (
            Join-Path -Path $script:Template -ChildPath "$file.dsc.resource.yaml")
        [string[]] $found = @('get', 'set', 'test' | Where-Object {
                $manifest[$_]['requireSecurityContext'] -eq 'elevated'
            })

        ($found -join ',') | Should-Be ($Elevated -join ',')
    }

    It 'uses no Windows PowerShell adapter' {
        foreach ($name in $script:Document) {
            [string] $text =
            Get-Content -LiteralPath (Join-Path -Path $script:Template -ChildPath $name) -Raw
            $text | Should-NotMatchString 'WindowsPowerShell' -Because "$name uses DSC's own"
        }
    }

    It 'finds every Xmip resource of the folder' {
        [string] $path = $env:PATH

        try {
            $env:PATH = "$script:Template$([System.IO.Path]::PathSeparator)$path"
            [string[]] $found = @(dsc resource list 'Xmip.*' | ConvertFrom-Json |
                    ForEach-Object { $_.type } | Sort-Object)
        }
        finally {
            $env:PATH = $path
        }

        $found | Should-BeCollection @('Xmip.Environment/Domain', 'Xmip.Environment/Gateway',
            'Xmip.Environment/Machine', 'Xmip.Environment/Name',
            'Xmip.Environment/Slice', 'Xmip.Environment/Started',
            'Xmip.Node/Account', 'Xmip.Node/File', 'Xmip.Node/Membership',
            'Xmip.Node/Opening', 'Xmip.Node/Package',
            'Xmip.Node/Program', 'Xmip.Node/Proxy', 'Xmip.Node/ProxySetting',
            'Xmip.Node/Service', 'Xmip.Node/Slice')
    }
}

Describe 'The System Tests'' cluster file' {
    BeforeAll {
        if ($script:HasDsc) {
            $script:Evaluated = Invoke-EchoEnvironment
        }
    }

    BeforeEach {
        if (-not $script:HasDsc) {
            Set-ItResult -Skipped -Because $script:NoDsc
        }
    }

    It 'maps every node the System Tests'' cluster file declares, each on a machine' {
        # The owner's node plan of 2026-11-22, OP1 on the operator's machine.
        $script:Nodes.Count | Should-Be @($script:Declared.Nodes).Count
        foreach ($node in $script:Nodes.Keys) {
            $script:Declared.Nodes | Should-ContainCollection $node
        }
    }

    It 'gives the names every node machine''s address under the cluster''s name' {
        $names = $script:Evaluated['names']
        $names.document | Should-Be 'name.dsc.yaml'
        # On the domain controller, the network's DNS server.
        $names.name | Should-Be "XMIP-$($script:Made.Content['environment']['domain_controller'])"
        [string[]] $addresses = @($script:Nodes.Values | ForEach-Object { $_.address } |
                Sort-Object)
        [string] $named = $script:Read.Cluster
        $cluster = $names.parameters.records | Where-Object { $_.name -eq $named }
        @($cluster.addresses | Sort-Object) | Should-BeCollection $addresses
    }

    It 'gives each node machine its node, its files and its family''s package' {
        foreach ($node in $script:Nodes.Keys) {
            $machine = $script:Evaluated[$node]
            $machine.name | Should-Be $script:Nodes[$node].name
            $machine.document | Should-Be 'node.dsc.yaml'
            $machine.parameters.node | Should-Be $node
            $machine.parameters.family | Should-Be $script:Nodes[$node].family
            # The node is given its slice, signed here, and the authority's
            # certificate; never the cluster's file (ADR-0031, 2026-11-06).
            $machine.files.Keys | Should-ContainCollection 'node.xmip'
            $machine.files.Keys | Should-ContainCollection 'authority.pem'
            # Its firewall's openings, as xmip-service --openings printed them
            # beside its slice (ADR-0028, amendment 2026-12-08).
            $machine.files.Keys | Should-ContainCollection 'openings'
            # Who holds which role on it (ADR-0009, amendment 2026-12-26).
            $machine.files['approved.toml'] | Should-BeLikeString '*membership*approved.toml'
            [string] $family = $machine.parameters.family
            $machine.files['directory.toml'] | Should-BeLikeString "*$family*directory.toml"
            $machine.files.Keys | Should-NotContainCollection 'cluster.xmip'
            $machine.files['node.xmip'] | Should-BeLikeString '**node.xmip'
            $machine.files['node.key'] | Should-BeLikeString "*$node*node.key"
            $machine.knownHosts | Should-Be 'known_hosts'
            # Either family is brought PowerShell 7 and DSC: Windows Server
            # ships Windows PowerShell alone.
            (@($machine.tools.Keys | Sort-Object) -join ',') | Should-Be 'dsc,pwsh'
            [string] $account =
            $machine.parameters.family -eq 'Windows' ? "NT SERVICE\xmip-$node" : 'xmip'
            $machine.parameters.account | Should-Be $account
        }
    }

    It 'tells each node machine the far ends, whether they push, and every node placed over' {
        # The receivers a Send Port puts on, given as xmip-service --bind
        # takes them; each Receive Location listens for the senders' push.
        [string[]] $receivers = @($script:Made.Content['environment']['far_ends']['receivers'])
        [string] $farEnd = $receivers -join ','
        $farEnd | Should-NotBeEmptyString
        [string[]] $mapped = @($script:Nodes.Keys | Sort-Object)

        foreach ($node in $script:Nodes.Keys) {
            $slice = $script:Evaluated["$node slice"]
            $slice.node | Should-Be $node
            $slice.bind | Should-Be $farEnd
            $slice.listen | Should-Be ($receivers.Count -gt 0)
            @($slice.nodes -split ',' | Sort-Object) | Should-BeCollection $mapped
            $slice.authority | Should-Be $script:Made.Facts.Authority
            $slice.into | Should-BeLikeString "*$node"
        }
    }

    It 'gives each far end its machine, its certificate and its program, registered by name' {
        if (-not $script:HasDsc) {
            Set-ItResult -Skipped -Because $script:NoDsc
        }
        $farEnds = $script:Made.Content['environment']['far_ends']
        [string[]] $far = @(@($farEnds['senders']) + @($farEnds['receivers']))
        $far.Count | Should-Be 6
        foreach ($name in $far) {
            [hashtable] $machine = $script:Evaluated[$name]
            $machine.document | Should-Be 'far-end-program.dsc.yaml'
            $machine.parameters.name | Should-Be $name
            $machine.files['node.key'] | Should-BeLikeString "*$name*node.key"
            $machine.files.Keys | Should-ContainCollection $machine.parameters.program
        }
    }

    It 'gives each proxy its machine and what it runs, and no file' {
        # ADR-0079: the far ends [environment.far_ends] proxies lists, each
        # running what the proxy settings beside the file say.
        [string[]] $proxies = @($script:Made.Content['environment']['far_ends']['proxies'] |
                Where-Object { $_ })
        if ($proxies.Count -eq 0) {
            Set-ItResult -Skipped -Because 'the Reference Environment names no proxy'
        }
        foreach ($name in $proxies) {
            [hashtable] $machine = $script:Evaluated[$name]
            [hashtable] $read = @($script:Read.Proxies | Where-Object { $_.name -eq $name })[0]
            $machine.name | Should-Be "XMIP-$name"
            $machine.family | Should-Be 'Linux'
            $machine.document | Should-Be 'proxy-software.dsc.yaml'
            $machine.files.Count | Should-Be 0
            $machine.parameters.name | Should-Be $name
            $machine.parameters.software.configuration | Should-Be $read.software.configuration
        }
    }
}

Describe 'The Ansible role xmip_node' {
    BeforeAll {
        [string] $script:Tasks =
        Join-Path -Path $script:Root -ChildPath 'deploy/dsc/ansible/roles/xmip_node/tasks'
        $script:Role = @{}
        foreach ($family in 'linux', 'windows') {
            $script:Role[$family] = @(Read-XmipTestYaml -Path (
                    Join-Path -Path $script:Tasks -ChildPath "$family.yml"))
        }
        [bool] $script:HasAnsible = $null -ne (
            Get-Command -Name ansible-playbook -ErrorAction Ignore)
    }

    It 'makes node.xmip on Linux the node account''s and root''s, mode 0640' {
        [object[]] $held = @($script:Role.linux | Where-Object {
                $_.Contains('ansible.builtin.file') -and
                $_['ansible.builtin.file'].path -like '*/node.xmip'
            })
        [object[]] $written = @($script:Role.linux | Where-Object {
                $_.Contains('ansible.builtin.copy') -and
                $_['ansible.builtin.copy'].dest -like '*/node.xmip'
            })

        $held.Count | Should-Be 1
        $written.Count | Should-Be 1
        foreach ($task in $held[0]['ansible.builtin.file'], $written[0]['ansible.builtin.copy']) {
            $task.owner | Should-Be '{{ xmip_account }}'
            $task.group | Should-Be 'root'
            $task.mode | Should-Be '0640'
        }
    }

    It 'makes node.xmip on Windows writable by the node''s account and the administrators alone' {
        $inheritance = $script:Role.windows | Where-Object {
            $_.Contains('ansible.windows.win_acl_inheritance') -and
            $_['ansible.windows.win_acl_inheritance'].path -like '*node.xmip'
        }
        $acl = $script:Role.windows | Where-Object {
            $_.Contains('ansible.windows.win_acl') -and
            $_['ansible.windows.win_acl'].path -like '*node.xmip'
        }

        $inheritance['ansible.windows.win_acl_inheritance'].state | Should-Be 'absent'
        @($acl.loop | ForEach-Object { "$($_.user)=$($_.rights)" }) | Should-BeCollection @(
            'SYSTEM=FullControl', 'Administrators=FullControl', '{{ xmip_account }}=Modify')
    }

    It 'masks the node''s key on <_>, never logged or diffed' -ForEach 'linux', 'windows' {
        [object[]] $key = @($script:Role[$_] | Where-Object { $_.name -like '*key*' })

        $key.Count | Should-Be 1
        $key[0].no_log | Should-BeTrue
        $key[0].Contains('diff') | Should-BeTrue
        $key[0].diff | Should-BeFalse
        $key[0].vars.xmip_node_key | Should-MatchString 'register_secret'
        @($script:Role[$_] | Where-Object { "$($_['loop'])" -match 'node\.key' }) |
            Should-BeCollection -Count 0 -Because 'the key is copied by its own task alone'
    }

    It 'names only modules the installed collections have, Hyper-V''s included' {
        if (-not $script:HasAnsible) {
            Set-ItResult -Skipped -Because ('SKIPPED: ansible-doc is not on PATH; ' +
                'deploy/dsc/README.md installs it')
            return
        }

        [string] $roles = Join-Path -Path $script:Root -ChildPath 'deploy/dsc/ansible/roles'
        [string[]] $named = @(Get-ChildItem -LiteralPath $roles -Recurse -File -Filter '*.yml' |
                Select-String -Pattern '^\s+(?:- )?([a-z0-9_]+\.[a-z0-9_]+\.[a-z0-9_]+):\s*$' |
                ForEach-Object { $_.Matches[0].Groups[1].Value } | Sort-Object -Unique)
        [hashtable] $listed = & ansible-doc --list --json 2>$null | ConvertFrom-Json -AsHashtable
        [string[]] $known = @($listed.Keys)
        $named | Should-ContainCollection 'microsoft.hyperv.hv_vm'
        $named | Should-ContainCollection 'community.libvirt.virt'
        @($named | Where-Object { $_ -notin $known }) | Should-BeCollection -Count 0
    }

    It 'passes ansible-playbook <_> over the inventory written for either hypervisor' -ForEach @(
        '--syntax-check', '--list-tasks') {
        if (-not $script:HasAnsible) {
            Set-ItResult -Skipped -Because ('SKIPPED: ansible-playbook is not on PATH; ' +
                'deploy/dsc/README.md installs it')
            return
        }

        [string] $playbook =
        Join-Path -Path $script:Root -ChildPath 'deploy/dsc/ansible/environment.yml'
        foreach ($hypervisor in 'libvirt', 'hyperv') {
            [string] $folder = Join-Path -Path $TestDrive -ChildPath "ansible-$hypervisor"
            # A Linux host makes AlmaLinux machines alone (ADR-0015, the third
            # amendment of 2026-11-22).
            [hashtable] $asked = @{ Folder = $folder; Technology = 'ansible'
                Hypervisor = $hypervisor; Linux = $hypervisor -eq 'libvirt'
            }
            [hashtable] $made = New-XmipTestEnvironment @asked
            [string] $inventory = Write-XmipTestInventory -Environment $made -Run $folder
            [string[]] $said = @(& ansible-playbook $_ -i $inventory $playbook 2>&1)
            $LASTEXITCODE | Should-Be 0 -Because "$hypervisor`: $($said -join ' ')"
        }
    }
}

Describe 'The Xmip resources'' own steps' {
    It 'finds a file in place only once it holds its source''s bytes' {
        [string] $source = Join-Path -Path $TestDrive -ChildPath 'source.xmip'
        Set-Content -LiteralPath $source -Value 'one'
        [string] $path = Join-Path -Path $TestDrive -ChildPath 'config/cluster.xmip'
        [hashtable] $file = @{ path = $path; source = $source }

        (Get-NodeFileState -Instance $file)._exist | Should-BeFalse
        Set-NodeFile -Instance $file -Confirm:$false
        (Get-NodeFileState -Instance $file)._exist | Should-BeTrue
        Set-Content -LiteralPath $source -Value 'two'
        (Get-NodeFileState -Instance $file)._exist | Should-BeFalse
    }

    It 'places a file not private 0644, whatever the mode of its staged source' {
        if ($IsWindows) {
            Set-ItResult -Skipped -Because 'Requires Unix file permissions'
            return
        }
        # The staging folder is the login's alone, its files 0600: a copy
        # keeping that mode left the authority's certificate unread by the node.
        [string] $source = Join-Path -Path $TestDrive -ChildPath 'authority.pem'
        Set-Content -LiteralPath $source -Value 'authority'
        [IO.File]::SetUnixFileMode($source, [IO.UnixFileMode] 'UserRead, UserWrite')
        [hashtable] $file = @{
            path    = Join-Path -Path $TestDrive -ChildPath 'authority/authority.pem'
            source  = $source
            private = $false
        }
        Set-NodeFile -Instance $file -Confirm:$false
        (Get-Item -LiteralPath $file.path).UnixMode | Should-Be '-rw-r--r--'
        (Get-NodeFileState -Instance $file)._exist | Should-BeTrue
        [IO.File]::SetUnixFileMode($file.path, [IO.UnixFileMode] 'UserRead, UserWrite')
        (Get-NodeFileState -Instance $file)._exist | Should-BeFalse
    }

    It 'opens the ports xmip-service --listening says, each once' {
        Mock -CommandName Invoke-DscProgram -MockWith {
            @('7401/tcp operate', '9100/tcp receive location orders', '7401/tcp again', 'noise')
        }
        [hashtable] $asked = @{ program = 'xmip-service'; configuration = 'node.xmip' }

        Get-NodeListening -Instance $asked | Should-BeCollection @('7401/tcp', '9100/tcp')
    }

    It 'asks xmip-service here for the slice the environment''s authority signs, placed as given' {
        Mock -CommandName Invoke-DscProgram -MockWith { $Argument -join ' ' }
        [hashtable] $asked = @{
            program = 'xmip-service'; configuration = 'cluster.xmip'; node = 'n'; cluster = 'c'
            authority = 'keep'
        }

        [string] $asking = '--configuration cluster.xmip --node n --cluster c --authority keep'
        Get-EnvironmentSliced -Instance $asked | Should-Be "$asking --slice`n"
        $asked.bind = '10.77.0.1'
        $asked.nodes = 'n,m'
        Get-EnvironmentSliced -Instance $asked |
            Should-Be "$asking --bind 10.77.0.1 --nodes n,m --slice`n"
    }

    It 'keeps a slice whose signed text is the one there, so its node is shipped the same bytes' {
        # DSC asks set without a test first; a new signature each run would
        # replace node.xmip on the machine and restart its node every time.
        $script:Signature = 'a'
        Mock -CommandName Invoke-DscProgram -MockWith {
            "[service]`nnode_name = `"n`"`n[signature]`nvalue = `"$script:Signature`""
        }
        [string] $authority = Join-Path -Path $TestDrive -ChildPath 'keep'
        $null = New-Item -ItemType Directory -Force -Path $authority
        Set-Content -LiteralPath (
            Join-Path -Path $authority -ChildPath 'authority.pem') -Value 'authority'
        [hashtable] $asked = @{
            program       = 'xmip-service'
            configuration = 'cluster.xmip'
            node          = 'n'
            cluster       = 'c'
            authority     = $authority
            into          = Join-Path -Path $TestDrive -ChildPath 'n'
        }
        Set-EnvironmentSlice -Instance $asked -Confirm:$false
        [string] $slice = Join-Path -Path $TestDrive -ChildPath 'n/node.xmip'
        [string] $first = Get-Content -LiteralPath $slice -Raw
        $script:Signature = 'b'
        Set-EnvironmentSlice -Instance $asked -Confirm:$false
        Get-Content -LiteralPath $slice -Raw | Should-BeString -CaseSensitive $first
        Mock -CommandName Invoke-DscProgram -MockWith {
            "[service]`nnode_name = `"m`"`n[signature]`nvalue = `"c`""
        }
        Set-EnvironmentSlice -Instance $asked -Confirm:$false
        Get-Content -LiteralPath $slice -Raw | Should-BeLikeString "*node_name = `"m`"*"
    }

    It 'compares a signed slice by the text it signs, the same however often it is signed' {
        [string] $text = "[service]`nnode_name = `"n`"`n"
        foreach ($value in 'a', 'b') {
            Get-EnvironmentSignedText -Slice "$text[signature]`nvalue = `"$value`"`n" |
                Should-BeString -CaseSensitive $text
        }
        Get-EnvironmentSignedText -Slice $text | Should-BeString -CaseSensitive $text
    }

    It 'places the node''s shipped slice and its authority''s certificate, then finds them' {
        # Who may write it is the next tests'; here it is as wanted once set.
        Mock -CommandName Test-NodePackage -MockWith { $false }
        Mock -CommandName Set-NodeSliceAccess -MockWith { $script:AccessSet = $true }
        Mock -CommandName Get-NodeSliceAccess -MockWith {
            if ($script:AccessSet) {
                @(Get-NodeSliceWanted -Account 'NT SERVICE\xmip-n')
            }
        }
        $script:AccessSet = $false
        [string] $shipped = Join-Path -Path $TestDrive -ChildPath 'files'
        $null = New-Item -ItemType Directory -Force -Path $shipped
        Set-Content -LiteralPath (Join-Path -Path $shipped -ChildPath 'node.xmip') -Value 'slice'
        Set-Content -LiteralPath (
            Join-Path -Path $shipped -ChildPath 'authority.pem') -Value 'certificate'
        [hashtable] $slice = @{
            configuration = Join-Path -Path $TestDrive -ChildPath 'config'
            source        = Join-Path -Path $shipped -ChildPath 'node.xmip'
            certificate   = Join-Path -Path $shipped -ChildPath 'authority.pem'
            node          = 'n'
            account       = 'NT SERVICE\xmip-n'
            program       = Join-Path -Path $TestDrive -ChildPath 'not-installed/xmip-service'
        }

        Test-NodeSlice -Instance $slice | Should-BeFalse
        Set-NodeSlice -Instance $slice -Confirm:$false
        Test-NodeSlice -Instance $slice | Should-BeTrue
        [string] $authority = Join-Path -Path $TestDrive -ChildPath 'config/authority/authority.pem'
        Test-Path -LiteralPath $authority | Should-BeTrue
        Should-Invoke -CommandName Set-NodeSliceAccess -Times 1 -ParameterFilter {
            $Account -eq 'NT SERVICE\xmip-n' -and $Path -like '*node.xmip'
        }

        # Its bytes in place and its access list another: out of desired state.
        $script:AccessSet = $false
        Test-NodeSlice -Instance $slice | Should-BeFalse
    }

    It 'asks the installed node whether it runs the slice placed, and says why not' {
        # ADR-0031, amendment 2026-11-12: a correctly signed slice the node
        # cannot start is refused and the node runs the last one that ran.
        [string] $program = Join-Path -Path $TestDrive -ChildPath 'installed/xmip-service'
        [hashtable] $slice =
        @{ configuration = Join-Path -Path $TestDrive -ChildPath 'config'; program = $program }
        Mock -CommandName Invoke-DscProgram -MockWith {
            throw [System.InvalidOperationException]::new(
                "$Program exited 2: node.xmip is not what the node runs: candidate refused")
        }

        (Get-NodeActivation -Instance $slice).active | Should-BeTrue -Because 'not installed'
        Should-NotInvoke -CommandName Invoke-DscProgram

        $null = New-Item -ItemType File -Force -Path $program
        [hashtable] $refused = Get-NodeActivation -Instance $slice
        $refused.active | Should-BeFalse
        $refused.said | Should-BeLikeString '*is not what the node runs: candidate refused*'
        [string] $placed = Join-Path -Path $slice.configuration -ChildPath 'node.xmip'
        Should-Invoke -CommandName Invoke-DscProgram -Times 1 -ParameterFilter {
            ($Argument -join ' ') -eq "--configuration $placed --activation"
        }

        Mock -CommandName Invoke-DscProgram -MockWith { 'activated: serial 3 of save sha256:00' }
        [hashtable] $runs = Get-NodeActivation -Instance $slice
        $runs.active | Should-BeTrue
        $runs.said | Should-Be 'activated: serial 3 of save sha256:00'
    }

    It 'leaves a running node not running the slice it holds to its Service step to restart' {
        # ADR-0056, amendment 2026-11-24: the slice restarted the node and
        # asked it before its certificates and package were placed, on the
        # program installed then; one restart and one wait come last now.
        Mock -CommandName Test-NodeSlice -MockWith { $true }
        Mock -CommandName Get-NodeSliceAccess -MockWith { @() }
        Mock -CommandName Get-NodeFileState -MockWith { @{ _exist = $true } }
        Mock -CommandName Set-NodeSliceAccess -MockWith { }
        Mock -CommandName Test-NodeRegistered -MockWith { $true }
        Mock -CommandName Get-NodeActivation -MockWith { @{ active = $false; said = 'refused' } }
        Mock -CommandName Test-NodeServiceActive -MockWith { $true }
        Mock -CommandName Wait-NodeReadiness -MockWith { }
        Mock -CommandName Restart-NodeService -MockWith { }
        Mock -CommandName Invoke-DscProgram -MockWith { }
        [hashtable] $slice = @{
            configuration = Join-Path -Path $TestDrive -ChildPath 'config'; source = 'node.xmip'
            certificate = 'authority.pem'; node = 'n'; account = 'xmip'
            program = Join-Path -Path $TestDrive -ChildPath 'installed/xmip-service'
        }

        (Get-NodeMachineState -Kind Slice -Instance $slice)._exist | Should-BeFalse
        (Get-NodeMachineState -Kind Slice -Instance $slice).activation | Should-Be 'refused'
        Set-NodeSlice -Instance $slice -Confirm:$false

        Should-NotInvoke -CommandName Restart-NodeService
        Should-NotInvoke -CommandName Invoke-DscProgram
        Should-NotInvoke -CommandName Wait-NodeReadiness
        Get-NodePending -Configuration $slice.configuration | Should-Be 'restart'
    }

    It 'leaves no node that does not run a restart' {
        Mock -CommandName Test-NodeSlice -MockWith { $true }
        Mock -CommandName Get-NodeSliceAccess -MockWith { @() }
        Mock -CommandName Get-NodeFileState -MockWith { @{ _exist = $true } }
        Mock -CommandName Set-NodeSliceAccess -MockWith { }
        Mock -CommandName Test-NodeRegistered -MockWith { $true }
        Mock -CommandName Get-NodeActivation -MockWith { @{ active = $false; said = 'refused' } }
        Mock -CommandName Test-NodeServiceActive -MockWith { $false }
        Mock -CommandName Wait-NodeReadiness -MockWith { }
        Mock -CommandName Invoke-DscProgram -MockWith { }
        [hashtable] $slice = @{
            configuration = Join-Path -Path $TestDrive -ChildPath 'stopped-config'
            source        = 'node.xmip'
            certificate   = 'authority.pem'
            node          = 'n'
            account       = 'xmip'
            program       = Join-Path -Path $TestDrive -ChildPath 'installed/xmip-service'
        }

        Set-NodeSlice -Instance $slice -Confirm:$false

        Should-NotInvoke -CommandName Invoke-DscProgram
        Should-NotInvoke -CommandName Wait-NodeReadiness
        Get-NodePending -Configuration $slice.configuration | Should-BeEmptyString
    }

    It 'leaves a running node whose certificate was placed a restart, and none that names no node' {
        Mock -CommandName Test-NodeServiceActive -MockWith { $true }
        [string] $source = Join-Path -Path $TestDrive -ChildPath 'files/node.pem'
        $null = New-Item -ItemType Directory -Force -Path (Split-Path -Path $source)
        Set-Content -LiteralPath $source -Value 'certificate'
        [string] $configuration = Join-Path -Path $TestDrive -ChildPath 'file-config'
        [hashtable] $file =
        @{ path = Join-Path -Path $configuration -ChildPath 'tls/node.pem'; source = $source }

        Set-NodeFile -Instance $file -Confirm:$false
        Get-NodePending -Configuration $configuration | Should-BeEmptyString

        $file.node = 'n'
        $file.configuration = $configuration
        Set-NodeFile -Instance $file -Confirm:$false
        Get-NodePending -Configuration $configuration | Should-Be 'restart'
    }

    It 'restarts a node left ''<Pending>'' <Restarts> time(s), waits <Waits>' -ForEach @(
        @{ Pending = 'restart'; Ran = $true; Restarts = 1; Waits = 1 }
        @{ Pending = 'ready'; Ran = $true; Restarts = 0; Waits = 1 }
        @{ Pending = ''; Ran = $true; Restarts = 0; Waits = 0 }
        @{ Pending = 'restart'; Ran = $false; Restarts = 0; Waits = 0 }
    ) {
        $script:ServiceRan = $Ran
        Mock -CommandName Test-NodeServiceActive -MockWith { $script:ServiceRan }
        Mock -CommandName Restart-NodeService -MockWith { }
        Mock -CommandName Start-NodeService -MockWith { }
        Mock -CommandName Wait-NodeReadiness -MockWith { }
        [string] $configuration = Join-Path -Path $TestDrive -ChildPath "service-$Pending-$Ran"
        if ($Pending) {
            Set-NodePending -Configuration $configuration -Pending $Pending -Confirm:$false
        }
        [hashtable] $service = @{
            name = 'xmip-n'; node = 'n'; configuration = $configuration; ready = 180
            program = Join-Path -Path $TestDrive -ChildPath 'installed/xmip-service'
        }

        Set-NodeService -Instance $service -Confirm:$false

        Should-Invoke -CommandName Restart-NodeService -Times $Restarts -Exactly
        Should-Invoke -CommandName Start-NodeService -Times 1 -Exactly
        Should-Invoke -CommandName Wait-NodeReadiness -Times $Waits -Exactly
        Get-NodePending -Configuration $configuration | Should-BeEmptyString
    }

    It 'finds a running node left a restart out of its desired state' {
        Mock -CommandName Test-NodeServiceRunning -MockWith { $true }
        [string] $configuration = Join-Path -Path $TestDrive -ChildPath 'service-state'
        [hashtable] $service = @{ name = 'xmip-n'; configuration = $configuration }
        (Get-NodeMachineState -Kind Service -Instance $service)._exist | Should-BeTrue
        Set-NodePending -Configuration $configuration -Pending 'restart' -Confirm:$false
        [hashtable] $state = Get-NodeMachineState -Kind Service -Instance $service
        $state._exist | Should-BeFalse
        $state.pending | Should-Be 'restart'
        (Get-NodeMachineState -Kind Service -Instance @{ name = 'xmip-n' })._exist |
            Should-BeTrue -Because 'a far end''s service names no configuration'
    }

    It 'waits for a node it restarted as --readiness says, refused in words past its window' {
        [hashtable] $node = @{
            configuration = Join-Path -Path $TestDrive -ChildPath 'config'; node = 'n'; ready = 7
            program = Join-Path -Path $TestDrive -ChildPath 'installed/xmip-service'
        }
        Mock -CommandName Invoke-DscProgram -MockWith { 'activated: serial 3; Fine' }
        Wait-NodeReadiness -Instance $node
        [string] $placed = Join-Path -Path $node.configuration -ChildPath 'node.xmip'
        Should-Invoke -CommandName Invoke-DscProgram -Times 1 -Exactly -ParameterFilter {
            $Program -eq $node.program -and
            ($Argument -join ' ') -eq "--configuration $placed --readiness --within 7"
        }

        Mock -CommandName Invoke-DscProgram -MockWith {
            throw [System.InvalidOperationException]::new(
                'the node is not ready: a standby Storage node, copying')
        }
        { Wait-NodeReadiness -Instance $node } |
            Should-Throw -ExceptionMessage (
                'REFUSED: node n is not ready within 7 s, so no next node is deployed: ' +
                'the node is not ready: a standby Storage node, copying')
    }

    It 'hands the slice its node''s account in node.dsc.yaml' {
        if (-not $script:HasDsc) {
            Set-ItResult -Skipped -Because $script:NoDsc
            return
        }

        $slice = $script:Parsed['node.dsc.yaml'].resources | Where-Object {
            $_.type -eq 'Xmip.Node/Slice'
        }
        $slice.properties.account | Should-Be "[parameters('account')]"
    }

    It 'computes a virtual account''s SID as Windows does, before its service exists' {
        if (-not $IsWindows) {
            Set-ItResult -Skipped -Because 'SKIPPED: a virtual account is Windows'' alone'
            return
        }

        [string] $named = 'NT SERVICE\TrustedInstaller'
        [string] $windows = [System.Security.Principal.NTAccount]::new($named).Translate(
            [System.Security.Principal.SecurityIdentifier]).Value

        Get-NodeAccountSid -Account $named | Should-Be $windows
        Get-NodeAccountSid -Account 'NT SERVICE\xmip-no-such-node' |
            Should-MatchString '^S-1-5-80(-\d+){5}$'
    }

    It 'makes node.xmip the node''s alone to write, and finds it so' {
        if ($IsLinux) {
            $check = Join-Path $PSScriptRoot 'Test-LinuxNodeAccess.ps1'
            if ((id -u) -eq '0') {
                & $check
                return
            }

            # Only the test process sees our group as root. No host elevation.
            if (-not (Get-Command unshare -ErrorAction Ignore)) {
                Set-ItResult -Skipped -Because 'SKIPPED: needs unshare or Linux root'
                return
            }
            $mapping = @("--map-user=$(id -u)", '--map-group=0')
            $PSNativeCommandUseErrorActionPreference = $false
            $probe = & unshare @mapping true 2>&1
            if ($LASTEXITCODE -ne 0) {
                Set-ItResult -Skipped -Because "SKIPPED: Linux user namespace unavailable: $probe"
                return
            }
            $result = & unshare @mapping (Join-Path $PSHOME 'pwsh') -NoProfile -File $check 2>&1
            $LASTEXITCODE | Should-Be 0 -Because ($result -join ' ')
            return
        }
        if (-not $IsWindows) {
            Set-ItResult -Skipped -Because 'SKIPPED: node access requires Linux or Windows'
            return
        }

        # Unelevated: the file's owner may set its access list, and read it.
        [string] $path = Join-Path -Path $TestDrive -ChildPath 'access/node.xmip'
        $null = New-Item -ItemType Directory -Force -Path (Split-Path -Path $path)
        Set-Content -LiteralPath $path -Value 'slice'
        [string] $account = 'NT SERVICE\xmip-n'
        [string] $wanted = @(Get-NodeSliceWanted -Account $account) -join ','

        (@(Get-NodeSliceAccess -Path $path) -join ',') | Should-NotBe $wanted

        try {
            Set-NodeSliceAccess -Path $path -Account $account -Confirm:$false
            (@(Get-NodeSliceAccess -Path $path) -join ',') | Should-Be $wanted
        }
        finally {
            # Inheritance given back, so Pester may remove its drive.
            $open = [System.Security.AccessControl.FileSecurity]::new()
            $open.SetAccessRuleProtection($false, $false)
            [System.IO.FileSystemAclExtensions]::SetAccessControl(
                [System.IO.FileInfo]::new($path), $open)
        }
    }

    It 'stages a machine''s files in a folder of the machine''s own' {
        Get-EnvironmentStaging -Family Windows | Should-Be 'C:\ProgramData\Xmip\environment'
        Get-EnvironmentStaging -Family Linux | Should-Be '/var/tmp/xmip-environment'
    }

    It 'keeps nothing a node is given in the staging folder once dsc ran, in one this login owns' {
        $script:Said = [Collections.Generic.List[string]]::new()
        function Invoke-EnvironmentSsh {
            param([hashtable] $Instance, [string] $Command, [string] $Trace)
            $script:Said.Add($Command)
            if ($Command -like '*dsc config*') {
                '{"results":[]}'
            }
        }
        function Send-EnvironmentFile { param($Instance, $File, $Folder) }
        function Install-EnvironmentTool { param($Instance, $Staging) '/s/tools/dsc' }
        [hashtable] $instance = @{ name = 'XMIP-IN01'; document = 'node.dsc.yaml'
            files = [ordered] @{ 'node.key' = 'node.key' }
        }
        [hashtable] $asked = @{ Instance = $instance; Operation = 'test'; Staging = '/s'
            Parameters = 'parameters.yaml'
        }
        $null = Invoke-EnvironmentSshDocument @asked
        # Made 0700, and refused where another account owns it.
        $script:Said[0] | Should-BeLikeString "mkdir -p -m 0700 '/s' && { ``[ -O '/s' ``]*exit 3*"
        $script:Said[0] | Should-BeLikeString "*chmod 0700 '/s'/files"
        # The node's files read by this login and root alone, and removed whatever dsc said.
        $script:Said[1] | Should-BeLikeString "chmod -R go-rwx '/s/files' && sudo env *dsc config*"
        $script:Said[1] | Should-BeLikeString "*; status=`$?; rm -rf -- '/s/files'; exit `$status"
    }

    It 'reaches an AlmaLinux machine with its key and known_hosts, checked strictly' {
        [string[]] $option = Get-EnvironmentSshOption -Instance @{
            keyPath = 'state/ssh/id_ed25519'; knownHosts = 'state/known_hosts'
        }
        ($option -join ' ') | Should-Be ('-i state/ssh/id_ed25519 -o ' +
            'UserKnownHostsFile=state/known_hosts -o StrictHostKeyChecking=yes ' +
            '-o BatchMode=yes -o ConnectTimeout=10')
    }

    It 'brings DSC to a machine only from a tarball whose SHA-256 is the one named' {
        [string] $tarball = Join-Path -Path $TestDrive -ChildPath 'pwsh.tar.gz'
        Set-Content -LiteralPath $tarball -Value 'not the release'
        $script:Reached = $false
        function ssh { $script:Reached = $true }
        function scp { $script:Reached = $true }
        [hashtable] $instance = @{ name = 'XMIP-IN01'; address = '10.77.0.61'; login = 'a'
            keyPath = 'k'; knownHosts = 'h'
            tools = @{ pwsh = @{ path = $tarball; sha256 = ('0' * 64) } }
        }
        { Install-EnvironmentTool -Instance $instance -Staging '/var/tmp/xmip-environment' } |
            Should-Throw -ExceptionMessage "REFUSED: $tarball has SHA-256 *, not $('0' * 64)."
        $script:Reached | Should-BeFalse -Because 'nothing is sent before the check'
    }

    It 'unpacks the module libraries into the configuration folder, again over what is there' {
        [string] $from = Join-Path -Path $TestDrive -ChildPath 'libraries'
        [string] $configuration = Join-Path -Path $TestDrive -ChildPath 'config'
        [string] $zip = Join-Path -Path $TestDrive -ChildPath 'modules.zip'
        $null = New-Item -ItemType Directory -Path $from -Force
        Set-Content -LiteralPath (
            Join-Path -Path $from -ChildPath 'liborder_approval.so') -Value 'unit'
        [System.IO.Compression.ZipFile]::CreateFromDirectory($from, $zip)
        [hashtable] $instance = @{ modules = $zip; configuration = $configuration }
        Test-NodeModuleLibrary -Instance $instance | Should-BeFalse
        Install-NodeModuleLibrary -Instance $instance
        Install-NodeModuleLibrary -Instance $instance
        Test-NodeModuleLibrary -Instance $instance | Should-BeTrue
    }

    It 'finds a module library built again at the same length not installed' {
        [string] $from = Join-Path -Path $TestDrive -ChildPath 'again'
        [string] $configuration = Join-Path -Path $TestDrive -ChildPath 'again-config'
        [string] $zip = Join-Path -Path $TestDrive -ChildPath 'again.zip'
        $null = New-Item -ItemType Directory -Path $from, $configuration -Force
        Set-Content -LiteralPath (
            Join-Path -Path $from -ChildPath 'liborder_approval.so') -Value 'unit two'
        [System.IO.Compression.ZipFile]::CreateFromDirectory($from, $zip)
        Set-Content -LiteralPath (
            Join-Path -Path $configuration -ChildPath 'liborder_approval.so') -Value 'unit one'
        [hashtable] $instance = @{ modules = $zip; configuration = $configuration }
        Test-NodeModuleLibrary -Instance $instance |
            Should-BeFalse -Because 'the same length, other bytes'
    }

    It 'refuses module libraries the node names that are not there, never finding it current' {
        [string] $missing = Join-Path -Path $TestDrive -ChildPath 'missing.zip'
        [hashtable] $instance =
        @{ modules = $missing; configuration = (Join-Path -Path $TestDrive -ChildPath 'c') }
        [string] $absent = "REFUSED: the module libraries $missing the node names are not there."
        { Test-NodeModuleLibrary -Instance $instance } | Should-Throw -ExceptionMessage $absent
        { Install-NodeModuleLibrary -Instance $instance } |
            Should-Throw -ExceptionMessage 'REFUSED: *'
        Test-NodeModuleLibrary -Instance @{ configuration = (
                Join-Path -Path $TestDrive -ChildPath 'c')
        } | Should-BeTrue
    }

    It 'answers a restarting domain machine absent, never refused, and sets nothing on it' {
        function New-EnvironmentSession { throw 'The machine does not answer.' }
        function Read-MachineSecret {
            throw 'No secret is read for a machine that does not answer.'
        }
        [hashtable] $instance = @{ name = 'XMIP-DC01'; address = '10.77.0.10'
            domain = 'xmip.test'; controller = $true; secretPath = 'secret.xml'
        }
        [hashtable] $state = Get-EnvironmentDomain -Instance $instance
        $state._exist | Should-BeFalse
        $state.answering | Should-BeFalse
        Set-EnvironmentDomain -Instance $instance -Confirm:$false
    }

    It 'reaches every Windows machine through Invoke-EnvironmentCommand alone' {
        [type] $function = [Management.Automation.Language.FunctionDefinitionAst]
        [object[]] $files = @(Get-ChildItem -Path $script:Template -Filter '*.ps1')
        [string[]] $callers = foreach ($file in $files) {
            $tree = [Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref] $null,
                [ref] $null)
            $tree.FindAll({
                    param($Node)
                    $Node -is [Management.Automation.Language.CommandAst] -and
                    $Node.GetCommandName() -eq 'Invoke-Command'
                }, $true) | ForEach-Object {
                $parent = $_.Parent
                while ($parent -and $parent -isnot $function) {
                    $parent = $parent.Parent
                }
                "$($file.Name) $($parent.Name)"
            }
        }
        $callers | Should-BeCollection @('EnvironmentMachine.ps1 Invoke-EnvironmentCommand')
    }

    # PowerShell Remoting writes a warning of the machine to this console,
    # standard output, past every redirection here, and DSC, reading the
    # resource's JSON there, found none (2026-11-23, a member's domain join).
    It 'answers its JSON alone while a member warns of its domain join' {
        if (-not $IsWindows) {
            Set-ItResult -Skipped -Because 'Checks Windows domain join warnings'
            return
        }
        [string] $machine = @'
param($Folder)
# Nothing restarts: shutdown.exe is a stub, and no program is found by name.
$env:PATH = ''
function global:shutdown.exe { }
function global:Get-CimInstance {
    param($ClassName)
    [bool] $joined = Test-Path -LiteralPath "$Folder\joined"
    [pscustomobject] @{ PartOfDomain = $joined; Domain = 'xmip.test'; DomainRole = 1 }
}
function global:Add-Computer {
    param($DomainName, $Credential, [switch] $Force)
    $null = New-Item -ItemType File -Path "$Folder\joined"
    Write-Warning 'The changes will take effect after you restart the computer.'
}
'@
        [hashtable] $instance = @{ name = 'XMIP-IN01'; address = '10.77.0.61'
            domain = 'xmip.test'; controller = $false
        }
        [hashtable] $asked = @{ Kind = 'Domain'; Instance = $instance; Machine = $machine }
        [hashtable] $said = Invoke-EnvironmentResourceHere @asked
        $said.Out.Count | Should-Be 1 -Because "standard output was: $($said.Out -join ' | ')"
        ($said.Out[0] | ConvertFrom-Json -AsHashtable)._exist | Should-BeTrue
        [string] $restart = 'The changes will take effect after you restart the computer.'
        [object[]] $messages = @($said.Error | ConvertFrom-Json -AsHashtable)
        @($messages | ForEach-Object { $_.warn }) | Should-ContainCollection $restart
    }

    It 'answers its JSON alone while a node''s service is waited for' {
        if (-not $IsWindows) {
            Set-ItResult -Skipped -Because 'Checks Windows service startup'
            return
        }
        [string] $machine = @'
param($Folder)
function global:Get-Service {
    param($Name, $ErrorAction)
    [bool] $started = Test-Path -LiteralPath "$Folder\started"
    [pscustomobject] @{ Status = if ($started) { 'Running' } else { 'Stopped' } }
}
function global:Start-Service {
    param($Name, $ErrorAction)
    $null = New-Item -ItemType File -Path "$Folder\started"
    Write-Warning "Waiting for service '$Name' to start..."
}
'@
        [hashtable] $node = @{
            node    = 'in01'
            machine = @{ name = 'XMIP-IN01'; address = '10.77.0.61'; family = 'Windows' }
        }
        [hashtable] $instance = @{ nodes = @($node); window = 60; login = 'a'; keyPath = 'k'
            knownHosts = 'h'
        }
        [hashtable] $asked = @{ Kind = 'Started'; Instance = $instance; Machine = $machine }
        [hashtable] $said = Invoke-EnvironmentResourceHere @asked
        $said.Out.Count | Should-Be 1 -Because "standard output was: $($said.Out -join ' | ')"
        ($said.Out[0] | ConvertFrom-Json -AsHashtable).services.in01 | Should-Be 'Running'
        [object[]] $messages = @($said.Error | ConvertFrom-Json -AsHashtable)
        @($messages | ForEach-Object { $_.warn }) |
            Should-ContainCollection "Waiting for service 'xmip-in01' to start..."
    }

    It 'names in node.dsc.yaml no resource one family lacks, so DSC runs it on both' {
        [object[]] $resources = (Read-XmipTestYaml -Path (
                Join-Path -Path $script:Template -ChildPath 'node.dsc.yaml')).resources
        [string[]] $types = @($resources | ForEach-Object { $_.type })
        @($types | Where-Object { $_ -notlike 'Xmip.*' }) | Should-BeCollection -Count 0
    }

    It 'answers the openings absent, never refused, before the package is installed' {
        [hashtable] $state = Get-NodeMachineState -Kind 'Opening' -Instance @{
            program = (Join-Path -Path $TestDrive -ChildPath 'no-such-xmip-service'); node = 'n'
            configuration = 'node.xmip'
        }
        $state._exist | Should-BeFalse
        @($state.ports).Count | Should-Be 0
    }

    It 'finds an .rpm installed only where it is the one shipped, by its header' {
        if ($IsWindows) {
            Set-ItResult -Skipped -Because 'Requires Unix RPM detection'
            return
        }
        function Test-NodeRegistered { param($Node) $true }
        $script:Header = @{ Shipped = 'aa'; Installed = 'bb' }
        function rpm {
            $global:LASTEXITCODE = 0
            $args[0] -eq '-qp' ? $script:Header.Shipped : $script:Header.Installed
        }
        [hashtable] $package = @{ node = 'n'; path = 'xmip.rpm' }
        Test-NodePackage -Instance $package | Should-BeFalse -Because 'a build made again'
        $script:Header.Installed = 'aa'
        Test-NodePackage -Instance $package | Should-BeTrue
    }

    It 'installs an .rpm with dnf, and over another build with rpm''s upgrade' {
        if ($IsWindows) {
            Set-ItResult -Skipped -Because 'Requires Unix RPM installation'
            return
        }
        $script:Ran = [Collections.Generic.List[string]]::new()
        $script:Installed = ''
        function rpm {
            $script:Ran.Add("rpm $($args -join ' ')")
            [bool] $none = $args[0] -eq '-q' -and -not $script:Installed
            $global:LASTEXITCODE = $none ? 1 : 0
            if ($args[0] -eq '-q') { $script:Installed }
        }
        function dnf { $script:Ran.Add("dnf $($args -join ' ')"); $global:LASTEXITCODE = 0 }
        # Not running before the first install; running before the upgrade,
        # which restarts it, so its Service step waits for it until it is
        # ready, and restarts it no more (ADR-0056, amendment 2026-11-24).
        $script:Running = $false
        function Test-NodeServiceActive { param([string] $Name) $script:Running }
        function Stop-NodeService { param([string] $Name) }
        function Wait-NodeReadiness { param([hashtable] $Instance) $script:Ran.Add('ready') }
        [string] $configuration = Join-Path -Path $TestDrive -ChildPath 'package-config'
        [hashtable] $package = @{ node = 'n'; path = 'xmip.rpm'; cluster = 'c'; account = 'xmip'
            configuration = $configuration
        }
        Install-NodePackage -Instance $package -Confirm:$false
        Get-NodePending -Configuration $configuration | Should-BeEmptyString
        $script:Installed = 'aa'
        $script:Running = $true
        Install-NodePackage -Instance $package -Confirm:$false
        @($script:Ran | Where-Object { $_ -notlike 'rpm -q *' }) |
            Should-BeCollection @('dnf install --assumeyes --disablerepo=* xmip.rpm',
                'rpm --upgrade --replacepkgs --replacefiles xmip.rpm')
        Get-NodePending -Configuration $configuration | Should-Be 'ready'
    }

    It 'quotes every value it hands the machine''s shell as one word' {
        ConvertTo-EnvironmentShellWord -Value "it's /var/tmp" | Should-Be "'it'\''s /var/tmp'"
    }
}

Describe 'A far end''s program, every command its machine runs a stub' {
    It 'is absent until it is placed and registered, then placed and registered by its --install' {
        [string] $source = Join-Path -Path $TestDrive -ChildPath 'staged-program'
        Set-Content -LiteralPath $source -Value 'a far end'
        [string] $path = Join-Path -Path $TestDrive -ChildPath 'far-end/xmip-system-test-external'
        [hashtable] $instance = @{ path = $path; source = $source; node = 'far-end-a'
            arguments = @('--name', 'far-end-a', '--install', '--configuration', 'tls')
        }
        $script:Registered = $false
        $script:Ran = [Collections.Generic.List[string]]::new()
        function Test-NodeServiceRegistered { param([string] $Name) $script:Registered }
        function Stop-NodeService { param([string] $Name) $script:Ran.Add("stop $Name") }
        function Invoke-DscProgram {
            param([string] $Program, [string[]] $Argument)
            $script:Ran.Add("$Program $($Argument -join ' ')")
            if ($Argument -contains '--install') {
                $script:Registered = $true
            }
        }
        (Get-NodeProgramState -Instance $instance)._exist | Should-BeFalse
        Install-NodeProgram -Instance $instance -Confirm:$false
        Get-Content -LiteralPath $path | Should-Be 'a far end'
        $script:Ran[-1] | Should-Be "$path --name far-end-a --install --configuration tls"
        [hashtable] $state = Get-NodeProgramState -Instance $instance
        $state.placed | Should-BeTrue
        $state._exist | Should-BeTrue
        # A program placed again stops its registered service first.
        Install-NodeProgram -Instance $instance -Confirm:$false
        $script:Ran | Should-ContainCollection 'stop xmip-far-end-a'
    }
}
