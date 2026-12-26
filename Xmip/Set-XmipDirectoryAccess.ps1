function Resolve-XmipDirectoryAccount {
    <#
        .SYNOPSIS
            Resolve an existing account to its access-control identifier.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Name
    )

    if ($Name -eq '*' -or [string]::IsNullOrWhiteSpace($Name)) {
        throw 'REFUSED: an installed service needs a named account.'
    }
    if ($IsWindows) {
        $account = [Security.Principal.NTAccount]::new($Name)
        return $account.Translate([Security.Principal.SecurityIdentifier]).Value
    }
    if (-not $IsLinux) {
        throw 'REFUSED: installation requires a supported Windows or Linux host.'
    }
    $PSNativeCommandUseErrorActionPreference = $false
    [string] $uid = id -u -- $Name
    if ($LASTEXITCODE -ne 0 -or $uid -notmatch '^[1-9][0-9]*$') {
        throw 'REFUSED: expected a resolvable non-root service account.'
    }
    return $uid
}


function Set-XmipDirectoryAccess {
    <#
        .SYNOPSIS
            Runtime reads membership and advances the checkpoint. Only the receiver
            replaces membership. Its replacement inherits the same reader access.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Its sole caller, Initialize-XmipDirectoryHost, asks for the whole host')]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string] $State,

        [Parameter(Mandatory)]
        [string] $Data,

        [Parameter(Mandatory)]
        [string] $Snapshot,

        [Parameter(Mandatory)]
        [string] $Checkpoint,

        [Parameter(Mandatory)]
        [string] $Receiver,

        [Parameter(Mandatory)]
        [string[]] $Services
    )

    if ($IsWindows) {
        foreach ($principal in @($Services) + $Receiver) {
            $sid = [Security.Principal.SecurityIdentifier]::new($principal)
            foreach ($folder in $Root, $State, $Data) {
                $item = [IO.DirectoryInfo]::new($folder)
                $acl = [IO.FileSystemAclExtensions]::GetAccessControl($item,
                    [Security.AccessControl.AccessControlSections]::Access)
                $rights = if ($folder -eq $Data -and $principal -eq $Receiver) {
                    'Modify'
                }
                else {
                    'ReadAndExecute'
                }
                $inherit = $folder -eq $Data ? 'ObjectInherit' : 'None'
                $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
                        $sid, $rights, $inherit, 'None', 'Allow'))
                [IO.FileSystemAclExtensions]::SetAccessControl($item, $acl)
            }
            $files = @{$Checkpoint = 'Read,Write'; $Snapshot = 'Read' }
            if ($principal -eq $Receiver) {
                $files[$Snapshot] = 'Modify'
                $files[(Join-Path $Root 'receiver.toml')] = 'Read'
            }
            foreach ($entry in $files.GetEnumerator()) {
                $item = [IO.FileInfo]::new($entry.Key)
                $acl = [IO.FileSystemAclExtensions]::GetAccessControl($item,
                    [Security.AccessControl.AccessControlSections]::Access)
                $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
                        $sid, $entry.Value, 'Allow'))
                [IO.FileSystemAclExtensions]::SetAccessControl($item, $acl)
            }
        }
        return
    }

    $PSNativeCommandUseErrorActionPreference = $true
    [string] $owner = id -u
    foreach ($principal in @($Services) + $Receiver) {
        if ($principal -eq $owner) {
            continue
        }
        setfacl -m "u:$($principal):--x" -- $Root $State
        setfacl -m "u:$($principal):rw-" -- $Checkpoint
        if ($principal -eq $Receiver) {
            setfacl -m "u:$($principal):r--" -- (Join-Path $Root 'receiver.toml')
            setfacl -m "u:$($principal):rwx" -- $Data
            # The distribution writer checks the owner and group of every new file.
            [string] $gid = id -g -- (getent passwd $Receiver).Split(':')[0]
            chown -- "$($Receiver):$gid" $Snapshot
        }
        else {
            setfacl -m "u:$($principal):--x,d:u:$($principal):r--" -- $Data
            setfacl -m "u:$($principal):r--" -- $Snapshot
        }
    }
}
