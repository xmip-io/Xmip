#requires -PSEdition Core

function Get-XmipDirectoryMap {
    <#
        .SYNOPSIS
            Show the directory groups to provision for one Xmip cluster.

        .DESCRIPTION
            Read the selected cluster file and return directory and cluster groups
            and their intended rights (ADR-0009 and ADR-0077). This is a
            provisioning plan. It neither queries membership nor grants
            access. Bind each group by its directory identifier.

        .PARAMETER Path
            The cluster configuration file.

        .PARAMETER Runtime
            Show the proposed service accounts separately from human role groups.
            No account is created, assigned or granted a role.

        .EXAMPLE
            Get-XmipDirectoryMap -Path $configuration

        .EXAMPLE
            Get-XmipDirectoryMap -Path $configuration -Runtime
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [switch] $Runtime
    )

    [string] $short = ''
    [string] $full = Get-XmipClusterName -Path $Path -RequireCluster -ShortName ([ref] $short)
    [string] $cluster = $short ? $short : $full
    if ($Runtime) {
        foreach ($purpose in 'runtime', 'runtime-receive', 'runtime-process', 'runtime-send') {
            [pscustomobject] @{
                Purpose        = $purpose
                Unqualified    = "xmip-$purpose"
                ClusterAccount = "xmip-$cluster-$purpose"
            }
        }
        return
    }

    $groups = [ordered] @{
        observers  = 'Observer'
        operators  = 'Operator'
        developers = 'Developer'
        admins     = 'Administrator'
    }
    [hashtable] $rights = @{
        Observer      = 'Observe only'
        Operator      = 'Observe and take operational actions'
        Developer     = 'Operate and change configuration and binaries'
        Administrator = 'All rights in scope, including access management'
    }
    foreach ($scope in 'Directory', 'Cluster') {
        foreach ($entry in $groups.GetEnumerator()) {
            [string] $name = if ($scope -eq 'Cluster') {
                "xmip-$cluster-$($entry.Key)"
            }
            elseif ($entry.Key -eq 'developers') {
                'xmip-developer'
            }
            else {
                "xmip-$($entry.Key)"
            }
            [pscustomobject] @{
                Scope          = $scope
                Cluster        = $scope -eq 'Cluster' ? $full : $null
                ProposedGroup  = $name
                Role           = $entry.Value
                IntendedRights = $rights[$entry.Value]
            }
        }
    }
}
