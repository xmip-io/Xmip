function Assert-XmipMediaPath {
    <#
        .SYNOPSIS
            Accept portable relative file names under the media root only.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $Relative
    )

    foreach ($part in $Relative.Split('/')) {
        if ($part -notmatch '^[a-zA-Z0-9._+ -]+\z' -or $part.EndsWith('.') -or
            $part.Trim() -ne $part -or
            $part -match '^(con|prn|aux|nul|com[0-9]|lpt[0-9]) *(\.|$)') {
            throw [IO.InvalidDataException]::new('Unsafe or nonportable media file name.')
        }
    }
}

function Test-XmipDeploymentMedia {
    <#
        .SYNOPSIS
            Verify transferred software against a separately retained manifest digest.

        .DESCRIPTION
            Throws on missing, changed, additional or linked files. Matching bytes give
            integrity evidence only. Organizational screening and authorization are separate.

        .PARAMETER Path
            The local folder containing media.toml and its payload.

        .PARAMETER ManifestSha256
            Digest obtained through an independent trusted channel.

        .PARAMETER Design
            Optional site-local cluster file to compare with the prepared revision.

        .EXAMPLE
            Test-XmipDeploymentMedia -Path ./transfer -ManifestSha256 $trusted -Design ./site.xmip
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [ValidatePattern('^[a-fA-F0-9]{64}$')]
        [string] $ManifestSha256,

        [Parameter()]
        [string] $Design
    )

    $ErrorActionPreference = 'Stop'
    $folder = Get-Item -LiteralPath $Path -Force
    $link = [IO.FileAttributes]::ReparsePoint
    if (-not $folder.PSIsContainer -or ($folder.Attributes -band $link)) {
        throw [IO.InvalidDataException]::new('Expected a local media directory.')
    }
    $root = $folder.FullName
    $index = Join-Path $root 'media.toml'
    $file = Get-Item -LiteralPath $index -Force
    if ($file.PSIsContainer -or ($file.Attributes -band $link) -or
        (Get-FileHash -LiteralPath $index -Algorithm SHA256).Hash -ne $ManifestSha256) {
        throw [IO.InvalidDataException]::new('The media manifest differs from the trusted digest.')
    }
    $manifest = Read-XmipToml -Path $index
    $items = @(Get-TomlValue -Node $manifest -Name 'artifacts' -Default @())
    $models = @(Get-TomlValue -Node $manifest -Name 'models' -Default @())
    $revision = [string] (Get-TomlValue -Node $manifest -Name 'design_sha256')
    if ((Get-TomlValue -Node $manifest -Name 'format') -ne 1 -or -not $items.Count -or
        -not $models.Count -or $revision -notmatch '^[a-f0-9]{64}$') {
        throw [IO.InvalidDataException]::new('Incomplete or unsupported deployment media.')
    }
    if ($Design -and (Get-FileHash -LiteralPath $Design -Algorithm SHA256).Hash -ne $revision) {
        throw [IO.InvalidDataException]::new('This cluster revision differs from the media plan.')
    }

    $required = @{}
    foreach ($entry in $items) {
        $name = [string] (Get-TomlValue -Node $entry -Name 'file')
        Assert-XmipMediaPath -Relative $name
        if ($required.ContainsKey($name) -or $name -eq 'media.toml') {
            throw [IO.InvalidDataException]::new('Duplicate or reserved media name.')
        }
        $required[$name] = $entry
    }
    $todo = [Collections.Generic.Stack[string]]::new()
    $todo.Push($root)
    [long] $total = 0
    while ($todo.Count) {
        foreach ($child in Get-ChildItem -LiteralPath $todo.Pop() -Force) {
            if ($child.Attributes -band $link) {
                throw [IO.InvalidDataException]::new('Links are not accepted on deployment media.')
            }
            $name = [IO.Path]::GetRelativePath($root, $child.FullName).Replace('\', '/')
            if ($child.PSIsContainer) {
                $todo.Push($child.FullName)
                continue
            }
            if ($name -ceq 'media.toml') { continue }
            $entry = $required[$name]
            if (-not $entry -or $name -cne (Get-TomlValue -Node $entry -Name 'file')) {
                throw [IO.InvalidDataException]::new("Unexpected artifact $name.")
            }
            $hash = [string] (Get-TomlValue -Node $entry -Name 'sha256')
            $size = Get-TomlValue -Node $entry -Name 'bytes'
            if (-not $child.Length -or $child.Length -ne $size -or
                (Get-FileHash -LiteralPath $child.FullName -Algorithm SHA256).Hash -ne $hash) {
                throw [IO.InvalidDataException]::new("Invalid artifact $name.")
            }
            $total += $child.Length
            $required.Remove($name)
        }
    }
    if ($required.Count) {
        throw [IO.FileNotFoundException]::new("Missing artifacts: $($required.Keys -join ', ').")
    }
    return [pscustomobject]@{
        Path           = $root
        Models         = $models
        Files          = $items.Count
        Bytes          = $total
        ManifestSha256 = $ManifestSha256
        Integrity      = 'Verified'
        Approval       = 'Separate review required'
    }
}
