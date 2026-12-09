<#
    The Desktop operations app's Configure over a System Tests roll: the
    cluster file it edits, the node it configures and where it writes each
    node's slice, as the deployed gui.toml names them (ADR-0028, amendment
    2026-12-08). Until then a Desktop over a roll of the Reference
    Environment opened the sample the source gui.toml names, another cluster.

    Style: doc/governance/powershell-style.md
#>

function Set-XmipOperationDesktopCluster {
    <#
        .SYNOPSIS
            Points the [Xmip] table of a deployed gui.toml at a roll's own
            cluster file: ClusterConfiguration that file; Node the node the
            Reference Environment declares [provision.operator] for, found by
            that table and never by its name, where it is one of the file's
            nodes, and none otherwise; and SliceDirectory slice/<cluster>
            under the System Tests' area, device-local and never in the
            repository.

        .DESCRIPTION
            The source's three keys are taken out first, so a roll whose
            record names no cluster file opens none of the source's sample
            but the app's own file under its data, and the node the sample
            names is never configured over a roll.

        .PARAMETER Xmip
            The document's [Xmip] table, changed in place.

        .PARAMETER Cluster
            The roll's own cluster file (Get-XmipRollClusterFile), or empty.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Sets keys of a table in memory; its caller writes the file.')]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Xmip,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Cluster = ''
    )

    foreach ($key in @('ClusterConfiguration', 'Node', 'SliceDirectory')) {
        $Xmip.Remove($key)
    }

    if ($Cluster -eq '') {
        return
    }

    $rolled = Read-XmipTestCluster -Path $Cluster
    [string[]] $operating = @(
        Get-XmipOperatorNode -File (Get-XmipTestClusterPath) |
            Where-Object { $_ -cin $rolled.Nodes }
    )
    [string] $slices =
    Join-Path -Path (Get-XmipSystemTestLayout).Area -ChildPath 'slice', $rolled.Name

    $Xmip['ClusterConfiguration'] = [System.IO.Path]::GetFullPath($Cluster)
    $Xmip['SliceDirectory'] = [System.IO.Path]::GetFullPath($slices)

    if ($operating.Count -eq 1) {
        $Xmip['Node'] = $operating[0]
    }
}
