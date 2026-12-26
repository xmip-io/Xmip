<#
.SYNOPSIS
    The containers a run of the System Tests runs in: one for each node and
    each far end of the cluster file, made, started and taken away.

.DESCRIPTION
    Start-XmipTest -Container (ADR-0015 and ADR-0028, amendments 2026-11-25):
    every node and far end of the Reference Environment runs in a
    Linux container of its own, on a network of the cluster's, found there by
    its name; each is given what a Linux machine of a deployed environment is
    given, its slice signed and its certificates issued as Deploy-XmipEnvironment
    gives them, under the System Tests' own authority. The roll then reads
    them as it reads virtual machines, each at its container's address, and
    reaches the listeners it asks where the container tool published them on
    this computer, which reaches no container's own address.

    Style: doc/governance/powershell-style.md
#>

# How long a node a container started is waited for until it is ready, asked
# each time it publishes (xmip-service --readiness): the bound a deployment
# waits for one (deploy/dsc/msdsc/environment/node.dsc.yaml, ready).
[int] $script:XmipContainerReady = 180

function Start-XmipSystemTestContainer {
    <#
        .SYNOPSIS
            Makes and starts a container for each node and far end of the
            Reference Environment, what an earlier run of the cluster
            left taken away first; returns what the roll reads them by, as
            Read-XmipDeployedEnvironment returns a deployed environment.

        .DESCRIPTION
            Returns Nodes and FarEnds, each name at its container's address;
            Published, each listener, <name>:<port>, at the address on this
            computer its port is published on; and Operator, the folder of
            the operator certificate the roll asks them with. Each node is
            waited for until it says it is ready. The containers, the network
            and the tool are recorded in container/<cluster>/containers.toml
            under -Area, which Remove-XmipSystemTestContainer reads.

        .PARAMETER Cluster
            The run's cluster.

        .PARAMETER Area
            The run's area, where the System Tests' authority is kept and the
            containers' own folder, container/<cluster>, is made.

        .PARAMETER Slicer
            This host's xmip-service, which slices and signs each node's
            configuration and says what it listens on.

        .PARAMETER Listener
            This host's xmip-system-test-external, which says what a far end
            listens on.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Runs in the detached build that Start-XmipTest''s ShouldProcess allowed.')]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [string] $Cluster,

        [Parameter(Mandatory)]
        [string] $Area,

        [Parameter(Mandatory)]
        [string] $Slicer,

        [Parameter(Mandatory)]
        [string] $Listener,

        [Parameter()]
        [string] $File = (Get-XmipTestClusterPath)
    )

    [string] $tool = Get-XmipContainerTool
    $layout = Get-XmipSystemTestLayout
    $content = Read-XmipToml -Path $file
    [string] $image = Get-XmipContainerImage -Content $content -File $file
    [hashtable] $built = Get-XmipContainerBuild -Estate $layout.Root -Content $content
    $plan = Get-XmipDeployPlan -Cluster $content -File $file
    Remove-XmipSystemTestContainer -Cluster $Cluster -Area $Area

    # Every node and far end the file names, none of the machines of their
    # own: Witness first if configured, then Storage, then the
    # file's order, as an environment installs them. No proxy either: each
    # container runs one of Xmip's programs from the one image, where a proxy
    # is the infrastructure's own software, Squid, Dante or HAProxy, on a
    # machine of its own, and ADR-0079, clause 7, proves the proxies in
    # processes and on an environment's machines, not in containers.
    [hashtable[]] $farEnds = $plan.FarEnds
    [hashtable[]] $nodes = $plan.Nodes
    [string] $state = Join-Path -Path $Area -ChildPath "container/$Cluster"
    [hashtable] $facts = @{
        Authority = Join-Path -Path $Area -ChildPath 'authority'
        Identity  = Join-Path -Path $state -ChildPath 'identity'
        Operator  = Join-Path -Path $state -ChildPath 'operator'
    }
    $null = Initialize-XmipSystemTestAuthority -Folder $facts.Authority -File $File -Confirm:$false
    [hashtable] $read = @{
        Cluster = $Cluster
        File    = $file
        Nodes   = @($nodes | ForEach-Object { @{ node = $_.name } })
        FarEnds = @($farEnds | ForEach-Object { @{ name = $_.name } })
    }
    Initialize-XmipDeployIdentity -Read $read -Facts $facts
    # Who holds which role: the roll's certificate, an Administrator, on every
    # node, as a deployed test environment's (ADR-0009, amendment 2026-12-26).
    [string] $membership = Join-Path -Path $state -ChildPath 'membership'
    [hashtable] $granted = @{ Cluster = $Cluster; Folder = $membership; Isolated = $true }
    Write-XmipDeployMembership @granted -Certificate $facts.Operator

    # One copy of the programs for every container, mounted read-only, so a
    # later build never changes what a running container runs; emptied
    # first, since a copy over an earlier run's hard link writes the build.
    [string] $program = Join-Path -Path $state -ChildPath 'program'
    Remove-Item -LiteralPath $program -Recurse -Force -ErrorAction Ignore
    $null = New-Item -ItemType Directory -Path $program -Force
    foreach ($source in $built.Service, $built.FarEnd) {
        [string] $placed = Join-Path -Path $program -ChildPath (Split-Path -Path $source -Leaf)
        Copy-XmipSystemTestImage -Source $source -Image $placed
    }

    # Each node's slice, as a deployment slices it: every Receive Location
    # listening on its node, every Send Port bound to the receiver of its
    # turn (deploy/dsc/msdsc/environment/EnvironmentSlice.ps1).
    [string] $templates = Join-Path -Path $layout.Root -ChildPath 'deploy/dsc/msdsc/environment'
    . (Join-Path -Path $templates -ChildPath 'Program.ps1')
    . (Join-Path -Path $templates -ChildPath 'EnvironmentSlice.ps1')
    [hashtable] $slicing = @{
        program       = $Slicer
        configuration = $file
        cluster       = $Cluster
        authority     = $facts.Authority
        bind          = $plan.Bind
        listen        = $plan.Listen
        nodes         = $plan.Placed
    }
    Initialize-XmipAudit
    Initialize-XmipRuntimeDirectory
    [string] $named = "xmip-system-test-$Cluster"
    [hashtable[]] $made = @(
        foreach ($far in $farEnds) {
            [string] $config = New-XmipContainerFolder -State $state -Name $far.name -Identity (
                $facts.Identity) -Into '.'
            @{
                name      = $far.name
                kind      = 'external'
                config    = $config
                container = "$named-external-$($far.name)"
                ports     = @(Get-XmipListeningPort -Program $Listener -Configuration $config)
                command   = @("/xmip/bin/$(Split-Path -Path $built.FarEnd -Leaf)", '--name',
                    $far.name, '--serve', '--configuration', '/xmip/config')
            }
        }
        foreach ($node in $nodes) {
            [string] $config = New-XmipContainerFolder -State $state -Name $node.name -Identity (
                $facts.Identity) -Into 'tls' -Modules $built.Modules
            [hashtable] $sliced = $slicing + @{ node = $node.name; into = $config }
            $null = Set-EnvironmentSlice -Instance $sliced -Confirm:$false
            [string] $slice = Join-Path -Path $config -ChildPath 'node.xmip'
            [string] $own = Split-Path -Path $config -Parent
            [hashtable] $member = @{ Root = $own; Source = $membership; Program = $Slicer }
            @{
                name       = $node.name
                kind       = 'node'
                membership = $own
                directory  = New-XmipContainerMembership @member
                config     = $config
                container  = "$named-node-$($node.name)"
                ports      = @(Get-XmipListeningPort -Program $Slicer -Configuration $slice)
                command    = @("/xmip/bin/$(Split-Path -Path $built.Service -Leaf)",
                    '--configuration', '/xmip/config/node.xmip', '--console')
            }
        }
    )

    # Recorded before anything is made, so whatever a failure leaves is
    # taken away by the next start or by Stop-XmipTest.
    [hashtable] $common = @{ Tool = $tool; Image = $image; Network = "Xmip-$Cluster"
        Program = $program
    }
    Write-XmipToml -Path (Join-Path -Path $state -ChildPath 'containers.toml') -Value ([ordered] @{
            tool = $tool; network = $common.Network
            containers = @($made | ForEach-Object { $_.container })
        })
    $null = Invoke-XmipContainerTool -Tool $tool -Argument @('network', 'create', $common.Network)
    [int[]] $free = @(Get-XmipFreePort -Count (@($made | ForEach-Object { $_.ports }).Count))
    [hashtable] $deployed = @{ Operator = $facts.Operator; Published = [ordered] @{}
        Nodes = [ordered] @{}; FarEnds = [ordered] @{}
    }
    [int] $next = 0
    foreach ($one in $made) {
        [int[]] $hosted = @($free | Select-Object -Skip $next -First $one.ports.Count)
        $next += $one.ports.Count
        $at = New-XmipSystemTestContainer @common -Made $one -Port $hosted
        foreach ($key in $at.Keys) {
            $deployed.Published[$key] = $at[$key]
        }
    }

    foreach ($one in $made) {
        [string] $table = ($one.kind -eq 'node') ? 'Nodes' : 'FarEnds'
        $deployed[$table][$one.name] = Get-XmipContainerAddress -Tool $tool -Container (
            $one.container) -Network $common.Network
    }
    # Each node waited for until it says it is ready, in dependency order, as
    # a deployment waits for each (ADR-0056, amendment 2026-11-23).
    foreach ($one in @($made | Where-Object { $_.kind -eq 'node' })) {
        $null = Invoke-XmipContainerTool -Tool $tool -Argument @('exec', $one.container,
            $one.command[0], '--configuration', '/xmip/config/node.xmip', '--readiness',
            '--within', "$script:XmipContainerReady")
    }
    return $deployed
}

function Remove-XmipSystemTestContainer {
    <#
        .SYNOPSIS
            Takes away the containers and the network a run of the cluster
            made, as its containers.toml under -Area records them, and the
            record; nothing where there is none.

        .DESCRIPTION
            Stop-XmipTest calls it once it has stopped a roll, and
            Start-XmipSystemTestContainer before it makes the cluster's
            containers again. A container or network already gone is not a
            fault; one the tool will not take away is.

        .PARAMETER Cluster
            The run's cluster.

        .PARAMETER Area
            The run's area.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Cluster,

        [Parameter(Mandatory)]
        [string] $Area
    )

    [string] $path = Join-Path -Path $Area -ChildPath "container/$Cluster/containers.toml"
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        return
    }
    $read = Read-XmipToml -Path $path
    [string] $tool = Get-TomlValue -Node $read -Name 'tool'
    [string] $network = Get-TomlValue -Node $read -Name 'network'
    [string[]] $containers = @(Get-TomlValue -Node $read -Name 'containers' -Default @())
    if (-not $PSCmdlet.ShouldProcess("cluster $Cluster's containers", 'Remove')) {
        return
    }
    [string[]] $taken = @($containers | Where-Object {
            Test-XmipContainerThere -Tool $tool -Argument @('inspect', $_) })
    if ($taken.Count -gt 0) {
        $null = Invoke-XmipContainerTool -Tool $tool -Argument (@('rm', '-f') + $taken)
    }
    if (Test-XmipContainerThere -Tool $tool -Argument @('network', 'inspect', $network)) {
        $null = Invoke-XmipContainerTool -Tool $tool -Argument @('network', 'rm', $network)
    }
    Remove-Item -LiteralPath $path -Force
}
