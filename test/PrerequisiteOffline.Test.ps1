#requires -PSEdition Core

[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '',
    Justification = 'Each is used in the block a refusal or a mock is asserted in')]
param()

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
}

Describe 'Prerequisite acquisition is explicit' {
    It 'does not query the gallery while inspecting installed modules offline' {
        InModuleScope Xmip {
            Mock Get-Module { [pscustomobject]@{ Version = [version]'1.2.3' } } -ParameterFilter {
                $ListAvailable -and $Name -eq 'ScreenedExample'
            }
            Mock Find-PSResource { throw 'Unexpected network request' }
            $found = Get-XmipGalleryModule -Id ScreenedExample
            $found.Newest | Should-Be '1.2.3'
            $found.Latest | Should-Be ''
            Should-Invoke -CommandName Find-PSResource -Times 0 -Exactly
        }
    }

    It 'queries the named gallery only when online checks are explicitly permitted' {
        InModuleScope Xmip {
            Mock Find-PSResource { [pscustomobject]@{ Version = [version]'2.0.0' } }
            $found = Get-XmipGalleryModule -Id ScreenedExample -Online
            $found.Latest | Should-Be '2.0.0'
            Should-Invoke -CommandName Find-PSResource -Times 1 -Exactly -ParameterFilter {
                $Name -eq 'ScreenedExample' -and $Repository -eq 'PSGallery'
            }
        }
    }

    It 'does not bootstrap a missing TOML reader from the internet offline' {
        InModuleScope Xmip {
            Mock Get-Module { $null } -ParameterFilter { $ListAvailable -and $Name -eq 'PSToml' }
            Mock Install-PSResource { throw 'Unexpected acquisition' }
            { Install-XmipPrerequisite -Install -Confirm:$false } |
                Should-Throw -ExceptionMessage '*screened module*'
            Should-Invoke -CommandName Install-PSResource -Times 0 -Exactly
        }
    }

    It 'refuses a missing package instead of invoking a package manager offline' {
        InModuleScope Xmip -Parameters @{ Folder = $TestDrive } {
            param([string] $Folder)
            [string] $manifestPath = Join-Path -Path $Folder -ChildPath 'prerequisite.toml'
            Set-Content -LiteralPath $manifestPath -Value '# fixture'
            Mock Initialize-XmipPrerequisiteReader { $true }
            Mock Read-XmipToml {
                @{
                    role         = @{ developer = @{ include = @() } }
                    prerequisite = @{
                        example = @{
                            role    = 'developer'
                            windows = @{ winget = 'Example.Package' }
                        }
                    }
                }
            }
            Mock Get-XmipOperatingSystem { 'windows' }
            Mock Get-XmipPackageManager { 'winget' }
            Mock Get-XmipCommandVersion { '' }
            Mock Install-XmipRustToolchain { }
            Mock Install-XmipNativeLibrary { }
            Mock Install-XmipEventSource { }
            Mock Install-XmipArchive { }
            { Install-XmipPrerequisite -ManifestPath $manifestPath -Install -Confirm:$false } |
                Should-Throw -ExceptionMessage '*example (unavailable)*'
            Should-Invoke -CommandName Install-XmipNativeLibrary -Times 1 -ParameterFilter {
                $Offline
            }
            Should-Invoke -CommandName Install-XmipArchive -Times 1 -ParameterFilter {
                -not $Online
            }
        }
    }

    It 'never checks the Rust channel online without permission' {
        InModuleScope Xmip {
            Mock Get-Command { [pscustomobject]@{ Name = 'rustup' } } -ParameterFilter {
                $Name -eq 'rustup'
            }
            Mock Get-XmipRustChannel { throw 'Unexpected network check' }
            function Start-XmipRustOffline {
                [CmdletBinding(SupportsShouldProcess)]
                [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '',
                    Justification = 'The callee asks through the caller it is given')]
                param()
                [hashtable] $asking = @{
                    Rust   = @{ role = 'developer'; channel = 'stable' }
                    Role   = 'developer'
                    Caller = $PSCmdlet
                }
                Install-XmipRustToolchain @asking
            }
            Start-XmipRustOffline
            Should-Invoke -CommandName Get-XmipRustChannel -Times 0 -Exactly
        }
    }
}

Describe 'Screened tool archives' {
    BeforeEach {
        [string] $script:Media = Join-Path -Path $TestDrive -ChildPath 'media'
        [string] $script:ArchiveInput = Join-Path -Path $TestDrive -ChildPath 'input'
        $null = New-Item -ItemType Directory -Path $script:Media, $script:ArchiveInput -Force
        [string] $program = Join-Path -Path $script:ArchiveInput -ChildPath 'tool.exe'
        Set-Content -LiteralPath $program -Value 'screened program'
        [string] $zip = Join-Path -Path $TestDrive -ChildPath 'original.zip'
        Compress-Archive -LiteralPath $program -DestinationPath $zip -Force
        [string] $digest = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
        $digest = $digest.ToLowerInvariant()
        $script:Archive = Join-Path -Path $script:Media -ChildPath "$digest.zip"
        Copy-Item -LiteralPath $zip -Destination $script:Archive -Force
        [string] $destination = Join-Path -Path $TestDrive -ChildPath 'installed'
        $script:Tool = [pscustomobject]@{
            Url        = 'https://approved.invalid/tool.zip'
            Sha256     = $digest
            Directory  = $destination
            Executable = Join-Path -Path $destination -ChildPath 'tool.exe'
        }
    }

    It 'verifies and unpacks a local archive without consuming the screened original' {
        InModuleScope Xmip -Parameters @{ Tool = $script:Tool; Media = $script:Media } {
            param([pscustomobject] $Tool, [string] $Media)
            Mock Invoke-WebRequest { throw 'Unexpected download' }
            Expand-XmipArchiveTool -Tool $Tool -ArchiveDirectory $Media
            Get-Content -LiteralPath $Tool.Executable | Should-Be 'screened program'
            Test-Path -LiteralPath (Join-Path -Path $Media -ChildPath "$($Tool.Sha256).zip") |
                Should-BeTrue
            Should-Invoke -CommandName Invoke-WebRequest -Times 0 -Exactly
        }
    }

    It 'refuses tampered local media before unpacking' {
        Set-Content -LiteralPath $script:Archive -Value 'tampered'
        InModuleScope Xmip -Parameters @{ Tool = $script:Tool; Media = $script:Media } {
            param([pscustomobject] $Tool, [string] $Media)
            Mock Invoke-WebRequest { throw 'Unexpected download' }
            Mock Expand-Archive { throw 'Untrusted bytes must not be unpacked' }
            { Expand-XmipArchiveTool -Tool $Tool -ArchiveDirectory $Media } |
                Should-Throw -ExceptionMessage '*SHA-256*nothing was unpacked*'
            Should-Invoke -CommandName Expand-Archive -Times 0 -Exactly
            Should-Invoke -CommandName Invoke-WebRequest -Times 0 -Exactly
        }
    }

    It 'does not fall back online when selected local media is missing' {
        Remove-Item -LiteralPath $script:Archive
        InModuleScope Xmip -Parameters @{ Tool = $script:Tool; Media = $script:Media } {
            param([pscustomobject] $Tool, [string] $Media)
            Mock Invoke-WebRequest { throw 'Unexpected download' }
            { Expand-XmipArchiveTool -Tool $Tool -ArchiveDirectory $Media -Online } |
                Should-Throw -ExceptionMessage '*No internet fallback*'
            Should-Invoke -CommandName Invoke-WebRequest -Times 0 -Exactly
        }
    }

    It 'refuses acquisition by default when no screened source is supplied' {
        InModuleScope Xmip -Parameters @{ Tool = $script:Tool } {
            param([pscustomobject] $Tool)
            Mock Invoke-WebRequest { throw 'Unexpected download' }
            { Expand-XmipArchiveTool -Tool $Tool } |
                Should-Throw -ExceptionMessage '*requires -Online*'
            Should-Invoke -CommandName Invoke-WebRequest -Times 0 -Exactly
        }
    }

    It 'can acquire an archive when explicitly permitted and still checks its digest' {
        [hashtable] $parameters = @{ Tool = $script:Tool; ScreenedFile = $script:Archive }
        InModuleScope Xmip -Parameters $parameters {
            param([pscustomobject] $Tool, [string] $ScreenedFile)
            Mock Invoke-WebRequest { Copy-Item -LiteralPath $ScreenedFile -Destination $OutFile }
            Expand-XmipArchiveTool -Tool $Tool -Online
            Get-Content -LiteralPath $Tool.Executable | Should-Be 'screened program'
            Should-Invoke -CommandName Invoke-WebRequest -Times 1 -Exactly -ParameterFilter {
                $Uri -eq 'https://approved.invalid/tool.zip'
            }
        }
    }
}
