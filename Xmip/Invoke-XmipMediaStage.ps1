function Invoke-XmipMediaStage {
    <#
        .SYNOPSIS
            Populate a new sibling directory and expose it only after independent verification.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [string] $Destination,

        [Parameter(Mandatory)]
        [string] $Design,

        [Parameter(Mandatory)]
        [scriptblock] $Prepare,

        [Parameter()]
        [scriptblock] $Recheck,

        [Parameter()]
        [string] $Trusted
    )

    $final = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
    if (Test-Path -LiteralPath $final) {
        throw [IO.IOException]::new('Select a new destination. Existing media are preserved.')
    }
    $parent = Split-Path -Path $final -Parent
    if (-not [IO.Directory]::Exists($parent)) {
        throw [IO.DirectoryNotFoundException]::new('Choose an existing parent directory.')
    }
    if (-not $PSCmdlet.ShouldProcess($final, 'Stage verified software')) { return }
    $temporary = Join-Path $parent ('.xmip-media-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $temporary -ErrorAction Stop
    try {
        $null = & $Prepare $temporary
        $index = Join-Path $temporary 'media.toml'
        $digest = $Trusted ? $Trusted : (Get-FileHash -LiteralPath $index -Algorithm SHA256).Hash
        $result = Test-XmipDeploymentMedia -Path $temporary -ManifestSha256 $digest -Design $Design
        if ($Recheck) { $null = & $Recheck }
        [IO.Directory]::Move($temporary, $final)
        $result.Path = $final
        return $result
    }
    finally {
        if ([IO.Directory]::Exists($temporary) -and
            [IO.Path]::GetDirectoryName($temporary) -eq $parent -and
            [IO.Path]::GetFileName($temporary) -match '^\.xmip-media-[0-9a-f]{32}$') {
            [IO.Directory]::Delete($temporary, $true)
        }
    }
}
