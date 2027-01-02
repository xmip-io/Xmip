<#
.SYNOPSIS
    The RocksDB library every build under the estate root links, compiled
    once per version (.cargo/config.toml), for Install-XmipPrerequisite.

.DESCRIPTION
    .cargo/config.toml names ROCKSDB_LIB_DIR, .local-work/native/rocksdb/
    <version>, and links RocksDB statically from there instead of compiling
    its C++ in every build (the owner, 2026-10-05: *Compile RocksDB if there
    is a new version of it, otherwise I do not see the need*). A fresh clone
    has no .local-work, so its first cargo build failed: could not find
    native static library rocksdb (2026-10-20, the getting-started guide run
    from a clone). This says so, and with -Install compiles it once:
    ROCKSDB_COMPILE=1 cargo build in module/platform/persist/rocksdb, its
    library copied from the build's out directory to where the config names.

    Style: doc/governance/powershell-style.md
#>


function Get-XmipNativeLibrary {
    <#
        .SYNOPSIS
            Where .cargo/config.toml links RocksDB from, the library file it
            needs there on this operating system, and whether it is there.

        .PARAMETER Root
            The estate root.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Root
    )

    [string] $configuration = Join-Path -Path $Root -ChildPath '.cargo/config.toml'
    [string] $text = [System.IO.File]::ReadAllText($configuration)
    [string] $named = 'ROCKSDB_LIB_DIR\s*=\s*\{\s*value\s*=\s*"([^"]+)"'
    [System.Text.RegularExpressions.Match] $found = [regex]::Match($text, $named)

    if (-not $found.Success) {
        throw [System.IO.InvalidDataException]::new("$configuration names no ROCKSDB_LIB_DIR.")
    }

    [string] $kept = $found.Groups[1].Value
    [string] $directory = Join-Path -Path $Root -ChildPath $kept
    [string] $file = $IsWindows ? 'rocksdb.lib' : 'librocksdb.a'
    [string] $library = Join-Path -Path $directory -ChildPath $file
    # On Windows the library is the one compiled with the C runtime linked
    # in (.cargo/config.toml, crt-static); elsewhere the one without debugging
    # information, 1.4 GB of it, which Linux carries in every test program linked
    # with it (problem 749) and Windows keeps in a file of its own.
    # Install-XmipNativeLibrary marks each beside it, and one without its mark is
    # compiled again.
    [string] $mark = $IsWindows ? 'rocksdb.crt-static' : 'rocksdb.no-debug'
    [string] $marked = Join-Path -Path $directory -ChildPath $mark
    [bool] $present = [System.IO.File]::Exists($library) -and [System.IO.File]::Exists($marked)

    return [pscustomobject]@{
        Kept      = $kept
        Version   = Split-Path -Path $kept -Leaf
        Directory = $directory
        File      = $file
        Library   = $library
        Marked    = $marked
        Present   = $present
    }
}

function Install-XmipNativeLibrary {
    <#
        .SYNOPSIS
            Reports, and with -Install compiles, the RocksDB library; returns
            what it found as a Xmip.Prerequisite line, nothing where the
            roles build nothing.

        .PARAMETER Manifest
            prerequisite.toml, as Read-XmipToml read it; unused, taken as
            Install-XmipEventSource takes it.

        .PARAMETER ManifestPath
            Its path, at the estate root.

        .PARAMETER Role
            The roles the run is for: developer and build compile.

        .PARAMETER Install
            Compile it, rather than say how.

        .PARAMETER Caller
            Install-XmipPrerequisite itself, for ShouldProcess.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '',
        Justification = 'Asks the caller''s ShouldProcess (-Caller): one -WhatIf for the run')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', 'Manifest',
        Justification = 'One splat serves the installers; Start-XmipTestOnComputer passes it')]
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

        [switch] $Offline,

        [Parameter(Mandatory)]
        [System.Management.Automation.PSCmdlet] $Caller
    )

    if (-not ($Role -contains 'developer' -or $Role -contains 'build')) {
        return
    }

    [string] $root = Split-Path -Path $ManifestPath -Parent
    $native = Get-XmipNativeLibrary -Root $root
    [string] $name = "rocksdb library ($($native.Version))"

    if ($native.Present) {
        Write-Host -Object "PRESENT: $name  ($($native.Library))"
        return New-XmipPrerequisiteResult -Name $name -Status 'present' -Detail $native.Library
    }

    [string] $line = 'Install-XmipPrerequisite -Install compiles it once, twenty minutes or more'

    if (-not $Install) {
        Write-Warning -Message "MISSING: $name at $($native.Kept)"
        Write-Host -Object "    $line"
        return New-XmipPrerequisiteResult -Name $name -Status 'missing' -Detail $line
    }

    if (-not $Caller.ShouldProcess($name, 'ROCKSDB_COMPILE=1 cargo build, once')) {
        return New-XmipPrerequisiteResult -Name $name -Status 'would-install' -Detail $line
    }

    Write-Host -Object "INSTALL: $name, compiling RocksDB's C++ once"

    # Where cargo builds, the estate's one rule (Get-XmipEstateLayout, Build),
    # never a folder of its own: the compiler's object paths are long, and
    # cl.exe writes none past 260 characters (C1083, a build directory under
    # .local-work/native in a deep clone, 2026-10-20).
    [string] $build = (Get-XmipEstateLayout -Root $root).Build

    [string] $wasCompile = $env:ROCKSDB_COMPILE

    try {
        $env:ROCKSDB_COMPILE = '1'
        [hashtable] $building = @{
            Root            = $root
            Folder          = 'module/platform/persist/rocksdb'
            TargetDirectory = $build
            # Without debugging information (Get-XmipNativeLibrary).
            Argument        = @(
                'build', '--config', 'profile.dev.package.librocksdb-sys.debug=false')
        }
        if ($Offline) {
            $building.Argument += '--offline'
        }
        Invoke-XmipCrateBuild @building
    }
    finally {
        $env:ROCKSDB_COMPILE = $wasCompile
    }

    [hashtable] $out = @{
        Path    = Join-Path -Path $build -ChildPath 'debug/build'
        Filter  = $native.File
        Recurse = $true
        File    = $true
    }
    [System.IO.FileInfo] $compiled = Get-ChildItem @out |
        Where-Object { $_.FullName -match 'librocksdb-sys' } |
        Sort-Object -Property LastWriteTimeUtc -Descending | Select-Object -First 1

    if ($null -eq $compiled) {
        throw [System.IO.FileNotFoundException]::new(
            "RocksDB compiled, and no $($native.File) is under $build.", $native.File)
    }

    $null = New-Item -ItemType Directory -Path $native.Directory -Force
    Copy-Item -LiteralPath $compiled.FullName -Destination $native.Library -Force
    Set-Content -LiteralPath $native.Marked -Value 'compiled as Get-XmipNativeLibrary asks'
    return New-XmipPrerequisiteResult -Name $name -Status 'installed' -Detail $native.Library
}
