#requires -PSEdition Core

function Initialize-XmipDirectoryHost {
    <#
        .SYNOPSIS
            Provision one installed host from approved membership on first installation.

        .DESCRIPTION
            Create dedicated private folders under administrator-controlled parents.
            Bind existing service identities and a separate SSH receiver. Emit the
            restricted public key entry for the SSH administrator. Never reset a host.

        .PARAMETER Approved
            Approved membership TOML.
        .PARAMETER SHA256
            Digest recorded independently by the approving administrator.
        .PARAMETER DirectoryId
            Directory pinned by the installer.
        .PARAMETER Root
            New host directory under a protected parent.
        .PARAMETER CheckpointRoot
            New directory on the protected volume outside the host backup.
        .PARAMETER ServiceAccount
            Existing runtime identities. Use domain-qualified names for managed accounts.
        .PARAMETER ReceiverAccount
            Existing dedicated membership distribution login.
        .PARAMETER PublicKey
            File holding the distribution administrator's SSH public key.
        .PARAMETER Tool
            Absolute path to the trusted xmip-directory executable.

        .EXAMPLE
            Initialize-XmipDirectoryHost @installation -Approved $snapshot -SHA256 $approvedHash
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Approved,

        [Parameter(Mandatory)]
        [ValidatePattern('^[0-9a-fA-F]{64}$')]
        [string] $SHA256,

        [Parameter(Mandatory)]
        [string] $DirectoryId,

        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string] $CheckpointRoot,

        [Parameter(Mandatory)]
        [string[]] $ServiceAccount,

        [Parameter(Mandatory)]
        [string] $ReceiverAccount,

        [Parameter(Mandatory)]
        [string] $PublicKey,

        [Parameter(Mandatory)]
        [string] $Tool
    )

    $ErrorActionPreference = 'Stop'
    foreach ($location in $Root, $CheckpointRoot, $Tool) {
        if (-not [IO.Path]::IsPathFullyQualified($location) -or
            $location -notmatch '\A[a-zA-Z0-9_./:\\ -]+\z') {
            throw 'REFUSED: expected a safe absolute path for the installed receiver.'
        }
    }
    $Root = [IO.Path]::GetFullPath($Root)
    $CheckpointRoot = [IO.Path]::GetFullPath($CheckpointRoot)
    foreach ($folder in $Root, $CheckpointRoot) {
        if ([IO.Path]::Exists($folder) -or -not [IO.Directory]::Exists(
                [IO.Path]::GetDirectoryName($folder))) {
            throw 'REFUSED: use new dedicated directories under existing protected parents.'
        }
    }
    if ($Root -eq $CheckpointRoot) {
        throw 'REFUSED: the checkpoint requires independent storage.'
    }
    if (-not $PSCmdlet.ShouldProcess($Root, 'Provision approved directory and receiver files')) {
        return
    }

    $receiver = Resolve-XmipDirectoryAccount -Name $ReceiverAccount
    [string[]] $services = @(foreach ($account in $ServiceAccount) {
            Resolve-XmipDirectoryAccount -Name $account
        })
    if ($services.Count -eq 0 -or $receiver -in $services) {
        throw 'REFUSED: separate runtime service identities from the receiver.'
    }

    $installer = if ($IsWindows) {
        [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    }
    else {
        id -u
    }
    if ($installer -in $services) {
        throw 'REFUSED: the runtime cannot own directory policy.'
    }
    [string] $key = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $PublicKey).Path).Trim()
    $pattern = '\A(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp256) ([A-Za-z0-9+/]+=*)( [^\r\n]*)?\z'
    if ($key -cnotmatch $pattern) {
        throw 'REFUSED: expected one unadorned SSH public key.'
    }
    [string] $public = "$($Matches[1]) $($Matches[2])"
    $null = & ssh-keygen -l -f $PublicKey
    if ($LASTEXITCODE -ne 0) {
        throw 'REFUSED: invalid SSH public key.'
    }
    [string] $source = (Resolve-Path -LiteralPath $Approved).Path
    $digest = Invoke-XmipDirectoryTool -Tool $Tool -Argument @('check', $DirectoryId, $source)
    if ($digest -ne $SHA256) {
        throw 'REFUSED: approved digest differs from the membership file.'
    }

    $data = Join-Path $Root 'membership'
    foreach ($new in $Root, $CheckpointRoot, $data) {
        $null = New-Item -ItemType Directory -Path $new -ErrorAction Stop
        Protect-XmipDeployPath -Path $new
        if ($IsLinux) {
            setfacl -b -k -- $new
            if ($LASTEXITCODE) { throw 'REFUSED: cannot clear inherited directory grants.' }
        }
    }
    $path = Join-Path $data 'members.toml'
    $anchor = Join-Path $CheckpointRoot 'membership.state'
    $settings = Join-Path $Root 'receiver.toml'
    $keys = Join-Path $Root 'authorized_keys'
    [IO.File]::WriteAllBytes($path, [IO.File]::ReadAllBytes($source))
    Protect-XmipDeployPath -Path $path
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $digest) {
        throw 'REFUSED: membership changed during provisioning.'
    }
    Write-XmipToml -Path $settings -NoClobber -Value ([ordered] @{
            directory_id = $DirectoryId
            snapshot     = $path
            checkpoint   = $anchor
        })
    $null = Invoke-XmipDirectoryTool -Tool $Tool -Argument @('bootstrap', $settings)
    Protect-XmipDeployPath -Path $anchor
    $verified = Invoke-XmipDirectoryTool -Tool $Tool -Argument @('verify', $settings)
    if ($verified -ne $digest) {
        throw 'REFUSED: installation could not confirm the approved membership.'
    }
    $access = @{
        Root = $Root
        State = $CheckpointRoot
        Data = $data
        Snapshot = $path
        Checkpoint = $anchor
        Receiver = $receiver
        Services = $services
    }
    Set-XmipDirectoryAccess @access

    # Only the administrator can install this line in sshd's trusted key store.
    $forced = '\"' + $Tool + '\" receive \"' + $settings + '\"'
    [string] $line = 'restrict,command="' + $forced + '" ' + $public
    Write-XmipWholeFile -Path $keys -Text $line -NoClobber
    [pscustomobject] @{
        Settings        = $settings
        AuthorizedKeys  = $keys
        ReceiverAccount = $ReceiverAccount
        SHA256          = $verified
        Environment     = @{
            XMIP_DIRECTORY_ID         = $DirectoryId
            XMIP_DIRECTORY_SNAPSHOT   = $path
            XMIP_DIRECTORY_CHECKPOINT = $anchor
        }
    }
}


function Invoke-XmipDirectoryTool {
    <#
        .SYNOPSIS
            Require the native directory reader's verdict. Pass no input through a shell.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Tool,

        [Parameter(Mandatory)]
        [string[]] $Argument
    )

    if (-not [IO.Path]::IsPathFullyQualified($Tool) -or -not [IO.File]::Exists($Tool)) {
        throw 'REFUSED: supply the absolute path of the installed xmip-directory executable.'
    }
    $PSNativeCommandUseErrorActionPreference = $false
    $reply = & $Tool @Argument 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "REFUSED: directory tool failed. $reply"
    }
    if ($Argument[0] -ne 'bootstrap' -and [string] $reply -cnotmatch '^[0-9a-f]{64}$') {
        throw 'REFUSED: no directory digest was confirmed.'
    }
    return [string] $reply
}
