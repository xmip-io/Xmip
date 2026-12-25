function Assert-XmipDeploymentAccess {
    <#
        .SYNOPSIS
            Check the deploying process before touching infrastructure or private state.

        .PARAMETER Cluster
            The cluster name verified by the configuration reader.

        .PARAMETER Mode
            Isolated development and test hosts may use the explicit installer mode
            only in the absence of a provisioned directory.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrWhiteSpace()]
        [string] $Cluster,

        [Parameter(Mandatory)]
        [ValidateSet('Installed', 'Development', 'Test')]
        [string] $Mode
    )

    if ($Mode -ne 'Installed' -and $null -eq $env:XMIP_DIRECTORY_ID -and
        $null -eq $env:XMIP_DIRECTORY_CHECKPOINT -and
        $null -eq $env:XMIP_DIRECTORY_SNAPSHOT -and
        $env:XMIP_INSTALLATION_MODE -ne 'Installed') {
        return
    }

    $role = Get-XmipDeploymentRole -Cluster $Cluster
    if ($role -ne [Xmip.Surface.Role]::Administrator) {
        throw [System.UnauthorizedAccessException]::new(
            "REFUSED: infrastructure deployment requires Administrator for '$Cluster'.")
    }
}


function Get-XmipDeploymentRole {
    <#
        .SYNOPSIS
            Use the same verified OS caller and directory as Operations.

        .PARAMETER Cluster
            The cluster being deployed.
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param(
        [Parameter(Mandatory)]
        [string] $Cluster
    )

    Import-XmipOperatorModule
    $roles = [Xmip.Surface.RuntimeLibrary]::Rules.SecurityRoles
    $caller = $null
    [string] $refusal = ''
    try {
        if ($roles.TryProcess([ref] $caller, [ref] $refusal)) {
            $level = $roles.DirectoryRole($caller, $Cluster)
            if ($null -ne $level) {
                return [int] $level
            }
        }
        return [int] [Xmip.Surface.Role]::None
    }
    finally {
        if ($null -ne $caller) {
            $caller.Dispose()
        }
    }
}
