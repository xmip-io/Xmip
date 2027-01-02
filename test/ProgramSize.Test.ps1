#requires -PSEdition Core

<#
    What a package ships is as small as it can be (problem 749): no debugging
    information, which on Linux lies in the program itself, and no program
    larger than it ships at.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
}

Describe 'A released program carries no debugging information' {
    It 'is built without it, and the build the tests measure keeps its line tables' {
        [string] $root =
        [System.IO.File]::ReadAllText((Join-Path -Path $script:Root -ChildPath 'Cargo.toml'))

        $root | Should-MatchString '(?ms)^\[profile\.release\][^\[]*^debug = false'
        $root | Should-MatchString '(?ms)^\[profile\.measured\][^\[]*^debug = "line-tables-only"'
    }

    It 'compiles RocksDB without it, and again where the library kept has no mark' {
        [string] $estate = Join-Path -Path $TestDrive -ChildPath 'estate'
        InModuleScope Xmip -Parameters @{ Root = $estate } {
            param([string] $Root)

            [string] $config = Join-Path -Path $Root -ChildPath '.cargo/config.toml'
            $null = New-Item -ItemType File -Path $config -Force -Value (
                'ROCKSDB_LIB_DIR = { value = "native/1.2.3", relative = true }')
            $native = Get-XmipNativeLibrary -Root $Root
            $null = New-Item -ItemType File -Path $native.Library -Force

            (Get-XmipNativeLibrary -Root $Root).Present | Should-BeFalse
            $null = New-Item -ItemType File -Path $native.Marked
            (Get-XmipNativeLibrary -Root $Root).Present | Should-BeTrue
        }

        [string] $install = [System.IO.File]::ReadAllText(
            (Join-Path -Path $script:Root -ChildPath 'Xmip/Install-XmipNativeLibrary.ps1'))
        $install | Should-MatchString 'profile\.dev\.package\.librocksdb-sys\.debug=false'
    }

    It 'refuses a program larger than it ships at, and takes one that is not' {
        [string] $program = Join-Path -Path $TestDrive -ChildPath 'program'
        InModuleScope Xmip -Parameters @{ File = $program } {
            param([string] $File)

            [System.IO.File]::WriteAllBytes($File, [byte[]]::new(1MB + 1))
            { Assert-XmipProgramSize -Path $File -Most 1 } |
                Should-Throw -ExceptionMessage 'REFUSED: *'
            Assert-XmipProgramSize -Path $File -Most 2
        }
    }

    It 'holds a node of <Built> MB to the 40 its site says: <Wrong>' -ForEach @(
        @{ Built = 40.2; Wrong = '' }
        @{ Built = 39.8; Wrong = '' }
        @{ Built = 40.4; Wrong = '*40.4 MB, and its site says 40.0*' }
        @{ Built = 39.6; Wrong = '*39.6 MB, smaller than the 40.0*' }
    ) {
        [string] $said = InModuleScope Xmip -Parameters @{ Built = $Built } {
            param([double] $Built)
            Get-XmipSiteSizeWrong -Said 40 -Built $Built
        }

        if ($Wrong) { $said | Should-BeLikeString $Wrong } else { $said | Should-Be '' }
    }

    It 'builds, as they ship, the sites that say their size, one at least on Linux' {
        Mock -ModuleName Xmip Invoke-XmipTool {
            [pscustomobject] @{ Passed = $false; Telling = @('not built here') }
        }
        Mock -ModuleName Xmip Get-XmipPackageBinary {
            [pscustomobject] @{ Target = $TestDrive; Folder = 'release'; Architecture = 'x64' }
        }

        [object[]] $wrong = @(InModuleScope Xmip -Parameters @{ Root = $script:Root } {
                param([string] $Root)
                Test-XmipSiteSize -RepositoryRoot $Root 6> $null
            })

        if ($IsLinux) { $wrong.Count | Should-BeGreaterThan 0 }
        foreach ($one in $wrong) { $one.Message | Should-BeLikeString '*not built here*' }
        Should-Invoke -ModuleName Xmip Invoke-XmipTool -Exactly $wrong.Count -ParameterFilter {
            $Argument -contains '--release' -and $Argument -contains '--no-default-features'
        }
    }

    It 'names, for every program of a package on <_>, the most it ships at' -ForEach @(
        'windows', 'linux', 'macos'
    ) {
        InModuleScope Xmip -Parameters @{ System = $_ } {
            param([string] $System)

            foreach ($one in Get-XmipPackageProgram -System $System) {
                $one.Most | Should-BeGreaterThan 0
                $one.Most | Should-BeLessThan 100
            }
        }
    }
}
