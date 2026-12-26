#requires -PSEdition Core
#requires -Version 7.7.0

<#
    Who holds which role on the node (node.resource.ps1, kind Membership;
    ADR-0009, amendment 2026-12-26): the snapshot the machine deploying the
    environment approved, and where the node keeps it, placed beside the
    programs in membership. The package's xmip-service --install puts the
    first in place and tells the service where it is; a later one is put in
    place by xmip-service --membership, and the node running reads it at the
    next call, never restarted for it. Dot-sourced by node.resource.ps1 and
    by test/DeployMembership.Test.ps1.

    Style: doc/governance/powershell-style.md
#>

Set-StrictMode -Version 3.0

function Get-NodeMembershipPlace {
    <#
    .SYNOPSIS
    Where the node keeps its membership: the folder beside its programs' own,
    and in it the settings, the approved snapshot and the one in place.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [string] $root = Split-Path -Path (Split-Path -Path $Instance.program -Parent) -Parent
    [string] $folder = Join-Path -Path $root -ChildPath 'membership'
    return @{
        settings = Join-Path -Path $folder -ChildPath 'directory.toml'
        approved = Join-Path -Path $folder -ChildPath 'approved.toml'
        members  = Join-Path -Path $folder -ChildPath 'members.toml'
    }
}

function Get-NodeMembershipState {
    <#
    .SYNOPSIS
    Whether the node was given the settings and the snapshot it was shipped,
    and holds that snapshot. Before its package is installed it holds none,
    and what was placed is all that is asked.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [hashtable] $state = $Instance.Clone()
    [hashtable] $place = Get-NodeMembershipPlace -Instance $Instance
    $state._exist = $true
    foreach ($file in 'settings', 'approved') {
        [hashtable] $asked = @{ path = $place[$file]; source = $Instance[$file] }
        $state._exist = $state._exist -and (Get-NodeFileState -Instance $asked)._exist
    }
    if (Test-Path -LiteralPath $place.members -PathType Leaf) {
        [hashtable] $asked = @{ path = $place.members; source = $Instance.approved }
        $state._exist = $state._exist -and (Get-NodeFileState -Instance $asked)._exist
    }
    return $state
}

function Set-NodeMembership {
    <#
    .SYNOPSIS
    Place the settings and the approved snapshot, and where the node holds
    one already, have it put the approved one in place, which it refuses
    where it is older than the one it holds or another directory's.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [hashtable] $place = Get-NodeMembershipPlace -Instance $Instance
    if (-not $PSCmdlet.ShouldProcess($place.approved, 'Place who holds which role')) {
        return
    }
    foreach ($file in 'settings', 'approved') {
        Set-NodeFile -Confirm:$false -Instance @{
            path = $place[$file]; source = $Instance[$file]
        }
    }
    if (-not (Test-Path -LiteralPath $place.members -PathType Leaf)) {
        return
    }
    [string] $configuration = Join-Path -Path $Instance.configuration -ChildPath 'node.xmip'
    $null = Invoke-DscProgram -Program $Instance.program -Argument @(
        '--configuration', $configuration, '--membership', $place.settings)
}
