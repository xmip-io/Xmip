function Export-XmipDirectorySnapshot {
    <#
        .SYNOPSIS
            Export a candidate for administrator review without granting access.

        .DESCRIPTION
            Bind the selected cluster files to administrator-pinned group identifiers.
            Only mapped groups participate. Query one authority per complete snapshot.
            Use a private output folder. Distribution remains a separate approval step.

        .PARAMETER Path
            Every cluster file in this directory export.
        .PARAMETER DirectoryId
            Trusted ID of the directory on the receiving hosts.
        .PARAMETER GroupId
            Proposed group names from Get-XmipDirectoryMap mapped to AD SIDs or NSS GIDs.
        .PARAMETER Server
            The Active Directory server to query.
        .PARAMETER Account
            Complete approved candidate roster for NSS, including directory-backed logins.
        .PARAMETER Certificate
            Optional exact account names mapped to verified leaf SHA-256 fingerprints.
        .PARAMETER Expires
            End of validity as a local date with offset or a DateTimeOffset.
        .PARAMETER OutputPath
            New candidate TOML file. An existing file is never overwritten.
        .PARAMETER Tool
            Absolute path to the trusted xmip-directory executable.

        .EXAMPLE
            Export-XmipDirectorySnapshot @site -Server $controller -OutputPath $candidate
        .EXAMPLE
            Export-XmipDirectorySnapshot @site -Account $roster -OutputPath $candidate
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'ActiveDirectory')]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string[]] $Path,

        [Parameter(Mandatory)]
        [string] $DirectoryId,

        [Parameter(Mandatory)]
        [hashtable] $GroupId,

        [Parameter(Mandatory, ParameterSetName = 'ActiveDirectory')]
        [string] $Server,

        [Parameter(Mandatory, ParameterSetName = 'Nss')]
        [string[]] $Account,

        [Parameter()]
        [hashtable] $Certificate = @{},

        [Parameter(Mandatory)]
        [DateTimeOffset] $Expires,

        [Parameter(Mandatory)]
        [string] $OutputPath,

        [Parameter(Mandatory)]
        [string] $Tool
    )

    $ErrorActionPreference = 'Stop'
    [string] $destination = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($OutputPath)
    if (-not $PSCmdlet.ShouldProcess($destination, 'Export a new membership candidate')) {
        return
    }

    [long] $issued = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    if ($Expires.ToUnixTimeSeconds() -le $issued -or $GroupId.Count -eq 0) {
        throw 'REFUSED: supply a future expiry and at least one pinned group.'
    }
    $bindings = [Collections.Generic.List[object]]::new()
    $seen = @{}
    foreach ($configuration in $Path) {
        foreach ($row in Get-XmipDirectoryMap -Path $configuration) {
            [string] $key = $row.ProposedGroup
            if ($seen.ContainsKey($key)) {
                if ($row.Scope -eq 'Cluster') {
                    throw "REFUSED: ambiguous cluster group $key."
                }
                continue
            }
            $seen[$key] = $true
            if (-not $GroupId.ContainsKey($key)) {
                continue
            }
            [string] $id = $GroupId[$key]
            $binding = [ordered] @{ group_id = $id; role = $row.Role; scope = $row.Scope }
            if ($row.Scope -eq 'Cluster') {
                $binding.cluster = $row.Cluster
            }
            $bindings.Add($binding)
        }
    }
    [string[]] $ids = @($bindings | ForEach-Object { $_.group_id })
    if ($ids.Count -ne $GroupId.Count -or @($ids | Select-Object -Unique).Count -ne $ids.Count) {
        throw 'REFUSED: unknown group name or duplicate group identifier.'
    }

    $people = [Collections.Generic.SortedDictionary[string, object]]::new(
        [StringComparer]::Ordinal)
    if ($PSCmdlet.ParameterSetName -eq 'ActiveDirectory') {
        $query = @{ People = $people; Server = $Server; Group = $ids }
        Add-XmipActiveDirectoryMember @query -Expires $Expires
    }
    else {
        Add-XmipNssMember -People $people -Account $Account -Group $ids
    }
    $members = [Collections.Generic.List[object]]::new()
    foreach ($person in $people.Keys) {
        [string[]] $groups = $people[$person]
        $members.Add([ordered] @{ account = $person; groups = $groups })
        foreach ($name in $Certificate.Keys) {
            if ($name -ceq $person) {
                foreach ($hash in $Certificate[$name]) {
                    $members.Add([ordered] @{ certificate_sha256 = $hash; groups = $groups })
                }
            }
        }
    }
    foreach ($name in $Certificate.Keys) {
        if (-not $people.ContainsKey($name)) {
            throw 'REFUSED: certificate assignment without a matching directory account.'
        }
    }
    $snapshot = [ordered] @{
        directory_id = $DirectoryId
        issued       = $issued
        expires      = $Expires.ToUnixTimeSeconds()
        bindings     = $bindings.ToArray()
        members      = $members.ToArray()
    }
    [string] $stage = "$destination.$([guid]::NewGuid().ToString('N')).new"
    try {
        Write-XmipToml -Path $stage -Value $snapshot -NoClobber
        Protect-XmipDeployPath -Path $stage
        $digest = Invoke-XmipDirectoryTool -Tool $Tool -Argument @('check', $DirectoryId, $stage)
        [IO.File]::Move($stage, $destination, $false)
    }
    finally {
        [IO.File]::Delete($stage)
    }
    [pscustomobject] @{
        Path     = $destination
        SHA256   = $digest
        Groups   = $ids.Count
        Accounts = $people.Count
        Expires  = $Expires.ToLocalTime()
    }
}


function Add-XmipActiveDirectoryMember {
    <#
        .SYNOPSIS
            Expand security groups by SID and resolve enabled users through the OS.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        $People,

        [Parameter(Mandatory)]
        [string] $Server,

        [Parameter(Mandatory)]
        [string[]] $Group,

        [Parameter(Mandatory)]
        [DateTimeOffset] $Expires
    )

    foreach ($id in $Group) {
        if ($id -cnotmatch '^S-1-[0-9]+(-[0-9]+)+$') {
            throw 'REFUSED: Active Directory groups require pinned SIDs.'
        }
        $entry = Get-ADGroup -Identity $id -Server $Server -ErrorAction Stop
        if ($entry.SID.Value -cne $id -or $entry.GroupCategory -ne 'Security') {
            throw "REFUSED: wrong group or group category for $id."
        }
        $members = Get-ADGroupMember -Identity $id -Recursive -Server $Server -ErrorAction Stop
        foreach ($member in $members) {
            if ($member.objectClass -ne 'user') {
                throw "REFUSED: unexpected principal in human group $id."
            }
            $query = @{ Identity = $member.SID.Value; Server = $Server; ErrorAction = 'Stop' }
            $user = Get-ADUser @query -Properties AccountExpirationDate
            if (-not $user -or $user.SID.Value -cne $member.SID.Value) {
                throw 'REFUSED: unresolved directory identity.'
            }
            if (-not $user.Enabled -or ($user.AccountExpirationDate -and
                    $user.AccountExpirationDate -le (Get-Date))) {
                continue
            }
            if ($user.AccountExpirationDate -and
                [DateTimeOffset] $user.AccountExpirationDate -lt $Expires) {
                throw 'REFUSED: shorten the snapshot lifetime to respect account expiration.'
            }
            $name = $user.SID.Translate([Security.Principal.NTAccount]).Value
            if (-not $People.ContainsKey($name)) {
                $People[$name] = [Collections.Generic.List[string]]::new()
            }
            if (-not $People[$name].Contains($id)) {
                $People[$name].Add($id)
            }
        }
    }
}


function Add-XmipNssMember {
    <#
        .SYNOPSIS
            Resolve each roster login through NSS, including its primary group.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        $People,

        [Parameter(Mandatory)]
        [string[]] $Group,

        [Parameter(Mandatory)]
        [string[]] $Account
    )

    $PSNativeCommandUseErrorActionPreference = $false
    foreach ($id in $Group) {
        if ($id -notmatch '^(0|[1-9][0-9]*)$') {
            throw 'REFUSED: NSS groups require numeric GIDs.'
        }
        [string[]] $record = @(getent group $id)
        if ($LASTEXITCODE -ne 0 -or $record.Count -ne 1 -or $record[0].Split(':')[2] -cne $id) {
            throw "REFUSED: cannot resolve pinned NSS group $id."
        }
    }
    foreach ($login in $Account) {
        if ([string]::IsNullOrWhiteSpace($login) -or $login -eq '*' -or $login.StartsWith('-')) {
            throw 'REFUSED: name each NSS account explicitly.'
        }
        [string] $uid = id -u -- $login
        if ($LASTEXITCODE -ne 0 -or $uid -notmatch '^[0-9]+$') {
            throw 'REFUSED: unresolved NSS account.'
        }
        [string[]] $user = @(getent passwd $uid)
        if ($LASTEXITCODE -ne 0 -or $user.Count -ne 1 -or
            $user[0].Split(':')[0] -cne $login -or $user[0].Split(':')[2] -cne $uid) {
            throw 'REFUSED: use the canonical NSS account returned for its UID.'
        }
        [string] $groups = id -G -- $login
        if ($LASTEXITCODE -ne 0 -or $groups -notmatch '^[0-9]+( [0-9]+)*$') {
            throw 'REFUSED: incomplete NSS group lookup.'
        }
        [string[]] $granted = @($Group | Where-Object { $_ -in $groups.Split(' ') })
        if ($granted.Count -gt 0) {
            $People.Add($login, $granted)
        }
    }
}
