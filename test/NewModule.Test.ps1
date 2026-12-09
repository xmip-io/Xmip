#requires -PSEdition Core

<#
    A crate written where architecture.toml mounts a repository that is not a
    submodule yet is a module of the estate, listed by its own name. Until
    2026-10-27 it was untracked files of the module around it: Get-XmipStatus
    and the landing's verification named it nowhere, and it was verified only
    when named with -Module.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    <#
        .SYNOPSIS
        Writes a Cargo.toml naming one package.
    #>
    function New-XmipTestCrate {
        [CmdletBinding()]
        [OutputType([void])]
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'Test fixture: writes only into the test drive')]
        param(
            [Parameter(Mandatory)]
            [string] $At,

            [Parameter(Mandatory)]
            [string] $Package
        )

        $null = New-Item -ItemType Directory -Path $At -Force
        Set-Content -LiteralPath (Join-Path -Path $At -ChildPath 'Cargo.toml') -Value @(
            '[package]', "name = `"$Package`"", 'version = "0.1.0"'
        )
    }

    <#
        .SYNOPSIS
        A git repository in one folder.
    #>
    function Initialize-XmipTestRepository {
        [CmdletBinding()]
        [OutputType([void])]
        param(
            [Parameter(Mandatory)]
            [string] $At
        )

        InModuleScope Xmip -Parameters @{ At = $At } {
            param([string] $At)

            $null = Invoke-XmipGit -At $At -Arguments @('init', '--quiet')
        }
    }

    # An estate whose root mounts the path capability. In it, edi is declared
    # and new; rust is the capability's own crate in a folder; other is
    # undeclared. The unit capability is declared and new at the root's level.
    [string] $script:Estate = Join-Path -Path $TestDrive -ChildPath 'estate'
    [string] $script:Path = Join-Path -Path $script:Estate -ChildPath 'module/core/capability/path'
    $null = New-Item -ItemType Directory -Path $script:Path -Force

    Set-Content -LiteralPath (Join-Path -Path $script:Estate -ChildPath '.gitmodules') -Value @(
        '[submodule "module/core/capability/path"]'
        "`tpath = module/core/capability/path"
        "`turl = https://example.invalid/xmip-core-path.git"
    )
    Set-Content -LiteralPath (
        Join-Path -Path $script:Estate -ChildPath 'architecture.toml') -Value @(
        'schemaVersion = "2.0.0"'
        '[xmip.core]'
        'description = "Core."'
        'architecturalDomain = "Foundation"'
        'repositoryRole = "common-architecture"'
        'maturity = "scaffolded"'
        '[xmip.core.path]'
        'description = "Path."'
        'architecturalDomain = "Capability"'
        'repositoryRole = "common-capability"'
        'maturity = "scaffolded"'
        '[xmip.core.path.edi]'
        'description = "EDI path."'
        'maturity = "scaffolded"'
        '[xmip.core.unit]'
        'description = "Unit."'
        'architecturalDomain = "Capability"'
        'repositoryRole = "common-capability"'
        'maturity = "scaffolded"'
    )

    New-XmipTestCrate -At $script:Path -Package 'xmip-core-path'
    New-XmipTestCrate -At (Join-Path -Path $script:Path -ChildPath 'rust') -Package 'xmip-core-path'
    New-XmipTestCrate -At (
        Join-Path -Path $script:Path -ChildPath 'other') -Package 'xmip-core-path-other'
    Initialize-XmipTestRepository -At $script:Estate
    Initialize-XmipTestRepository -At $script:Path

    [string] $script:Edi = Join-Path -Path $script:Path -ChildPath 'edi'
    New-XmipTestCrate -At $script:Edi -Package 'xmip-core-path-edi'
    $null = New-Item -ItemType Directory -Path (Join-Path -Path $script:Edi -ChildPath 'src') -Force
    Set-Content -LiteralPath (
        Join-Path -Path $script:Edi -ChildPath 'src/lib.rs') -Value '//! EDI path.'

    [string] $unit = Join-Path -Path $script:Estate -ChildPath 'module/core/capability/unit'
    New-XmipTestCrate -At $unit -Package 'xmip-core-unit'
}

Describe 'A declared crate that is no submodule yet' {
    It 'is a module of the estate, the declared and the placed alone' {
        InModuleScope Xmip -Parameters @{ Root = $script:Estate } {
            param($Root)

            [string[]] $declared = @(Get-XmipDeclaredModule -RepositoryRoot $Root)

            $declared | Should-BeCollection @(
                'module/core/capability/path'
                'module/core/capability/path/edi'
                'module/core/capability/unit'
            )
        }
    }

    It 'is listed by Get-XmipStatus as new, by its own path' {
        [object[]] $short = @(Get-XmipStatus -RepositoryRoot $script:Estate -Short)
        [object] $edi =
        $short | Where-Object -Property Module -EQ -Value 'module/core/capability/path/edi'

        $edi.New | Should-BeTrue
        $edi.Branch | Should-Be 'new'
        $edi.Changed | Should-Be 2
        ($short | Where-Object -Property Module -EQ -Value 'module/core/capability/unit').New |
            Should-BeTrue
    }

    It 'leaves the status of the repository around it' {
        # Its files were the capability's untracked edi/, and the landing
        # would have committed them into xmip-core-path.
        # Nothing is committed: git writes its objects read-only, and the test
        # drive could not be removed.
        [string[]] $around = @(
            Get-XmipStatus -RepositoryRoot $script:Estate |
                Where-Object -Property Module -EQ -Value 'module/core/capability/path' |
                ForEach-Object -MemberName Path
        )

        # An untracked folder is read file by file, as `git add -A` stages it
        # (ADR-0060, amendment 2026-11-19).
        $around | Should-BeCollection @('Cargo.toml', 'other/Cargo.toml', 'rust/Cargo.toml')
    }

    It 'is verified with the rest and refused before anything lands' {
        # The refusal throws, so the run fails (test/Landing.Test.ps1 lands
        # one): until 2026-12-06 it returned as a success.
        [string] $source = Get-Content -Raw -LiteralPath (
            Join-Path -Path $script:Root -ChildPath 'Xmip/Publish-XmipChange.ps1')
        [int] $verify = $source.IndexOf('Test-XmipChangeTree @tree')
        [int] $refuse = $source.IndexOf('Assert-XmipLandingVerified -RepositoryRoot')
        [int] $land = $source.LastIndexOf('Publish-XmipUnpushed -RepositoryRoot')

        $refuse | Should-BeGreaterThan $verify
        $refuse | Should-BeLessThan $land
    }
}
