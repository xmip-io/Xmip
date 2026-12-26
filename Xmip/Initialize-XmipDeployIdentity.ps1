function Initialize-XmipDeployIdentity {
    <#
        .SYNOPSIS
            Each certificate an environment's machines are given, issued in
            its private state from the cluster's authority where none is:
            each node's and each far end's, node.pem, node.key and
            anchors.pem in identity/<name>; and the operator's, operator.pem,
            operator.key and anchors.pem in operator only for an explicit Development or Test
            current-user grant, for this account's person, which every node
            is told is an Administrator of the cluster
            (Write-XmipDeployMembership) and which Start-XmipTest
            -VirtualMachine asks each node with. Nobody issues one by hand
            (ADR-0015, amendment 2026-11-25).

        .DESCRIPTION
            The authority is the environment's, kept in the private state's
            authority folder, made there where none is: the folder the trust
            reads beside a slice, so the operator's request is signed by the
            slice of the node the cluster file declares [provision.operator]
            for, signed by it (Write-XmipOperatorSlice), as the System Tests'
            tester's is. Each is the operator module's own: New-XmipCertificate
            -Node and -Operator, and -Request with -Configuration.

        .PARAMETER Read
            The environment, as Get-XmipDeployEnvironment read it.

        .PARAMETER Facts
            What the host gives, Get-XmipDeployHost's: Authority, Identity
            and Operator.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Read,

        [Parameter(Mandatory)]
        [hashtable] $Facts
    )

    Import-XmipOperatorModule
    [string[]] $named = @(@($Read.Nodes | ForEach-Object { $_.node }) +
        @($Read.FarEnds | ForEach-Object { $_.name }))
    foreach ($name in $named) {
        [string] $folder = Join-Path -Path $Facts.Identity -ChildPath $name
        if (Test-Path -LiteralPath (Join-Path -Path $folder -ChildPath 'node.pem') -PathType Leaf) {
            continue
        }
        $null = New-Item -Path $folder -ItemType Directory -Force
        [hashtable] $issued = @{ Node = $name; Cluster = $Read.Cluster
            Authority = $Facts.Authority; Path = $folder
        }
        $null = New-XmipCertificate @issued -Confirm:$false
    }
    [string] $operator = $Facts.Operator
    if (-not $operator) {
        return
    }
    if (Test-Path -LiteralPath (
            Join-Path -Path $operator -ChildPath 'operator.pem') -PathType Leaf) {
        return
    }
    $null = New-Item -Path $operator -ItemType Directory -Force
    if (-not (Test-Path -LiteralPath (
                Join-Path -Path $operator -ChildPath 'operator.key') -PathType Leaf)) {
        [hashtable] $person = @{ Operator = [Environment]::UserName; Path = $operator }
        $null = New-XmipCertificate @person -Confirm:$false
    }
    [hashtable] $slicing = @{ File = $Read.File; Cluster = $Read.Cluster
        Authority = $Facts.Authority
    }
    [string] $configuration = Write-XmipOperatorSlice @slicing
    [hashtable] $signed = @{ Request = Join-Path -Path $operator -ChildPath 'operator.csr'
        Configuration = $configuration; Path = Join-Path -Path $operator -ChildPath 'operator.pem'
    }
    $null = New-XmipCertificate @signed -Confirm:$false
    Copy-Item -LiteralPath (
        Join-Path -Path $Facts.Authority -ChildPath 'authority.pem') -Destination (
        Join-Path -Path $operator -ChildPath 'anchors.pem') -Force
}
