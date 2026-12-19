<#
.SYNOPSIS
    A tool shipped as a release archive, fetched, verified and unpacked for
    Install-XmipPrerequisite: no package manager, and no Node.js.

.DESCRIPTION
    prerequisite.toml's [archive.<name>] tables: a version, and per
    operating system and architecture (windows-x64, linux-arm64, ...) the
    release asset's url, its SHA-256 and the program inside it. The archive
    is unpacked under .local-work/tool/<name>/<version>, device-local state
    (CONTRIBUTING, The working area), and found there by whoever runs the
    tool, never put on PATH. An archive whose digest is not the one the
    manifest states is refused and deleted, and nothing is unpacked.

    -ArchiveDirectory supplies screened local archives named <sha256>.zip or
    <sha256>.tgz. No local failure falls back to the internet. -Online explicitly
    permits acquisition where no local source was selected. A matching digest is
    integrity evidence, not proof of organizational vetting or approval.

    The first is TypeScript's native compiler, which builds the VS Code
    extension's shell (the owner, 2026-10-22; ADR-0014, amendment
    2026-10-22); the second dprint, which formats the estate's TypeScript,
    JSON, CSS, TOML, YAML and Markdown (Format-XmipSource; ADR-0021,
    amendment 2026-12-09). A zip is unpacked by PowerShell, a gzipped tar by
    tar.

    Style: doc/governance/powershell-style.md
#>


function Get-XmipArchiveTool {
    <#
        .SYNOPSIS
            Where the archived tool `Name` is kept on this machine, the asset
            this platform takes, and whether the tool is there.

        .PARAMETER Root
            The estate root, holding prerequisite.toml.

        .PARAMETER Name
            The tool's key under [archive], such as typescript.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string] $Name
    )

    Import-XmipToml
    $layout = Get-XmipEstateLayout -Root $Root
    $manifest = Read-XmipToml -Path $layout.Prerequisite
    $archives = Get-TomlValue -Node $manifest -Name 'archive' -Default $null
    $tool = Get-TomlValue -Node $archives -Name $Name -Default $null

    if ($null -eq $tool) {
        throw [System.ArgumentException]::new(
            "$script:XmipPrerequisiteName declares no [archive.$Name].")
    }

    [System.Runtime.InteropServices.Architecture] $machine =
    [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture
    [string] $architecture = $machine.ToString().ToLowerInvariant()
    [string] $platform = "$(Get-XmipOperatingSystem)-$architecture"
    $asset = Get-TomlValue -Node $tool -Name $platform -Default $null
    [string] $version = [string](Get-TomlValue -Node $tool -Name 'version')
    [string] $directory = Join-Path -Path $layout.Tool -ChildPath "$Name/$version"
    [string] $executable = ''

    if ($null -ne $asset) {
        [string] $inside = [string](Get-TomlValue -Node $asset -Name 'executable')
        $executable = Join-Path -Path $directory -ChildPath $inside
    }

    return [pscustomobject]@{
        Name       = $Name
        Version    = $version
        Platform   = $platform
        Optional   = [bool](Get-TomlValue -Node $tool -Name 'optional' -Default $false)
        Role       = [string](Get-TomlValue -Node $tool -Name 'role')
        Url        = $asset ? [string](Get-TomlValue -Node $asset -Name 'url') : ''
        Sha256     = $asset ? [string](Get-TomlValue -Node $asset -Name 'sha256') : ''
        Directory  = $directory
        Executable = $executable
        Present    = $executable -ne '' -and [System.IO.File]::Exists($executable)
    }
}


function Install-XmipArchive {
    <#
        .SYNOPSIS
            Reports, and with -Install fetches, verifies and unpacks, every
            archived tool the roles take; returns one Xmip.Prerequisite line
            for each.

        .PARAMETER Manifest
            prerequisite.toml, as Read-XmipToml read it.

        .PARAMETER ManifestPath
            Its path, at the estate root.

        .PARAMETER Role
            The roles the run is for.

        .PARAMETER Install
            Fetch and unpack what is missing, rather than say how.

        .PARAMETER IncludeOptional
            Take an optional tool too; without it one absent is SKIPPED.

        .PARAMETER Caller
            Install-XmipPrerequisite itself, for ShouldProcess.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '',
        Justification = 'Asks the caller''s ShouldProcess (-Caller): one -WhatIf for the run')]
    [CmdletBinding()]
    [OutputType('Xmip.Prerequisite')]
    param(
        [Parameter(Mandatory)]
        $Manifest,

        [Parameter(Mandatory)]
        [string] $ManifestPath,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Role,

        [Parameter()]
        [switch] $Install,

        [switch] $Online,

        [string] $ArchiveDirectory,

        [Parameter()]
        [switch] $IncludeOptional,

        [Parameter(Mandatory)]
        [System.Management.Automation.PSCmdlet] $Caller
    )

    [string] $root = Split-Path -Path $ManifestPath -Parent
    $archives = Get-TomlValue -Node $Manifest -Name 'archive' -Default $null

    foreach ($key in @(Get-TomlKey -Node $archives)) {
        $tool = Get-XmipArchiveTool -Root $root -Name $key
        [string] $name = "$key ($($tool.Version))"

        if ($Role -notcontains $tool.Role) {
            continue
        }

        if ($tool.Present) {
            Write-Host -Object "PRESENT: $name  ($($tool.Executable))"
            New-XmipPrerequisiteResult -Name $name -Status 'present' -Detail $tool.Executable
            continue
        }

        if ($tool.Url -eq '') {
            Write-Host -Object "NOT APPLICABLE: $name on $($tool.Platform)"
            New-XmipPrerequisiteResult -Name $name -Status 'not-applicable' -Detail $tool.Platform
            continue
        }

        if ($tool.Optional -and -not $IncludeOptional) {
            Write-Host -Object "SKIPPED OPTIONAL: $name (absent)"
            continue
        }

        [string] $taking = $tool.Optional ? ' -IncludeOptional' : ''
        [string] $line = "Install-XmipPrerequisite -Install -Online$taking fetches $($tool.Url)"

        if (-not $Install) {
            Write-Warning -Message "MISSING: $name"
            Write-Host -Object "    $line"
            New-XmipPrerequisiteResult -Name $name -Status 'missing' -Detail $line
            continue
        }

        if (-not $Online -and -not $ArchiveDirectory) {
            [string] $why = 'REFUSED: supply -ArchiveDirectory for screened archives, ' +
            'or explicitly permit acquisition with -Online.'
            Write-Warning -Message "$name, $why"
            New-XmipPrerequisiteResult -Name $name -Status 'unavailable' -Detail $why
            continue
        }
        [string] $from = $ArchiveDirectory ? $ArchiveDirectory : $tool.Url
        if (-not $Caller.ShouldProcess($name, "verify and unpack from $from")) {
            New-XmipPrerequisiteResult -Name $name -Status 'would-install' -Detail $line
            continue
        }

        Write-Host -Object "INSTALL: $name"
        Expand-XmipArchiveTool -Tool $tool -Online:$Online -ArchiveDirectory $ArchiveDirectory
        New-XmipPrerequisiteResult -Name $name -Status 'installed' -Detail $tool.Executable
    }
}


function Expand-XmipArchiveTool {
    <#
        .SYNOPSIS
            Fetches the tool's archive, refuses it unless its SHA-256 is the
            one the manifest states, and unpacks it where the tool is kept.

        .PARAMETER Tool
            What Get-XmipArchiveTool answered.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [pscustomobject] $Tool,

        [switch] $Online,

        [string] $ArchiveDirectory
    )

    # A zip, as dprint releases each platform's, or a gzipped tar.
    [bool] $zip = $Tool.Url.EndsWith('.zip', [System.StringComparison]::OrdinalIgnoreCase)
    [string] $leaf = $zip ? 'archive.zip' : 'archive.tgz'
    [string] $source = ''
    if ($ArchiveDirectory) {
        if ($Tool.Sha256 -notmatch '^[a-fA-F0-9]{64}$') {
            throw [System.IO.InvalidDataException]::new('REFUSED: invalid archive SHA-256.')
        }
        [string] $suffix = $zip ? '.zip' : '.tgz'
        $source = Join-Path -Path $ArchiveDirectory -ChildPath (
            "$($Tool.Sha256.ToLowerInvariant())$suffix")
        if (-not [System.IO.File]::Exists($source)) {
            throw [System.IO.FileNotFoundException]::new(
                "REFUSED: screened archive missing: $source. No internet fallback.", $source)
        }
    }
    elseif (-not $Online) {
        throw [System.InvalidOperationException]::new('REFUSED: acquisition requires -Online.')
    }
    $null = New-Item -ItemType Directory -Path $Tool.Directory -Force
    [string] $archive = Join-Path -Path $Tool.Directory -ChildPath $leaf

    try {
        if ($source) {
            Copy-Item -LiteralPath $source -Destination $archive
        }
        else {
            Invoke-WebRequest -Uri $Tool.Url -OutFile $archive
        }
        [string] $digest = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash

        if ($digest -ne $Tool.Sha256) {
            throw [System.IO.InvalidDataException]::new("REFUSED: $($Tool.Url) has SHA-256 " +
                "$($digest.ToLowerInvariant()), and $script:XmipPrerequisiteName states " +
                "$($Tool.Sha256); nothing was unpacked.")
        }

        if ($zip) {
            # GNU tar reads no zip, so PowerShell's own reader, on every system.
            Expand-Archive -LiteralPath $archive -DestinationPath $Tool.Directory -Force
        }
        else {
            Expand-XmipTarball -Path $archive -Destination $Tool.Directory -Name $archive
        }
    }
    finally {
        Remove-Item -LiteralPath $archive -Force -ErrorAction Ignore
    }

    if (-not [System.IO.File]::Exists($Tool.Executable)) {
        throw [System.IO.FileNotFoundException]::new(
            "The archive unpacked, and $($Tool.Executable) is not in it.", $Tool.Executable)
    }

    # A zip keeps no mode a program runs by on Linux and macOS.
    if (-not $IsWindows) {
        [System.IO.UnixFileMode] $runs = (
            'UserRead, UserWrite, UserExecute, GroupRead, GroupExecute, OtherRead, OtherExecute')
        [System.IO.File]::SetUnixFileMode($Tool.Executable, $runs)
    }
}


function Expand-XmipTarball {
    <#
        .SYNOPSIS
            Unpacks a gzipped tarball into a directory, or throws naming it:
            the one place the module unpacks one and reads tar's exit code.

        .DESCRIPTION
            tar ships with Windows 10 and later, macOS and Linux alike.
            Expand-XmipArchiveTool and Restore-XmipExtensionPackage each ran
            it and checked its exit code until 2026-12-09.

        .PARAMETER Path
            The tarball.

        .PARAMETER Destination
            The directory it unpacks into, which exists.

        .PARAMETER Name
            What a failure names: the archive or the package.

        .PARAMETER Strip
            How many leading folders of each entry are dropped: one for an npm
            package, whose entries are under package/.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [string] $Destination,

        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter()]
        [int] $Strip = 0
    )

    [string[]] $argument = @(
        '-xzf', $Path, '-C', $Destination
        if ($Strip -gt 0) { "--strip-components=$Strip" }
    )
    # The exit code is read here, so the failure names what was unpacked
    # (powershell-style.md 5a). This scope alone.
    $PSNativeCommandUseErrorActionPreference = $false
    & tar @argument

    if ($LASTEXITCODE -ne 0) {
        throw [System.InvalidOperationException]::new(
            "tar could not unpack $Name (exit $LASTEXITCODE).")
    }
}
