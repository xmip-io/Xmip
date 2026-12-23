function Build-XmipService {
    <#
        .SYNOPSIS
            Builds xmip-service for a site: the features its target, roles
            and technologies need, and nothing else.

        .DESCRIPTION
            A site, deploy/site/<name>.xmip, picks one target (device, edge,
            computer, server or hosted), the node roles it serves and the
            technologies its user chose, by repository name; the profiles
            under deploy/profile say what a target and a role bring
            (ADR-0015, amendments 2026-10-01 and 2026-10-19). The build
            carries the target's features, every role's (a role a profile
            composes of others brings theirs), each chosen technology the
            root crate links through a feature, and xmip-service's own
            required features, which its [[bin]] entry in Cargo.toml
            declares. The archive targets are technologies the site chooses
            like every other (amendment 2026-10-20). A name that is no built
            technology is REFUSED; a technology xmip-service has no feature
            for yet is said under Unlinked, not refused.

            The target vetoes. A role or a technology needing a feature the
            target refuses is REFUSED, naming what needs it, the feature and
            the target's reason; a target that cannot run xmip-service at
            all, the device, is REFUSED with what builds for it instead:
            xmip-core alone, no_std.

            The build sets what is possible; the node's TOML picks from it at
            run time. Cargo runs at the estate root, in CARGO_TARGET_DIR when
            that is set. Returns the plan: Site, Target, Platform, Roles, Technologies,
            Features, Unlinked and Command, and Package with what -Package
            made. Platform describes local transport support for the build
            target, including when previewing with -WhatIf.

            -Package puts the build in the packages that carry it to a
            machine (ADR-0015, amendments 2026-10-13, 2026-11-19 and
            2026-11-20): it builds the runtime library and xmip, the command
            line, beside xmip-service with the same cargo arguments, into
            the same target directory, stages the three programs and never
            a cli.toml,
            and makes each package under .local-work/package/<version>,
            with xmip on PATH where the package has an installer. On
            Windows, msi builds deploy/package/windows/Xmip.wixproj with
            dotnet and WiX 7, and the winget manifest beside it; archive
            zips the portable layout. On Linux, deb and rpm are made by nfpm
            from deploy/package/linux/nfpm.yaml. A package another system
            builds is REFUSED, in words naming what its build needs; pkg is
            written under deploy/package and refused everywhere. Each
            package runs xmip-service --install, so the layout, the starter
            configuration and the service's registration are written once,
            there.

            -Remote builds no site: it builds the operate library's remote
            build, --no-default-features --features remote, the library an
            operator surface follows nodes with from outside (ADR-0014,
            amendment 2026-10-14). Desktop is this machine's, debug, into
            .ai-interaction/target-remote, the one Xmip.Operate's tests load.
            Android is the phone host's, release, for aarch64-linux-android
            and x86_64-linux-android at API level 26 into
            .ai-interaction/target-android, linked by the Android NDK found
            under ANDROID_NDK_HOME, ANDROID_HOME or the per-user Android SDK;
            Xmip.Operations packages both. iOS is the iPhone's, release,
            only on macOS and REFUSED elsewhere: a static library for
            aarch64-apple-ios and aarch64-apple-ios-sim into
            .ai-interaction/target-ios, joined by xcodebuild into the
            xmip_core_operate.xcframework Xmip.Operations links, built by
            hand on macOS alone. One build at a time, as every cargo runs.
            -WhatIf says the commands. Returns Platform, Triple, Path and
            Length per library and per xcframework. A landing builds Desktop
            itself before module/core/operation/operate, and Android before
            module/core/operation/gui, whose Xmip.Operations packages it;
            where the Android NDK is absent it skips that module, in one
            line. The root's .NET part on a test computer, which holds both
            as its own, has each built the same way, and skips
            Xmip.Operations' Android target in one line without the NDK.

        .PARAMETER Site
            A site's name under deploy/site, or the path of a site file.

        .PARAMETER CargoArgument
            Further arguments for cargo after the subcommand: --release,
            --target <triple>, --locked, --config <file>. A package is for
            the --target triple's architecture, else this machine's.

        .PARAMETER Package
            The packages to make of the build: msi, deb, rpm, pkg, archive;
            with -Remote Android, apk, the phone host itself.

        .PARAMETER Remote
            The runtime's remote builds to make instead of a site's:
            Desktop, Android, iOS.

        .PARAMETER Address
            With -Remote Android -Package apk, the node the phone follows,
            host:port of its operate listener, written into the document
            the APK ships; left out, the shipped document's own.

        .PARAMETER Extension
            The editor extension to build instead of a site: VsCode, the VS
            Code extension (ADR-0014, amendment 2026-10-22). Its packages
            are restored from its lock, each checked against the lock's
            integrity; its TypeScript shell is compiled by TypeScript's
            native compiler, the [archive.typescript] of prerequisite.toml;
            and its VSIX is zipped by PowerShell into
            .local-work/package/vscode. No Node.js. Returns Extension and
            Path.

        .EXAMPLE
            Build-XmipService -Site hospital-interface -WhatIf

            Resolves the hospital's server site and says the cargo command
            it would run, building nothing.

        .EXAMPLE
            Build-XmipService -Site factory-gateway -CargoArgument '--release'

            Builds the edge gateway's xmip-service, optimized.

        .EXAMPLE
            $arm = '--target', 'aarch64-unknown-linux-gnu'
            Build-XmipService -Site mill.xmip -CargoArgument $arm

            Builds a site kept outside the estate for a 64-bit ARM Linux
            machine: the edge target's first triple.

        .EXAMPLE
            $release = '--release'
            Build-XmipService -Site personal-computer -CargoArgument $release -Package archive

            Builds a person's computer's xmip-service, optimized, with the
            runtime library and xmip beside it, and zips the portable layout
            under .local-work/package. -Package msi is REFUSED until WiX 7's
            end-user license agreement is accepted (deploy/package/README.md).

        .EXAMPLE
            Build-XmipService -Extension VsCode

            Compiles the VS Code extension's shell and writes its VSIX.

        .EXAMPLE
            Build-XmipService -Remote Android

            Builds the runtime's remote build for a phone and its emulator,
            the two libraries Xmip.Operations packages for Android.

        .EXAMPLE
            Build-XmipService -Remote Android -Package apk -Address '<host>:<port>'

            Builds the phone host for Android, the runtime's two libraries
            first, into one APK to side-load that follows the node at
            <host>:<port>, its operate listener: adb install -r <apk>, or the
            file copied to the phone and opened there.

        .EXAMPLE
            Build-XmipService -Remote iOS -WhatIf

            On macOS, says the two cargo commands and the xcodebuild command
            that make the xcframework Xmip.Operations links for an iPhone
            and its simulator, building nothing.
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Site')]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Site')]
        [ValidateNotNullOrEmpty()]
        [string] $Site,

        [Parameter(ParameterSetName = 'Site')]
        [AllowEmptyCollection()]
        [string[]] $CargoArgument = @(),

        [Parameter(ParameterSetName = 'Site')]
        [Parameter(ParameterSetName = 'Remote')]
        [ValidateSet('msi', 'deb', 'rpm', 'pkg', 'archive', 'apk')]
        [string[]] $Package = @(),

        [Parameter(Mandatory, ParameterSetName = 'Remote')]
        [ValidateSet('Desktop', 'Android', 'iOS')]
        [string[]] $Remote,

        [Parameter(ParameterSetName = 'Remote')]
        [ValidatePattern('^(\[[0-9A-Fa-f:.]+\]|[^\s:\[\]]+):\d{1,5}$')]
        [string] $Address = '',

        [Parameter(Mandatory, ParameterSetName = 'Extension')]
        [ValidateSet('VsCode')]
        [string] $Extension
    )


    try {
        [string] $root = Get-XmipRepositoryRoot

        if ($PSCmdlet.ParameterSetName -eq 'Remote') {
            Assert-XmipPhonePackage -Remote $Remote -Package $Package -Address $Address
            [object[]] $built = @(
                Build-XmipServiceRemote -Root $root -Remote $Remote
                if ($Package -contains 'apk' -and
                    $PSCmdlet.ShouldProcess('the phone host, Android', 'dotnet publish an APK')) {
                    New-XmipApk -Root $root -Address $Address
                }
            )

            Write-Output -InputObject $built
            return
        }

        if ($Package -contains 'apk') {
            throw [System.ArgumentException]::new(
                'REFUSED: -Package apk is the phone host''s, not a site''s: ' +
                'Build-XmipService -Remote Android -Package apk.')
        }

        if ($PSCmdlet.ParameterSetName -eq 'Extension') {
            return Build-XmipServiceExtension -Root $root -Extension $Extension
        }

        $manifest = Get-XmipManifest -Path (Get-XmipEstateLayout -Root $root).Manifest
        [hashtable] $asked = @{
            Root          = $root
            Site          = $Site
            Manifest      = $manifest
            CargoArgument = $CargoArgument
        }
        $plan = Resolve-XmipSite @asked
        Write-XmipStep -Message $plan.Platform

        if ($Package.Count -gt 0) {
            Assert-XmipPackageBuildable -Package $Package
        }
        $plan | Add-Member -NotePropertyName Package -NotePropertyValue @()

        if ($plan.Unlinked.Count -gt 0) {
            Write-Verbose -Message "Not linked by xmip-service yet: $($plan.Unlinked -join ', ')"
        }

        if ($PSCmdlet.ShouldProcess("site $($plan.Site)", $plan.Command)) {
            Write-XmipAudit -Action 'Build-XmipService' -Phase Begin -Property @{
                Site    = $plan.Site
                Command = $plan.Command
            }
            # At the estate root, in CARGO_TARGET_DIR where that is set.
            $binary = Get-XmipPackageBinary -Root $root -CargoArgument $CargoArgument
            [hashtable] $service = @{
                Root            = $root
                Folder          = '.'
                TargetDirectory = $binary.Target
                Argument        = $plan.Argument
            }
            Invoke-XmipCrateBuild @service
            Write-XmipStep -Message "OK: built xmip-service for site $($plan.Site)"

            if ($Package.Count -gt 0) {
                [hashtable] $packaged = @{
                    Root          = $root
                    Site          = $plan.Site
                    Package       = $Package
                    CargoArgument = $CargoArgument
                }
                $plan.Package = @(New-XmipPackage @packaged)
            }
            Write-XmipAudit -Action 'Build-XmipService' -Phase Finished -Property @{
                Site    = $plan.Site
                Package = $plan.Package | Join-String -Property Path -Separator ', '
            }
        }

        return $plan
    }
    catch {
        # Audited, then the same error goes on to the caller (ADR-0062).
        Write-XmipAudit -Action 'Build-XmipService' -ErrorRecord $_
        throw
    }
}


function Build-XmipServiceExtension {
    <#
        .SYNOPSIS
            Build-XmipService -Extension: restores, compiles and zips the VS
            Code extension, audited begun and finished as a site's build is
            (ADR-0062); -WhatIf says what it would do. Returns Extension and
            Path.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string] $Extension
    )

    [string] $module = (Get-XmipSystemTestLayout).Extension
    [string] $shell = Join-Path -Path $module -ChildPath 'extension'

    if (-not $PSCmdlet.ShouldProcess($shell, 'restore, compile with tsc and zip a VSIX')) {
        return
    }

    Write-XmipAudit -Action 'Build-XmipService' -Phase Begin -Property @{
        Extension = $Extension
    }
    Restore-XmipExtensionPackage -Extension $shell
    Invoke-XmipExtensionCompile -Root $Root -Extension $shell
    [string] $packages = (Get-XmipEstateLayout -Root $Root).Package
    [hashtable] $packaging = @{
        Extension = $shell
        License   = Join-Path -Path $module -ChildPath 'LICENSE'
        Into      = Join-Path -Path $packages -ChildPath 'vscode'
    }
    [string] $vsix = New-XmipExtensionPackage @packaging
    Write-XmipStep -Message "OK: built the VS Code extension, $vsix"
    Write-XmipAudit -Action 'Build-XmipService' -Phase Finished -Property @{
        Extension = $Extension
        Package   = $vsix
    }

    return [pscustomobject]@{ Extension = $Extension; Path = $vsix }
}


function Build-XmipServiceRemote {
    <#
        .SYNOPSIS
            Build-XmipService -Remote: each platform's remote build of the
            runtime, audited, one after another; -WhatIf says the commands.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string[]] $Remote
    )

    foreach ($platform in $Remote) {
        [string] $ndk = $platform -eq 'Android' ? (Find-XmipAndroidNdk) : ''
        [string[]] $command = @(
            Get-XmipRemoteRuntimeCommand -Root $Root -Platform $platform -Ndk $ndk)
        [string] $what = "the runtime's remote build, $platform"

        if (-not $PSCmdlet.ShouldProcess($what, ($command -join '; '))) {
            continue
        }

        Write-XmipAudit -Action 'Build-XmipService' -Phase Begin -Property @{
            Remote = $platform
        }
        Build-XmipRemoteRuntime -Root $Root -Platform $platform
        Write-XmipStep -Message "OK: built $what"
    }
}
