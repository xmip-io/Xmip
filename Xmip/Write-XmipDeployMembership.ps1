<#
.SYNOPSIS
    Who holds which role on an environment's nodes, written for every node
    of it to be given.

.DESCRIPTION
    An installed node takes a person's role from its administrators'
    directory snapshot alone (ADR-0009, amendment 2026-12-26). A deployment
    gives each node that snapshot, and Start-XmipTest -Container each
    container.

    Style: doc/governance/powershell-style.md
#>

# How long a snapshot a test environment makes for itself is valid, and how
# long before its end a deployment writes the next, in days.
[int] $script:XmipMembershipDays = 365
[int] $script:XmipMembershipRenewal = 60

function Write-XmipDeployMembership {
    <#
        .SYNOPSIS
            Writes approved.toml, the snapshot every node is given, into
            -Folder, and for each family directory.toml, where a node keeps
            it, in a folder of the family's name.

        .DESCRIPTION
            Where this host has a provisioned directory, its own snapshot is
            the one given, byte for byte: the administrators approved it, and
            a name given here would grant nothing they did not. Elsewhere, on
            an isolated Development or Test host, the snapshot is made: the
            operator certificate the deployment issued is an Administrator of
            the cluster, and each account named an Operator. One that says
            the same and is not near its end is kept, so a deployment that
            changes nothing gives the nodes the bytes they have.

        .PARAMETER Cluster
            The cluster's full name, which each grant is bound to.

        .PARAMETER Folder
            Where the files are written, in the environment's private state.

        .PARAMETER Certificate
            The folder of the operator certificate the deployment issued;
            empty where it issued none.

        .PARAMETER Account
            Each account given with -Operator.

        .PARAMETER Isolated
            Make the snapshot whatever this host has: the containers of a
            test run, which no directory describes.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Cluster,

        [Parameter(Mandatory)]
        [string] $Folder,

        [Parameter()]
        [string] $Certificate = '',

        [Parameter()]
        [string[]] $Account = @(),

        [Parameter()]
        [switch] $Isolated
    )

    $null = New-Item -ItemType Directory -Path $Folder -Force
    [string] $approved = Join-Path -Path $Folder -ChildPath 'approved.toml'
    [string] $directory = ''
    if (-not $Isolated -and $env:XMIP_DIRECTORY_SNAPSHOT) {
        if ($Account.Count -gt 0) {
            throw [System.ArgumentException]::new(
                'REFUSED: this host has a provisioned directory, which alone says who ' +
                'operates the nodes. Leave out -Operator, and add the person to the ' +
                'directory with Export-XmipDirectorySnapshot.')
        }
        $directory = $env:XMIP_DIRECTORY_ID
        Copy-Item -LiteralPath $env:XMIP_DIRECTORY_SNAPSHOT -Destination $approved -Force
    }
    else {
        [hashtable] $asked = @{ Cluster = $Cluster; Certificate = $Certificate; Account = $Account }
        $directory = Update-XmipDeploySnapshot -Path $approved @asked
    }
    [string] $template = Join-Path -Path (Get-XmipRepositoryRoot) -ChildPath (
        'deploy/dsc/msdsc/environment/machine.dsc.yaml')
    $layout = (Read-XmipYaml -Path $template).parameters.layout.defaultValue
    foreach ($family in 'Linux', 'Windows') {
        # The installed root, above the bin its programs are in.
        [string] $root = $layout[$family].program -replace '[/\\]bin[/\\][^/\\]+$', ''
        [string] $into = Join-Path -Path $Folder -ChildPath $family
        $null = New-Item -ItemType Directory -Path $into -Force
        [hashtable] $settings = @{ Directory = $directory; Root = $root }
        Write-XmipMembershipSetting @settings -Path (
            Join-Path -Path $into -ChildPath 'directory.toml')
    }
}

function Write-XmipMembershipSetting {
    <#
        .SYNOPSIS
            Writes directory.toml, where a node installed under -Root keeps
            its membership: the snapshot, and the checkpoint in a folder of
            its own, which an administrator puts on a volume no backup of the
            machine restores.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [string] $Directory,

        [Parameter(Mandatory)]
        [string] $Root
    )

    [string] $slash = $Root.Contains('\') ? '\' : '/'
    Write-XmipToml -Path $Path -Value ([ordered] @{
            directory_id = $Directory
            snapshot     = $Root, 'membership', 'members.toml' -join $slash
            checkpoint   = $Root, 'checkpoint', 'membership.state' -join $slash
        })
}

function Update-XmipDeploySnapshot {
    <#
        .SYNOPSIS
            The snapshot at -Path made to say who holds a role on -Cluster,
            kept where it says so already; answers its directory's
            identifier, drawn once for the environment.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Writes private state alone, as the certificates beside it are')]
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [string] $Cluster,

        [Parameter()]
        [string] $Certificate = '',

        [Parameter()]
        [string[]] $Account = @()
    )

    [Collections.Generic.List[object]] $members = [Collections.Generic.List[object]]::new()
    if ($Certificate) {
        [string] $pem = [IO.File]::ReadAllText(
            (Join-Path -Path $Certificate -ChildPath 'operator.pem'))
        $leaf = [Security.Cryptography.X509Certificates.X509Certificate2]::CreateFromPem($pem)
        try {
            [string] $hash = $leaf.GetCertHashString(
                [Security.Cryptography.HashAlgorithmName]::SHA256).ToLowerInvariant()
        }
        finally {
            $leaf.Dispose()
        }
        $members.Add([ordered] @{ certificate_sha256 = $hash; groups = @('administrators') })
    }
    foreach ($name in $Account | Sort-Object -Unique -CaseSensitive) {
        if ($name -match '^CN=') {
            throw [System.ArgumentException]::new(
                "REFUSED: -Operator '$name' is a certificate's subject, which any certificate " +
                'may carry. A role is an account''s, or that of one certificate by its ' +
                'SHA-256, which Export-XmipDirectorySnapshot -Certificate takes.')
        }
        $members.Add([ordered] @{ account = $name; groups = @('operators') })
    }
    [object[]] $bindings = @(
        [ordered] @{ group_id = 'administrators'; role = 'Administrator'; scope = 'Cluster'
            cluster = $Cluster
        }
        [ordered] @{ group_id = 'operators'; role = 'Operator'; scope = 'Cluster'
            cluster = $Cluster
        }
    )
    [long] $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    # An hour back, since a machine just installed may be behind this one.
    [long] $issued = $now - 3600
    [string] $directory = [guid]::NewGuid().ToString()
    [string] $stage = "$Path.new"
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        $held = Read-XmipToml -Path $Path
        $directory = Get-TomlValue -Node $held -Name 'directory_id'
        [long] $before = Get-TomlValue -Node $held -Name 'issued'
        [long] $until = Get-TomlValue -Node $held -Name 'expires'
        # The same people, written with the times it holds, is the same file.
        Write-XmipToml -Path $stage -Value ([ordered] @{
                directory_id = $directory; issued = $before; expires = $until
                bindings = $bindings; members = $members.ToArray()
            })
        [bool] $same = [IO.File]::ReadAllText($stage) -ceq [IO.File]::ReadAllText($Path)
        [IO.File]::Delete($stage)
        if ($same -and $until - $now -gt $script:XmipMembershipRenewal * 86400) {
            return $directory
        }
        $issued = [Math]::Max($issued, $before + 1)
    }
    Write-XmipToml -Path $Path -Value ([ordered] @{
            directory_id = $directory
            issued       = $issued
            expires      = $now + $script:XmipMembershipDays * 86400
            bindings     = $bindings
            members      = $members.ToArray()
        })
    return $directory
}
