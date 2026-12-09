# ConvertFrom-Toml has returned a dictionary in one version of PSToml and an
# object in the next. The module reads a TOML file in one place, Read-XmipToml
# in Xmip/Read-XmipToml.ps1, and writes one in one place, Write-XmipToml; what it read is
# read through one pair, Get-TomlKey and Get-TomlValue, so which shape the
# installed PSToml returns is nobody's business. This holds the pair on both
# shapes, the readers that once asked for one of them, and the one place.

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    # The same document in both shapes PSToml has returned.
    function New-TomlShape {
        [CmdletBinding()]
        [OutputType([System.Collections.Specialized.OrderedDictionary], [pscustomobject])]
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'Builds a document in memory; changes no state')]
        param(
            [Parameter(Mandatory)]
            [string] $Shape,

            [Parameter(Mandatory)]
            [hashtable] $Value
        )

        [System.Collections.Specialized.OrderedDictionary] $ordered = [ordered]@{}
        foreach ($key in $Value.Keys) {
            $ordered[$key] = $Value[$key]
        }

        return ($Shape -eq 'dictionary') ? $ordered : [pscustomobject] $ordered
    }
}

Describe 'Reading a TOML node, whichever shape PSToml returned' -ForEach @(
    @{ Shape = 'dictionary' }
    @{ Shape = 'object' }
) {
    It 'reads a key, lists the keys and defaults an absent one (<Shape>)' {
        InModuleScope Xmip -Parameters @{ Shape = $Shape } {
            param($Shape)
            $ordered = [ordered]@{ name = 'Nightly'; count = 3; empty = $null }
            $node = ($Shape -eq 'dictionary') ? $ordered : [pscustomobject] $ordered

            Set-StrictMode -Version 3.0
            Get-TomlValue -Node $node -Name 'name' | Should-Be 'Nightly'
            Get-TomlValue -Node $node -Name 'count' | Should-Be 3
            Get-TomlValue -Node $node -Name 'missing' -Default 'none' | Should-Be 'none'
            Get-TomlValue -Node $node -Name 'empty' -Default 'none' | Should-Be 'none'
            Get-TomlKey -Node $node | Should-BeCollection @('name', 'count', 'empty')
        }
    }

    It 'reads a suite declaration (<Shape>)' {
        $declared = New-TomlShape -Shape $Shape -Value @{
            provider = 'example'; purpose = 'Nightly'; command = 'run.ps1'
        }
        Mock ConvertFrom-Toml -ModuleName Xmip { $declared }.GetNewClosure()
        Mock Test-XmipTestSuiteSigned -ModuleName Xmip { '' }
        [string] $path = Join-Path -Path $TestDrive -ChildPath 'suite.toml'
        Set-Content -LiteralPath $path -Value '# read through the mock'

        $suite = InModuleScope Xmip -Parameters @{ Path = $path } {
            param($Path)
            Read-XmipTestSuiteDeclaration -Path $Path
        }

        $suite.Provider | Should-Be 'example'
        $suite.Name | Should-Be 'example.Xmip.Nightly'
        $suite.Command | Should-Be 'run.ps1'
    }

    It 'refuses a suite declaration that leaves a key out, in words (<Shape>)' {
        [hashtable] $half = @{ provider = 'example'; purpose = 'Nightly' }
        $declared = New-TomlShape -Shape $Shape -Value $half
        Mock ConvertFrom-Toml -ModuleName Xmip { $declared }.GetNewClosure()
        Mock Test-XmipTestSuiteSigned -ModuleName Xmip { '' }
        [string] $path = Join-Path -Path $TestDrive -ChildPath 'half.toml'
        Set-Content -LiteralPath $path -Value '# read through the mock'

        {
            InModuleScope Xmip -Parameters @{ Path = $path } {
                param($Path)
                Read-XmipTestSuiteDeclaration -Path $Path
            }
        } | Should-Throw -ExceptionMessage '*declares no command*'
    }
}

Describe 'Where TOML is read' {
    It 'is in Read-XmipToml.ps1 alone: one reader and one writer' {
        # About twenty-five copies of `Import-Module PSToml; Get-Content -Raw |
        # ConvertFrom-Toml` and a regular expression reading one key stood
        # where Read-XmipToml does now (2026-09-27).
        [string] $module = Join-Path -Path $script:Root -ChildPath 'Xmip'
        [string] $parse = 'ConvertFrom-Toml|ConvertTo-Toml|Import-Module (-Name )?PSToml'
        [string[]] $parsing = @(
            Get-ChildItem -LiteralPath $module -Filter '*.ps1' -File |
                Where-Object { $_.Name -ne 'Read-XmipToml.ps1' } |
                Where-Object {
                    [string[]] $code = @(
                        [IO.File]::ReadLines($_.FullName) | Where-Object { $_ -notmatch '^\s*#' }
                    )

                    ($code -join "`n") -match $parse
                } |
                ForEach-Object -MemberName Name
        )

        [string] $because = 'Read-XmipToml and Write-XmipToml are the one place'
        $parsing | Should-BeCollection -Count 0 -Because $because
    }

    It 'is through Get-TomlValue, and no reader asks a document for its shape' {
        # A reader that calls .Contains( or .Keys on what Read-XmipToml
        # returned works with one shape of PSToml and breaks on the other.
        [string] $module = Join-Path -Path $script:Root -ChildPath 'Xmip'
        [string[]] $asking = @(
            Get-ChildItem -LiteralPath $module -Filter '*.ps1' -File |
                Where-Object {
                    # Read once: whether it reads TOML, and how.
                    [string] $text = [IO.File]::ReadAllText($_.FullName)
                    $text -match 'Read-XmipToml' -and $text -match
                    '\$(document|said|declared|record|manifest|map|toml)\.(Contains\(|Keys\b)'
                } |
                ForEach-Object -MemberName Name
        )

        $asking | Should-BeCollection -Count 0
    }
}
