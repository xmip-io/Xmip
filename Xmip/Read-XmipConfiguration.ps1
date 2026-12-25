<#
.SYNOPSIS
    The configuration Xmip runs — a cluster's cluster.xmip, a node's own
    document — read and written by the runtime's one reader.

.DESCRIPTION
    What the runtime reads is what the tooling reads: xmip-core-configure,
    through the operator module, Xmip.Surface over the C ABI (xmip_operate.h
    section 27; ADR-0031, amendment 2026-11-17). Until that day the module
    read a cluster's file with PSToml, a second parser. The estate's own
    manifests and records stay on Read-XmipToml: the tool that builds the
    runtime reads those, and cannot need it (open problem 25, row u).

    Style: doc/governance/powershell-style.md
#>


function Read-XmipConfiguration {
    <#
        .SYNOPSIS
            A configuration Xmip runs, read by the runtime's one reader: its
            tables as dictionaries, an array as an array, a date or time as
            its TOML text. Read with Get-TomlKey and Get-TomlValue, as every
            document the module reads is.

        .DESCRIPTION
            Throws REFUSED, in the reader's words, where the file is not TOML.

        .PARAMETER Path
            The file.
    #>
    [CmdletBinding()]
    [OutputType([System.Collections.IDictionary])]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    [string] $text = Get-Content -LiteralPath $Path -Raw -Encoding utf8 -ErrorAction Stop
    Import-XmipOperatorModule
    [string] $answer = ''
    [string] $refusal = ''

    if (-not [Xmip.Surface.RuntimeLibrary]::Rules.Documents.TryRead(
            $text, [ref] $answer, [ref] $refusal)) {
        throw [System.IO.InvalidDataException]::new("REFUSED. ${Path}: $refusal")
    }

    return (ConvertFrom-Json -InputObject $answer -AsHashtable)
}


function Get-XmipClusterName {
    <#
        .SYNOPSIS
            The cluster's name a cluster's file declares, as the runtime's one
            rule reads it: its [service] cluster_name, or, where it declares
            none, its [service] short_name (configure::cluster::cluster_name,
            asked through xmip_cluster_views_v1).

        .DESCRIPTION
            The file names the cluster (the owner, 2026-11-28: CT should not
            exist; ADR-0028, amendment 2026-11-28), so nothing a person types
            names it. Throws REFUSED, in words, where the file is not TOML or
            declares no name.

        .PARAMETER Path
            The cluster's file.

        .PARAMETER ShortName
            Optionally return the declared short name from the same read.

        .PARAMETER RequireCluster
            Exclude named node documents when discovering environments.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter()]
        [switch] $RequireCluster,

        [Parameter()]
        [ref] $ShortName
    )

    [string] $text = Get-Content -LiteralPath $Path -Raw -Encoding utf8 -ErrorAction Stop
    Import-XmipOperatorModule
    $views = $null
    [string] $refusal = ''

    if (-not [Xmip.Surface.ConfigurationViews]::TryRead($text, [ref] $views, [ref] $refusal)) {
        throw [System.IO.InvalidDataException]::new("REFUSED. ${Path}: $refusal")
    }

    if ($RequireCluster -and -not $views.IsCluster) {
        throw [System.IO.InvalidDataException]::new("REFUSED. $Path is not a cluster file.")
    }

    if ([string]::IsNullOrWhiteSpace($views.Cluster)) {
        throw [System.IO.InvalidDataException]::new(
            "REFUSED. $Path names no cluster: its [service] declares neither " +
            'cluster_name nor short_name, and a cluster is named by its file.')
    }

    if ($null -ne $ShortName) {
        $ShortName.Value = $views.ShortName
    }
    return [string] $views.Cluster
}


function Write-XmipConfiguration {
    <#
        .SYNOPSIS
            Writes a configuration Xmip runs as the runtime's writer writes
            it, whole (Write-XmipWholeFile).

        .PARAMETER Path
            The file.

        .PARAMETER Value
            The document: a table a dictionary, a value a string, a number or
            a boolean, an array an array. Nothing in it is null.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Value
    )

    Import-XmipOperatorModule
    [string] $json = ConvertTo-Json -InputObject $Value -Depth 32 -Compress
    [string] $text = ''
    [string] $refusal = ''

    if (-not [Xmip.Surface.RuntimeLibrary]::Rules.Documents.TryWrite(
            $json, [ref] $text, [ref] $refusal)) {
        throw [System.ArgumentException]::new("REFUSED. ${Path}: $refusal")
    }

    if ($PSCmdlet.ShouldProcess($Path, 'Write the configuration')) {
        Write-XmipWholeFile -Path $Path -Text $text
    }
}
