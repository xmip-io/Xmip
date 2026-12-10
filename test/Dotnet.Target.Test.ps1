#requires -PSEdition Core

<#
    ADR-0021 for .NET: every project the estate ships targets the framework
    architecture.toml declares, the PowerShell module and the binding pwsh
    loads included, and every repository builds with one SDK on the channel
    it declares.
#>

Describe 'ADR-0021: the .NET surfaces are on the latest target' {
    BeforeAll {
        . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

        $manifest =
        Get-XmipManifest -Path (Join-Path -Path $script:Root -ChildPath 'architecture.toml')

        $script:Policy = $manifest.project

        # Every .NET project the estate ships, plus the template every new
        # repository is generated from. Build output is never walked.
        [System.IO.FileInfo[]] $script:Csproj = @(
            InModuleScope Xmip -Parameters @{ Root = $script:Root } {
                param($Root)
                Find-XmipFile -Path $Root -Filter '*.csproj'
            }
        )

        # The SDK every .NET project builds with: one global.json, which dotnet
        # finds walking up from any project to the estate root. The module
        # template's content, a folder holding .template.config, carries one
        # too: it becomes a developer's own repository, whose `dotnet test`
        # needs the runner named, and whose package sources are the
        # developer's. It builds nothing in the estate, so it is read apart.
        [System.IO.FileInfo[]] $script:Found = @(
            InModuleScope Xmip -Parameters @{ Root = $script:Root } {
                param($Root)
                Find-XmipFile -Path $Root -Filter 'global.json'
            }
        )
        [System.IO.FileInfo[]] $script:Templated = @(
            $script:Found | Where-Object {
                Test-Path -LiteralPath (
                    Join-Path -Path $_.DirectoryName -ChildPath '.template.config')
            }
        )
        [System.IO.FileInfo[]] $script:Sdks = @(
            $script:Found | Where-Object { $_.FullName -notin $script:Templated.FullName }
        )

        # Every file a .NET build reads walking up from a project, by name,
        # wherever it is in the estate (dotnet-style section 3).
        [System.IO.FileInfo[]] $script:Settings = @(
            InModuleScope Xmip -Parameters @{ Root = $script:Root } {
                param($Root)
                foreach ($name in 'Directory.Build.props', 'Directory.Build.targets',
                    'Directory.Packages.props', '.globalconfig', 'nuget.config') {
                    Find-XmipFile -Path $Root -Filter $name
                }
            }
        )

        <#
            .SYNOPSIS
            The target frameworks in force for a project file.

            .DESCRIPTION
            A project may set it or inherit it from a Directory.Build.props
            beside or above it — the template does the second, deliberately,
            because two manifests that must agree eventually stop agreeing.
            A project built for several platforms names each in
            TargetFrameworks, under whatever condition, and every one is
            returned. Returns '' when none is stated.
        #>
        function Get-TargetFramework {
            [CmdletBinding()]
            [OutputType([string])]
            param(
                [Parameter(Mandatory)]
                [System.IO.FileInfo] $File
            )

            [string] $text = Get-Content -LiteralPath $File.FullName -Raw

            [string[]] $several = @(
                [regex]::Matches($text, '<TargetFrameworks[^>]*>([^<]+)</TargetFrameworks>') |
                    ForEach-Object { $_.Groups[1].Value -split ';' } |
                    Where-Object { $_ -ne '' -and $_ -ne '$(TargetFrameworks)' }
            )

            if ($several.Count -gt 0) {
                Write-Output -InputObject $several
                return
            }

            if ($text -match '<TargetFramework>([^<]+)</TargetFramework>') {
                return $Matches[1]
            }

            [System.IO.DirectoryInfo] $folder = $File.Directory

            while ($null -ne $folder) {
                [string] $props =
                Join-Path -Path $folder.FullName -ChildPath 'Directory.Build.props'

                if (Test-Path -LiteralPath $props) {
                    [string] $shared = Get-Content -LiteralPath $props -Raw

                    if ($shared -match '<TargetFramework>([^<]+)</TargetFramework>') {
                        return $Matches[1]
                    }
                }

                $folder = $folder.Parent
            }

            return ''
        }
    }

    It 'declares a target framework in the manifest' {
        [string]::IsNullOrWhiteSpace($script:Policy.targetFramework) | Should-BeFalse
    }

    It 'gives every project the target the manifest declares' {
        # No exception: the PowerShell module and the binding it loads were
        # net10.0 while pwsh hosted .NET 10, and pwsh 7.7, the floor, hosts
        # .NET 11 (ADR-0014, amendment 2026-11-02).
        [string] $expected = $script:Policy.targetFramework

        # A platform suffix is the version, not a different version. A MAUI
        # Windows app must target net11.0-windows10.0.19041.0 — the suffix
        # is required by the framework, not drift from it — so the declared
        # target is a prefix the actual one must start with. net11.0 still
        # refuses net10.0. Added when the desktop host landed, 2026-09-05.
        [string] $suffix = "$expected-"

        [string[]] $wrong = @(
            foreach ($file in $script:Csproj) {
                [string] $where = $file.FullName.Replace($script:Root, '').TrimStart('\', '/')

                foreach ($actual in @(Get-TargetFramework -File $file)) {
                    [bool] $ok =
                    $actual -eq $expected -or
                    $actual.StartsWith($suffix, [System.StringComparison]::Ordinal)

                    if (-not $ok) {
                        "$where is '$actual', expected '$expected'"
                    }
                }
            }
        )

        $wrong.Count | Should-Be 0 -Because ($wrong -join "`n")
    }

    It 'names one SDK, at the estate root, on the channel the manifest declares' {
        # One global.json serves every project below the root, so two
        # repositories can never build with two SDKs. On the stable channel it
        # takes no prerelease, so a release candidate still installed never
        # builds (ADR-0014, amendments 2026-11-12 and 2026-12-09).
        [bool] $preview = $script:Policy.sdk -eq 'preview'
        [string[]] $where = @(
            $script:Sdks |
                ForEach-Object { $_.FullName.Replace($script:Root, '').TrimStart('\', '/') }
        )

        $where | Should-BeCollection @('global.json') -Because ($where -join "`n")

        $said = (Get-Content -LiteralPath $script:Sdks[0].FullName -Raw | ConvertFrom-Json).sdk

        [bool] $said.allowPrerelease |
            Should-Be $preview -Because "the channel is $($script:Policy.sdk)"

        # The template's names the same SDK, so a module starts where the
        # estate stands.
        foreach ($template in $script:Templated) {
            $own = (Get-Content -LiteralPath $template.FullName -Raw | ConvertFrom-Json).sdk

            $own.version | Should-Be $said.version -Because $template.FullName
            [bool] $own.allowPrerelease | Should-Be $preview -Because $template.FullName
        }
    }

    It 'places each build settings file once, at the estate root' {
        # A project states only what is its own; what every project shares is
        # read from the root (dotnet-style section 3). xmip-core-abi's own
        # Directory.Build.props is the one chained file: its binding is
        # Apache-2.0 (License.Test.ps1), and it imports the root's first.
        [string[]] $wrong = @(
            foreach ($file in $script:Settings) {
                [string] $where =
                $file.FullName.Replace($script:Root, '').TrimStart('\', '/').Replace('\', '/')

                if ($where -notmatch '/') {
                    continue
                }

                if ($where -ceq 'module/foundation/abi/dotnet/Directory.Build.props') {
                    [string] $text = Get-Content -LiteralPath $file.FullName -Raw

                    if ($text -notmatch 'GetPathOfFileAbove\(''Directory\.Build\.props''') {
                        "$where does not import the root's Directory.Build.props"
                    }

                    continue
                }

                "$where repeats the root's"
            }
        )

        $wrong.Count | Should-Be 0 -Because ($wrong -join "`n")
    }

    It 'gives every .NET project nuget.org alone, at the age the manifest declares' {
        # Its nuget.config clears the inherited sources, so a machine's own
        # feed is never asked, and names each source it keeps with the
        # manifest's nugetMinimumAgeHours (ADR-0021, amendment 2026-11-07).
        [string] $age = [string] $script:Policy.nugetMinimumAgeHours

        $script:Sdks.Count | Should-BeGreaterThan 0

        [string[]] $wrong = @(
            foreach ($sdk in $script:Sdks) {
                [string] $where =
                $sdk.Directory.FullName.Replace($script:Root, '').TrimStart('\', '/')
                [string] $config = Join-Path -Path $sdk.Directory.FullName -ChildPath 'nuget.config'

                if (-not (Test-Path -LiteralPath $config)) {
                    "$where has no nuget.config"
                    continue
                }

                [xml] $read = Get-Content -LiteralPath $config -Raw
                $sources = $read.configuration.packageSources

                if ($null -eq $sources.clear) {
                    "$where does not clear the inherited sources"
                }

                foreach ($source in @($sources.add)) {
                    if ($source.minPublishAgeHours -ne $age) {
                        [string] $set = $source.minPublishAgeHours
                        "$where names $($source.key) at '$set', expected '$age'"
                    }
                }
            }
        )

        $wrong.Count | Should-Be 0 -Because ($wrong -join "`n")
    }
}
