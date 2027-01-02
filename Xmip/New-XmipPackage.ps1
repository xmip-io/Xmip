<#
.SYNOPSIS
    The packages a site's xmip-service goes out in (ADR-0015, amendment
    2026-10-13): the MSI and the portable archive, built on Windows; the
    .deb and .rpm, built on Linux by nfpm; the macOS .pkg, written under
    deploy/package and refused here.

.DESCRIPTION
    Build-XmipService -Package calls these after it has built xmip-service.
    A package holds three programs, Get-XmipPackageProgram's: xmip-service,
    the runtime library and xmip, the command line, and never a cli.toml;
    the layout, the starter configuration, the command line's cli.toml and
    the service's registration are xmip-service's own `--install`, which
    every package runs, so no package holds a copy of them. Everything made
    goes under .local-work/package.

    Style: doc/governance/powershell-style.md
#>


function Assert-XmipPackageBuildable {
    <#
        .SYNOPSIS
            Throws REFUSED, in words naming what is needed, for a package
            this machine does not build; before anything is built.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string[]] $Package
    )

    foreach ($kind in $Package) {
        [string] $needed = switch ($kind) {
            { $_ -in 'deb', 'rpm' } {
                if (-not $IsLinux) {
                    "A .$kind is built on Linux, x86-64 or arm64, from " +
                    'deploy/package/linux/nfpm.yaml by nfpm 2.48, with cargo, libclang and a ' +
                    "C++ compiler ($script:XmipPrerequisiteName) to build xmip-service there."
                }
                elseif ($null -eq (Get-Command -Name nfpm -ErrorAction Ignore)) {
                    "A .$kind is made by nfpm 2.48, which is not on PATH " +
                    "($script:XmipPrerequisiteName, [prerequisite.nfpm])."
                }
            }
            'pkg' {
                'A .pkg is built on macOS from deploy/package/macos by pkgbuild and ' +
                'productbuild (the Xcode command line tools), signed with a Developer ID ' +
                'Installer certificate and notarized, both under an Apple Developer ' +
                'Program membership, the owner''s. Builds for macOS wait on the owner''s ' +
                'choice (ADR-0015, amendment 2026-10-13).'
            }
            default {
                $IsWindows ? '' : "-Package $kind is built on Windows."
            }
        }

        if ($needed) {
            throw [System.InvalidOperationException]::new(
                "REFUSED: -Package $kind is not built on this machine. $needed")
        }
    }
}


function New-XmipPackage {
    <#
        .SYNOPSIS
            Builds the runtime library and the command line beside
            xmip-service, stages the three, and makes each package asked
            for. Returns Kind and Path for each.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Its one caller, Build-XmipService, asks ShouldProcess before it runs')]
    [CmdletBinding()]
    [OutputType([pscustomobject[]])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string] $Site,

        [Parameter(Mandatory)]
        [string[]] $Package,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $CargoArgument
    )

    $built = Get-XmipPackageBinary -Root $Root -CargoArgument $CargoArgument
    [object[]] $program = @(Get-XmipPackageProgram)

    # xmip-service is built; the others in their folders, into its target
    # directory, with the cargo arguments it was built with: every crate is
    # a member of the estate's one workspace (ADR-0015, amendment 2026-11-20).
    foreach ($one in @($program | Where-Object { $_.Build.Count -gt 0 })) {
        [hashtable] $building = @{
            Root            = $Root
            Folder          = $one.Folder
            TargetDirectory = $built.Target
            Argument        = @($one.Build) + $CargoArgument
        }
        Invoke-XmipCrateBuild @building
    }

    $cargo = Read-XmipToml -Path (Join-Path -Path $Root -ChildPath 'Cargo.toml')
    $crate = Get-TomlValue -Node $cargo -Name 'package'
    [string] $version = Get-TomlValue -Node $crate -Name 'version'
    [string] $output =
    Join-Path -Path (Get-XmipEstateLayout -Root $Root).Package -ChildPath $version
    [string] $system = $IsWindows ? 'windows' : 'linux'
    [string] $stage = Join-Path -Path $output -ChildPath "$Site-$system-$($built.Architecture)"
    [string] $bin = Join-Path -Path $stage -ChildPath 'xmip/bin'

    if (Test-Path -LiteralPath $stage) {
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
    $null = New-Item -ItemType Directory -Path $bin -Force

    # The programs alone: the command line's build copies the developer's
    # cli.toml beside it, and a package ships none.
    [string] $from = Join-Path -Path $built.Target -ChildPath $built.Folder

    foreach ($one in $program) {
        [string] $file = Join-Path -Path $from -ChildPath $one.File

        if ($built.Folder -like '*release') {
            Assert-XmipProgramSize -Path $file -Most $one.Most
        }
        Copy-Item -LiteralPath $file -Destination $bin
    }

    [hashtable] $made = @{
        Root         = $Root
        Site         = $Site
        Version      = $version
        Architecture = $built.Architecture
        Stage        = $stage
        Output       = $output
    }

    foreach ($kind in $Package) {
        [string] $path = switch ($kind) {
            'msi' { New-XmipMsi @made }
            'archive' { New-XmipArchive @made }
            { $_ -in 'deb', 'rpm' } { New-XmipLinuxPackage @made -Kind $kind }
        }
        Write-XmipStep -Message "OK: $kind $path"
        [pscustomobject] @{ Kind = $kind; Path = $path }
    }
}


function Get-XmipPackageProgram {
    <#
        .SYNOPSIS
            The three programs every package carries, and the one list of
            them: xmip-service, the runtime library the operator surfaces
            load, and xmip, the command line. Each as System names its File,
            with the Folder of the estate cargo builds it in, what cargo
            Builds there, and the Most megabytes it ships at.

        .DESCRIPTION
            xmip-service is built at the estate root by Build-XmipService
            before any package, so nothing is built for it here. The runtime
            library and the command line are members of the estate's one
            workspace and build in their folders into the same target
            directory (Invoke-XmipCrateBuild).

        .PARAMETER System
            windows, linux or macos: this machine's unless said.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter()]
        [ValidateSet('windows', 'linux', 'macos')]
        [string] $System = $(
            if ($IsWindows) { 'windows' } elseif ($IsMacOS) { 'macos' } else { 'linux' })
    )

    [string] $program = ($System -eq 'windows') ? '.exe' : ''
    [string] $library = switch ($System) {
        'windows' { 'xmip_core_operate.dll' }
        'macos' { 'libxmip_core_operate.dylib' }
        default { 'libxmip_core_operate.so' }
    }

    [pscustomobject] @{
        Kind   = 'Service'
        File   = "xmip-service$program"
        Folder = '.'
        Build  = @()
        Most   = 50
    }
    [pscustomobject] @{
        Kind   = 'Library'
        File   = $library
        Folder = 'module/core/operation/operate'
        Build  = @('build', '--lib')
        Most   = 25
    }
    [pscustomobject] @{
        Kind   = 'Command'
        File   = "xmip$program"
        Folder = 'module/core/operation/cli'
        Build  = @('build', '--bin', 'xmip')
        Most   = 20
    }
}


function New-XmipMsi {
    <#
        .SYNOPSIS
            Builds deploy/package/windows/Xmip.wixproj with dotnet and WiX 7
            from NuGet, and generates the winget manifest beside the MSI.
            REFUSED in words while WiX 7's EULA is not accepted on this
            machine, which is the owner's decision.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Runs only within Build-XmipService''s ShouldProcess (New-XmipPackage)')]
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [string] $Root,
        [string] $Site,
        [string] $Version,
        [string] $Architecture,
        [string] $Stage,
        [string] $Output
    )

    [string] $project = Join-Path -Path $Root -ChildPath 'deploy/package/windows/Xmip.wixproj'
    [string] $platform = ($Architecture -eq 'arm64') ? 'ARM64' : 'x64'
    [string] $intermediate =
    (Join-Path -Path $Stage -ChildPath 'obj') + [IO.Path]::DirectorySeparatorChar
    [string[]] $argument = @(
        'build', $project, '--configuration', 'Release', '--output', $Output
        "-p:Platform=$platform"
        "-p:XmipBinaryDirectory=$(Join-Path -Path $Stage -ChildPath 'xmip/bin')"
        "-p:XmipVersion=$Version"
        "-p:XmipSite=$Site"
        "-p:BaseIntermediateOutputPath=$intermediate"
    )

    [pscustomobject] $built = Invoke-XmipTool -Tool dotnet -Argument $argument -Output Keep
    [string[]] $said = $built.Said
    foreach ($line in $said) {
        Write-Host -Object "    dotnet| $line"
    }

    if ($said -match 'WIX7015') {
        throw [System.InvalidOperationException]::new(
            'REFUSED: WiX Toolset 7 builds only once its Open Source Maintenance Fee ' +
            'EULA is accepted on this machine, and accepting it is the owner''s decision ' +
            '(ADR-0015, amendment 2026-10-13; https://docs.firegiant.com/wix/osmf/). ' +
            "To accept it, once: dotnet build $project -t:AcceptEula -p:EulaId=wix7")
    }

    if (-not $built.Passed) {
        throw [System.InvalidOperationException]::new("FAILED: dotnet build of $project.")
    }

    [string] $msi = Join-Path -Path $Output -ChildPath "xmip-$Version-$Site-$platform.msi"

    if (-not (Test-Path -LiteralPath $msi)) {
        throw [System.InvalidOperationException]::new(
            "FAILED: dotnet build of $project made no $msi.")
    }

    [hashtable] $manifest = @{
        Msi          = $msi
        Version      = $Version
        Architecture = $Architecture
        Destination  = Join-Path -Path $Output -ChildPath 'winget'
    }
    $null = New-XmipWingetManifest @manifest

    return $msi
}


function New-XmipArchive {
    <#
        .SYNOPSIS
            The portable archive: xmip/bin and the archive's README, zipped,
            for a person who wants no installer (ADR-0015 clause 5).
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Runs only within Build-XmipService''s ShouldProcess (New-XmipPackage)')]
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [string] $Root,
        [string] $Site,
        [string] $Version,
        [string] $Architecture,
        [string] $Stage,
        [string] $Output
    )

    [string] $readme = Join-Path -Path $Root -ChildPath 'deploy/package/archive/README.md'
    Copy-Item -LiteralPath $readme -Destination (Join-Path -Path $Stage -ChildPath 'xmip/README.md')

    [string] $zip =
    Join-Path -Path $Output -ChildPath "xmip-$Version-$Site-windows-$Architecture.zip"
    Compress-Archive -Path (Join-Path -Path $Stage -ChildPath 'xmip') -DestinationPath $zip -Force

    return $zip
}


function New-XmipLinuxPackage {
    <#
        .SYNOPSIS
            The .deb or the .rpm: deploy/package/linux/nfpm.yaml made by nfpm
            from the staged xmip/bin, the root crate's version, for amd64 or
            arm64, nfpm's names for x86-64 and arm64. Its scripts are named
            relative to that folder, so nfpm runs there.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Runs only within Build-XmipService''s ShouldProcess (New-XmipPackage)')]
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [string] $Root,
        [string] $Site,
        [string] $Version,
        [string] $Architecture,
        [string] $Stage,
        [string] $Output,

        [Parameter(Mandatory)]
        [ValidateSet('deb', 'rpm')]
        [string] $Kind
    )

    [string] $arch = ($Architecture -eq 'arm64') ? 'arm64' : 'amd64'
    [string] $package =
    Join-Path -Path $Output -ChildPath "xmip-$Version-$Site-linux-$Architecture.$Kind"
    [hashtable] $given = @{
        XMIP_BINARY_DIRECTORY = Join-Path -Path $Stage -ChildPath 'xmip/bin'
        XMIP_VERSION          = $Version
        XMIP_ARCH             = $arch
    }
    [hashtable] $was = @{}
    foreach ($name in $given.Keys) {
        $was[$name] = [Environment]::GetEnvironmentVariable($name)
        [Environment]::SetEnvironmentVariable($name, $given[$name])
    }
    Push-Location -LiteralPath (Join-Path -Path $Root -ChildPath 'deploy/package/linux')
    try {
        [string[]] $nfpm = @('package', '--config', 'nfpm.yaml', '--packager', $Kind, '--target',
            $package)
        # The exit code is read below, once nfpm's lines are shown
        # (powershell-style.md 5a). This scope alone.
        $PSNativeCommandUseErrorActionPreference = $false
        [string[]] $said = @(& nfpm @nfpm 2>&1)
        foreach ($line in $said) {
            Write-Host -Object "      nfpm| $line"
        }

        if ($LASTEXITCODE -ne 0) {
            throw [System.InvalidOperationException]::new(
                "FAILED: nfpm package --packager $Kind exited $LASTEXITCODE.")
        }
    }
    finally {
        Pop-Location
        # A variable that was not set is removed: SetEnvironmentVariable with
        # $null leaves it set and empty on Linux.
        foreach ($name in $given.Keys) {
            if ($null -eq $was[$name]) {
                Remove-Item -LiteralPath "Env:$name" -ErrorAction Ignore
            }
            else {
                [Environment]::SetEnvironmentVariable($name, $was[$name])
            }
        }
    }

    return $package
}
