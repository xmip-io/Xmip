<#
    A test run's cluster, as configuration: the cluster.xmip whose [nodes] are the
    nodes a roll spawns (ADR-0056, amendment 2026-10-03: names are parameters
    and configuration). Start-XmipTest writes the run's own file from the
    Reference Environment, which names the cluster (ADR-0028, amendment
    2026-11-28), and the nodes -Nodes names or, where it names none, every
    node the Reference Environment declares, each with the roles -NodeRole
    states or that file declares (ADR-0028, amendment 2026-10-21: one file
    for one computer and for machines of their own), and names it to the
    roll in XMIP_SYSTEM_TEST_CLUSTER_FILE. The Reference Environment is also
    the test cluster every language's test fixture reads. The file is read
    and written by the runtime's one reader, through the operator module
    (Read-XmipConfiguration; ADR-0031, amendment 2026-11-17), as every
    configuration Xmip runs is.

    Style: doc/governance/powershell-style.md
#>

function Get-XmipTestClusterPath {
    <#
        .SYNOPSIS
            The test cluster's cluster.xmip: the Reference Environment, the
            one cluster every test runs against (the owner, 2026-11-28;
            ADR-0028, amendment 2026-11-28).
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter()]
        [System.Collections.IDictionary] $Bound = @{}
    )
    if ($Bound.ContainsKey('ClusterFile')) {
        $file = Get-Item -LiteralPath $Bound['ClusterFile'] -ErrorAction Stop
        if ($file.PSIsContainer -or $file.Extension -ne '.xmip') {
            throw [ArgumentException]::new('Select an .xmip cluster file.')
        }
        return $file.FullName
    }
    if (Get-Variable -Name XmipCheckConfiguration -Scope Script -ErrorAction SilentlyContinue) {
        return $script:XmipCheckConfiguration
    }
    return (Get-XmipSystemTestLayout).Configuration
}

function Read-XmipTestCluster {
    <#
        .SYNOPSIS
            A cluster's cluster.xmip as a test run reads it: its name, its nodes
            in ordinal order, the roles each declares as written, the Storage
            nodes [storage] nodes lists in its order, and its scope. The
            module's one reading of a cluster's nodes.

        .DESCRIPTION
            Its name is the one the file declares (Get-XmipClusterName).
            Throws where the file is not there or declares no name. A file
            that declares no node is a cluster of none, which a run asked for
            with -Nodes @().

        .PARAMETER Path
            cluster.xmip.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new("the cluster file $Path is not there", $Path)
    }

    $document = Read-XmipConfiguration -Path $Path
    [string] $name = Get-XmipClusterName -Path $Path
    [pscustomobject] $declared = Get-XmipClusterNodeRole -Document $document

    return [pscustomobject]@{
        Path       = $Path
        Name       = $name
        Nodes      = $declared.Nodes
        Role       = $declared.Role
        Capability = $declared.Capability
        Storage    = $declared.Storage
        Scope      = "xmip:///$name"
    }
}

function Get-XmipClusterNodeRole {
    <#
        .SYNOPSIS
            The nodes a cluster's cluster.xmip declares, in ordinal order, the
            roles each declares as written, the Node capabilities each
            declares (ADR-0056, amendment 2026-11-24), and the Storage nodes
            its [storage] nodes lists, host:port, in the order it lists them,
            the configured primary first (ADR-0056, amendment 2026-10-22):
            the module's one reading of a cluster's [nodes] and [storage].

        .PARAMETER Document
            cluster.xmip, as Read-XmipConfiguration read it.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [object] $Document
    )

    $declared = Get-TomlValue -Node $Document -Name 'nodes'
    [string[]] $names = @(Get-TomlKey -Node $declared)
    [Array]::Sort($names, [StringComparer]::Ordinal)
    $role = [ordered]@{}
    $capability = [ordered]@{}

    foreach ($node in $names) {
        $own = Get-TomlValue -Node $declared -Name $node
        $role[$node] = [string] (Get-TomlValue -Node $own -Name 'roles')
        $words = Get-TomlValue -Node $own -Name 'capabilities' -Default @()
        $capability[$node] = [string[]] @($words)
    }

    $storage = Get-TomlValue -Node $Document -Name 'storage'
    [string[]] $listed = @(Get-TomlValue -Node $storage -Name 'nodes' -Default @())

    return [pscustomobject]@{
        Nodes = $names; Role = $role; Capability = $capability; Storage = $listed
    }
}

function Read-XmipSystemTestCluster {
    <#
        .SYNOPSIS
            The nodes the Reference Environment, Common Recommended Environment.xmip,
            declares, the roles each declares and the Storage nodes it lists.
            The cluster's name is the one it declares (Get-XmipClusterName);
            where it runs is the run's or the environment's (ADR-0028,
            amendments 2026-10-21 and 2026-11-28).
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter()]
        [string] $Path = (Get-XmipTestClusterPath)
    )
    return Get-XmipClusterNodeRole -Document (Read-XmipConfiguration -Path $path)
}

function Join-XmipNodeRole {
    <#
        .SYNOPSIS
            The roles each of -Nodes declares in a run: what -NodeRole states
            for it, else what the System Tests' file declares, else none.

        .PARAMETER Nodes
            The run's nodes.

        .PARAMETER NodeRole
            What -NodeRole stated per node, or $null.

        .PARAMETER Declared
            What the System Tests' file declares per node (Read-XmipSystemTestCluster).
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter()]
        [AllowNull()]
        [AllowEmptyCollection()]
        [string[]] $Nodes = @(),

        [Parameter()]
        [AllowNull()]
        [hashtable] $NodeRole,

        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Declared
    )

    [hashtable] $joined = @{}

    foreach ($node in @($Nodes | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })) {
        [string] $stated = ($null -ne $NodeRole -and $NodeRole.ContainsKey($node)) ?
        $NodeRole[$node] :
        $Declared[$node]

        if ($stated -ne '') {
            $joined[$node] = $stated
        }
    }

    return $joined
}

function Write-XmipTestCluster {
    <#
        .SYNOPSIS
            Writes a run's cluster cluster.xmip from the Reference Environment
            and what was typed — its nodes and the roles each declares — and
            returns its path.

        .DESCRIPTION
            <Path>/<cluster>.xmip, named for the cluster the Reference
            Environment declares (Get-XmipClusterName): its [service] as the
            Reference Environment writes it, which names the cluster, with
            name xmip where it says none, and one [nodes.<node>] per node,
            with roles where -NodeRole states
            them, in node::NodeRole's words as ConvertTo-XmipNodeRole says
            them, and capabilities where -NodeCapability states its Node
            capabilities (ADR-0056, amendment 2026-11-24). A node neither
            names declares nothing. [storage] nodes lists, in the order
            -Storage gives them, each Storage node of -Storage that is one of
            the run's nodes, so the roll's drawing says each one's place there
            and stands the configured primary first, never the first by its
            name (ADR-0052, amendment 2026-11-25); none where none is.
            Other configuration, including Applications, routes, Parties and
            environment companions, is preserved. Replaced on every run, so
            the file is what was typed this time.

        .PARAMETER Nodes
            The nodes, as -Nodes gave them; none is a cluster of none.

        .PARAMETER NodeRole
            What -NodeRole stated per node.

        .PARAMETER NodeCapability
            The Node capabilities per node, as Join-XmipNodeCapability joins
            them.

        .PARAMETER Storage
            The Storage nodes the System Tests' file lists, host:port, in its
            order (Read-XmipSystemTestCluster).

        .PARAMETER Path
            The run's directory.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([string])]
    param(
        [Parameter()]
        [AllowNull()]
        [AllowEmptyCollection()]
        [string[]] $Nodes = @(),

        [Parameter()]
        [AllowNull()]
        [hashtable] $NodeRole,

        [Parameter()]
        [AllowNull()]
        [hashtable] $NodeCapability,

        [Parameter()]
        [AllowNull()]
        [AllowEmptyCollection()]
        [string[]] $Storage = @(),

        [Parameter()]
        [string] $Reference = (Get-XmipTestClusterPath),

        [Parameter(Mandatory)]
        [string] $Path
    )

    $declared = [ordered]@{}

    foreach ($node in @($Nodes | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })) {
        [string] $roles = Get-XmipNodeRole -Name $node -NodeRole $NodeRole
        $own = [ordered]@{}

        if ($roles -ne '') {
            $own.roles = $roles
        }

        if ($null -ne $NodeCapability -and $NodeCapability.ContainsKey($node)) {
            [string[]] $words = @(ConvertTo-XmipNodeCapability -Capability $NodeCapability[$node])

            if ($words.Count -gt 0) {
                $own.capabilities = $words
            }
        }

        $declared[$node] = $own
    }

    # Keep the source configuration's filename; its short name identifies
    # the cluster in the UI, not the file (ADR-0028, amendment 2026-12-16).
    $reading = Read-XmipConfiguration -Path $reference
    $declaredService = Get-TomlValue -Node $reading -Name 'service' -Default @{}
    $service = [ordered]@{ name = 'xmip' }

    foreach ($key in @(Get-TomlKey -Node $declaredService)) {
        $service[$key] = $declaredService[$key]
    }

    # Copy values directly so the pipeline cannot unwrap a single Party or module.
    $document = [ordered]@{ service = $service }
    foreach ($key in @(Get-TomlKey -Node $reading)) {
        if ($key -notin @('service', 'nodes', 'storage')) {
            $document[$key] = $reading[$key]
        }
    }

    $sourceNodes = Get-TomlValue -Node $reading -Name 'nodes' -Default @{}
    foreach ($selected in @($declared.Keys)) {
        $sourceNode = Get-TomlValue -Node $sourceNodes -Name $selected -Default @{}
        foreach ($key in @(Get-TomlKey -Node $sourceNode)) {
            if ($key -notin @('roles', 'capabilities')) {
                $declared[$selected][$key] = $sourceNode[$key]
            }
        }
    }

    if ($declared.Count -gt 0) {
        $document.nodes = $declared
    }

    # Each listed by its node's name, the host before the port, as
    # configure::cluster::storage_places reads it.
    [string[]] $listed = @(
        @($Storage) | Where-Object {
            -not [string]::IsNullOrWhiteSpace($_) -and
            $declared.Contains(($_ -replace ':[^:]*$', ''))
        }
    )

    $sourceStorage = Get-TomlValue -Node $reading -Name 'storage' -Default @{}
    $storageSettings = [ordered]@{}
    foreach ($key in @(Get-TomlKey -Node $sourceStorage)) {
        if ($key -ne 'nodes') {
            $storageSettings[$key] = $sourceStorage[$key]
        }
    }
    if ($listed.Count -gt 0) {
        $storageSettings.nodes = $listed
    }
    if ($storageSettings.Count -gt 0) {
        $document.storage = $storageSettings
    }

    [string] $file = Join-Path -Path $Path -ChildPath ([IO.Path]::GetFileName($reference))

    if ([IO.Path]::GetFullPath($file) -eq [IO.Path]::GetFullPath($Reference)) {
        throw [ArgumentException]::new('Choose an output folder separate from the source cluster.')
    }
    if ($PSCmdlet.ShouldProcess($file, 'Write the run''s cluster file')) {
        $null = New-Item -ItemType Directory -Path $Path -Force
        Copy-XmipTestClusterCompanions -Document $document -Source $reference -Destination $file
        Write-XmipConfiguration -Path $file -Value $document
    }

    return $file
}
