function Receive-XmipSoftware {
    <#
        .SYNOPSIS
            Stage a local software drop for review in a disconnected cluster.

        .DESCRIPTION
            Read a dedicated folder of packages and write an inventory for screening.
            No network source is used for a drop. Only the separate online parameter
            set can contact an explicitly authorized source. Nothing is installed.

        .PARAMETER Path
            The saved cluster file.

        .PARAMETER Drop
            Local directory of ISOs, patches, NuGet packages and other software.

        .PARAMETER Destination
            New review directory under an existing, access-controlled folder.

        .PARAMETER Mode
            Installed by default. Isolated tests and development use the installer rules.

        .PARAMETER Online
            Explicitly request the optional acquisition path on this computer.

        .PARAMETER Node
            Logical node authorized to fetch the specified software on this host.

        .PARAMETER Policy
            Administrator-selected TOML binding the design, node, computer, exact sources,
            versions, size limits and expected digests.

        .EXAMPLE
            Receive-XmipSoftware -Path ./site.xmip -Drop ./inbox -Destination ./review
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Local')]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory, ParameterSetName = 'Local')]
        [ValidateNotNullOrWhiteSpace()]
        [string] $Drop,

        [Parameter(Mandatory)]
        [string] $Destination,

        [Parameter()]
        [ValidateSet('Installed', 'Development', 'Test')]
        [string] $Mode = 'Installed',

        [Parameter(Mandatory, ParameterSetName = 'Online')]
        [switch] $Online,

        [Parameter(Mandatory, ParameterSetName = 'Online')]
        [string] $Node,

        [Parameter(Mandatory, ParameterSetName = 'Online')]
        [string] $Policy
    )

    $ErrorActionPreference = 'Stop'
    $action = 'Receive-XmipSoftware'
    $log = @{ source = $Drop ? 'drop' : 'online'; node = $Node; mode = $Mode }
    try {
        Import-XmipOperatorModule -NoBuild
        $design = (Get-Item -LiteralPath $Path).FullName
        $hash = (Get-FileHash -LiteralPath $design -Algorithm SHA256).Hash
        $cluster = Get-XmipClusterName -Path $design -RequireCluster
        $log.cluster = $cluster
        $log.design = $hash
        Assert-XmipDeploymentAccess -Cluster $cluster -Mode $Mode
        if ($Policy) {
            $log.policy = (Get-FileHash -LiteralPath $Policy -Algorithm SHA256).Hash
        }
        $recheck = {
            Assert-XmipDeploymentAccess -Cluster $cluster -Mode $Mode
            if ($hash -ne (Get-FileHash -LiteralPath $design -Algorithm SHA256).Hash -or
                ($Policy -and $log.policy -ne (Get-FileHash -LiteralPath $Policy).Hash)) {
                throw [UnauthorizedAccessException]::new('The authorization inputs changed.')
            }
        }
        $request = @{
            Drop   = $Drop
            Online = $Online
            Node   = $Node
            Design = $design
            Hash   = $hash
            Policy = $Policy
        }
        $files = @(Get-XmipSoftwareInput -Request $request)
        $names = @($files | ForEach-Object { $_.Name } | Sort-Object -Unique)
        if (-not $files.Count -or $names.Count -ne $files.Count) {
            throw [IO.InvalidDataException]::new('Supply at least one package with distinct names.')
        }
        $purpose = $Drop ? 'Stage local software for review' : "Fetch authorized software on $Node"
        if (-not $PSCmdlet.ShouldProcess($Destination, $purpose)) { return }
        Write-XmipAudit -Action $action -Phase Begin -Property $log
        $prepare = {
            param($Temporary)
            $artifacts = @(foreach ($entry in $files) {
                    & $recheck
                    $target = Join-Path $Temporary $entry.Name
                    if ($Drop) {
                        [IO.File]::Copy($entry.Source, $target, $false)
                    }
                    else {
                        Save-XmipSoftwareFile -InputFile $entry -Path $target -Confirm:$false
                    }
                    $digest = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
                    if ($entry.Expected -ne $digest) {
                        throw [IO.InvalidDataException]::new("Digest mismatch for $($entry.Name).")
                    }
                    $evidence = @{
                        file    = $entry.Name
                        origin  = $entry.Origin
                        version = $entry.Version
                        sha256  = $digest
                        bytes   = (Get-Item -LiteralPath $target).Length
                    }
                    Write-XmipAudit -Action $action -Phase Execute -Property ($log + $evidence)
                    $evidence
                })
            $inventory = [ordered]@{
                format        = 1
                models        = @('Software')
                design_sha256 = $hash
                prepared_utc  = [datetime]::UtcNow.ToString('o')
                source        = $log.source
                artifacts     = $artifacts
            }
            Write-XmipToml -Path (Join-Path $Temporary 'media.toml') -Value $inventory -NoClobber
        }
        $result = Invoke-XmipMediaStage -Destination $Destination -Design $design -Prepare (
            $prepare) -Recheck $recheck -Confirm:$false
        $log.manifest = $result.ManifestSha256
        Write-XmipAudit -Action $action -Phase Finished -Property $log
        return $result
    }
    catch {
        Write-XmipAudit -Action $action -Phase Failure -Property $log -Built
        throw
    }
}
