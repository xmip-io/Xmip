function Assert-XmipSoftwareFile {
    <#
        .SYNOPSIS
            Accept a single software file, never a path, secret or configuration tree.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string] $Name
    )

    Assert-XmipMediaPath -Relative $Name
    $extensions = 'rpm|deb|zip|tar|gz|xz|msi|exe|cab|msu|iso|tgz|whl|nupkg|msix|msp|patch|zst|7z'
    if ($Name.Contains('/') -or $Name.StartsWith('.') -or $Name -notmatch "\.($extensions)$") {
        throw [IO.InvalidDataException]::new('Expected a portable software package filename.')
    }
}

function Assert-XmipSoftwareUri {
    <#
        .SYNOPSIS
            Allow HTTPS on the named source only. Signed queries belong to redirects alone.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [uri] $Uri,

        [Parameter()]
        [string] $RedirectHost
    )

    if (-not $Uri.IsAbsoluteUri -or $Uri.Scheme -ne 'https' -or
        $Uri.UserInfo -or $Uri.Fragment -or -not $Uri.IsDefaultPort -or
        ($RedirectHost -and $Uri.IdnHost -ne $RedirectHost) -or
        (-not $RedirectHost -and $Uri.Query)) {
        throw [IO.InvalidDataException]::new('The software source or redirect is not authorized.')
    }
}

function Get-XmipSoftwareInput {
    <#
        .SYNOPSIS
            Validate the complete intake before opening any software source.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Request
    )

    if ($Request.Drop) {
        $directory = Get-Item -LiteralPath $Request.Drop -Force
        if (-not $directory.PSIsContainer -or
            ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw [IO.InvalidDataException]::new('Use a regular software drop directory.')
        }
        $items = Get-ChildItem -LiteralPath $directory.FullName -Force | Sort-Object Name
        foreach ($item in $items) {
            Assert-XmipSoftwareFile -Name $item.Name
            $link = $item.Attributes -band [IO.FileAttributes]::ReparsePoint
            if ($item.PSIsContainer -or $link -or -not $item.Length) {
                throw [IO.InvalidDataException]::new('Only nonempty regular files may be dropped.')
            }
            @{
                Name     = $item.Name
                Source   = $item.FullName
                Origin   = 'Local drop'
                Version  = 'Unverified'
                Expected = (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash
            }
        }
        return
    }

    if (-not $Request.Online) {
        throw [UnauthorizedAccessException]::new('Acquisition requires explicit -Online.')
    }
    $policy = Read-XmipToml -Path $Request.Policy
    $binding = Get-TomlValue -Node $policy -Name 'acquisition'
    $node = Get-TomlValue -Node $binding -Name 'node'
    $hostName = Get-TomlValue -Node $binding -Name 'computer'
    $revision = Get-TomlValue -Node $binding -Name 'design_sha256'
    if ($node -isnot [string] -or $node -cne $Request.Node -or $hostName -isnot [string] -or
        $hostName -ne [Environment]::MachineName -or $revision -isnot [string] -or
        $revision -ne $Request.Hash) {
        throw [UnauthorizedAccessException]::new('Check the designated node, host and design.')
    }
    $content = Read-XmipToml -Path $Request.Design
    $plan = Get-XmipDeployPlan -Cluster $content -File $Request.Design
    $matched = @($plan.Nodes | Where-Object { $_.name -ceq $node -and $_.online })
    if ($matched.Count -ne 1) {
        throw [UnauthorizedAccessException]::new('The designated node must declare online.')
    }
    foreach ($entry in @(Get-TomlValue -Node $policy -Name 'artifacts' -Default @())) {
        $name = [string] (Get-TomlValue -Node $entry -Name 'file')
        Assert-XmipSoftwareFile -Name $name
        $uri = [uri] (Get-TomlValue -Node $entry -Name 'url')
        Assert-XmipSoftwareUri -Uri $uri
        $redirect = [string] (Get-TomlValue -Node $entry -Name 'redirect_host' -Default '')
        $sha = [string] (Get-TomlValue -Node $entry -Name 'sha256')
        $version = [string] (Get-TomlValue -Node $entry -Name 'version')
        $limit = [long] (Get-TomlValue -Node $entry -Name 'max_bytes')
        if ($sha -notmatch '^[a-f0-9]{64}$' -or -not $version.Trim() -or $limit -le 0 -or
            ($redirect -and [uri]::CheckHostName($redirect) -ne [UriHostNameType]::Dns)) {
            throw [IO.InvalidDataException]::new('Check the version, digest, redirect and size.')
        }
        @{
            Name     = $name
            Source   = $uri
            Origin   = $uri.AbsoluteUri
            Version  = $version
            Expected = $sha
            Redirect = $redirect
            Limit    = $limit
        }
    }
}

function Save-XmipSoftwareFile {
    <#
        .SYNOPSIS
            Fetch one pinned archive to a private staging file with bounded memory.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [hashtable] $InputFile,

        [Parameter(Mandatory)]
        [string] $Path
    )

    if (-not $PSCmdlet.ShouldProcess($InputFile.Name, 'Acquire pinned software')) { return }
    $handler = [Net.Http.HttpClientHandler]::new()
    $handler.AllowAutoRedirect = $false
    $handler.UseCookies = $false
    $client = [Net.Http.HttpClient]::new($handler)
    $response = $null
    try {
        $client.DefaultRequestHeaders.UserAgent.ParseAdd('Xmip-Software/1')
        $option = [Net.Http.HttpCompletionOption]::ResponseHeadersRead
        $response = $client.GetAsync($InputFile.Source, $option).GetAwaiter().GetResult()
        if ([int] $response.StatusCode -in 301, 302, 303, 307, 308) {
            $next = $response.Headers.Location
            if (-not $next -or -not $InputFile.Redirect) {
                throw [UnauthorizedAccessException]::new('Redirect refused.')
            }
            Assert-XmipSoftwareUri -Uri $next -RedirectHost $InputFile.Redirect
            $response.Dispose()
            $response = $client.GetAsync($next, $option).GetAwaiter().GetResult()
        }
        if ([int] $response.StatusCode -ne 200 -or
            $response.Content.Headers.ContentLength -gt $InputFile.Limit) {
            throw [IO.IOException]::new('Archive unavailable or larger than authorized.')
        }
        $stream = $response.Content.ReadAsStream()
        $outFile = [IO.File]::Open($Path, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
        try {
            $buffer = [byte[]]::new(1MB)
            while (($count = $stream.Read($buffer, 0, $buffer.Length)) -gt 0) {
                if ($count -gt $InputFile.Limit - $outFile.Length) {
                    throw [IO.IOException]::new('Archive exceeds authorized size.')
                }
                $outFile.Write($buffer, 0, $count)
            }
        }
        finally { $outFile.Dispose() }
    }
    catch {
        # An upstream exception can include a signed redirect query.
        $status = $response ? [int] $response.StatusCode : 'connection failed'
        throw [IO.IOException]::new("Acquisition failed for $($InputFile.Name) ($status).")
    }
    finally {
        if ($response) { $response.Dispose() }
        $client.Dispose()
    }
}
