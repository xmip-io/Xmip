function Copy-XmipTestClusterCompanions {
    <#
        .SYNOPSIS
            Keeps a run's environment companions beside its full cluster copy.

        .DESCRIPTION
            Called inside Write-XmipTestCluster's ShouldProcess. Relative
            companions inside the run folder are copied with their declared
            names. A relative path leaving that folder is made absolute against
            its source instead, preserving the reference without writing outside
            the run. Absolute references already name their source.

        .PARAMETER Document
            The configuration being written.
        .PARAMETER Source
            Its source cluster file.
        .PARAMETER Destination
            The run's cluster file.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions',
        '', Justification = 'Its sole caller asks ShouldProcess for the complete cluster copy.')]
    param(
        [Parameter(Mandatory)] [System.Collections.IDictionary] $Document,
        [Parameter(Mandatory)] [string] $Source,
        [Parameter(Mandatory)] [string] $Destination
    )

    $environment = Get-TomlValue -Node $Document -Name 'environment' -Default @{}
    [string] $sourceFolder = Split-Path -Path ([IO.Path]::GetFullPath($Source)) -Parent
    [string] $destinationFolder = Split-Path -Path ([IO.Path]::GetFullPath($Destination)) -Parent
    [string] $within = $destinationFolder + [IO.Path]::DirectorySeparatorChar
    $comparison = $IsWindows ? [StringComparison]::OrdinalIgnoreCase : [StringComparison]::Ordinal
    foreach ($kind in @('firewall', 'proxy')) {
        [string] $named = Get-TomlValue -Node $environment -Name $kind -Default ''
        if ([string]::IsNullOrWhiteSpace($named) -or [IO.Path]::IsPathRooted($named)) {
            continue
        }
        [string] $from = [IO.Path]::GetFullPath($named, $sourceFolder)
        [string] $to = [IO.Path]::GetFullPath($named, $destinationFolder)
        if (-not $to.StartsWith($within, $comparison)) {
            $environment[$kind] = $from
            continue
        }
        if (-not $to.Equals($from, $comparison)) {
            $null = New-Item -ItemType Directory -Path (Split-Path $to -Parent) -Force
            Copy-Item -LiteralPath $from -Destination $to -Force
        }
    }
}
