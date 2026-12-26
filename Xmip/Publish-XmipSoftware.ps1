function Publish-XmipSoftware {
    <#
        .SYNOPSIS
            Copy one reviewed software set to a new internal distribution folder.

        .DESCRIPTION
            Verify the independent approval digest and cluster revision before copying.
            Verify again at the destination before exposing the new folder. Use a
            site-managed share or a local directory on a receiving node. No installation,
            package restore, image load or service restart is performed.

        .PARAMETER Path
            Saved cluster file for the receiving site.

        .PARAMETER Source
            Review folder produced by Receive-XmipSoftware.

        .PARAMETER ApprovedSha256
            Manifest digest explicitly approved for distribution by the organization.

        .PARAMETER Destination
            A new folder under an existing, access-controlled distribution location.

        .PARAMETER Mode
            Installed by default. Development and Test follow the installer rules.

        .EXAMPLE
            $approval = @{ Source = './review'; ApprovedSha256 = $approved }
            Publish-XmipSoftware -Path ./site.xmip @approval -Destination ./internal/release
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [string] $Source,

        [Parameter(Mandatory)]
        [ValidatePattern('^[a-fA-F0-9]{64}$')]
        [string] $ApprovedSha256,

        [Parameter(Mandatory)]
        [string] $Destination,

        [Parameter()]
        [ValidateSet('Installed', 'Development', 'Test')]
        [string] $Mode = 'Installed'
    )

    $ErrorActionPreference = 'Stop'
    $action = 'Publish-XmipSoftware'
    $log = @{ manifest = $ApprovedSha256; mode = $Mode; destination = $Destination }
    try {
        Import-XmipOperatorModule -NoBuild
        $design = (Get-Item -LiteralPath $Path).FullName
        $revision = (Get-FileHash -LiteralPath $design -Algorithm SHA256).Hash
        $cluster = Get-XmipClusterName -Path $design -RequireCluster
        $log.cluster = $cluster
        $recheck = {
            Assert-XmipDeploymentAccess -Cluster $cluster -Mode $Mode
            if ($revision -ne (Get-FileHash -LiteralPath $design -Algorithm SHA256).Hash) {
                throw [UnauthorizedAccessException]::new('The target cluster revision changed.')
            }
        }
        & $recheck
        $checked = Test-XmipDeploymentMedia -Path $Source -ManifestSha256 $ApprovedSha256 -Design (
            $design)
        if ($checked.Models.Count -ne 1 -or $checked.Models[0] -ne 'Software') {
            throw [IO.InvalidDataException]::new('Select an intake of reviewed software.')
        }
        $index = Join-Path $checked.Path 'media.toml'
        $inventory = Read-XmipToml -Path $index
        $entries = @(Get-TomlValue -Node $inventory -Name 'artifacts')
        if (-not $PSCmdlet.ShouldProcess($Destination, 'Distribute reviewed software')) { return }
        Write-XmipAudit -Action $action -Phase Begin -Property $log
        $prepare = {
            param($Temporary)
            foreach ($entry in $entries) {
                & $recheck
                $name = [string] (Get-TomlValue -Node $entry -Name 'file')
                Assert-XmipSoftwareFile -Name $name
                $from = Join-Path $checked.Path $name
                [IO.File]::Copy($from, (Join-Path $Temporary $name), $false)
            }
            [IO.File]::Copy($index, (Join-Path $Temporary 'media.toml'), $false)
        }
        $result = Invoke-XmipMediaStage -Destination $Destination -Design $design -Prepare (
            $prepare) -Trusted $ApprovedSha256 -Recheck $recheck -Confirm:$false
        $result.Approval = 'Administrator supplied the distribution digest'
        Write-XmipAudit -Action $action -Phase Finished -Property $log
        return $result
    }
    catch {
        Write-XmipAudit -Action $action -Phase Failure -Property $log -Built
        throw
    }
}
