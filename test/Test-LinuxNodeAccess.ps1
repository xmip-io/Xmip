#requires -PSEdition Core
#requires -Version 7.7.0
<#
.SYNOPSIS
    Check the Linux Slice resource on a private temporary file.
.DESCRIPTION
    A root runner transfers ownership to nobody. An unprivileged runner
    keeps its own UID in a user namespace where its group maps to root.
    Check the kernel's result independently of the resource's own reader.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$template = Join-Path $PSScriptRoot '../deploy/dsc/msdsc/environment'
. (Join-Path $template 'Program.ps1')
. (Join-Path $template 'NodeAccess.ps1')

$account = (id -u) -eq '0' ? 'nobody' : (id -un)
$folder = [IO.Directory]::CreateTempSubdirectory('xmip-node-access-')
$path = Join-Path $folder.FullName 'node.xmip'
try {
    Set-Content -LiteralPath $path -Value 'slice'
    [IO.File]::SetUnixFileMode($path, [IO.UnixFileMode] 'UserRead, UserWrite, GroupWrite')
    $wanted = @(Get-NodeSliceWanted -Account $account) -join ','
    if ((@(Get-NodeSliceAccess -Path $path) -join ',') -eq $wanted) {
        throw 'The resource accepted a group-writable file.'
    }
    Set-NodeSliceAccess -Path $path -Account $account -Confirm:$false
    $actual = stat -c '%U:%G:%a' -- $path
    if ($LASTEXITCODE -ne 0 -or $actual -cne "${account}:root:640") {
        throw "Unexpected owner, group or mode: $actual"
    }
    if ((@(Get-NodeSliceAccess -Path $path) -join ',') -cne $wanted) {
        throw 'The resource did not recognize the applied permissions.'
    }
    Write-Output "Verified $actual"
}
finally {
    [IO.File]::Delete($path)
    $folder.Delete()
}
