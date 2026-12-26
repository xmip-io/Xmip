<#
.SYNOPSIS
    One container of a run of the System Tests: its configuration's folder,
    the ports it publishes, and the container made and started.

.DESCRIPTION
    Start-XmipSystemTestContainer makes one for each node and far end of the
    cluster file (ADR-0028, amendment 2026-11-25).

    Style: doc/governance/powershell-style.md
#>

function New-XmipSystemTestContainer {
    <#
        .SYNOPSIS
            Makes one container on the run's network, found there by its
            name, the programs mounted read-only and its configuration copied
            in, every port it listens on published on this computer's
            loopback over the protocol it listens over, TCP or UDP, and
            starts it; answers each TCP listener, <name>:<port>, at the
            address its port is published on, which is what the roll reaches.

        .PARAMETER Tool
            The container tool's path.

        .PARAMETER Image
            The image it runs.

        .PARAMETER Network
            The run's network.

        .PARAMETER Program
            The folder of the programs, mounted at /xmip/bin.

        .PARAMETER Made
            The node or far end: name, container, config, ports and command,
            each port as --listening says it, <port>/tcp or <port>/udp; and a
            node's membership, the folder New-XmipContainerMembership made.

        .PARAMETER Port
            A free port on this computer for each of its ports, in order.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Runs in the detached build that Start-XmipTest''s ShouldProcess allowed.')]
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)]
        [string] $Tool,

        [Parameter(Mandatory)]
        [string] $Image,

        [Parameter(Mandatory)]
        [string] $Network,

        [Parameter(Mandatory)]
        [string] $Program,

        [Parameter(Mandatory)]
        [hashtable] $Made,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [int[]] $Port
    )

    # A node outside a service manager is told its endpoints' folder; the
    # container's /run is root's and written by no one else (ADR-0014,
    # amendment 2026-11-15).
    [string[]] $argument = @('create', '--name', $Made.container, '--network', $Network,
        '--network-alias', $Made.name, '--hostname', $Made.name, '--stop-signal', 'SIGINT',
        '-v', "${Program}:/xmip/bin:ro", '-e', 'XMIP_AUDIT_DIRECTORY=/xmip/config/audit',
        '-e', 'XMIP_RUNTIME_DIRECTORY=/run')
    if ($Made['membership']) {
        # Where the container has what is copied below, as an installed node's
        # service is told by xmip-service --install.
        $argument += @('-e', "XMIP_DIRECTORY_ID=$($Made.directory)",
            '-e', 'XMIP_DIRECTORY_SNAPSHOT=/xmip/membership/members.toml',
            '-e', 'XMIP_DIRECTORY_CHECKPOINT=/xmip/checkpoint/membership.state')
    }
    [Collections.Specialized.OrderedDictionary] $published = [ordered] @{}
    [string[]] $publish = @(
        for ([int] $at = 0; $at -lt @($Made.ports).Count; $at++) {
            [string] $own = @($Made.ports)[$at]
            [string] $hosted = "127.0.0.1:$($Port[$at])"
            # A UDP port is published as UDP; until 2026-12-05 every port was
            # published as TCP, a UDP Receive Location's too (ADR-0015,
            # amendment 2026-12-05).
            if ($own -match '^(\d+)/udp$') {
                '-p'
                "${hosted}:$($Matches[1])/udp"
                continue
            }
            [string] $number = $own -replace '/tcp$', ''
            $published["$($Made.name):$number"] = $hosted
            '-p'
            "${hosted}:$number"
        }
    )
    $null = Invoke-XmipContainerTool -Tool $Tool -Argument (
        $argument + $publish + $Image + $Made.command)
    # Copied into /xmip, which the mount made: a copy from Windows keeps no
    # mode, and a program copied so would not run, so the programs are
    # mounted.
    $null = Invoke-XmipContainerTool -Tool $Tool -Argument @(
        'cp', $Made.config, "$($Made.container):/xmip")
    foreach ($leaf in @('membership', 'checkpoint' | Where-Object { $Made['membership'] })) {
        [string] $folder = Join-Path -Path $Made.membership -ChildPath $leaf
        $null = Invoke-XmipContainerTool -Tool $Tool -Argument @(
            'cp', $folder, "$($Made.container):/xmip")
    }
    $null = Invoke-XmipContainerTool -Tool $Tool -Argument @('start', $Made.container)
    return $published
}

function New-XmipContainerFolder {
    <#
        .SYNOPSIS
            The folder a container's configuration is copied from, made anew
            under -State as <name>/config: its certificate, node.pem, node.key
            and anchors.pem, in -Into, and every module library; its path.

        .PARAMETER State
            The containers' own folder.

        .PARAMETER Name
            The node or far end.

        .PARAMETER Identity
            The folder of every certificate, one folder each by name.

        .PARAMETER Into
            Where in the configuration its certificate goes: tls for a node,
            as its slice names them, . for a far end.

        .PARAMETER Modules
            The folder of the module libraries a node is given, if any.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Runs in the detached build that Start-XmipTest''s ShouldProcess allowed.')]
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $State,

        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [string] $Identity,

        [Parameter(Mandatory)]
        [string] $Into,

        [Parameter()]
        [string] $Modules = ''
    )

    [string] $config = Join-Path -Path $State -ChildPath "$Name/config"
    [string] $own = Split-Path -Path $config -Parent
    Remove-Item -LiteralPath $own -Recurse -Force -ErrorAction Ignore
    [string] $tls = Join-Path -Path $config -ChildPath $Into
    $null =
    New-Item -ItemType Directory -Path $tls, (Join-Path -Path $config -ChildPath 'audit') -Force
    foreach ($leaf in 'node.pem', 'node.key', 'anchors.pem') {
        Copy-Item -LiteralPath (
            Join-Path -Path $Identity -ChildPath "$Name/$leaf") -Destination $tls
    }
    if ($Modules -and (Test-Path -LiteralPath $Modules -PathType Container)) {
        Get-ChildItem -LiteralPath $Modules -File | Copy-Item -Destination $config
    }
    return $config
}

function New-XmipContainerMembership {
    <#
        .SYNOPSIS
            Who holds which role on a container's node, put in place on this
            computer by xmip-service --membership as an installed node's is
            on its own: membership and checkpoint made anew under -Root, and
            the directory's identifier, which the container is told.

        .PARAMETER Root
            The node's own folder, which its configuration is copied from too.

        .PARAMETER Source
            The folder Write-XmipDeployMembership wrote approved.toml into.

        .PARAMETER Program
            This host's xmip-service.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Runs in the detached build that Start-XmipTest''s ShouldProcess allowed.')]
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string] $Source,

        [Parameter(Mandatory)]
        [string] $Program
    )

    [string] $folder = Join-Path -Path $Root -ChildPath 'membership'
    [string] $checkpoint = Join-Path -Path $Root -ChildPath 'checkpoint'
    $null = New-Item -ItemType Directory -Path $folder, $checkpoint -Force
    [string] $approved = Join-Path -Path $folder -ChildPath 'approved.toml'
    Copy-Item -LiteralPath (Join-Path -Path $Source -ChildPath 'approved.toml') -Destination (
        $approved)
    [string] $directory = Get-TomlValue -Node (Read-XmipToml -Path $approved) -Name 'directory_id'
    [string] $settings = Join-Path -Path $folder -ChildPath 'directory.toml'
    Write-XmipMembershipSetting -Path $settings -Directory $directory -Root $Root
    [string] $configuration = Join-Path -Path $Root -ChildPath 'config/node.xmip'
    $null = & $Program --configuration $configuration --membership $settings
    return $directory
}

function Get-XmipListeningPort {
    <#
        .SYNOPSIS
            Every port a program's configuration listens on, and over which
            protocol, as the program itself says it (--listening): each
            <port>/tcp or <port>/udp, once, in the order of its port. Each is
            published over its protocol, and the roll asks the TCP one it
            reaches.

        .PARAMETER Program
            xmip-service or xmip-system-test-external, built for this host.

        .PARAMETER Configuration
            What the program is given as --configuration.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string] $Program,

        [Parameter(Mandatory)]
        [string] $Configuration
    )

    # The exit code is read here, so the failure says what the program said
    # (powershell-style.md 5a). This scope alone.
    $PSNativeCommandUseErrorActionPreference = $false
    [string[]] $said = @(& $Program --configuration $Configuration --listening 2>&1 |
            ForEach-Object { "$_" })
    if ($LASTEXITCODE -ne 0) {
        throw [System.InvalidOperationException]::new(
            "FAILED: $Program --listening exited $LASTEXITCODE`: $($said -join ' ')")
    }
    # Until 2026-12-05 only the /tcp lines were kept, and a UDP Receive
    # Location's port went unpublished (open problem 173).
    return [string[]] @($said | Where-Object { $_ -match '^\d+/(tcp|udp)\b' } |
            ForEach-Object { ($_ -split ' ', 2)[0] } |
            Sort-Object -Property { [int] ($_ -replace '/.*$', '') }, { $_ } -Unique)
}
