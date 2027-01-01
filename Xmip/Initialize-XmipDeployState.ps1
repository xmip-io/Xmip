function Get-XmipDeployStateFolder {
    <#
        .SYNOPSIS
            Where an environment's private state is kept on the machine
            deploying it: on Linux and macOS in the account's own Xmip folder,
            deploy/<cluster> (Get-XmipAccountFolder), since a file on a
            Windows drive mounted in WSL shows as 0777 there and OpenSSH
            refuses a private key others may read; on Windows in the run
            folder, state, whose access rules are made this account's alone.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [string] $Run
    )

    if ($IsWindows) {
        return Join-Path -Path $Run -ChildPath 'state'
    }
    return Join-Path -Path (Get-XmipAccountFolder) -ChildPath "deploy/$Name"
}

function Initialize-XmipDeployState {
    <#
        .SYNOPSIS
            An environment's private state on the machine deploying it, made
            where it is not, in the folder the run holds
            (Lock-XmipDeployState): the technology that makes the
            environment, so the other one is refused; the environment's own
            SSH key, which its AlmaLinux machines' account is given by their
            kickstart and is reached with, readable by this account alone
            and with no passphrase, so a deployment runs unattended; each
            such machine's SSH host key, made here before it is installed
            and given to it by its kickstart, and on Proxmox VE every
            machine's, which are all reached over SSH there and given it as
            they first start; and known_hosts holding
            exactly those keys, so every login checks the machine it reaches
            and none trusts on first use; and, where a machine is Windows,
            its Administrator secret, made once (New-XmipDeploySecret).

        .DESCRIPTION
            An environment is made by one technology, never a mix (ADR-0015,
            amendment 2026-10-09): the first run that applies writes it in
            the folder's technology, and a run of the other one, -WhatIf
            too, is refused before anything is written, until the
            environment is removed (deploy/dsc/README.md, Starting again
            from nothing). OpenSSH is the machines' own and the
            hypervisors', so this takes the platform's way: Xmip has no SSH
            of its own. The keys are kept for as long as the folder is, so a
            machine installed again is reached with the same key and answers
            with the host key known_hosts already holds; a person reaches a
            machine with the environment's key, ssh -i
            <folder>/ssh/id_ed25519.

        .PARAMETER Read
            The environment, as Get-XmipDeployEnvironment read it: its name,
            its machines and the secret's path.

        .PARAMETER Folder
            The state folder, Get-XmipDeployStateFolder's, which this run
            holds.

        .PARAMETER Technology
            msdsc or ansible, Deploy-XmipEnvironment's -Technology.

        .PARAMETER Record
            Writes the technology where the folder names none: a run that
            applies, never one that only tests.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Read,

        [Parameter(Mandatory)]
        [string] $Folder,

        [Parameter(Mandatory)]
        [ValidateSet('msdsc', 'ansible')]
        [string] $Technology,

        [Parameter()]
        [switch] $Record
    )

    [string] $name = $Read.Name
    [string] $made = Join-Path -Path $Folder -ChildPath 'technology'
    if (Test-Path -LiteralPath $made -PathType Leaf) {
        [string] $by = (Get-Content -LiteralPath $made -Raw).Trim()
        if ($by -ne $Technology) {
            throw [System.InvalidOperationException]::new("REFUSED: $name was made by $by, " +
                "not $Technology`: an environment is made by one technology, never a mix. " +
                'Remove it first (deploy/dsc/README.md, Starting again from nothing), its ' +
                "state folder too: $Folder")
        }
    }
    elseif ($Record) {
        [IO.File]::WriteAllText($made, "$Technology`n", [Text.UTF8Encoding]::new($false))
    }
    foreach ($each in 'ssh', 'host') {
        [string] $below = Join-Path -Path $Folder -ChildPath $each
        $null = New-Item -Path $below -ItemType Directory -Force -WhatIf:$false
        Protect-XmipDeployPath -Path $below
    }
    [string] $key = Join-Path -Path $Folder -ChildPath 'ssh/id_ed25519'
    New-XmipDeployKey -Path $key -Comment "xmip-$name"
    [hashtable] $hostKey = @{}
    [string[]] $known = @(
        foreach ($machine in $Read.Machines) {
            if ($machine['image'].family -ne 'Linux' -and
                $Read['Hypervisor'] -ne 'proxmox') {
                continue
            }
            [string] $machineName = $machine['name']
            [string] $path = Join-Path -Path $Folder -ChildPath "host/$machineName"
            New-XmipDeployKey -Path $path -Comment $machineName
            $hostKey[$machineName] = $path
            [string[]] $field = @((Get-Content -LiteralPath "$path.pub" -Raw).Trim() -split '\s+')
            "$machineName,$($machine['address']) $($field[0]) $($field[1])"
        }
    )
    [string] $knownHosts = Join-Path -Path $Folder -ChildPath 'known_hosts'
    [IO.File]::WriteAllText($knownHosts, (($known + '') -join "`n"),
        [Text.UTF8Encoding]::new($false))
    if ($Read.Common.secretPath) {
        New-XmipDeploySecret -Path $Read.Common.secretPath
    }
    return @{ Folder = $Folder; Key = $key; KnownHosts = $knownHosts; HostKey = $hostKey }
}

function New-XmipDeploySecret {
    <#
        .SYNOPSIS
            The Windows machines' Administrator secret at -Path, made once
            where none is: a password of 24 characters drawn by .NET's
            cryptographic generator, at least one of each kind Windows asks,
            kept by Export-Clixml, which on Windows encrypts it for this
            account by the Data Protection API, and read by
            deploy/dsc/machine/MachineSecret.ps1 alone. Nobody writes it, and
            whoever deploys reads it back with Import-Clixml.

        .DESCRIPTION
            Off Windows Export-Clixml keeps a password as plain text
            (deploy/dsc/machine/MachineSecret.ps1 cites Microsoft), and a
            Linux host makes no Windows machine yet, so it is refused there.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        return
    }
    if (-not $IsWindows) {
        throw [System.PlatformNotSupportedException]::new('REFUSED: the Windows machines'' ' +
            'Administrator secret is kept encrypted on Windows alone, and this host is not ' +
            'Windows.')
    }
    if (-not $PSCmdlet.ShouldProcess($Path, 'Make the Windows machines'' Administrator secret')) {
        return
    }
    [string[]] $kinds = @('ABCDEFGHJKLMNPQRSTUVWXYZ', 'abcdefghijkmnopqrstuvwxyz', '23456789',
        '!#%+-=?@^_')
    [string] $every = -join $kinds
    # One of each kind first, then any, and then shuffled.
    [char[]] $drawn = @(foreach ($index in 0..23) {
            [string] $from = ($index -lt $kinds.Count) ? $kinds[$index] : $every
            $from[[Security.Cryptography.RandomNumberGenerator]::GetInt32($from.Length)]
        })
    [type] $random = [Security.Cryptography.RandomNumberGenerator]
    [char[]] $shuffled = @($drawn | Sort-Object { $random::GetInt32([int]::MaxValue) })
    [securestring] $secret = [securestring]::new()
    foreach ($one in $shuffled) {
        $secret.AppendChar($one)
    }
    [pscredential]::new('Administrator', $secret) | Export-Clixml -LiteralPath $Path
    Protect-XmipDeployPath -Path $Path
}

function Lock-XmipDeployState {
    <#
        .SYNOPSIS
            The environment's private state folder, made where it is not,
            readable by this account alone, and held for this run alone
            through run.lock in it, until the stream answered is disposed: a
            second run of the environment is refused while one runs, before
            it writes anything there, so two never install its machines or
            start its nodes at once and a run's keys and known_hosts never
            change under it.

        .DESCRIPTION
            The estate's one exclusive lock (Lock-XmipFile), released when the
            process ends, however it ends. A run refused names the file.
    #>
    [CmdletBinding()]
    [OutputType([IO.FileStream])]
    param(
        [Parameter(Mandatory)]
        [string] $Folder
    )

    $null = New-Item -Path $Folder -ItemType Directory -Force -WhatIf:$false
    Protect-XmipDeployPath -Path $Folder
    [string] $path = Join-Path -Path $Folder -ChildPath 'run.lock'
    [IO.FileStream] $held = Lock-XmipFile -Path $path

    if ($null -eq $held) {
        throw [System.InvalidOperationException]::new(
            "REFUSED: another run of this environment holds $path; one runs at a time.")
    }

    return $held
}

function New-XmipDeployKey {
    <#
        .SYNOPSIS
            An ed25519 key pair at -Path and -Path.pub, made by OpenSSH's
            ssh-keygen where it is not there, with no passphrase, the
            private half this account's alone.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [string] $Comment
    )

    if (-not $PSCmdlet.ShouldProcess($Path, 'Make where it is not, this account''s alone')) {
        return
    }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        # The exit code is read here, so the refusal says what ssh-keygen
        # said (powershell-style.md 5a). This scope alone.
        $PSNativeCommandUseErrorActionPreference = $false
        [string[]] $made = @(& ssh-keygen -q -t ed25519 -N '' -C $Comment -f $Path 2>&1)
        if ($LASTEXITCODE -ne 0) {
            throw [System.InvalidOperationException]::new(
                "REFUSED: ssh-keygen could not make the key $Path`: $made")
        }
    }
    Protect-XmipDeployPath -Path $Path
}

function Protect-XmipDeployPath {
    <#
        .SYNOPSIS
            A file or folder of the private state made this account's alone:
            mode 0600, or 0700 for a folder, on Linux and macOS; on Windows
            its inherited access rules removed and full control left to this
            account, which needs no elevation on what it owns.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    [bool] $isFolder = Test-Path -LiteralPath $Path -PathType Container
    if (-not $IsWindows) {
        [IO.UnixFileMode] $mode = [IO.UnixFileMode]::UserRead -bor [IO.UnixFileMode]::UserWrite
        if ($isFolder) {
            $mode = $mode -bor [IO.UnixFileMode]::UserExecute
        }
        [IO.File]::SetUnixFileMode($Path, $mode)
        return
    }
    # The access rules alone: the audit rules need a privilege an account
    # setting its own files does not hold.
    [IO.FileSystemInfo] $item = $isFolder ? [IO.DirectoryInfo]::new($Path) :
    [IO.FileInfo]::new($Path)
    $acl = [IO.FileSystemAclExtensions]::GetAccessControl($item,
        [Security.AccessControl.AccessControlSections]::Access)
    $acl.SetAccessRuleProtection($true, $false)
    foreach ($rule in @($acl.GetAccessRules($true, $true, [Security.Principal.NTAccount]))) {
        $null = $acl.RemoveAccessRule($rule)
    }
    [string] $me = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    [Security.AccessControl.InheritanceFlags] $inherit = $isFolder ?
    'ContainerInherit, ObjectInherit' : 'None'
    $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
            $me, 'FullControl', $inherit, 'None', 'Allow'))
    [IO.FileSystemAclExtensions]::SetAccessControl($item, $acl)
}

function Assert-XmipDeployPath {
    <#
        .SYNOPSIS
            Refuse a file or folder that anyone but the administrators can
            change: what it holds is installed as them. On Windows its owner
            and every account its access rules let write are the
            administrators, LocalSystem or the account asking; on Linux and
            macOS root or the account asking owns it, and neither its group
            nor anyone else may write, an access list's entries included,
            whose mask the group's mode shows. A link is refused.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    [IO.FileSystemInfo] $item = Get-Item -LiteralPath $Path -Force
    [string[]] $others = @()
    if ($item.LinkType) {
        $others = @('whoever changes the link it is')
    }
    elseif ($IsWindows) {
        $others = @(Get-XmipPathWriter -Item $item)
    }
    else {
        [IO.UnixFileMode] $shared = [IO.UnixFileMode]::GroupWrite -bor
        [IO.UnixFileMode]::OtherWrite
        if ($item.UnixStat.UserId -notin 0, [int] (& id -u)) {
            $others += "its owner $($item.User)"
        }
        if ($item.UnixFileMode -band $shared) {
            $others += "its group $($item.Group) or everyone ($($item.UnixMode))"
        }
    }
    if ($others.Count -gt 0) {
        throw [System.UnauthorizedAccessException]::new(
            "REFUSED: $Path can be changed by $($others -join ', '), where only the " +
            'administrators may: what it holds is installed as them.')
    }
}

function Get-XmipPathWriter {
    <#
        .SYNOPSIS
            Each account other than the administrators, LocalSystem and the
            one asking that can change a Windows file or folder: its owner,
            and whom its access rules give any right to write, delete or take
            it. A rule only for what is made below is not the folder's own.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [IO.FileSystemInfo] $Item
    )

    [type] $sid = [Security.Principal.SecurityIdentifier]
    [string[]] $trusted = @('S-1-5-18', 'S-1-5-32-544',
        [Security.Principal.WindowsIdentity]::GetCurrent().User.Value)
    $acl = [IO.FileSystemAclExtensions]::GetAccessControl($Item,
        [Security.AccessControl.AccessControlSections] 'Access, Owner')
    [int] $write = [Security.AccessControl.FileSystemRights] ('WriteData, AppendData, ' +
        'WriteExtendedAttributes, WriteAttributes, Delete, DeleteSubdirectoriesAndFiles, ' +
        'ChangePermissions, TakeOwnership')
    # GENERIC_ALL and GENERIC_WRITE, which a rule may hold unmapped.
    $write = $write -bor 0x10000000 -bor 0x40000000
    [string[]] $found = @(
        $acl.GetOwner($sid).Value
        foreach ($rule in $acl.GetAccessRules($true, $true, $sid)) {
            if ($rule.AccessControlType -eq 'Allow' -and
                -not ($rule.PropagationFlags -band
                    [Security.AccessControl.PropagationFlags]::InheritOnly) -and
                ([int] $rule.FileSystemRights -band $write)) {
                $rule.IdentityReference.Value
            }
        }
    )
    $found | Where-Object { $_ -notin $trusted } | Select-Object -Unique
}
