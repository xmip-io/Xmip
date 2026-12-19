function Get-XmipOperationWebClusterArgument {
    <#
        .SYNOPSIS
            How a web host is told which clusters to read: one surface per
            cluster, each of its own kind. Pure.

        .DESCRIPTION
            Microsoft.Extensions.Configuration reads --Xmip:Clusters:0:Surface
            with --Xmip:Clusters:0:Local, or with --Xmip:Clusters:0:Snapshot, as
            the list Xmip.Surface's SurfaceChoice.OpenAll opens: one surface per
            cluster, in the order Get-XmipOperationCluster gives them. The list
            wins over the surface the host's own gui.toml names (the design
            approved 2026-11-12, section 3.4). Get-XmipOperationWeb reads it
            back from the host's command line.

        .PARAMETER Local
            The local endpoint of each node to follow, one cluster each. A node
            that gathers its cluster's view answers for the whole cluster.

        .PARAMETER Snapshot
            The full path of each snapshot to read, one cluster each.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Local = @(),

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Snapshot = @(),

        [Parameter()]
        [string] $SessionFile = ''
    )

    [object[]] $clusters = @(
        Get-XmipOperationCluster -Local $Local -Snapshot $Snapshot -SessionFile $SessionFile
    )

    for ([int] $at = 0; $at -lt $clusters.Count; $at++) {
        foreach ($key in @($clusters[$at].Keys)) {
            "--Xmip:Clusters:${at}:$key=$($clusters[$at][$key])"
        }
    }
}

function Get-XmipOperationCluster {
    <#
        .SYNOPSIS
            The clusters an operator host is told to read, one surface each,
            in the order it opens them: each node's local endpoint, then each
            snapshot. Pure.

        .DESCRIPTION
            Each is a table of the [Xmip] Clusters list the web host's and the
            Desktop's gui.toml both take (SurfaceChoice.OpenAll): Surface,
            then Local or Snapshot. The web host is handed them as arguments
            (Get-XmipOperationWebClusterArgument), the Desktop operations app
            in its deployed gui.toml (Set-XmipOperationDesktopDocument), so
            the two hosts over one call read the same clusters.

        .PARAMETER Local
            The local endpoint of each node to follow, one cluster each.

        .PARAMETER Snapshot
            The path of each snapshot to read, one cluster each.
    #>
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Local = @(),

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Snapshot = @(),

        [Parameter()]
        [string] $SessionFile = ''
    )

    foreach ($endpoint in $Local) {
        [ordered]@{ Surface = 'local'; Local = $endpoint }
    }

    # A test launch can replace a snapshot without closing the other loaded
    # files. Preserve only explicit local snapshot associations in this session.
    $known = [ordered]@{}
    if ($Snapshot.Count -gt 0 -and $SessionFile -and
        (Test-Path -LiteralPath $SessionFile -PathType Leaf)) {
        $document = Read-XmipToml -Path $SessionFile
        $settings = Get-TomlValue -Node $document -Name 'Xmip'
        foreach ($entry in @(Get-TomlValue -Node $settings -Name 'Clusters' -Default @())) {
            $file = Get-TomlValue -Node $entry -Name 'ClusterConfiguration' -Default ''
            $held = Get-TomlValue -Node $entry -Name 'Snapshot' -Default ''
            if ($file -and $held -and (Get-TomlValue -Node $entry -Name 'Surface') -eq 'snapshot') {
                $known[$held] = $file
            }
        }
    }
    foreach ($path in $Snapshot) {
        $surface = [ordered]@{ Surface = 'snapshot'; Snapshot = $path }
        if ($known.Contains($path)) {
            $surface.ClusterConfiguration = $known[$path]
            $known.Remove($path)
        }
        $surface
    }
    foreach ($path in $known.Keys) {
        [ordered]@{ Surface = 'snapshot'; Snapshot = $path; ClusterConfiguration = $known[$path] }
    }
}

function Test-XmipOperationRoll {
    <#
        .SYNOPSIS
            Whether an operator host over these snapshots and local endpoints
            follows a System Tests roll: a snapshot is under the System
            Tests' area, or an endpoint is a node's of a roll whose record is
            there (Get-XmipRollNode), as the demo follows the roll's
            monitoring node. Such a host is a test's and is told the System
            Tests' fake directory, the web host and the Desktop operations
            app alike (ADR-0009, amendments 2026-09-14 and 2026-10-06;
            ADR-0028, amendments 2026-12-05 and 2026-12-09).

        .PARAMETER Snapshot
            The full path of each snapshot the host reads.

        .PARAMETER Local
            The local endpoint of each node the host follows.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Snapshot = @(),

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Local = @()
    )

    [string] $area = [System.IO.Path]::GetFullPath((Get-XmipSystemTestLayout).Area)
    $under = [System.StringComparison]::OrdinalIgnoreCase

    if (@($Snapshot | Where-Object { $_.StartsWith($area, $under) }).Count -gt 0) {
        return $true
    }

    if ($Local.Count -eq 0) {
        return $false
    }

    return @(Get-XmipRollNode -Path $area | Where-Object { $_.Endpoint -in $Local }).Count -gt 0
}
