#requires -PSEdition Core
#requires -Version 7.7.0

<#
    A proxy's machine (node.resource.ps1, kind Proxy; ADR-0079, clause 7):
    an AlmaLinux machine of the environment's own running one proxy, Squid,
    Dante's sockd or HAProxy, each from its distribution's repository, the
    configuration Deploy-XmipEnvironment wrote from the proxy settings
    (Add-XmipDeployProxy) in place, the SELinux booleans it needs on, the
    ports it listens on opened in firewalld's service xmip-<proxy>, and its
    service running and started with the machine. Get, test and set read and
    write the same: the packages rpm says installed, the configuration's text,
    getsebool's answer, the firewall's service in the running firewall too,
    and systemd's unit active and enabled.

    Style: doc/governance/powershell-style.md
#>

Set-StrictMode -Version 3.0

function Test-NodeProxyPackage {
    <#
    .SYNOPSIS
    Whether rpm says each package installed; true where none is named.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Name
    )

    [string[]] $named = @($Name | Where-Object { $_ })

    if ($named.Count -eq 0) {
        return $true
    }

    # rpm's exit code is the answer: not 0 where a package is not installed.
    [int] $code = & {
        $PSNativeCommandUseErrorActionPreference = $false
        & rpm -q --quiet @named *> $null
        $LASTEXITCODE
    }

    return $code -eq 0
}

function Test-NodeProxyBoolean {
    <#
    .SYNOPSIS
    Whether each SELinux boolean is on, as getsebool says; true where SELinux
    is off, which asks none.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Name
    )

    [string[]] $named = @($Name | Where-Object { $_ })

    if ($named.Count -eq 0) {
        return $true
    }

    # selinuxenabled's exit code is the answer: not 0 where SELinux is off.
    [int] $code = & {
        $PSNativeCommandUseErrorActionPreference = $false
        & selinuxenabled *> $null
        $LASTEXITCODE
    }

    if ($code -ne 0) {
        return $true
    }

    foreach ($boolean in $named) {
        [string] $said = (Invoke-DscProgram -Program 'getsebool' -Argument @($boolean)) -join ' '

        if ($said -notmatch '-->\s*on\b') {
            return $false
        }
    }

    return $true
}

function Get-NodeProxyConfigured {
    <#
    .SYNOPSIS
    Whether the proxy's configuration file holds the text it is given.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    if (-not (Test-Path -LiteralPath $Instance.path -PathType Leaf)) {
        return $false
    }

    return [IO.File]::ReadAllText($Instance.path) -ceq [string] $Instance.configuration
}

function Get-NodeProxyState {
    <#
    .SYNOPSIS
    The proxy as it is found: installed, configured, booleansOn, opened and
    running, each whether it is as asked; _exist whether all are.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    [hashtable] $state = $Instance.Clone()
    [string[]] $packages = @(@($Instance.repository) + @($Instance.packages) | Where-Object { $_ })
    $state.installed = Test-NodeProxyPackage -Name $packages
    $state.configured = $state.installed -and (Get-NodeProxyConfigured -Instance $Instance)
    $state.booleansOn = $state.installed -and (Test-NodeProxyBoolean -Name @($Instance.booleans))
    $state.opened = Test-NodeOpening -Node $Instance.name -Wanted @($Instance.ports)
    $state.running = $state.installed -and (Test-NodeServiceRunning -Name $Instance.service)
    $state._exist = $state.installed -and $state.configured -and $state.booleansOn -and (
        $state.opened) -and $state.running

    return $state
}

function Set-NodeProxy {
    <#
    .SYNOPSIS
    Make the proxy as asked: the repository's package first, then the
    proxy's, from the distribution's repositories; its configuration written
    where it differs; each SELinux boolean on, kept on; its ports opened
    alone; its service started with the machine, restarted where its
    configuration changed while it ran, started where it did not run.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Instance
    )

    if (-not $PSCmdlet.ShouldProcess($Instance.name, "Run $($Instance.service) as its proxy")) {
        return
    }

    foreach ($group in @(@($Instance.repository), @($Instance.packages))) {
        [string[]] $wanted = @($group | Where-Object { $_ })

        if (-not (Test-NodeProxyPackage -Name $wanted)) {
            [string[]] $install = @('install', '--assumeyes') + $wanted
            $null = Invoke-DscProgram -Program 'dnf' -Argument $install
        }
    }

    [bool] $changed = -not (Get-NodeProxyConfigured -Instance $Instance)

    if ($changed) {
        [IO.File]::WriteAllText($Instance.path, [string] $Instance.configuration)
    }

    # On where SELinux runs; a machine without it asks none.
    foreach ($boolean in @($Instance.booleans | Where-Object { $_ })) {
        if (-not (Test-NodeProxyBoolean -Name @($boolean))) {
            $null = Invoke-DscProgram -Program 'setsebool' -Argument @('-P', $boolean, 'on')
        }
    }

    if (-not (Test-NodeOpening -Node $Instance.name -Wanted @($Instance.ports))) {
        Set-NodeOpening -Node $Instance.name -Wanted @($Instance.ports) -Confirm:$false
    }

    $null = Invoke-DscProgram -Program 'systemctl' -Argument @('enable', $Instance.service)
    [bool] $running = $changed -and (Test-NodeServiceActive -Name $Instance.service)
    [string] $act = $running ? 'restart' : 'start'
    $null = Invoke-DscProgram -Program 'systemctl' -Argument @($act, $Instance.service)
}
